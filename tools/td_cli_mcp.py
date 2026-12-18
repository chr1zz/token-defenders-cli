#!/usr/bin/env python3
"""MCP-Server für die Token Defenders CLI (docs/token-defenders-cli.md): Ein Sprachmodell steuert das Spielermodell durch eine Runde.

Nur Standardbibliothek. Spricht MCP über stdio (JSON-RPC 2.0, eine Zeile je Nachricht) und startet je Runde
godot/tools/cli/td_cli.gd ohne Bildschirm. Werkzeuge: rules, start_run, decide, abort_run, share_run, verify_replay.

    python3 tools/td_cli_mcp.py            # Godot aus $TD_GODOT oder „godot“ im PATH
    claude mcp add token-defenders -- python3 /pfad/zu/tools/td_cli_mcp.py
"""

import atexit
import json
import os
import queue
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import uuid

# python3 -I (td-mcp) nimmt den Ordner des Skripts nicht in den Suchpfad: selbst eintragen, sonst bricht der Server
# beim Start ab (CONNECTION_CLOSED in Claude Code, 17.12.2026)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from td_cli_show import WORDS  # noqa: E402  (englische Wörter für die deutschen Kennungen von Effort und Training)

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.environ.get("TD_PROJECT", os.path.join(HERE, "..", "godot"))


def installed_engine(root=os.path.join(HERE, "..")):
    """Godot der Installation aus engine.path (install.ps1 unter Windows; relativ zum Installationsordner, wenn die
    Engine darin liegt), sonst None. Unter macOS und Linux setzen die Starter TD_GODOT."""
    try:
        with open(os.path.join(root, "engine.path"), encoding="utf-8") as source:
            value = source.read().strip()
    except OSError:
        return None
    if not value:
        return None
    return os.path.normpath(value if os.path.isabs(value) else os.path.join(root, value))


def starter(name):
    """Befehl der Installation neben tools/ (td-cli, td-share): unter Windows bin\\<name>.cmd, sonst <name> mit
    Ausführrecht; None ohne Installation (aus dem Repo)."""
    if sys.platform == "win32":
        path = os.path.normpath(os.path.join(HERE, "..", "bin", name + ".cmd"))
        return path if os.path.isfile(path) else None
    path = os.path.normpath(os.path.join(HERE, "..", name))
    return path if os.path.isfile(path) and os.access(path, os.X_OK) else None


def shell_line(args, windows=None):
    """Befehlszeile zum Kopieren: POSIX-Shell mit shlex, unter Windows für PowerShell (Sonderzeichen in '', ein
    gequoteter Befehl braucht davor &)."""
    windows = sys.platform == "win32" if windows is None else windows
    if not windows:
        return " ".join(shlex.quote(a) for a in args)
    plain = [a if a and all(ch.isalnum() or ch in "\\/:._-=" for ch in a) else "'%s'" % a.replace("'", "''")
             for a in args]
    return ("& " if plain and plain[0] != args[0] else "") + " ".join(plain)


GODOT = os.environ.get("TD_GODOT") or installed_engine() or "godot"
REPLAYS = os.environ.get("TD_REPLAYS", os.path.join(os.path.expanduser("~"), "token-defenders-replays"))
PREFIX = "@td "
TIMEOUT = 300  # Sekunden bis zum nächsten Ereignis
PROTOCOL = "2025-06-18"

# Ein eigener Datenordner für alle Läufe: Das Spiel legt sonst Einstellungen im Konto an. Erst beim ersten Start von
# Godot angelegt (nicht schon beim Import) und am Ende wieder gelöscht.
DATA = None
runs = {}
LAST_REPLAY = None
# Modellname, den das Modell bei start_run über sich selbst angibt (je Lauf): Vorschlag beim Teilen (chrizz 17.12.2026:
# „da soll das modell stehen nicht Codex“); nie im Replay, der Fingerabdruck bleibt gleich
MODELS = {}
LAST_MODEL = ""


def data_dir():
    global DATA
    if DATA is None:
        DATA = tempfile.mkdtemp(prefix="td-cli-")
        atexit.register(shutil.rmtree, DATA, True)
    return DATA

