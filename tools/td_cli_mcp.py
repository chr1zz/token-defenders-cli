#!/usr/bin/env python3
"""MCP-Server für die Token Defenders CLI (docs/token-defenders-cli.md): Ein Sprachmodell steuert das Spielermodell durch eine Runde.

Nur Standardbibliothek. Spricht MCP über stdio (JSON-RPC 2.0, eine Zeile je Nachricht) und startet je Runde
godot/tools/cli/td_cli.gd ohne Bildschirm. Werkzeuge: rules, start_run, decide, abort_run, verify_replay.

    python3 tools/td_cli_mcp.py            # Godot aus $TD_GODOT oder „godot“ im PATH
    claude mcp add token-defenders -- python3 /pfad/zu/tools/td_cli_mcp.py
"""

import json
import os
import queue
import subprocess
import sys
import tempfile
import threading
import time
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.environ.get("TD_PROJECT", os.path.join(HERE, "..", "godot"))
GODOT = os.environ.get("TD_GODOT", "godot")
REPLAYS = os.environ.get("TD_REPLAYS", os.path.join(os.path.expanduser("~"), "token-defenders-replays"))
PREFIX = "@td "
TIMEOUT = 300  # Sekunden bis zum nächsten Ereignis
PROTOCOL = "2025-06-18"

# Ein eigener Datenordner für alle Läufe: Das Spiel legt sonst Einstellungen im Konto an
DATA = tempfile.mkdtemp(prefix="td-cli-")
runs = {}

ANSWER = ('Answer a "levelup" with {"pick": <i>} or {"reroll": true} (only while rerolls > 0); answer "start" '
          'and "status" with {}. Any answer may add {"tactics": {<key>: <number>}} to change how the pilot moves '
          '(keys, bounds and meaning: see the rules tool). Options marked "hallucinated" turn into a random other '
          'upgrade when picked.')

TOOLS = [
    {"name": "rules",
     "description": "Maps, heroes, efforts, tactics (with bounds, defaults and meaning) and the scoring. Call first.",
     "inputSchema": {"type": "object", "properties": {}}},
    {"name": "start_run",
     "description": "Start a run of Token Defenders. A human-like pilot (pro skill, gamepad) moves the hero; you "
                    "coach it: every level-up choice, rerolls and its tactics. Default challenge: map "
                    "singularitaet on effort hoch with full upskilling; reach 17:00 and beat the Frontier Model as "
                    "early as possible (higher rank is better). Same seed and same answers give the same run. "
                    "Returns run_id and the first event. " + ANSWER,
     "inputSchema": {"type": "object", "properties": {
         "map": {"type": "string"}, "hero": {"type": "string"}, "effort": {"type": "string"},
         "seed": {"type": "integer", "minimum": 0}, "training": {"type": "string", "enum": ["ohne", "halb", "voll"]},
         "checkin": {"type": "integer", "description": "game seconds between status events, 0 = none"}}}},
    {"name": "decide",
     "description": "Answer the current event of a run and get the next one. When the run ends you get the "
                    "result and the path of the replay file. " + ANSWER,
     "inputSchema": {"type": "object", "required": ["run_id", "answer"], "properties": {
         "run_id": {"type": "string"},
         "answer": {"type": "object", "description": '{"pick": i} | {"reroll": true} | {} plus optional "tactics"'}}}},
    {"name": "abort_run",
     "description": "Stop a run.",
     "inputSchema": {"type": "object", "required": ["run_id"], "properties": {"run_id": {"type": "string"}}}},
    {"name": "verify_replay",
     "description": "Replay a recorded run and check that it really ends with the recorded result.",
     "inputSchema": {"type": "object", "required": ["path"], "properties": {"path": {"type": "string"}}}},
]


def child_env():
    """Umgebung für Godot: eigener Benutzerordner. Unter Linux reicht XDG_DATA_HOME, unter macOS liest Godot user://
    aus $HOME/Library/Application Support (wie tools/trailer.py), unter Windows aus APPDATA."""
    env = dict(os.environ, XDG_DATA_HOME=DATA)
    if sys.platform == "darwin":
        env["HOME"] = DATA
    elif sys.platform == "win32":
        env["APPDATA"] = DATA
    return env


def godot(args, stdin=None):
    return spawn([GODOT, "--headless", "--path", PROJECT, "-s", "tools/cli/td_cli.gd", "--"] + args, stdin)


def spawn(command, stdin=None):
    """Startet einen Prozess; ein Lesethread legt jede Zeile von stdout in proc.lines (None am Ende). select ginge
    unter Windows nicht: Dort nimmt es nur Sockets, keine Pipes."""
    proc = subprocess.Popen(command, stdin=stdin, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=child_env())
    proc.lines = queue.Queue()
    threading.Thread(target=_pump, args=(proc.stdout, proc.lines), daemon=True).start()
    return proc


def _pump(stream, lines):
    try:
        for line in stream:
            lines.put(line)
    except (OSError, ValueError):
        pass  # stop() hat die Pipe geschlossen
    finally:
        lines.put(None)


