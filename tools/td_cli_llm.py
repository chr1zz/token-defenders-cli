#!/usr/bin/env python3
"""Ein lokales Sprachmodell (Qwen über Ollama, LM Studio, llama.cpp, vLLM …) spielt eine Runde (docs/token-defenders-cli.md).

Spricht die OpenAI-kompatible Schnittstelle /v1/chat/completions, nur Standardbibliothek. Jedes Ereignis geht für sich
an das Modell (kein wachsender Verlauf, das hält kleine Modelle bei Sinnen); die Antwort muss ein JSON-Objekt sein.

    python3 tools/td_cli_llm.py --model qwen3:14b                                    # Ollama
    python3 tools/td_cli_llm.py --url http://localhost:1234/v1 --model qwen/qwen3-14b # LM Studio
    python3 tools/td_cli_llm.py --model qwen3:14b --map=buero --effort=mittel --seed=7 --runs=3

Godot aus $TD_GODOT oder „godot“ im PATH, Aufzeichnungen nach ~/token-defenders-replays/ (TD_REPLAYS). Einen
Schlüssel bekommt der Modellserver nur aus der Variablen, die --api-key-env nennt (Standard TD_LLM_API_KEY), nie
ungefragt OPENAI_API_KEY.
"""

import argparse
import json
import math
import os
import re
import subprocess
import sys
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import td_cli_mcp  # noqa: E402  (Start von Godot und Lesen der Ereignisse)
import td_cli_show  # noqa: E402  (Anzeige im Terminal auf stderr)

SETTINGS = ("map", "hero", "effort", "seed", "training", "checkin")

USAGE = """Let a local language model (Qwen via Ollama, LM Studio, llama.cpp, vLLM, ...) play Token Defenders.

    python3 tools/td_cli_llm.py --model qwen3:14b                                    # Ollama
    python3 tools/td_cli_llm.py --url http://localhost:1234/v1 --model qwen/qwen3-14b # LM Studio
    python3 tools/td_cli_llm.py --model qwen3:14b --map=buero --effort=mittel --seed=7 --runs=3

Speaks the OpenAI-compatible /v1/chat/completions API. Godot comes from $TD_GODOT or "godot" in PATH, replays go to
~/token-defenders-replays/ ($TD_REPLAYS). An API key is only sent if you name its environment variable with
--api-key-env (default TD_LLM_API_KEY); OPENAI_API_KEY is never sent on its own."""


def system_prompt(rules):
    tactics = "\n".join("- %s (%s..%s, pro default %s): %s" % (key, t["min"], t["max"], t["default"], t["help"])
                        for key, t in rules["tactics"].items())
    return """You coach a bot in Token Defenders, a survivor-like action game. The hero must survive an office day
from 9:00 to 17:00 (15 minutes of game time) against hordes; weapons fire automatically. On maps with a duty
(tier 2+, like singularitaet) a final boss comes at 17:00 and must be beaten. A human-like pilot (pro skill) moves the
hero; you decide upgrades and tactics. Weapons go up to level 8 and evolve with their partner passive item; two
maxed weapons that belong together can fuse. Slots are limited, so focus on few strong weapons and their partners.
Options marked "hallucinated" turn into a random other upgrade, avoid them.

Answer with ONE JSON object and nothing else:
- levelup event: {"pick": <i>} or {"reroll": true} (only while rerolls > 0)
- start / status event: {}
- any answer may add "tactics": {<key>: <number>} to change how the pilot moves. Keys:
""" + tactics + """
If the event has "error", your last answer was invalid: fix it."""


def compact(event):
    """Das Ereignis ohne Ballast für das Modell."""
    keep = {key: event[key] for key in ("type", "clock", "level", "hp", "max_hp", "kills", "rerolls", "error")
            if key in event}
    keep["weapons"] = ["%s L%d%s" % (w["name"], w["level"], " evolved" if w["evolved"] else "")
                       for w in event.get("weapons", [])]
    keep["passives"] = event.get("passives", {})
    keep["tactics"] = event.get("tactics", {})
    if "options" in event:
        keep["options"] = [{"i": o["i"], "type": o["type"], "name": o["name"], "badge": o["badge"], "text": o["text"],
                            **({"hallucinated": True} if o["hallucinated"] else {})} for o in event["options"]]
    return keep


def chat(args, system, user):
    body = {"model": args.model, "temperature": args.temperature,
            "messages": [{"role": "system", "content": system}, {"role": "user", "content": user}]}
    if args.json_mode:
        body["response_format"] = {"type": "json_object"}
    headers = {"Content-Type": "application/json"}
    # Nur der ausdrücklich genannte Schlüssel: --url kann ein beliebiger Server sein
    key = os.environ.get(args.api_key_env, "") if args.api_key_env else ""
    if key:
        headers["Authorization"] = "Bearer " + key
    request = urllib.request.Request(args.url.rstrip("/") + "/chat/completions", json.dumps(body).encode(), headers)
    with urllib.request.urlopen(request, timeout=args.timeout) as response:
        return json.load(response)["choices"][0]["message"]["content"] or ""