ANSWER = ('Answer a "levelup" with {"pick": <i>} or {"reroll": true} (only while rerolls > 0); answer "start" '
          'and "status" with {}. Any answer may add {"tactics": {<key>: <number>}} to change how the pilot moves '
          '(keys, bounds and meaning: see the rules tool). Options marked "hallucinated" turn into a random other '
          'upgrade when picked. You only see level-ups with a real choice: offers made only of extras (pizza, team '
          'event, ...) are taken automatically, so the level can jump between events. Evolutions and fusions come '
          'from chests, not from cards: a weapon at level 8 can evolve once you own its partner passive (any level), '
          'two weapons at level 8 that belong together can fuse; which pairs: "evolutions" and "fusions" in rules. '
          'Each chest reward takes the first possible evolution, then a fusion, else a normal upgrade. "status" comes '
          'every checkin game seconds (one game second is 32 office seconds, so 60 is about half an office hour). '
          'decide also takes an optional "why": one short sentence on your choice, shown to a human who watches.')
RANK = ('The result has "rank", higher is better: on maps with a duty boss ("duty" in rules) 10000 or more means '
        'clocked out, the earlier the higher, below 10000 it is the seconds survived; on other maps it is the seconds '
        'survived plus 1000000 for clocking out at 17:00. "score" (higher is better, about 10000 at most on the '
        'default settings) adds clock-out (5000, a loss gets 4000 times the share of the day survived), speed (up to '
        '2000, halves every 225 game seconds after 17:00), efficiency (up to 2000 from kills per minute) and health '
        '(up to 1000 from the lowest health of the run), times a factor for effort and upskilling.')

TOOLS = [
    {"name": "rules",
     "description": "Maps (with tier and duty boss), heroes (role, hp, speed, start weapon, perks, text), every "
                    "weapon (what it does, whether any hero can get it, partner passive, evolution, fusion), passives, "
                    "sets, evolutions and fusions with what they do, efforts, trainings, tactics (with bounds, defaults "
                    "and meaning) and the default settings. Call first, and plan your build from it.",
     "inputSchema": {"type": "object", "properties": {}}},
    {"name": "start_run",
     "description": "Start a run of Token Defenders. A human-like pilot (pro skill, gamepad) moves the hero; you "
                    "coach it: every level-up choice, rerolls and its tactics. Default challenge (the CLI is open on map "
                    "singularitaet only for now): effort hoch with full upskilling; reach 17:00 and beat the Frontier Model as "
                    "early as possible. Same seed and same answers give the same run. "
                    "Returns run_id and the first event. " + RANK + " " + ANSWER,
     "inputSchema": {"type": "object", "properties": {
         "map": {"type": "string"}, "hero": {"type": "string"}, "effort": {"type": "string"},
         "seed": {"type": "integer", "minimum": 0}, "training": {"type": "string", "enum": ["ohne", "halb", "voll"]},
         "checkin": {"type": "integer", "description": "game seconds between status events, 0 = none"},
         "model": {"type": "string", "description": "your own model name and version as you know it (for example "
                   "the exact model id); only suggested as the model name when the user shares the run"}}}},
    {"name": "decide",
     "description": "Answer the current event of a run and get the next one. When the run ends you get the "
                    "result, the path of the replay file and show_user: show that text to the user exactly as "
                    "given (it carries the fingerprint to compare and how to check the run). If the share_run tool is there, "
                    "then ask the user whether they want to share the run on the public AI leaderboard and which "
                    "nickname to show; call share_run only after a yes. " + RANK + " " + ANSWER,
     "inputSchema": {"type": "object", "required": ["run_id", "answer"], "properties": {
         "run_id": {"type": "string"},
         "answer": {"type": "object", "description": '{"pick": i} | {"reroll": true} | {} plus optional "tactics"'},
         "why": {"type": "string", "description": "optional: one short sentence why, shown to a human who watches "
                                                  "(never sent to the game)"}}}},
    {"name": "abort_run",
     "description": "Stop a run.",
     "inputSchema": {"type": "object", "required": ["run_id"], "properties": {"run_id": {"type": "string"}}}},
    {"name": "share_run",
     "description": "Upload a finished run to the public AI leaderboard at tokendefenders.com and get its page "
                    "with links to post it. Only call this after the user said yes to sharing this run publicly "
                    "AND told you the nickname to show: ask them first, never pick a nickname yourself. Uploads the "
                    "replay (settings, every answer, the result, the platform such as windows-arm64), the nickname "
                    "and the model name; no IP address "
                    "is stored. The run shows as unverified until the replay was played again on the server side. "
                    "Show the user the show_user text of the answer exactly as given.",
     "inputSchema": {"type": "object", "required": ["nickname"], "properties": {
         "nickname": {"type": "string", "description": "the nickname the user told you, 1 to 16 characters"},
         "model": {"type": "string", "description": "your own model name, for example Claude Opus 5.5 or "
                                                    "GPT-6.3 (optional, up to 40 characters)"},
         "path": {"type": "string", "description": "replay file (default: the last run that ended here)"}}}},
    {"name": "verify_replay",
     "description": "Replay a recorded run and check that it really ends with the recorded result.",
     "inputSchema": {"type": "object", "required": ["path"], "properties": {"path": {"type": "string"}}}},
]