def next_event(proc, timeout=None):
    """Nächste Zeile des Protokolls; andere Ausgaben des Spiels überspringen."""
    deadline = time.monotonic() + (TIMEOUT if timeout is None else timeout)
    while True:
        try:
            line = proc.lines.get(timeout=max(0.0, deadline - time.monotonic()))
        except queue.Empty:
            raise RuntimeError("the game did not answer in time") from None
        if line is None:
            proc.lines.put(None)  # bleibt am Ende, auch für den nächsten Aufruf
            raise RuntimeError("the game stopped unexpectedly")
        text = line.decode("utf-8", "replace").rstrip("\r\n")
        if text.startswith(PREFIX):
            return json.loads(text[len(PREFIX):])


def stop(proc, wait=0):
    """Prozess beenden: bis zu wait Sekunden auf sein eigenes Ende warten, dann abschießen."""
    if wait > 0:
        try:
            proc.wait(timeout=wait)
        except subprocess.TimeoutExpired:
            pass
    if proc.poll() is None:
        proc.kill()
        proc.wait()
    for pipe in (proc.stdin, proc.stdout):
        if pipe:
            try:
                pipe.close()
            except OSError:
                pass


def once(args):
    """Godot mit args starten und genau ein Ereignis lesen (--info, --verify)."""
    proc = godot(args)
    answered = False
    try:
        event = next_event(proc)
        answered = True
        return event
    finally:
        stop(proc, 30 if answered else 0)


def finish(run_id, event):
    """Endereignis: Aufzeichnung speichern, Lauf aufräumen."""
    os.makedirs(REPLAYS, exist_ok=True)
    path = os.path.join(REPLAYS, "run-%s.json" % run_id)
    with open(path, "w") as out:
        json.dump(event["replay"], out)
    event = dict(event)
    del event["replay"]
    event["replay_path"] = path
    proc = runs.pop(run_id, None)
    if proc:
        stop(proc, 30)
    return event


def tool_rules(_):
    info = once(["--info"])
    info["scoring"] = ("rank: higher is better. On maps with duty (tier 2+) a win (duty boss beaten, then closing "
                       "lap) ranks above any loss, earlier wins above later ones, longer survival above shorter. "
                       "On tier-1 maps survival time counts, a win at 17:00 on top.")
    info["answer"] = ANSWER
    return info


def tool_start_run(args):
    options = ["--%s=%s" % (key, args[key]) for key in ("map", "hero", "effort", "seed", "training", "checkin")
               if key in args]
    proc = godot(options, stdin=subprocess.PIPE)
    try:
        event = next_event(proc)
    except Exception:
        stop(proc)  # noch in keiner Liste: sonst liefe er weiter, ohne dass ihn jemand fortsetzen oder beenden kann
        raise
    if event.get("type") == "error":
        stop(proc, 30)
        raise ValueError(event["error"])
    run_id = uuid.uuid4().hex[:12]
    runs[run_id] = proc
    return {"run_id": run_id, "event": event}


def tool_decide(args):
    run_id = args["run_id"]
    proc = runs.get(run_id)
    if proc is None:
        raise ValueError("unknown or finished run: %s" % run_id)
    try:
        proc.stdin.write((json.dumps(args.get("answer", {})) + "\n").encode())
        proc.stdin.flush()
        event = next_event(proc)
    except Exception:
        # Ohne Antwort ist die Sitzung nicht mehr im Takt: beenden statt hängen lassen
        runs.pop(run_id, None)
        stop(proc)
        raise
    if event.get("type") == "end":
        return finish(run_id, event)
    return {"run_id": run_id, "event": event}


def tool_abort_run(args):
    proc = runs.pop(args["run_id"], None)
    if proc is None:
        raise ValueError("unknown or finished run")
    stop(proc)
    return {"aborted": args["run_id"]}


def tool_verify_replay(args):
    return once(["--verify=%s" % os.path.abspath(args["path"])])


HANDLERS = {"rules": tool_rules, "start_run": tool_start_run, "decide": tool_decide, "abort_run": tool_abort_run,
            "verify_replay": tool_verify_replay}


def handle(message):
    method = message.get("method")
    params = message.get("params") or {}
    if method == "initialize":
        return {"protocolVersion": params.get("protocolVersion", PROTOCOL), "capabilities": {"tools": {}},
                "serverInfo": {"name": "token-defenders-cli", "version": "1"}}
    if method == "ping":
        return {}
    if method == "tools/list":
        return {"tools": TOOLS}
    if method == "tools/call":
        name = params.get("name")
        if name not in HANDLERS:
            raise LookupError("unknown tool: %s" % name)
        try:
            result = HANDLERS[name](params.get("arguments") or {})
            return {"content": [{"type": "text", "text": json.dumps(result)}], "isError": False}
        except (ValueError, RuntimeError, OSError) as error:
            return {"content": [{"type": "text", "text": str(error)}], "isError": True}
    raise LookupError("unknown method: %s" % method)


def main():
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            message = json.loads(line)
        except json.JSONDecodeError:
            continue
        if "id" not in message:
            continue  # Benachrichtigungen wie notifications/initialized
        reply = {"jsonrpc": "2.0", "id": message["id"]}
        try:
            reply["result"] = handle(message)
        except LookupError as error:
            reply["error"] = {"code": -32601, "message": str(error)}
        except Exception as error:  # noqa: BLE001 – der Server soll weiterlaufen
            reply["error"] = {"code": -32603, "message": str(error)}
        sys.stdout.write(json.dumps(reply) + "\n")
        sys.stdout.flush()
    for proc in runs.values():
        stop(proc)


if __name__ == "__main__":
    main()
