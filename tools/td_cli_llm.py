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
import heapq
import http.client
import json
import math
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import td_cli_mcp  # noqa: E402  (Start von Godot und Lesen der Ereignisse)
import td_cli_show  # noqa: E402  (Anzeige im Terminal auf stderr)
import td_win  # noqa: E402  (HTTPS unter Windows: fehlende Stammzertifikate nachladen)

SETTINGS = ("map", "hero", "effort", "seed", "training", "checkin")
# So viele Ereignisse hintereinander ohne jede Antwort des Modellservers, dann bricht die Runde ab (statt sie ganz mit
# der Standardwahl zu Ende zu spielen)
MAX_SERVER_FAILURES = 3


class ModelError(Exception):
    """Der Modellserver hat nicht geantwortet: nicht erreichbar, Zeit abgelaufen, HTTP-Fehler oder kein choices."""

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
- any answer may add "why": "<one short sentence>" on your choice; a human watches the run and reads it.
If the event has "error", your last answer was invalid: fix it."""


def run_context(settings, rules):
    """Was für diese Runde gilt (Karte, Ebene, Pflichttermin, Effort, Figur, Upskilling), für den Systemprompt der Runde.
    Jedes Ereignis geht ohne Verlauf an das Modell, und compact() lässt die Einstellungen weg: Ohne diesen Absatz wüsste
    es nie, auf welcher Karte und mit welchem Ziel es spielt (Codex-Review 14.12.2026)."""
    maps = {entry["id"]: entry for entry in rules.get("maps", [])}
    heroes = {entry["id"]: entry for entry in rules.get("heroes", [])}
    where = maps.get(settings.get("map"), {})
    hero = heroes.get(settings.get("hero"), {})
    text = "This run: map %s (%s, tier %s), effort %s, hero %s%s, upskilling %s, seed %s." % (
        where.get("name", settings.get("map")), settings.get("map"), where.get("tier", "?"), settings.get("effort"),
        hero.get("name", settings.get("hero")), " with %s" % hero["weapon"] if hero.get("weapon") else "",
        settings.get("training"), settings.get("seed"))
    if where.get("duty"):
        text += (" This map has a duty: at 17:00 its final boss arrives and must be beaten, then a short closing lap "
                 "ends the day. Goal: win, and win as early as possible.")
    else:
        text += " No duty on this map: the day is won by surviving until 17:00."
    return text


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
    request = urllib.request.Request(args.url.rstrip("/") + "/chat/completions", json.dumps(body).encode(),
                                     {"Content-Type": "application/json"})
    # Nur der ausdrücklich genannte Schlüssel: --url kann ein beliebiger Server sein. Als nicht weitergeleiteter
    # Header: Bei einer Weiterleitung nähme urllib normale Header an das neue Ziel mit, auch auf einen anderen Host.
    key = os.environ.get(args.api_key_env, "") if args.api_key_env else ""
    if key:
        request.add_unredirected_header("Authorization", "Bearer " + key)
    try:
        data = td_win.urlopen_json(request, timeout=args.timeout)
        content = data["choices"][0]["message"]["content"]
        count(getattr(args, "usage", None), data.get("usage"))
    except (OSError, ValueError, http.client.HTTPException) as error:  # URLError, HTTPError, Zeit, kein JSON
        if isinstance(error, urllib.error.HTTPError):
            error.close()
        raise ModelError("model server: %s" % (str(error) or type(error).__name__)) from error
    except (LookupError, TypeError) as error:
        raise ModelError("model server sent no choices") from error
    if content is not None and not isinstance(content, str):
        raise ModelError("model server sent no text")
    return content or ""


def count(usage, given):
    """Verbrauchte Tokens zusammenzählen (Feld usage der OpenAI-Schnittstelle, falls der Server es schickt)."""
    if not isinstance(usage, dict) or not isinstance(given, dict):
        return
    for mine, theirs in (("in", "prompt_tokens"), ("out", "completion_tokens")):
        value = given.get(theirs)
        if isinstance(value, int) and not isinstance(value, bool) and value >= 0:
            usage[mine] = usage.get(mine, 0) + value


# So viele geschweifte Klammerpaare versucht parse höchstens als JSON zu lesen (vorne zuerst)
PARSE_TRIES = 32


def parse(text):
    """Das erste JSON-Objekt der Antwort; Denkblöcke (<think>…</think>) und Codezäune werden übergangen.
    Klammerpaare in einem Durchlauf (Stapel), dann höchstens PARSE_TRIES Versuche von vorn: Vorher suchte jede offene
    Klammer den ganzen Rest ab, bei vielen offenen wuchs der Aufwand quadratisch (Codex-Review 17.12.2026)."""
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.S)
    # Nur die PARSE_TRIES Paare mit den frühesten Anfängen bleiben (Haufen mit dem spätesten oben); vorher kamen alle
    # Paare in eine Liste, 2 MB aus „{}“ kosteten rund 130 MB (Codex-Review 17.12.2026, Runde 4)
    best, opened = [], []
    for k, char in enumerate(text):
        if char == "{":
            opened.append(k)
        elif char == "}" and opened:
            start = opened.pop()
            if len(best) < PARSE_TRIES:
                heapq.heappush(best, (-start, k))
            elif start < -best[0][0]:
                heapq.heapreplace(best, (-start, k))
    for start, end in sorted((-negative, end) for negative, end in best):
        try:
            value = json.loads(text[start:end + 1])
            if isinstance(value, dict):
                return value
        except (ValueError, RecursionError):  # kein JSON, mehr als 4300 Ziffern, zu tief geschachtelt
            pass
    return None


# Größter Startwert wie MAX_SEED in godot/tools/cli/cli_run.gd (2⁵³ − 1, genau als Kommazahl darstellbar)
MAX_SEED = 9007199254740991


def rules_problem(rules):
    """Was an der Antwort auf --info fehlt, damit der Treiber spielen kann, sonst "". Prüft das Paket vor dem Austausch
    (scripts/cli_paket.sh) und main vor der ersten Runde: system_prompt braucht min, max, default und help je Taktik,
    main den Startwert aus defaults (Codex-Review 17.12.2026, Runde 4)."""
    if not isinstance(rules, dict) or rules.get("type") != "info":
        return "no info event"
    if not isinstance(rules.get("version"), str) or rules["version"] == "":
        return "no version"
    ids = {}
    for key in ("maps", "heroes"):
        entries = rules.get(key)
        if not isinstance(entries, list) or entries == [] or not all(
                isinstance(entry, dict) and isinstance(entry.get("id"), str) and entry["id"] != "" for entry in entries):
            return "%s must be a list of entries with an id" % key
        ids[key] = {entry["id"] for entry in entries}
    efforts = rules.get("efforts")
    if not isinstance(efforts, list) or efforts == [] or not all(isinstance(e, str) and e != "" for e in efforts):
        return "efforts must be a list of names"
    tactics = rules.get("tactics")
    if not isinstance(tactics, dict) or tactics == {}:
        return "no tactics"
    for key, tactic in tactics.items():
        if not isinstance(tactic, dict) or not all(_number(tactic.get(bound)) for bound in ("min", "max", "default")):
            return "tactic %s needs numbers min, max and default" % key
        if not tactic["min"] <= tactic["default"] <= tactic["max"] or not isinstance(tactic.get("help"), str):
            return "tactic %s needs min <= default <= max and a help text" % key
    trainings = rules.get("trainings")
    if not isinstance(trainings, list) or trainings == [] or not all(isinstance(t, str) and t != "" for t in trainings):
        return "trainings must be a list of names"
    defaults = rules.get("defaults")
    if not isinstance(defaults, dict):
        return "no defaults"
    # Grenzen wie CliRun.setup (godot/tools/cli/cli_run.gd), sonst bestünde ein Paket, dessen Vorgaben jede Runde
    # ablehnt (Codex-Review 17.12.2026, Runde 5)
    seed = defaults.get("seed")
    if not isinstance(seed, int) or isinstance(seed, bool) or not 0 <= seed <= MAX_SEED:
        return "defaults need a whole-number seed from 0 to %d" % MAX_SEED
    checkin = defaults.get("checkin")
    if not isinstance(checkin, int) or isinstance(checkin, bool) or abs(checkin) > MAX_SEED:
        return "default checkin must be a whole number of seconds"
    for key, pool in (("map", ids["maps"]), ("hero", ids["heroes"]), ("effort", set(efforts)),
                      ("training", set(trainings))):
        value = defaults.get(key)
        # Erst der Typ: eine Liste oder ein Wörterbuch ließe die Mengensuche mit TypeError abbrechen
        if not isinstance(value, str) or value not in pool:
            return "default %s is not in the rules" % key
    return ""


def _number(value):
    if not isinstance(value, (int, float)) or isinstance(value, bool):
        return False
    try:
        return math.isfinite(value)
    except OverflowError:  # ganze Zahl jenseits von float (über 308 Stellen)
        return False


def check(reply, event, tactics):
    """Prüft eine Antwort für dieses Ereignis wie CliRun._check in Godot; Fehlertext oder "". So greift der Fallback
    auch bei gültigem JSON mit unsinnigem Inhalt, und die Anzeige bekommt nur saubere Antworten."""
    if not isinstance(reply, dict):
        return "answer must be a JSON object"
    for key in reply:
        if key not in ("pick", "reroll", "tactics", "why"):
            return "unknown field: %s" % key
    if "why" in reply and not isinstance(reply["why"], str):
        return "why must be a short text"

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


def default(event):
    return {"pick": 0} if event.get("type") == "levelup" else {}


def ask(send, system, event, tactics):
    """Fragt das Modell (send(system, user) → Text) höchstens zweimal, beim zweiten Mal mit dem Fehler; danach die
    Standardwahl. Gibt (Antwort, Fallback ja/nein) zurück. Ein Fehler des Modellservers (ModelError) zählt als
    Versuch; antwortet er beide Male nicht, geht der ModelError weiter (play entscheidet über Fallback oder Abbruch)."""
    shown = compact(event)
    failure = None
    answered = False
    for _ in range(2):
        try:
            text = send(system, json.dumps(shown, ensure_ascii=False))
        except ModelError as error:
            failure = error
            continue
        answered = True
        reply = parse(text)
        error = "answer with one JSON object" if reply is None else check(reply, event, tactics)
        if not error:
            return reply, False
        shown = dict(shown, error=error)
    if not answered:
        raise failure
    return default(event), True


def play(args, rules, system, show):
    """Eine Runde mit dem Modell hinter args.url; Ergebnis wie das Endereignis samt model und stats."""
    options = ["--%s=%s" % (key, getattr(args, key)) for key in SETTINGS if getattr(args, key) is not None]
    state = {"system": system, "failures": 0, "server_errors": 0}  # failures: Ereignisse hintereinander ohne Antwort

    def decide(event):
        if event.get("type") == "start":
            state["system"] = system + "\n\n" + run_context(event.get("settings", {}), rules)
        try:
            reply, fallback = ask(lambda s, u: chat(args, s, u), state["system"], event, rules["tactics"])
            state["failures"] = 0
        except ModelError as error:
            # Einmal kein Modell (Zeit abgelaufen, Ollama lädt nach): Standardwahl, die Runde läuft weiter
            state["failures"] += 1
            state["server_errors"] += 1
            reply, fallback = default(event), True
            show.note("%s, default answer (%d/%d)" % (error, state["failures"], MAX_SERVER_FAILURES))
            if state["failures"] >= MAX_SERVER_FAILURES:
                raise SystemExit("model server did not answer %d times in a row, run stopped" % state["failures"]) \
                    from None
        if args.verbose:
            print("%s %s -> %s" % (event.get("clock"), event["type"], json.dumps(reply)), file=sys.stderr)
        return reply, fallback

    end = run_game(options, decide, show, names(rules), args.model, usage=getattr(args, "usage", None),
                   extra=lambda: {"server_errors": state["server_errors"]})
    return end


def run_game(options, decide, show, shown_names, model, think=True, usage=None, extra=None):
    """Spielt eine Runde: Godot mit options starten, jedes Ereignis an decide(event) → (Antwort, Ersatzwahl ja/nein)
    geben und alles mit show zeichnen. Gibt decide None zurück, bricht die Runde ab (ohne Aufzeichnung). Eine
    Begründung (why) zeigt nur die Anzeige, das Spiel bekommt die Antwort ohne sie. Mit think=False kein Drehzeichen
    (ein Mensch entscheidet; die Anzeige der Karten übernimmt dann decide). usage: Tokens, die chat zählt (in, out);
    extra(): weitere Werte für stats, beides vor dem Endbild."""
    proc = td_cli_mcp.godot(options, stdin=subprocess.PIPE)
    stats = {"asked": 0, "fallbacks": 0, "seconds": 0.0}
    try:
        event = td_cli_mcp.next_event(proc)
        while event.get("type") not in ("end", "error"):
            if event["type"] == "start":
                show.start(event, shown_names)
            else:
                show.update(event)
            started = time.time()
            if think:
                show.think(True)
            try:
                answer = decide(event)
            finally:
                if think:
                    show.think(False)
            if answer is None:
                return None
            reply, fallback = answer
            reply = dict(reply)
            why = reply.pop("why", "")
            seconds = time.time() - started
            stats["asked"] += 1
            stats["seconds"] += seconds
            if fallback:
                stats["fallbacks"] += 1
            if event["type"] == "levelup":
                if think:
                    show.levelup(event, reply, seconds, why)
            elif event["type"] == "status":
                show.checkin(event, reply, why)
            elif reply.get("tactics"):
                show.tactics(reply["tactics"], why)
            proc.stdin.write((json.dumps(reply) + "\n").encode())
            proc.stdin.flush()
            event = td_cli_mcp.next_event(proc)
        if event["type"] == "error":
            raise SystemExit(event["error"])
        run_id = "%s-%d" % (time.strftime("%Y%m%d-%H%M%S"), os.getpid())
        td_cli_mcp.runs[run_id] = proc
        end = td_cli_mcp.finish(run_id, event)
        end["model"] = model
        end["stats"] = {**stats, "seconds": round(stats["seconds"], 1)}
        if usage is not None:
            end["stats"]["tokens_in"] = usage.get("in", 0)
            end["stats"]["tokens_out"] = usage.get("out", 0)
        if extra:
            end["stats"].update(extra())
        show.end(end)
        return end
    finally:
        td_cli_mcp.stop(proc)


def names(rules):
    """Anzeigenamen der Karten und Figuren aus den Regeln (--info)."""
    found = {}
    for kind, key in (("map", "maps"), ("hero", "heroes")):  # nicht kind + "s": „heros“ gibt es nicht
        for entry in rules.get(key, []):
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
    problem = rules_problem(rules)
    if problem:
        raise SystemExit("Token Defenders sent unusable rules (%s); is the package complete?" % problem)
    system = system_prompt(rules)
    show = td_cli_show.Show(show=args.show, motion=not args.no_motion)
    show.logo(rules.get("version", ""), args.model)
    first = args.seed if args.seed is not None else rules["defaults"]["seed"]
    for k in range(args.runs):
        args.seed = first + k
        args.usage = {}
        print(json.dumps(play(args, rules, system, show), ensure_ascii=False))


if __name__ == "__main__":
    main()