def parse(text):
    """Das erste JSON-Objekt der Antwort; Denkblöcke (<think>…</think>) und Codezäune werden übergangen."""
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.S)
    start = text.find("{")
    while start >= 0:
        depth = 0
        for k in range(start, len(text)):
            depth += {"{": 1, "}": -1}.get(text[k], 0)
            if depth == 0:
                try:
                    value = json.loads(text[start:k + 1])
                    if isinstance(value, dict):
                        return value
                except json.JSONDecodeError:
                    pass
                break
        start = text.find("{", start + 1)
    return None


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def check(reply, event, tactics):
    """Prüft eine Antwort für dieses Ereignis wie CliRun._check in Godot; Fehlertext oder "". So greift der Fallback
    auch bei gültigem JSON mit unsinnigem Inhalt, und die Anzeige bekommt nur saubere Antworten."""
    if not isinstance(reply, dict):
        return "answer must be a JSON object"
    for key in reply:
        if key not in ("pick", "reroll", "tactics"):
            return "unknown field: %s" % key
    if "tactics" in reply:
        if not isinstance(reply["tactics"], dict):
            return "tactics must be an object"
        for key, value in reply["tactics"].items():
            if key not in tactics:
                return "unknown tactic: %s (allowed: %s)" % (key, ", ".join(tactics))
            if not _number(value):
                return "tactic %s must be a number" % key
    if event.get("type") != "levelup":
        if "pick" in reply or "reroll" in reply:
            return 'nothing to pick here, answer {} or {"tactics": {...}}'
        return ""
    if "reroll" in reply:
        if not isinstance(reply["reroll"], bool):
            return "reroll must be true or false"
        if reply["reroll"]:
            return "" if event.get("rerolls", 0) > 0 else "no reroll available here, pick an option"
    if "pick" not in reply:
        return 'answer {"pick": <i>} or {"reroll": true}'
    pick = reply["pick"]
    if not _number(pick) or pick != int(pick):
        return "pick must be a whole number"
    if not 0 <= pick < len(event.get("options", [])):
        return "pick out of range"
    return ""


def ask(send, system, event, tactics):
    """Fragt das Modell (send(system, user) → Text) höchstens zweimal, beim zweiten Mal mit dem Fehler; danach die
    Standardwahl. Gibt (Antwort, Fallback ja/nein) zurück."""
    shown = compact(event)
    for _ in range(2):
        reply = parse(send(system, json.dumps(shown, ensure_ascii=False)))
        error = "answer with one JSON object" if reply is None else check(reply, event, tactics)
        if not error:
            return reply, False
        shown = dict(shown, error=error)
    return ({"pick": 0} if event.get("type") == "levelup" else {}), True


def play(args, rules, system, show):
    options = ["--%s=%s" % (key, getattr(args, key)) for key in SETTINGS if getattr(args, key) is not None]
    proc = td_cli_mcp.godot(options, stdin=subprocess.PIPE)
    stats = {"asked": 0, "fallbacks": 0, "seconds": 0.0}
    try:
        event = td_cli_mcp.next_event(proc)
        while event.get("type") not in ("end", "error"):
            if event["type"] == "start":
                show.start(event, names(rules))
            else:
                show.update(event)
            started = time.time()
            show.think(True)
            try:
                reply, fallback = ask(lambda s, u: chat(args, s, u), system, event, rules["tactics"])
            finally:
                show.think(False)
            seconds = time.time() - started
            stats["asked"] += 1
            stats["seconds"] += seconds
            if fallback:
                stats["fallbacks"] += 1
            if args.verbose:
                print("%s %s -> %s" % (event.get("clock"), event["type"], json.dumps(reply)), file=sys.stderr)
            if event["type"] == "levelup":
                show.levelup(event, reply, seconds)
            elif event["type"] == "status":
                show.checkin(event, reply)
            elif reply.get("tactics"):
                show.tactics(reply["tactics"])
            proc.stdin.write((json.dumps(reply) + "\n").encode())
            proc.stdin.flush()
            event = td_cli_mcp.next_event(proc)
        if event["type"] == "error":
            raise SystemExit(event["error"])
        run_id = "%s-%d" % (time.strftime("%Y%m%d-%H%M%S"), os.getpid())
        td_cli_mcp.runs[run_id] = proc
        end = td_cli_mcp.finish(run_id, event)
        end["model"] = args.model
        end["stats"] = {**stats, "seconds": round(stats["seconds"], 1)}
        show.end(end)
        return end
    finally:
        td_cli_mcp.stop(proc)


def names(rules):
    """Anzeigenamen der Karten und Figuren aus den Regeln (--info)."""
    found = {}
    for kind in ("map", "hero"):
        for entry in rules.get(kind + "s", []):
            found[(kind, entry["id"])] = entry.get("name", entry["id"])
    return found


def main():
    parser = argparse.ArgumentParser(description=USAGE, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--url", default="http://localhost:11434/v1", help="OpenAI-compatible base URL (Ollama)")
    parser.add_argument("--model", required=True)
    parser.add_argument("--api-key-env", default="TD_LLM_API_KEY", metavar="NAME",
                        help="environment variable with the API key for --url (default TD_LLM_API_KEY; "
                             "empty: send no key)")
    parser.add_argument("--temperature", type=float, default=0.2)
    parser.add_argument("--timeout", type=float, default=300, help="seconds per model answer")
    parser.add_argument("--json-mode", action="store_true", help="request response_format json_object")
    parser.add_argument("--runs", type=int, default=1, help="runs in a row, the seed counts up")
    parser.add_argument("--verbose", action="store_true", help="print every decision to stderr")
    parser.add_argument("--show", choices=("auto", "always", "never"), default="auto",
                        help="logo, status line and cards on stderr (auto: only on a terminal)")
    parser.add_argument("--no-motion", action="store_true", help="no animation")
    for key in SETTINGS:
        parser.add_argument("--" + key, type=int if key in ("seed", "checkin") else str)
    args = parser.parse_args()
    rules = td_cli_mcp.once(["--info"])
    system = system_prompt(rules)
    show = td_cli_show.Show(show=args.show, motion=not args.no_motion)
    show.logo(rules.get("version", ""), args.model)
    first = args.seed if args.seed is not None else rules["defaults"]["seed"]
    for k in range(args.runs):
        args.seed = first + k
        print(json.dumps(play(args, rules, system, show), ensure_ascii=False))


if __name__ == "__main__":
    main()