# td-play gibt alle Werkzeuge dieses Servers frei: Dort fehlte jede Rückfrage, die nicht vom Modell abhängt (Codex-Review
# 17.12.2026). Mit TD_SHARE_TOOL=0 (setzt td-play) gibt es share_run nicht, td-play fragt nach dem Lauf selbst im Terminal.
# In anderen Apps bestätigt der Mensch den Werkzeugaufruf in der App (Freigabe je Aufruf).
# Codex reicht Umgebungsvariablen nicht zuverlässig an MCP-Server weiter: td-play übergibt deshalb --no-share als
# Argument des Servers (Codex-Review 17.12.2026, Runde 2); TD_SHARE_TOOL=0 gilt weiter. --session=<datei>: td-play merkt
# sich so, welches Replay dieser Lauf schrieb, und bietet genau das zum Teilen an
NO_SHARE = os.environ.get("TD_SHARE_TOOL", "1") == "0" or "--no-share" in sys.argv[1:]
SESSION = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--session=")), os.environ.get("TD_PLAY_SESSION"))
if NO_SHARE:
    TOOLS = [tool for tool in TOOLS if tool["name"] != "share_run"]
# Die App (tools/td_app.py) startet Claude Code oder Codex ohne deren Oberfläche und zeichnet den Lauf selbst: --log=<datei>
# bekommt je Ereignis, Antwort (samt Begründung) und Ende eine JSON-Zeile; --settings=<json> legt die Einstellungen fest,
# die in der App gewählt wurden (gehen vor dem, was das Modell bei start_run angibt)
LOG = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--log=")), None)
FORCED = {}
for _arg in sys.argv[1:]:
    if _arg.startswith("--settings="):
        try:
            FORCED = json.loads(_arg.split("=", 1)[1])
        except ValueError:
            FORCED = {}
        if not isinstance(FORCED, dict):
            FORCED = {}
WHY = 300  # Zeichen einer Begründung höchstens


def log(entry):
    """Eine Zeile für die App; scheitert das Schreiben, spielt die Runde trotzdem weiter."""
    if not LOG:
        return
    try:
        with open(LOG, "a", encoding="utf-8") as out:
            out.write(json.dumps(dict(entry, ts=round(time.time(), 3)), ensure_ascii=False) + "\n")
    except OSError:
        pass


def child_env():
    """Umgebung für Godot: eigener Benutzerordner. Unter Linux reicht XDG_DATA_HOME, unter macOS liest Godot user://
    aus $HOME/Library/Application Support (wie tools/trailer.py), unter Windows aus APPDATA."""
    data = data_dir()
    env = dict(os.environ, XDG_DATA_HOME=data)
    if sys.platform == "darwin":
        env["HOME"] = data
    elif sys.platform == "win32":
        env["APPDATA"] = data
        env["LOCALAPPDATA"] = data
    return env


def godot(args, stdin=None):
    return spawn([GODOT, "--headless", "--path", PROJECT, "-s", "tools/cli/td_cli.gd", "--"] + args, stdin)


def spawn(command, stdin=None):
    """Startet einen Prozess; ein Lesethread legt jede Zeile von stdout in proc.lines (None am Ende). select ginge
    unter Windows nicht: Dort nimmt es nur Sockets, keine Pipes."""
    proc = subprocess.Popen(command, stdin=stdin, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=child_env())
    LIVE.add(proc)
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


# Laufende Godot-Prozesse: td beendet sie unter Windows bei Strg-C selbst (dort erreicht Strg-C sie nicht, siehe
# td_app.Keys)
LIVE = set()


def kill_live():
    for proc in list(LIVE):
        try:
            proc.kill()
        except OSError:
            pass


def stop(proc, wait=0):
    """Prozess beenden: bis zu wait Sekunden auf sein eigenes Ende warten, dann abschießen."""
    LIVE.discard(proc)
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
    """Endereignis: Lauf aufräumen, Aufzeichnung speichern. Lässt sie sich nicht schreiben, geht das Ergebnis trotzdem
    zurück, die Aufzeichnung dann im Ereignis selbst (replay_path leer, replay_error nennt den Grund)."""
    proc = runs.pop(run_id, None)
    if proc:
        stop(proc, 30)
    global LAST_MODEL
    LAST_MODEL = MODELS.pop(run_id, "")
    event = dict(event)
    replay = event.pop("replay", None)
    path = os.path.join(REPLAYS, "run-%s.json" % run_id)
    global LAST_REPLAY
    LAST_REPLAY = None  # nie ein älterer Lauf, wenn dieser nicht gespeichert werden kann (Codex-Review)
    try:
        os.makedirs(REPLAYS, exist_ok=True)
        with open(path, "w") as out:
            json.dump(replay, out)
        event["replay_path"] = path
        LAST_REPLAY = path
        if SESSION and not event.get("aborted"):
            try:
                with open(SESSION, "a") as out:
                    out.write("%s\t%s\n" % (path, LAST_MODEL))
            except OSError:
                pass
    except OSError as error:
        event["replay_path"] = ""
        event["replay"] = replay
        event["replay_error"] = "could not save the replay (%s), it is included here" % error
    event["show_user"] = show_user(replay or {}, event)
    return event


def show_user(replay, event):
    """Ergebnis als fertiger Text für die Antwort an den Menschen: Modelle fassen sonst frei zusammen und lassen
    Fingerabdruck und Aufzeichnung weg (chrizz 17.12.2026, „keine infos oder hash wert zum vergleichen“)."""
    settings = replay.get("settings") or {}
    result = event.get("result") or replay.get("result") or {}
    if not NAMES:
        try:  # rules nie gefragt: Namen einmal nachholen, sonst bleiben die Kennungen
            remember_names(once(["--info"]))
        except Exception:
            pass
    shown = {"map": NAMES.get(("map", settings.get("map")), settings.get("map", "?")),
             "hero": NAMES.get(("hero", settings.get("hero")), settings.get("hero", "?")),
             "effort": WORDS.get(settings.get("effort"), settings.get("effort", "?")),
             "training": WORDS.get(settings.get("training"), settings.get("training", "?"))}
    if event.get("aborted"):
        outcome = "aborted at %s" % result.get("clock", "?")
    elif result.get("won"):
        outcome = "clocked out at %s (won)" % result.get("clock", "?")
    else:
        outcome = "lost at %s" % result.get("clock", "?")
    lines = [
        "Token Defenders %s: %s, %s, effort %s, upskilling %s, seed %s" % (
            replay.get("version", "?"), shown["map"], shown["hero"], shown["effort"], shown["training"],
            settings.get("seed", "?")),
        "Result: %s, rank %s, level %s, %s kills, %s tokens" % (
            outcome, result.get("rank", "?"), result.get("level", "?"), result.get("kills", "?"),
            result.get("tokens", "?")),
        score_line(result, shown, event.get("aborted")),
        "Fingerprint: %s" % result.get("fingerprint", "?"),
    ]
    path = event.get("replay_path")
    if not path:
        # Nicht gespeichert: der Grund und wo die Aufzeichnung steckt (Codex-Review 17.12.2026)
        lines.append("Replay: not saved (%s); it is included in the last answer as \"replay\""
                     % event.get("replay_error", "unknown error"))
    elif event.get("aborted"):
        # Abgebrochen: die Aufzeichnung endet vor dem Ende der Runde, nachspielen scheitert
        lines.append("Replay: %s (incomplete, the run was aborted: %s)" % (os.path.abspath(path), event["aborted"]))
    else:
        path = os.path.abspath(path)
        lines.append("Replay: %s" % path)
        cli = starter("td-cli")
        if cli:
            lines.append("Check it: %s" % shell_line([cli, "--verify=" + path]))
        else:
            lines.append("Check it with the verify_replay tool (same seed and answers give the same fingerprint)")
        share = starter("td-share")
        if NO_SHARE and SESSION:
            # Unter td-play kein Befehl: Codex führte ihn in seiner Sandbox ohne Netz aus und scheiterte (17.12.2026)
            lines.append("Share it on the AI leaderboard (https://tokendefenders.com/cli/leaderboard/): leave this "
                         "session, then td-play asks you in the terminal (or run td-share later in your own terminal, "
                         "it needs internet)")
        elif share or not NO_SHARE:
            lines.append("Share it on the AI leaderboard (%s): %s" % (
                "https://tokendefenders.com/cli/leaderboard/", shell_line([share, path]) if share else "the share_run tool"))
    return "\n".join(lines)


def score_line(result, shown, aborted):
    """Score mit seinen Teilen (cli_run.gd score_of), damit man sieht, wofür es Punkte gab."""
    parts = result.get("score_parts")
    if aborted or not isinstance(parts, dict) or "score" not in result:
        return "Score: none (%s)" % ("the run was aborted" if aborted else "not reported")

    def num(value):
        return "{:,}".format(value) if isinstance(value, int) else str(value)
    return ("Score: %s = clock-out %s + speed %s + efficiency %s (%s kills/min) + health %s, x%s (effort %s, "
            "upskilling %s); compare scores on the same map" % (
                num(result["score"]), num(parts.get("clock_out")), num(parts.get("speed")),
                num(parts.get("efficiency")), num(parts.get("kills_per_minute")), num(parts.get("health")),
                parts.get("factor"), shown["effort"], shown["training"]))


# Anzeigenamen der Karten und Figuren aus rules, für den Ergebnisblock (die Kennungen sind deutsch, chrizz 17.12.2026)
NAMES = {}


def remember_names(info):
    for kind, key in (("map", "maps"), ("hero", "heroes")):
        for entry in info.get(key) or []:
            if entry.get("id") and entry.get("name"):
                NAMES[(kind, entry["id"])] = entry["name"]


def tool_rules(_):
    info = once(["--info"])
    remember_names(info)
    info["scoring"] = ("rank: higher is better. On maps with duty (tier 2+) a win (duty boss beaten, then closing "
                       "lap) ranks above any loss, earlier wins above later ones, longer survival above shorter. "
                       "On tier-1 maps survival time counts, a win at 17:00 on top. score: one number to compare "
                       "runs on the same map, rewarding clock-out, speed, kills per minute and health; see the "
                       "start_run description.")
    info["answer"] = ANSWER
    return info


def field(args, name, kind=str):
    """Pflichtfeld eines Werkzeugs; fehlt es oder hat es den falschen Typ, ein Werkzeugfehler mit Hinweis."""
    if name not in args:
        raise ValueError("missing argument: %s" % name)
    if not isinstance(args[name], kind):
        raise ValueError("argument %s must be %s" % (name, {str: "a string", dict: "an object"}[kind]))
    return args[name]


SETTINGS = ("map", "hero", "effort", "seed", "training", "checkin")


def setting(args, name):
    """Einstellung für start_run als Text für Godot: Karte, Figur, Effort, Upskilling als Text, seed und checkin als
    ganze Zahl (aus JSON auch 42.0). Falsche Typen sind Werkzeugfehler, bevor Godot startet."""
    value = args[name]
    if name in ("seed", "checkin"):
        if isinstance(value, float) and value.is_integer() and abs(value) <= 2 ** 53:
            value = int(value)
        if not isinstance(value, int) or isinstance(value, bool):
            raise ValueError("argument %s must be a whole number" % name)
        return str(value)
    if not isinstance(value, str):
        raise ValueError("argument %s must be a string" % name)
    return value


def tool_start_run(args):
    # Unbekannte Einstellungen nicht still übergehen: ein Tippfehler wie „sead“ startete sonst eine Runde mit Seed 1
    # (Codex-Review 14.12.2026)
    args = dict(args)
    model = args.pop("model", "")
    if not isinstance(model, str):
        raise ValueError("argument model must be a string")
    for key in args:
        if key not in SETTINGS:
            raise ValueError("unknown argument: %s (allowed: %s)" % (key, ", ".join(SETTINGS)))
    args.update({key: value for key, value in FORCED.items() if key in SETTINGS})
    if LOG and runs:
        raise ValueError("a run is already going; finish it with decide first")
    options = ["--%s=%s" % (key, setting(args, key)) for key in SETTINGS if key in args]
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
    MODELS[run_id] = " ".join(model.split())[:40]
    log({"k": "event", "event": event, "model": MODELS[run_id]})
    return {"run_id": run_id, "event": event}


def tool_decide(args):
    run_id = field(args, "run_id")
    answer = dict(field(args, "answer", dict))
    # Die Begründung geht nie ans Spiel (es kennt das Feld nicht, Replay und Fingerabdruck bleiben gleich)
    why = answer.pop("why", None)
    if "why" in args:
        why = args["why"]
    why = " ".join(why.split())[:WHY] if isinstance(why, str) else ""
    proc = runs.get(run_id)
    if proc is None:
        raise ValueError("unknown or finished run: %s" % run_id)
    log({"k": "answer", "answer": answer, "why": why})
    try:
        proc.stdin.write((json.dumps(answer) + "\n").encode())
        proc.stdin.flush()
        event = next_event(proc)
    except Exception as error:
        # Ohne Antwort ist die Sitzung nicht mehr im Takt: beenden statt hängen lassen
        runs.pop(run_id, None)
        MODELS.pop(run_id, None)
        stop(proc)
        log({"k": "error", "error": str(error)})
        raise
    if event.get("type") == "end":
        end = finish(run_id, event)
        log({"k": "end", "end": {key: value for key, value in end.items() if key != "replay"}})
        return end
    if event.get("type") == "error":
        log({"k": "error", "error": str(event.get("error", "unknown error"))})
        # Godot hat die Runde mit einem Fehler beendet: Sitzung aufräumen und den Grund als Werkzeugfehler melden, statt
        # einen Lauf zu liefern, der beim nächsten Aufruf nur noch „stopped unexpectedly“ sagt (Codex-Review 14.12.2026)
        runs.pop(run_id, None)
        MODELS.pop(run_id, None)
        stop(proc, 30)
        raise RuntimeError("the run stopped: %s" % event.get("error", "unknown error"))
    log({"k": "event", "event": event})
    return {"run_id": run_id, "event": event}


def tool_abort_run(args):
    run_id = field(args, "run_id")
    proc = runs.pop(run_id, None)
    MODELS.pop(run_id, None)
    if proc is None:
        raise ValueError("unknown or finished run")
    stop(proc)
    log({"k": "error", "error": "the model stopped the run"})
    return {"aborted": run_id}


def tool_share_run(args):
    import td_cli_share
    if not any(tool["name"] == "share_run" for tool in TOOLS):
        raise LookupError("unknown tool: share_run")
    path = args.get("path") or LAST_REPLAY
    if not isinstance(path, str) or not path:
        raise ValueError("no run ended in this session: give the path of a replay")
    # Fehlt model, gilt der Name, den das Modell bei start_run über sich sagte (nur für den letzten Lauf); "" lässt ihn weg
    model = args["model"] if "model" in args else (LAST_MODEL if not args.get("path") else "")
    if not isinstance(model, str):
        raise ValueError("argument model must be a string")
    data = td_cli_share.share(os.path.abspath(path), field(args, "nickname"), model,
                              verify=lambda p: once(["--verify=%s" % os.path.abspath(p)]))
    links = td_cli_share.post_links(data["url"], data["score"], td_cli_share.clean(args["nickname"], 16),
                                    td_cli_share.clean(model, 40))
    lines = ["Shared before: %s" % data["url"]] if data.get("schon") else [
        "Shared on the AI leaderboard: %s" % data["url"],
        # Als Markdown-Links: die langen kodierten Adressen standen sonst als Bandwurm im Chat (chrizz 18.12.2026)
        "Post it: [X](%s) · [Bluesky](%s)" % (links["x"], links["bluesky"]),
        "Leaderboard: %s" % td_cli_share.LEADERBOARD,
        ("Note: %s" % data["warning"]) if data.get("warning") else
        "Delete it any time: td-share --delete %s" % data["id"]]
    return {"id": data["id"], "url": data["url"], "show_user": "\n".join(lines)}


def tool_verify_replay(args):
    return once(["--verify=%s" % os.path.abspath(field(args, "path"))])


HANDLERS = {"rules": tool_rules, "start_run": tool_start_run, "decide": tool_decide, "abort_run": tool_abort_run,
            "share_run": tool_share_run, "verify_replay": tool_verify_replay}


def handle(message):
    method = message.get("method")
    # Nur ein fehlendes (oder null) params gilt als leer; eine leere Liste ist kein Objekt (vorher machte „or {}“ daraus
    # einen gültigen Aufruf)
    params = message.get("params")
    if params is None:
        params = {}
    if not isinstance(params, dict):
        raise ValueError("params must be an object")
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
        arguments = params.get("arguments")
        if arguments is None:
            arguments = {}
        try:
            if not isinstance(arguments, dict):
                raise ValueError("arguments must be an object")
            result = HANDLERS[name](arguments)
            return {"content": [{"type": "text", "text": json.dumps(result)}], "isError": False}
        except (ValueError, RuntimeError, OSError, LookupError, TypeError) as error:
            # LookupError und TypeError auch hier: sonst meldete main sie als unbekannte Methode
            return {"content": [{"type": "text", "text": str(error)}], "isError": True}
    raise LookupError("unknown method: %s" % method)


def main():
    # Beendet der Client den Server mit SIGTERM, trotzdem aufräumen (Godot-Prozesse, Datenordner über atexit)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        serve(sys.stdin, sys.stdout)
    finally:
        for proc in list(runs.values()):
            stop(proc)
        runs.clear()


def serve(source, sink):
    for line in source:
        line = line.strip()
        if not line:
            continue
        try:
            message = json.loads(line)
        except (ValueError, RecursionError):
            # Kein JSON, aber auch Zahlen über der Ziffernhöchstzahl (ValueError ab Python 3.11) und zu tief Geschachteltes
            # (RecursionError): übergehen wie andere ungültige Nachrichten, der Server läuft weiter (Codex-Review 14.12.2026)
            continue
        if not isinstance(message, dict) or "id" not in message:
            continue  # keine Anfrage (Zahl, Text, Liste) oder Benachrichtigung wie notifications/initialized
        reply = {"jsonrpc": "2.0", "id": message["id"]}
        try:
            reply["result"] = handle(message)
        except LookupError as error:
            reply["error"] = {"code": -32601, "message": str(error)}
        except ValueError as error:
            reply["error"] = {"code": -32602, "message": str(error)}
        except Exception as error:  # noqa: BLE001 – der Server soll weiterlaufen
            reply["error"] = {"code": -32603, "message": str(error)}
        sink.write(json.dumps(reply) + "\n")
        sink.flush()


if __name__ == "__main__":
    main()
