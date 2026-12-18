#!/usr/bin/env python3
"""Token Defenders CLI als App im Terminal (docs/token-defenders-cli.md, Wunsch chrizz 17.12.2026: „so soll die CLI
werden, kein geeiere in der individuellen CLI eines models“).

Ein Befehl, Menüs mit Pfeiltasten: wer spielt (du selbst, Claude Code, Codex, Modelle in Ollama und LM Studio, eigene
Einträge mit OpenAI-kompatibler Schnittstelle wie Gemini, OpenRouter, Groq), Einrichten (Karte, Figur, Effort,
Upskilling, Startwert), der Lauf in derselben Ansicht für alle (td_cli_show), Ergebnis, Teilen, KI-Bestenliste,
Replays, Einstellungen. Claude Code und Codex laufen dabei ohne ihre Oberfläche (claude -p, codex exec): Der MCP-Server
schreibt jedes Ereignis in eine Datei (--log), die App zeichnet sie. td-play bleibt für alle, die lieber im Programm des
Modells spielen.

    python3 tools/td_app.py          # aus dem Repo (Godot aus $TD_GODOT oder „godot“ im PATH)
    td                               # nach install.sh

Nur Standardbibliothek. Schlüssel für Cloud-Modelle stehen nie in einer Datei: Ein Eintrag nennt nur die
Umgebungsvariable, aus der td_cli_llm.py ihn liest. Einträge und Einstellungen in ~/.config/token-defenders/.
"""

import _thread
import concurrent.futures
import json
import os
import queue
import random
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import textwrap
import threading
import time
import http.client
import urllib.error
import urllib.parse
import urllib.request
from types import SimpleNamespace

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import td_cli_llm  # noqa: E402
import td_cli_mcp  # noqa: E402
import td_cli_share  # noqa: E402
import td_cli_show  # noqa: E402
import td_win  # noqa: E402
from td_cli_show import CYAN, GOLD, GREEN, GREY, ORANGE, RED, WORDS  # noqa: E402

CONFIG = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config"),
                      "token-defenders")
MODELS_FILE = os.path.join(CONFIG, "models.json")
SETTINGS_FILE = os.path.join(CONFIG, "app.json")
LEADERBOARD_JSON = "https://tokendefenders.com/cli/leaderboard/?json"
OLLAMA = "http://localhost:11434"
LMSTUDIO = "http://localhost:1234"
# Lokale Server mit OpenAI-kompatibler Schnittstelle an ihren üblichen Ports. Ollama und LM Studio fragt td immer, die
# anderen erst mit „Scan for models“ (Wunsch chrizz 17.12.2026: LM Studio lief, td fand es nicht)
SCAN_SERVERS = (("llama.cpp", 8080), ("vLLM", 8000), ("KoboldCpp", 5001), ("Jan", 1337), ("GPT4All", 4891),
                ("LocalAI", 8081), ("text-generation-webui", 5000), ("LM Studio", 1235), ("Ollama", 11435))
WHITE = (230, 230, 230)

# Vorlagen für „Modell hinzufügen“: Adresse der OpenAI-kompatiblen Schnittstelle, ein Vorschlag fürs Modell, der übliche
# Name der Schlüssel-Variable. Alles lässt sich beim Hinzufügen ändern.
PRESETS = [
    ("Gemini (Google)", "https://generativelanguage.googleapis.com/v1beta/openai", "gemini-2.5-flash", "GEMINI_API_KEY"),
    ("OpenRouter (almost every model)", "https://openrouter.ai/api/v1", "meta-llama/llama-3.3-70b-instruct",
     "OPENROUTER_API_KEY"),
    ("Groq (Llama and more, fast)", "https://api.groq.com/openai/v1", "llama-3.3-70b-versatile", "GROQ_API_KEY"),
    ("Mistral", "https://api.mistral.ai/v1", "mistral-large-latest", "MISTRAL_API_KEY"),
    ("DeepSeek", "https://api.deepseek.com/v1", "deepseek-chat", "DEEPSEEK_API_KEY"),
    ("OpenAI", "https://api.openai.com/v1", "", "OPENAI_API_KEY"),
    ("Other (any OpenAI-compatible URL)", "", "", ""),
]

AGENT_GRACE = 30  # Sekunden nach dem Ende des Laufs für die Abschlusszeile von claude -p und codex exec

AGENT_ASK = ("Play one run of Token Defenders with the token-defenders tools: call rules, then start_run with no "
             "arguments except model (your own model name; the settings are fixed already), then call decide for "
             "every event until the run ends, without asking anything. Give every decide a short \"why\" (one "
             "sentence on your choice): a human watches the run and reads it. When the run has ended, stop.")


# Speicher --------------------------------------------------------------------------------------------------------------

def load_json(path, fallback):
    try:
        with open(path, encoding="utf-8") as source:
            data = json.load(source)
        return data if isinstance(data, type(fallback)) else fallback
    except (OSError, ValueError):
        return fallback


def save_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    work = path + ".neu"
    with open(work, "w", encoding="utf-8") as out:
        json.dump(data, out, indent=1, ensure_ascii=False)
    os.replace(work, path)


LOCAL_HOSTS = ("localhost", "127.0.0.1", "::1")


def url_ok(url):
    """https, oder http nur zu diesem Rechner: Der Schlüssel geht im Klartext nur hierher. Geprüft wird der Hostname
    selbst, nicht der Anfang der Adresse (http://localhost.example.org wäre sonst lokal; Codex-Review 17.12.2026)."""
    try:
        parts = urllib.parse.urlsplit(url)
        host = parts.hostname
    except ValueError:
        return False
    if not host or parts.username or parts.password:
        return False
    return parts.scheme == "https" or (parts.scheme == "http" and host in LOCAL_HOSTS)


def shown_url(url):
    """Adresse für die Anzeige, ohne Benutzer und Passwort davor (https://user:pass@host)."""
    try:
        parts = urllib.parse.urlsplit(str(url))
        host = parts.netloc.rpartition("@")[2]
        return urllib.parse.urlunsplit((parts.scheme, host, parts.path, "", "")) if host else "?"
    except ValueError:
        return "?"


def stored_models():
    """models.json, wie sie ist: Geschrieben wird immer diese ganze Liste, damit Einträge, die die App nicht nimmt
    (etwa http im Heimnetz), beim Hinzufügen oder Löschen eines anderen nicht verschwinden (Codex-Review 17.12.2026)."""
    return load_json(MODELS_FILE, [])


def usable(entry):
    return (isinstance(entry, dict) and isinstance(entry.get("url"), str) and isinstance(entry.get("model"), str)
            and entry["url"] and entry["model"] and url_ok(entry["url"]) and isinstance(entry.get("key_env", ""), str))


def own_models():
    """Eigene Einträge: [{name, url, model, key_env}], nur nutzbare (auch von Hand geschriebene prüft url_ok)."""
    return [entry for entry in stored_models() if usable(entry)]


def settings():
    data = load_json(SETTINGS_FILE, {})
    data.setdefault("motion", True)
    data.setdefault("reasons", True)
    if data.get("decisions") not in ("lines", "cards"):
        data["decisions"] = "lines"
    return data


SAFE = td_cli_show.CONTROL


def safe(text, length=60):
    """Text von außen (Bestenliste, Modellnamen von Servern) ohne Steuer- und Richtungszeichen: Er landet roh im
    Terminal, ein ESC darin könnte sonst den Bildschirm umbauen."""
    return SAFE.sub("", str(text))[:length]


# Terminal --------------------------------------------------------------------------------------------------------------

class Keys:
    """Einzelne Tasten ohne Enter. Unter macOS und Linux termios (cbreak, Strg-C bleibt SIGINT). Unter Windows liest
    ein Thread die Konsole (msvcrt), solange der Block offen ist: Strg-C kommt dort als Taste an (td schaltet die
    Verarbeitung von Strg-C für die ganze Sitzung ab, WinConsole), also bricht der Thread den Hauptfaden selbst ab und
    ruft on_stop (Godot oder den Agenten beenden), auch wenn gerade niemand Tasten liest."""

    ARROWS = {"H": "up", "P": "down", "K": "left", "M": "right"}
    VT = {"[A": "up", "[B": "down", "[C": "right", "[D": "left", "OA": "up", "OB": "down", "OC": "right", "OD": "left"}

    def __init__(self, on_stop=None):
        self.pending = ""  # schon gelesen, noch nicht ausgegeben (mehrere Pfeile auf einmal bei gehaltener Taste)
        self.on_stop = on_stop
        self.reader = None

    def __enter__(self):
        self.old = None
        if os.name == "nt":
            if CONSOLE:
                CONSOLE.raw()
            self.keys = queue.Queue()
            self.done = threading.Event()
            self.reader = threading.Thread(target=self._read, daemon=True)
            self.reader.start()
        else:
            import termios
            import tty
            self.fd = sys.stdin.fileno()
            self.old = termios.tcgetattr(self.fd)
            tty.setcbreak(self.fd)
        sys.stdout.write("\x1b[?25l")  # Schreibmarke aus
        sys.stdout.flush()
        return self

    def __exit__(self, *_):
        if self.reader is not None:
            self.done.set()
            self.reader.join(timeout=1)
            self.reader = None
            if CONSOLE:
                CONSOLE.cooked()
        if self.old is not None:
            import termios
            termios.tcsetattr(self.fd, termios.TCSADRAIN, self.old)
        sys.stdout.write("\x1b[?25h")
        sys.stdout.flush()

    def _read(self, msvcrt=None):
        """Windows: Tasten in die Schlange, bis der Block endet (kbhit, damit kein Lesen über das Ende hinaus hängt und
        input() danach die Tasten bekommt)."""
        if msvcrt is None:
            import msvcrt
        while not self.done.is_set():
            if not msvcrt.kbhit():
                time.sleep(0.02)
                continue
            key = self.translate(msvcrt)
            if key == "ctrl-c":
                self.interrupt()
                return
            if key:
                self.keys.put(key)

    def translate(self, msvcrt):
        """Eine Taste der Windows-Konsole: Sondertasten als \\x00/\\xe0 und Code, mit VT-Eingabe (wenn ein Programm sie
        angelassen hat) als ESC [ A wie unter Unix."""
        ch = msvcrt.getwch()
        if ch in ("\x00", "\xe0"):
            return self.ARROWS.get(msvcrt.getwch(), "")
        if ch == "\x03":
            return "ctrl-c"
        if ch == "\x1b":
            deadline = time.monotonic() + 0.03
            rest = ""
            while len(rest) < 2 and time.monotonic() < deadline:
                if msvcrt.kbhit():
                    rest += msvcrt.getwch()
                else:
                    time.sleep(0.005)
            return self.VT.get(rest, "") if rest else "esc"
        return {"\r": "enter", "\n": "enter", "\x08": "back", "\x7f": "back"}.get(ch, ch)

    def interrupt(self):
        """Strg-C unter Windows: Hauptfaden abbrechen (KeyboardInterrupt), wartende get() wecken, on_stop rufen."""
        self.interrupted = True
        _thread.interrupt_main()
        self.keys.put(None)
        if self.on_stop:
            try:
                self.on_stop()
            except Exception:
                pass

    def get(self):
        if os.name == "nt":
            key = self.keys.get()
            if key is None:
                raise KeyboardInterrupt
            return key
        if not self.pending:
            self.pending = os.read(self.fd, 64).decode("utf-8", "replace")
        ch, self.pending = self.pending[:1], self.pending[1:]
        if ch == "\x1b":
            if not self.pending:
                import select
                if not select.select([self.fd], [], [], 0.05)[0]:
                    return "esc"
                self.pending = os.read(self.fd, 64).decode("utf-8", "replace")
            rest, self.pending = self.pending[:2], self.pending[2:]
            return self.VT.get(rest, "")
        if ch == "\x03":
            raise KeyboardInterrupt
        return {"\r": "enter", "\n": "enter", "\x7f": "back"}.get(ch, ch)


class WinConsole:
    """Windows-Konsole für die Dauer von td (Windows Terminal, conhost): Farben und Cursorbefehle an
    (VT-Verarbeitung). Solange ein Tastenblock offen ist (Keys: Menüs, der ganze Lauf), raw(): Strg-C als Taste statt
    als Signal (ENABLE_PROCESSED_INPUT aus) und klassische Tastencodes (ENABLE_VIRTUAL_TERMINAL_INPUT aus). So
    erreicht Strg-C weder Godot noch das cmd.exe des Starters td.cmd, das sonst beim Beenden „Batchvorgang abbrechen
    (J/N)?“ fragte; td bricht selbst ab (Keys). Außerhalb gilt der alte Modus (cooked): Ohne ENABLE_PROCESSED_INPUT
    wertet Windows in input() weder Enter noch die Rücktaste aus (die Frage zum Teilen hing so, VM 18.12.2026)."""

    PROCESSED, VT_INPUT = 0x0001, 0x0200

    def __init__(self):
        self.handle = None
        self.old = None

    def __enter__(self):
        try:
            import ctypes
            import msvcrt
            self.kernel = ctypes.windll.kernel32
            self.handle = msvcrt.get_osfhandle(sys.stdin.fileno())
            mode = ctypes.c_ulong()
            if self.kernel.GetConsoleMode(self.handle, ctypes.byref(mode)):
                self.old = mode.value
        except (OSError, ValueError, AttributeError, ImportError):
            self.old = None
        td_cli_show.enable_vt(sys.stdout)
        return self

    def __exit__(self, *_):
        self.cooked()

    def cooked(self):
        if self.old is not None:
            self.kernel.SetConsoleMode(self.handle, self.old)

    def raw(self):
        if self.old is not None:
            self.kernel.SetConsoleMode(self.handle, self.old & ~(self.PROCESSED | self.VT_INPUT))


CONSOLE = None  # WinConsole, solange td unter Windows läuft


class Screen:
    """Menüs: ganzer Bildschirm neu, oben das Logo, darunter Titel, Einträge, Hinweis."""

    def __init__(self, show, version):
        self.show = show
        self.version = version

    def color(self, rgb, text, bold=False, dim=False):
        return self.show.rgb(rgb, text, bold=bold, dim=dim)

    def clear(self):
        sys.stdout.write("\x1b[2J\x1b[H")

    def header(self, subtitle=""):
        """Zeichnet den Kopf und gibt seine Höhe in Zeilen zurück."""
        self.clear()
        self.show.title()
        out = [""]
        rows = td_cli_show.half_blocks(td_cli_show.pixel_rows("Token Defenders"))
        if len(rows[0]) + 4 <= self.show.columns():
            out += ["  " + self.show.gradient(row, GOLD, ORANGE) for row in rows]
        else:
            out.append("  " + self.color(GOLD, "TOKEN DEFENDERS", bold=True))
        out.append("  " + self.color(GREY, "CLI %s · survive the office day%s" % (
            self.version, (" · " + subtitle) if subtitle else "")))
        out.append("")
        sys.stdout.write("\n".join(out) + "\n")
        return len(out)

    def menu(self, title, items, hint="↑↓ move · enter pick · esc back", start=0, subtitle="", footer=None):
        """items: Liste aus (Text, Zusatz, wählbar). Gibt den Index zurück oder None (Esc, q)."""
        choosable = [k for k, item in enumerate(items) if item[2]]
        if not choosable:
            return None
        pos = start if start in choosable else choosable[0]
        with Keys() as keys:
            while True:
                top = self.header(subtitle)
                lines = ["  " + self.color(WHITE, title, bold=True), ""]
                width = max([td_cli_show.visible_width(text) for text, _extra, _ok in items] + [10]) + 3
                # Nur so viele Einträge, wie unter Kopf, Titel, Fuß und Hinweis passen, die Auswahl immer darin
                # (Codex-Review 17.12.2026: 40 Replays schoben sie aus dem Bild)
                room = max(3, shutil.get_terminal_size((80, 24)).lines - top - len(footer or []) - 6)
                first = min(max(0, pos - room // 2), max(0, len(items) - room))
                shown = range(first, min(len(items), first + room))
                if first > 0:
                    lines.append("    " + self.color(GREY, "↑ %d more" % first))
                for k in shown:
                    text, extra, ok = items[k]
                    pad = " " * max(1, width - td_cli_show.visible_width(text))
                    if not ok:
                        lines.append("    " + self.color(GREY, text, dim=True) + pad + self.color(GREY, extra))
                    elif k == pos:
                        lines.append("  " + self.color(GOLD, "▸ " + text, bold=True) + pad + self.color(GREY, extra))
                    else:
                        lines.append("    " + text + pad + self.color(GREY, extra))
                if shown.stop < len(items):
                    lines.append("    " + self.color(GREY, "↓ %d more" % (len(items) - shown.stop)))
                for line in footer or []:
                    lines.append(line)
                lines += ["", "  " + self.color(GREY, hint)]
                sys.stdout.write("\n".join(self.show.cut(line, self.show.columns() - 1) for line in lines) + "\n")
                sys.stdout.flush()
                key = keys.get()
                if key in ("up", "k"):
                    earlier = [k for k in choosable if k < pos]
                    pos = earlier[-1] if earlier else choosable[-1]
                elif key in ("down", "j", "\t"):
                    later = [k for k in choosable if k > pos]
                    pos = later[0] if later else choosable[0]
                elif key in ("enter", " ", "right"):
                    return pos
                elif key in ("esc", "q", "left", "back"):
                    return None
                elif key.isdigit() and int(key) < len(choosable):
                    return choosable[int(key)]

    def ask(self, question, default=""):
        """Eine Zeile Text (normale Eingabe mit Enter); None bei Strg-D."""
        try:
            answer = input("  %s%s: " % (question, " [%s]" % default if default else "")).strip()
        except EOFError:
            return None
        return answer or default

    def pause(self, text="press any key"):
        sys.stdout.write("\n  " + self.color(GREY, text) + "\n")
        sys.stdout.flush()
        with Keys() as keys:
            keys.get()


# Wer spielt ------------------------------------------------------------------------------------------------------------

PROBE_LIMIT = 1 << 20  # höchstens so viele Bytes je Antwort


def probe(url, timeout=1.0):
    """(JSON oder None, Zustand): "ok"; "key", wenn der Server einen Schlüssel verlangt (401, 403); sonst "off".
    Läuft in einem eigenen Faden und gibt nach spätestens dreimal timeout auf: Ein Dienst, der Daten tröpfeln lässt,
    hält das Menü nicht fest (Codex-Review 17.12.2026)."""
    result = [(None, "off")]

    def work():
        result[0] = _probe(url, timeout)

    worker = threading.Thread(target=work, daemon=True)
    worker.start()
    worker.join(timeout * 4)
    return result[0]


def _probe(url, timeout):
    # Feste Frist fürs Lesen; danach schließt with die Verbindung, der Faden endet (Codex-Review 17.12.2026)
    deadline = time.monotonic() + timeout * 3
    try:
        with td_win.urlopen(url, timeout=timeout) as response:
            raw = b""
            # read1 liefert, was schon da ist, statt auf einen vollen Block zu warten: tröpfelnde Daten treffen so
            # die Frist (Codex-Review 17.12.2026)
            read = getattr(response, "read1", response.read)
            while len(raw) <= PROBE_LIMIT:
                if time.monotonic() > deadline:
                    return None, "off"
                chunk = read(65536)
                if not chunk:
                    break
                raw += chunk
            if len(raw) > PROBE_LIMIT:
                return None, "off"
            return json.loads(raw), "ok"
    except urllib.error.HTTPError as error:
        # 401/403 zählt nur mit einer Fehlermeldung als JSON wie von einer API; macOS beantwortet Port 5000 (AirPlay)
        # mit einem leeren 403
        try:
            if error.code == 401 and asks_bearer(error.headers):
                return None, "key"
            if error.code in (401, 403):
                body = json.loads(error.read(4096) or b"null")
                if isinstance(body, dict) and ("error" in body or "detail" in body or "message" in body):
                    return None, "key"
        except (OSError, ValueError, http.client.HTTPException):
            pass
        finally:
            error.close()
        return None, "off"
    except (OSError, ValueError, http.client.HTTPException):  # auch abgebrochene Antworten (IncompleteRead)
        return None, "off"


def asks_bearer(headers):
    """Verlangt einer der WWW-Authenticate-Köpfe das Verfahren Bearer (nicht nur das Wort irgendwo darin)?"""
    if headers is None:
        return False
    values = headers.get_all("WWW-Authenticate") if hasattr(headers, "get_all") else [headers.get("WWW-Authenticate")]
    return any(re.search(r"(?:^|,)\s*bearer(?:\s|,|$)", str(v or ""), re.I) for v in values or [])


def fetch_json(url, timeout=1.0):
    return probe(url, timeout)[0]


def model_ids(data):
    """Modelle aus /v1/models (OpenAI-Form) als sortierte Liste; jede andere Antwort gibt [] (Codex-Review)."""
    entries = data.get("data") if isinstance(data, dict) else None
    return sorted({m["id"] for m in entries if isinstance(m, dict) and isinstance(m.get("id"), str)}) \
        if isinstance(entries, list) else []


def lmstudio_cli():
    """Pfad von lms (LM Studios Befehl), sonst None."""
    found = td_win.which("lms")
    if found:
        return found
    path = os.path.join(os.path.expanduser("~"), ".lmstudio", "bin", "lms")
    return path if os.path.isfile(path) and os.access(path, os.X_OK) else None


def lmstudio_installed():
    home = os.path.expanduser("~")
    return bool(lmstudio_cli()) or os.path.isdir(os.path.join(home, ".lmstudio")) \
        or os.path.isdir("/Applications/LM Studio.app")


def lmstudio_hint(state):
    """Warum LM Studio nicht spielen kann, als kurzer Zusatz im Menü (das Wichtigste vorn, schmale Terminals
    schneiden hinten ab)."""
    if state == "key":
        return "asks for an API key: + Add a model with http://localhost:1234/v1"
    if lmstudio_cli():
        return "server off · enter: start it (or in LM Studio: Model Server, Status on)"
    if lmstudio_installed():
        return "server off · in LM Studio: Model Server, Status on"
    return "not running"


def scan_servers(ports=SCAN_SERVERS):
    """Fragt die üblichen Ports parallel ab: [(Name, Port, Modelle, Zustand)] für alle, die antworten."""
    def ask(entry):
        name, port = entry
        data, state = probe("http://localhost:%d/v1/models" % port)
        return name, port, model_ids(data), state

    with concurrent.futures.ThreadPoolExecutor(max_workers=len(ports) or 1) as pool:
        answers = list(pool.map(ask, ports))
    return [a for a in answers if a[3] == "key" or (a[3] == "ok" and a[2])]


def find_players(scanned=None):
    """Alles, was spielen kann: (Gruppe, Name, Zusatz, Spieler oder None, wenn nicht nutzbar)."""
    found = [("", "You", "pick every card yourself", {"kind": "human", "label": "you"})]
    for program, label in (("claude", "Claude Code"), ("codex", "Codex")):
        if td_win.which(program):
            found.append(("installed", label, "runs without its own screen", {"kind": program, "label": label}))
        else:
            found.append(("installed", label, "not found", None))
    # Beide zugleich: unter Windows dauert eine Absage an einem geschlossenen Port bis zu 2 s (VM, 18.12.2026)
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        ollama = pool.submit(fetch_json, OLLAMA + "/api/tags")
        lmstudio = pool.submit(probe, LMSTUDIO + "/v1/models")
        tags = ollama.result()
        models, state = lmstudio.result()
    names = sorted(m.get("name") for m in (tags or {}).get("models", []) if isinstance(m, dict)
                   and isinstance(m.get("name"), str)) if isinstance(tags, dict) else []
    # Eine Zeile je Umgebung, das Modell kommt im Setup (chrizz 17.12.2026: „modellwahl soll für alle gelten“)
    if names:
        found.append(("local", "Ollama", models_note(names), server_player("Ollama", OLLAMA + "/v1", names)))
    else:
        found.append(("local", "Ollama", "not running" if tags is None else "no models pulled", None))
    ids = model_ids(models)
    if ids:
        found.append(("local", "LM Studio", models_note(ids), server_player("LM Studio", LMSTUDIO + "/v1", ids)))
    elif state == "ok":
        found.append(("local", "LM Studio", "no model downloaded", None))
    else:
        start = {"kind": "lms"} if state == "off" and lmstudio_cli() else None
        found.append(("local", "LM Studio", lmstudio_hint(state), start))
    for name, port, ids, state in scanned or []:
        if state == "key":
            found.append(("local", "%s :%d" % (name, port), "asks for an API key: + Add a model with "
                          "http://localhost:%d/v1" % port, None))
            continue
        if ids:
            where = "%s :%d" % (name, port)
            found.append(("local", where, models_note(ids), server_player(where, "http://localhost:%d/v1" % port, ids)))
    for entry in own_models():
        key = entry.get("key_env") or ""
        ready = not key or bool(os.environ.get(key))
        found.append(("cloud", safe(entry.get("name") or entry["model"], 40),
                      ("key: %s" % key) if ready and key else ("set %s first" % key if key else "no key"),
                      dict(entry, kind="api", label=entry["model"]) if ready else None))
    return found


# Claude Code nennt seine Modelle nirgends als Liste; Kurznamen aus `claude --help` (jeweils das neueste), dazu die
# Versionen, die `--model` mit vollem Namen annimmt (Anthropics Modelltabelle, Stand 18.12.2026; Mythos nur für
# geprüfte Organisationen, daher nicht hier). Neueste zuerst; chrizz 18.12.2026: „eine model version auswahl auch rein,
# nicht nur model“.
CLAUDE_MODELS = ("fable", "opus", "sonnet", "haiku")
CLAUDE_VERSIONS = {"fable": ("5.2", "5.1", "5"), "opus": ("5.5", "5", "4.8", "4.7", "4.6"),
                   "sonnet": ("5.5", "5", "4.6"), "haiku": ("5.5", "4.5")}
CLAUDE_ID = re.compile(r"claude-(fable|mythos|opus|sonnet|haiku)-(\d+)(?:-(\d{1,2}))?(?:-\d{8})?(?:\[[^\]]*\])?\Z")
CODEX_SLUG = re.compile(r"([a-z]+)-(\d+(?:\.\d+)?)-([a-z][a-z0-9]*)\Z")


def claude_id(family, version):
    return "claude-%s-%s" % (family, version.replace(".", "-"))


def claude_label(model_id):
    """claude-haiku-5-5 → „Claude Haiku 5.5“ (auch mit Datum oder [1m] dahinter, wie Claude Code es meldet), sonst ""."""
    found = CLAUDE_ID.match(str(model_id or "").strip())
    if not found:
        return ""
    family, major, minor = found.groups()
    return "Claude %s %s" % (family.capitalize(), major + ("." + minor if minor else ""))


def codex_home():
    return os.environ.get("CODEX_HOME") or os.path.join(os.path.expanduser("~"), ".codex")


def codex_default():
    """Das Modell, das Codex ohne -m nimmt, samt aktivem Profil (td_cli_share._codex_model; Codex-Review 17.12.2026:
    ein eigener Leser übersah Profile), sonst ""."""
    try:
        return safe(td_cli_share._codex_model(""), 40)
    except (OSError, ValueError, AttributeError, TypeError):
        return ""


def codex_cache():
    """Was Codex in /model zeigt (models_cache.json, visibility "list"), nach Rang: [(slug, Anzeigename)]."""
    try:
        with open(os.path.join(codex_home(), "models_cache.json"), encoding="utf-8") as source:
            models = json.load(source).get("models")
    except (OSError, ValueError, AttributeError):
        models = None
    rows = [m for m in models if isinstance(m, dict) and isinstance(m.get("slug"), str)
            and m.get("visibility", "list") == "list"] if isinstance(models, list) else []
    rows.sort(key=lambda m: m.get("priority") if isinstance(m.get("priority"), (int, float)) else 999)
    found = []
    for m in rows:
        # Die ganze Kennung geht an codex exec -m, gekürzt wird nur die Anzeige (Codex-Review 17.12.2026)
        slug = m["slug"]
        if re.fullmatch(r"[A-Za-z0-9._:/-]{1,120}", slug) and slug not in [f[0] for f in found]:
            found.append((slug, safe(m.get("display_name") or "", 40)))
    return found


def model_label(kind, model_id):
    """Name für Anzeige, Teilen und Bestenliste, mit Version: „Claude Opus 5.5“, „GPT-6.3-Astra“; "" wenn unbekannt
    (Kürzel wie opus sagen nicht, welche Version es war)."""
    if kind == "claude":
        return claude_label(model_id)
    if kind == "codex" and model_id:
        return codex_name(model_id, dict(codex_cache()).get(model_id, ""))
    return ""


def codex_name(slug, display):
    """Anzeigename aus /model, aber nur, wenn er die Version trägt (Codex-Review 18.12.2026: zwei Versionen mit
    „GPT Astra“ stünden sonst unter demselben Namen auf der Bestenliste), sonst die Kennung."""
    parts = CODEX_SLUG.match(slug)
    if display and (parts.group(2) in display.replace(" ", "-").lower() if parts
                    else not any(c.isdigit() for c in slug) or any(c.isdigit() for c in display)):
        return display
    return safe(slug, 40)


def version_key(version):
    """„6.3“ → (6, 3) zum Sortieren, neueste zuerst über reverse."""
    return tuple(int(p) for p in version.split(".") if p.isdigit())


def model_families(kind):
    """Modelle zum Wählen in zwei Stufen: [(Kennung, Name, Zusatz, [(Name für --model, Version, Zusatz)])], vorn die
    eigene Vorgabe des Programms. Claude: Familie, dann „latest“ (das Kürzel) oder eine Version; Codex: Familie aus der
    Kennung (gpt-6.3-astra → Astra, Version 6.3), Kennungen ohne dieses Muster stehen für sich."""
    if kind == "claude":
        found = [("", "default", "Claude Code's own setting", [("", "", "")])]
        for family in CLAUDE_MODELS:
            versions = CLAUDE_VERSIONS[family]
            newest = "Claude %s %s" % (family.capitalize(), versions[0])
            choices = [(family, "latest", "whatever Claude Code calls %s, now %s" % (family, newest))]
            choices += [(claude_id(family, v), v, claude_id(family, v)) for v in versions]
            found.append((family, family.capitalize(), "newest %s" % newest, choices))
        return found
    if kind != "codex":
        return []
    default = codex_default()
    found = [("", "default", "Codex's own setting" + (" (%s)" % default if default else ""), [("", "", "")])]
    where = {}
    for slug, display in codex_cache():
        parts = CODEX_SLUG.match(slug)
        # Familie und Einzelkennung getrennt (Codex-Review 18.12.2026: gpt-astra fiel sonst in die Familie gpt-6.3-astra)
        key = "family:%s-%s" % (parts.group(1), parts.group(3)) if parts else "id:" + slug
        version = parts.group(2) if parts else ""
        if key not in where:
            where[key] = len(found)
            name = "%s %s" % (parts.group(1).upper(), parts.group(3).capitalize()) if parts else safe(slug, 40)
            found.append((key, name, "", []))
        found[where[key]][3].append((slug, version, codex_name(slug, display)))
    for k, (key, name, _extra, versions) in enumerate(found[1:], 1):
        # Die Familien nach dem Rang aus /model, die Versionen darin nach der Nummer (Codex-Review 18.12.2026)
        versions.sort(key=lambda v: version_key(v[1]), reverse=True)
        newest = versions[0][2] or versions[0][0]
        found[k] = (key, name, ("newest %s" % newest) if len(versions) > 1 else newest, versions)
    return found


def agent_models(kind):
    """Alle wählbaren Kennungen für --model, flach: [(Name, Zusatz)], vorn "" für die eigene Vorgabe."""
    return [(model, extra or version or info) for _key, _name, info, versions in model_families(kind)
            for model, version, extra in versions]


def chat_models(ids):
    """Modelle zum Spielen: Embedding-Modelle (LM Studio listet sie mit) nach hinten, sie können keine Karten wählen."""
    return sorted(ids, key=lambda m: "embed" in m.lower())


def models_note(ids):
    return "local · %d model%s" % (len(ids), "" if len(ids) == 1 else "s")


def server_player(label, url, ids):
    ids = chat_models(ids)
    return {"kind": "api", "label": label, "where": label, "url": url, "model": ids[0], "models": ids, "key_env": ""}


def start_lmstudio(screen):
    """lms server start, auf Wunsch aus dem Menü (der Eintrag LM Studio, wenn sein Server aus ist)."""
    screen.header("who plays")
    print("  " + screen.color(GREY, "Starting the LM Studio server (lms server start) ..."))
    sys.stdout.flush()
    try:
        # Fester Port: ohne --port nähme lms den zuletzt benutzten, td fragt aber 1234 (Codex-Review 17.12.2026)
        done = subprocess.run([lmstudio_cli(), "server", "start", "--port", "1234"], stdin=subprocess.DEVNULL,
                              capture_output=True,
                              text=True, timeout=60)
        ok = done.returncode == 0
        reason = lms_reason(done.stderr + "\n" + done.stdout)
    except (OSError, subprocess.SubprocessError, TypeError) as error:
        ok, reason = False, lms_reason(str(error))
    for _ in range(10):  # der Server braucht einen Moment
        if probe(LMSTUDIO + "/v1/models")[1] != "off":
            return
        time.sleep(0.5)
    # Umgebrochen und ohne Stacktrace; vorher stand der Rest von lms ungekürzt und vorn abgeschnitten in einer
    # Zeile („r: WebSocket connection closed at <anonymous> (/$bunfs/…)“, chrizz unter Linux, 17.12.2026)
    width = max(30, shutil.get_terminal_size((80, 24)).columns - 4)
    lines = ["LM Studio's server did not start on port 1234."]
    if not ok and reason:
        lines.append("lms says: " + reason)
    lines += ["", "Start it in the LM Studio app instead: Model Server, switch Status on (port 1234), then pick "
              "LM Studio here again."]
    for k, line in enumerate(lines):
        for part in textwrap.wrap(line, width) or [""]:
            print("  " + (screen.color(RED, part) if k == 0 else screen.color(GREY, part) if k == 1 and not ok
                          and reason else part))
    screen.pause()


def lms_reason(text):
    """Der Grund aus der Ausgabe von lms in einer kurzen Zeile: die erste Zeile mit einem Fehler, ohne den
    Stacktrace dahinter (lms ist ein Bun-Programm: „Error: … at <anonymous> (/$bunfs/root/lms:1:2) at …“)."""
    lines = [line.strip() for line in str(text or "").splitlines() if line.strip()]
    pick = next((line for line in lines if re.search(r"error|fail|could not|cannot|unable", line, re.I)),
                lines[-1] if lines else "")
    pick = re.split(r"\s+at\s+(?:<anonymous>|async\s|\S+\s+\(|\S+:\d+)", pick)[0]
    return safe(pick.strip(), 160)


def choose_player(screen):
    scanned = None
    note = []
    while True:
        found = find_players(scanned)
        items, actions = [], []
        group = None
        for kind, name, extra, player in found:
            if kind != group and kind:
                items.append(("— %s —" % kind, "", False))
                actions.append(None)
                group = kind
            items.append((name, extra, player is not None))
            actions.append(player)
        items.append(("↻ Scan for models", "llama.cpp, vLLM, Jan, KoboldCpp, GPT4All, ... on this computer", True))
        actions.append("scan")
        items.append(("+ Add a model", "Gemini, OpenRouter, Groq, Mistral, any URL", True))
        actions.append("add")
        pick = screen.menu("Who plays this run?", items, subtitle="who plays", footer=note or None)
        if pick is None:
            return None
        if actions[pick] == "add":
            add_model(screen)
            continue
        if actions[pick] == "scan":
            scanned = scan_servers()
            count = len(scanned)
            note = ["", "  " + screen.color(GREY, "Scan: %s on the usual ports (and Ollama, LM Studio)." % (
                "%d more server%s" % (count, "" if count == 1 else "s") if count else "nothing more"))]
            continue
        if isinstance(actions[pick], dict) and actions[pick].get("kind") == "lms":
            start_lmstudio(screen)
            continue
        return actions[pick]


def add_model(screen):
    items = [(name, url.split("//")[-1].split("/")[0] if url else "", True) for name, url, _m, _k in PRESETS]
    pick = screen.menu("Add a model with an OpenAI-compatible API", items, subtitle="add a model")
    if pick is None:
        return
    name, url, model, key_env = PRESETS[pick]
    screen.header("add a model")
    print("  " + screen.color(GREY, "The key itself is never stored: give the name of the environment variable that"))
    print("  " + screen.color(GREY, "holds it (for example export GEMINI_API_KEY=... in ~/.zshrc). - for no key."))
    print("")
    preset_url = url
    url = screen.ask("API URL", url)
    if not url:
        return
    if not url_ok(url):
        print("  " + screen.color(RED, "Use https (plain http only for localhost)."))
        screen.pause()
        return
    model = screen.ask("Model", model)
    if not model:
        return
    # Die Variable der Vorlage nur für ihre eigene Adresse vorschlagen: Sonst ginge etwa OPENAI_API_KEY an einen
    # anderen Server, wer das Feld leer lässt (Codex-Review 17.12.2026)
    key_env = screen.ask("Environment variable with the key", key_env if url.rstrip("/") == preset_url else "")
    if key_env is None:
        return
    if key_env == "-":
        key_env = ""
    if key_env and not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key_env):
        print("  " + screen.color(RED, "That is not a variable name."))
        screen.pause()
        return
    label = screen.ask("Name in the menu", "%s · %s" % (name.split(" (")[0], model)) or model
    entries = stored_models()
    entries.append({"name": label[:40], "url": url.rstrip("/"), "model": model, "key_env": key_env})
    save_json(MODELS_FILE, entries)
    if key_env and not os.environ.get(key_env):
        print("  " + screen.color(GOLD, "Saved. %s is not set in this terminal yet: set it, then start td again."
                                  % key_env))
        screen.pause()


def manage_models(screen):
    while True:
        entries = stored_models()
        shown = [k for k, entry in enumerate(entries) if isinstance(entry, dict)]
        items = []
        for k in shown:
            entry = entries[k]
            extra = "%s · %s" % (safe(shown_url(entry.get("url")), 50), safe(entry.get("key_env") or "no key", 30))
            if not usable(entry):
                extra += " · not used (https, plain http only for localhost)"
            items.append((safe(entry.get("name") or entry.get("model") or "?", 40), extra, True))
        items.append(("+ Add a model", "", True))
        pick = screen.menu("Your models", items, subtitle="models",
                           hint="enter: remove an entry · esc back",
                           footer=["", "  " + screen.color(GREY, "Claude Code, Codex, Ollama and LM Studio are found on "
                                                                 "their own.")])
        if pick is None:
            return
        if pick == len(shown):
            add_model(screen)
            continue
        sure = screen.menu("Remove %s?" % items[pick][0], [("Keep it", "", True), ("Remove", "", True)])
        if sure == 1:
            del entries[shown[pick]]
            save_json(MODELS_FILE, entries)


# Einrichten ------------------------------------------------------------------------------------------------------------

def setup(screen, rules, player, prefs):
    """Karte, Figur, Effort, Upskilling, Startwert; gibt die Einstellungen zurück oder None."""
    maps = [m["id"] for m in rules["maps"]]
    heroes = ["random"] + [h["id"] for h in rules["heroes"]]
    names = td_cli_llm.names(rules)
    hero_info = {h["id"]: h for h in rules["heroes"]}
    last = prefs.get("last", {})
    defaults = rules["defaults"]
    pick = {"map": last.get("map") if last.get("map") in maps else defaults["map"],
            "hero": last.get("hero") if last.get("hero") in heroes else defaults["hero"],
            "effort": last.get("effort") if last.get("effort") in rules["efforts"] else defaults["effort"],
            "training": last.get("training") if last.get("training") in rules["trainings"] else defaults["training"],
            "seed": last.get("seed") if isinstance(last.get("seed"), int) else None}
    pools = {"map": maps, "hero": heroes, "effort": rules["efforts"], "training": rules["trainings"]}
    base = ["map", "hero", "effort", "training", "seed", "start", "back"]
    families = model_families(player.get("kind"))
    if player.get("kind") == "api":
        families = [(m, safe(m, 48), "", [(m, "", "")]) for m in (player.get("models") or [player["model"]])]
    memo = player["url"] if player.get("kind") == "api" else player.get("kind")
    if families:
        # Welches Modell Claude Code oder Codex nimmt (chrizz 17.12.2026: „es sollte eine liste der vorhandenen models
        # geben“), seit 18.12.2026 in zwei Stufen: Modell, darunter die Version; gemerkt je Programm als Kennung
        base.insert(0, "model")
        mine = prefs.get("agent_models", {}).get(memo) if isinstance(prefs.get("agent_models"), dict) else None
        pick["model"], pick["version"] = next(((f, v) for f, family in enumerate(families)
                                               for v, choice in enumerate(family[3]) if choice[0] == mine), (0, 0))

    def current_rows():
        if families and len(families[pick["model"]][3]) > 1:
            return base[:1] + ["version"] + base[1:]
        return list(base)

    rows = current_rows()
    pos = rows.index("start")

    def shown(key):
        value = pick[key]
        if key == "map":
            return names.get(("map", value), value)
        if key == "hero":
            return "random" if value == "random" else names.get(("hero", value), value)
        if key == "seed":
            return "random" if value is None else str(value)
        if key == "model":
            return families[value][1] or "default"
        if key == "version":
            return families[pick["model"]][3][value][1]
        return WORDS.get(value, value)

    def extra(key):
        if key == "model":
            info = families[pick["model"]][2]
            count = len(families)
            return " · ".join(part for part in (info, "%d to choose" % count if count > 1 else "") if part)
        if key == "version":
            return families[pick["model"]][3][pick["version"]][2]
        if key == "hero" and pick["hero"] in hero_info:
            h = hero_info[pick["hero"]]
            return "%s · %s · %s hp" % (h.get("role", ""), h.get("weapon", ""), h.get("hp", ""))
        if key == "map" and len(maps) == 1:
            return "the CLI is open on this map for now"
        if key == "effort":
            return "harder pays more score"
        if key == "training":
            return "less upskilling pays more score"
        return ""

    with Keys() as keys:
        while True:
            rows = current_rows()
            screen.header("setup")
            lines = ["  " + screen.color(WHITE, "Setup", bold=True) + "    " + screen.color(
                GREY, "who plays: %s" % player["label"]), ""]
            for k, row in enumerate(rows):
                here = k == pos
                if row in ("start", "back"):
                    if row == "start":
                        lines.append("")
                    text = "Start the run" if row == "start" else "Back"
                    lines.append(("  " + screen.color(GOLD, "▸ " + text, bold=True)) if here else ("    " + text))
                    continue
                label = {"map": "Map", "hero": "Hero", "effort": "Effort", "training": "Upskilling",
                         "seed": "Seed", "model": "Model", "version": "Version"}[row]
                value = ("◂ %s ▸" % shown(row)) if here else shown(row)
                lines.append("  %s%-11s %s   %s" % (screen.color(GOLD, "▸ ") if here else "  ", label,
                                                    screen.color(GOLD if here else WHITE, value, bold=here),
                                                    screen.color(GREY, extra(row))))
            lines += ["", "  " + screen.color(GREY, "↑↓ move · ←→ change · enter start · esc back"
                                              + (" · enter on Seed: type a number" if rows[pos] == "seed" else ""))]
            sys.stdout.write("\n".join(screen.show.cut(line, screen.show.columns() - 1) for line in lines) + "\n")
            sys.stdout.flush()
            key = keys.get()
            row = rows[pos]
            if key in ("up", "k"):
                pos = (pos - 1) % len(rows)
            elif key in ("down", "j", "\t"):
                pos = (pos + 1) % len(rows)
            elif key in ("left", "right") and row in ("model", "version"):
                step = 1 if key == "right" else -1
                if row == "model":
                    pick["model"] = (pick["model"] + step) % len(families)
                    pick["version"] = 0  # neues Modell: zuerst „latest“ bzw. die neueste Version
                else:
                    pick["version"] = (pick["version"] + step) % len(families[pick["model"]][3])
            elif key in ("left", "right") and row in pools:
                pool = pools[row]
                step = 1 if key == "right" else -1
                pick[row] = pool[(pool.index(pick[row]) + step) % len(pool)]
            elif key in ("left", "right") and row == "seed":
                pick["seed"] = None if pick["seed"] is not None else random.randint(1, 99999)
            elif key == "enter" and row == "seed":
                keys.__exit__()
                given = screen.ask("Seed (a whole number, empty: random)", "")
                keys.__enter__()
                if given and given.isdigit() and int(given) <= td_cli_llm.MAX_SEED:
                    pick["seed"] = int(given)
                elif given == "":
                    pick["seed"] = None
            elif key == "enter" and row == "back":
                return None
            elif key == "enter" or (key == " " and row == "start"):
                break
            elif key in ("esc", "q", "back"):
                return None
    if "model" in pick:
        if not isinstance(prefs.get("agent_models"), dict):
            prefs["agent_models"] = {}
        model = families[pick.pop("model")][3][pick.pop("version")][0]
        prefs["agent_models"][memo] = model
    chosen = dict(pick)
    if families:
        if player["kind"] == "api":
            player["model"], player["label"] = model, safe(model)
        else:
            chosen["agent_model"] = model
            if model:
                player["label"] = "%s · %s" % (player["label"], model_label(player["kind"], model) or safe(model, 40))
    prefs["last"] = dict(pick)
    if chosen["hero"] == "random":
        chosen["hero"] = random.choice(heroes[1:])
    if chosen["seed"] is None:
        chosen["seed"] = random.randint(1, 999999)
    chosen["checkin"] = prefs.get("checkin", defaults["checkin"])
    return chosen


# Ein Lauf --------------------------------------------------------------------------------------------------------------

def options_of(chosen):
    return ["--%s=%s" % (key, chosen[key]) for key in td_cli_llm.SETTINGS if chosen.get(key) is not None]


def human_decide(show, keys):
    """Du wählst: Karten zeigen, 0 bis 9 oder r; Zwischenstände nehmen {} (die Taktik bleibt beim Bot). keys ist der
    Tastenblock des ganzen Laufs: Wer schon tippt, während die Karten noch erscheinen, verliert die Taste nicht (sonst
    landete sie im zeilenweisen Puffer des Terminals, und die Runde wartete)."""

    def decide(event):
        if event.get("type") != "levelup":
            return {}, False
        options = event.get("options", [])
        show.offer(event)
        show.cards(options, None)
        rerolls = event.get("rerolls", 0)
        show.write("  " + show.rgb(GOLD, "pick 0-%d" % (len(options) - 1)) + show.rgb(
            GREY, (" · r reroll (%d left)" % rerolls if rerolls else "") + " · q stop the run"))
        while True:
            key = keys.get()
            if key.isdigit() and int(key) < len(options):
                chosen = options[int(key)]
                show.write("  " + show.rgb(GOLD, "◂ ") + show.rgb(WHITE, "[%d] %s" % (chosen["i"], chosen["name"]),
                                                                  bold=True))
                return {"pick": int(key)}, False
            if key in ("r", "R") and rerolls:
                show.write("  " + show.rgb(CYAN, "↻ reroll"))
                return {"reroll": True}, False
            if key in ("q", "esc"):
                return None

    return decide


def api_decide(player, show, rules, prefs):
    args = SimpleNamespace(url=player["url"], model=player["model"], api_key_env=player.get("key_env") or "",
                           temperature=0.2, timeout=300, json_mode=False, usage={})
    system = td_cli_llm.system_prompt(rules)
    if not prefs.get("reasons", True):
        system = system.replace('- any answer may add "why"', '- do not add "why"')
    state = {"system": system, "failures": 0}

    def decide(event):
        if event.get("type") == "start":
            state["system"] = system + "\n\n" + td_cli_llm.run_context(event.get("settings", {}), rules)
        try:
            reply, fallback = td_cli_llm.ask(lambda s, u: td_cli_llm.chat(args, s, u), state["system"], event,
                                             rules["tactics"])
            state["failures"] = 0
            if not prefs.get("reasons", True) and isinstance(reply, dict):
                reply.pop("why", None)  # aus heißt aus, auch wenn das Modell trotzdem eins schickt
        except td_cli_llm.ModelError as error:
            state["failures"] += 1
            show.note("%s, default answer (%d/%d)" % (safe(error, 200), state["failures"],
                                                       td_cli_llm.MAX_SERVER_FAILURES))
            if state["failures"] >= td_cli_llm.MAX_SERVER_FAILURES:
                show.note("the model did not answer %d times in a row, run stopped" % state["failures"])
                return None
            reply, fallback = td_cli_llm.default(event), True
        return reply, fallback

    return decide, args


def run_direct(screen, rules, player, chosen, prefs):
    """Du oder ein Modell hinter einer OpenAI-kompatiblen Schnittstelle: Die App führt die Runde selbst."""
    show = td_cli_show.Show(stream=sys.stdout, show="always", motion=prefs.get("motion", True),
                             layout=prefs.get("decisions", "lines"))
    show.model = player["label"]
    screen.clear()
    show.logo(rules.get("version", ""), player["label"])
    try:
        # Der ganze Lauf in einem Tastenblock: kein Echo zwischen den Zeilen, keine verlorenen Tasten
        with Keys(on_stop=td_cli_mcp.kill_live) as keys:
            if player["kind"] == "human":
                decide, args = human_decide(show, keys), None
            else:
                decide, args = api_decide(player, show, rules, prefs)
            end = td_cli_llm.run_game(options_of(chosen), decide, show, td_cli_llm.names(rules), player["label"],
                                      think=player["kind"] != "human", usage=args.usage if args else None)
    except KeyboardInterrupt:
        show.think(False)
        show.end_status()
        show.write(show.rgb(ORANGE, "  Run stopped."))
        return None
    except (SystemExit, RuntimeError) as error:
        show.end_status()
        show.write(show.rgb(RED, "  The run stopped: %s" % error))
        return None
    if end is None:
        show.end_status()
        show.write(show.rgb(ORANGE, "  Run stopped, nothing saved."))
        return None
    return end


def mcp_command():
    """So startet die App den MCP-Server: im Paket über td-mcp (kennt die Engine), sonst Python mit diesem Ordner."""
    if os.name == "nt":
        # Kein td-mcp.cmd: Claude Code und Codex (Node, Rust) starten .cmd nicht ohne Shell; die Engine findet der
        # Server selbst über engine.path
        return sys.executable, td_win.PY + [os.path.join(HERE, "td_cli_mcp.py")]
    starter = os.path.join(os.path.dirname(HERE), "td-mcp")
    if os.path.isfile(starter) and os.access(starter, os.X_OK):
        return starter, []
    return sys.executable, ["-I", "-B", os.path.join(HERE, "td_cli_mcp.py")]


def agent_command(kind, log, chosen):
    model = chosen.get("agent_model") or ""
    pick = (["--model", model] if kind == "claude" else ["-m", model]) if model else []
    command, base = mcp_command()
    server_args = base + ["--no-share", "--log=" + log, "--settings=" + json.dumps(
        {key: chosen[key] for key in td_cli_llm.SETTINGS if chosen.get(key) is not None})]
    env = {key: os.environ[key] for key in ("TD_GODOT", "TD_REPLAYS", "TD_PROJECT") if os.environ.get(key)}
    if kind == "claude":
        server = {"command": command, "args": server_args}
        if env:
            server["env"] = env
        config = json.dumps({"mcpServers": {"token-defenders": server}})
        return ["claude"] + pick + ["-p", AGENT_ASK, "--mcp-config", config, "--strict-mcp-config",
                "--allowedTools", "mcp__token-defenders", "--output-format", "stream-json", "--verbose"]
    pieces = ["-c", "mcp_servers.token-defenders.command=" + json.dumps(command),
              "-c", "mcp_servers.token-defenders.args=" + json.dumps(server_args),
              "-c", 'mcp_servers.token-defenders.default_tools_approval_mode="approve"']
    for key, value in env.items():
        pieces += ["-c", "mcp_servers.token-defenders.env.%s=%s" % (key, json.dumps(value))]
    return ["codex", "exec", "--skip-git-repo-check", "--json"] + pick + pieces + [AGENT_ASK]


def agent_usage(kind, line, stats):
    """Verbrauch aus der Ausgabe von claude -p (stream-json) oder codex exec --json."""
    try:
        data = json.loads(line)
    except ValueError:
        return
    if not isinstance(data, dict):
        return
    usage = data.get("usage") if isinstance(data.get("usage"), dict) else None
    if kind == "claude" and data.get("type") == "system" and data.get("subtype") == "init":
        # Claude Code nennt beim Start das Modell mit Version, auch hinter einem Kürzel wie haiku
        if isinstance(data.get("model"), str):
            stats["resolved_model"] = safe(data["model"], 80)
    elif kind == "claude" and data.get("type") == "result":
        if usage:
            stats["tokens_in"] = sum(v for k, v in usage.items() if k.endswith("input_tokens") and isinstance(v, int))
            stats["tokens_out"] = usage.get("output_tokens", 0) if isinstance(usage.get("output_tokens"), int) else 0
        if isinstance(data.get("total_cost_usd"), (int, float)):
            stats["cost"] = float(data["total_cost_usd"])
        stats["agent_error"] = data.get("is_error") and safe(data.get("result", ""), 300)
    elif kind == "codex" and data.get("type") in ("error", "turn.failed"):
        error = data.get("error")
        message = data.get("message") or (error.get("message") if isinstance(error, dict) else error)
        stats["agent_error"] = safe(message or "failed", 300)
    elif kind == "codex" and data.get("type") in ("turn.completed", "token_count") and usage:
        for mine, theirs in (("tokens_in", "input_tokens"), ("tokens_out", "output_tokens")):
            if isinstance(usage.get(theirs), int):
                stats[mine] = stats.get(mine, 0) + usage[theirs]


def agent_model_name(kind, chosen, reported, resolved=""):
    """Modellname mit Version für Anzeige und Teilen („Claude Haiku 5.5“, „GPT-6.3-Astra“): was Claude Code beim
    Start meldet (auch hinter dem Kürzel haiku), sonst das in td gewählte Modell, ohne Wahl bei Codex das aus seiner
    config.toml, zuletzt was das Modell beim Start selbst nennt (Test unter macOS 18.12.2026: Codex mit gpt-6-luna
    nannte sich „GPT-6“, und so wäre der Lauf auf die Bestenliste gegangen)."""
    name = model_label(kind, resolved) if resolved and kind == "claude" else ""
    if name:
        return name
    if chosen.get("agent_model"):
        return model_label(kind, chosen["agent_model"]) or safe(chosen["agent_model"], 40)
    if kind == "codex":
        default = codex_default()
        if default:
            return model_label(kind, default) or default
    return claude_label(reported) or safe(str(reported or ""), 40)


def new_group():
    """Popen-Argumente für eine eigene Prozessgruppe (Agent samt MCP-Server und Godot lassen sich zusammen beenden)."""
    if os.name == "nt":
        return {"creationflags": subprocess.CREATE_NEW_PROCESS_GROUP}
    return {"start_new_session": True}


def end_group(proc, force=False):
    """Agent samt Kindern beenden: unter macOS/Linux die Prozessgruppe (SIGTERM, mit force SIGKILL), unter Windows
    der Prozessbaum mit taskkill (Konsolenprogramme lassen sich dort nur hart beenden)."""
    if os.name == "nt":
        if proc.poll() is None:
            try:
                # Voller Pfad: Windows suchte ein bloßes taskkill auch im aktuellen Ordner (Codex-Review PR #96)
                taskkill = os.path.join(os.environ.get("SystemRoot") or r"C:\Windows", "System32", "taskkill.exe")
                subprocess.run([taskkill, "/PID", str(proc.pid), "/T", "/F"], stdout=subprocess.DEVNULL,
                               stderr=subprocess.DEVNULL, timeout=30)
            except (OSError, subprocess.SubprocessError):
                pass
            if proc.poll() is None:
                try:
                    proc.kill()
                except OSError:
                    pass
        return
    try:
        os.killpg(proc.pid, signal.SIGKILL if force else signal.SIGTERM)
    except (OSError, ProcessLookupError):
        pass


def run_agent(screen, rules, player, chosen, prefs):
    """Claude Code oder Codex ohne ihre Oberfläche: Sie spielen über den MCP-Server, die App liest dessen Protokoll."""
    kind = player["kind"]
    show = td_cli_show.Show(stream=sys.stdout, show="always", motion=prefs.get("motion", True),
                             layout=prefs.get("decisions", "lines"))
    screen.clear()
    show.logo(rules.get("version", ""), player["label"])
    work = tempfile.mkdtemp(prefix="td-app-")
    log = os.path.join(work, "run.log")
    stats = {"asked": 0, "fallbacks": 0, "seconds": 0.0}
    output = []
    command = agent_command(kind, log, chosen)
    if os.name == "nt":
        # CreateProcess findet nur .exe von selbst: claude.exe, codex.cmd (npm) über PATHEXT auflösen
        command[0] = td_win.which(command[0]) or command[0]
        bad = td_win.cmd_safe(command)
        if bad is not None:
            shutil.rmtree(work, ignore_errors=True)
            show.write(show.rgb(RED, "  %s is a .cmd starter, and cmd.exe would change this argument: %s"
                                % (command[0], safe(bad, 200))))
            return None
    # Eigener leerer Ordner: Claude Code und Codex sehen sich beim Start im Arbeitsordner um (td-play, 17.12.2026)
    proc = subprocess.Popen(command, cwd=work, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, **new_group())

    def read_output():
        for raw in proc.stdout:
            line = raw.decode("utf-8", "replace").strip()
            output.append(line)
            del output[:-40]
            agent_usage(kind, line, stats)

    reader = threading.Thread(target=read_output, daemon=True)
    reader.start()
    # Kein Echo getippter Tasten zwischen den Zeilen; Strg-C bricht ab (unter Windows beendet Keys dazu den Agenten)
    silent = Keys(on_stop=lambda: end_group(proc, force=True))
    silent.__enter__()
    show.think(True)
    end, event, asked_at, done, offset = None, None, time.time(), False, 0
    buffer = b""
    try:
        while not done:
            try:
                with open(log, "rb") as source:
                    source.seek(offset)
                    chunk = source.read()
            except FileNotFoundError:
                chunk = b""
            offset += len(chunk)
            buffer += chunk
            *lines, buffer = buffer.split(b"\n")
            for raw in lines:
                try:
                    entry = json.loads(raw.decode("utf-8"))
                except ValueError:
                    continue
                if not isinstance(entry, dict):
                    continue
                k = entry.get("k")
                if k == "event" and isinstance(entry.get("event"), dict):
                    event = entry["event"]
                    show.think(False)
                    if event.get("type") == "start":
                        name = agent_model_name(kind, chosen, entry.get("model"), stats.get("resolved_model"))
                        if name:
                            show.model = name
                            player["model_name"] = name
                        show.start(event, td_cli_llm.names(rules))
                    else:
                        show.update(event)
                    asked_at = entry.get("ts", time.time())
                    show.think(True)
                elif k == "answer" and event is not None:
                    show.think(False)
                    answer = entry.get("answer") if isinstance(entry.get("answer"), dict) else {}
                    if td_cli_llm.check(answer, event, rules["tactics"]):
                        # Das Protokoll kommt vor Godots Prüfung: Ungültiges zeichnen wir nicht, das Modell bekommt
                        # vom Spiel den Fehler und antwortet neu (Codex-Review 17.12.2026)
                        answer = {}
                    why = safe(entry.get("why", ""), 300) if prefs.get("reasons", True) else ""
                    seconds = max(0.0, float(entry.get("ts", time.time())) - float(asked_at))
                    stats["asked"] += 1
                    stats["seconds"] += seconds
                    if event.get("type") == "levelup" and ("pick" in answer or answer.get("reroll")):
                        show.levelup(event, answer, seconds, why)
                    elif event.get("type") == "status":
                        show.checkin(event, answer, why)
                    elif isinstance(answer.get("tactics"), dict) and answer["tactics"]:
                        show.tactics(answer["tactics"], why)
                    show.think(True)
                elif k == "end" and isinstance(entry.get("end"), dict):
                    end = entry["end"]
                    done = True
                    break
                elif k == "error":
                    show.think(False)
                    show.note("the run stopped: %s" % safe(entry.get("error", ""), 200))
            if proc.poll() is not None and not chunk:
                done = True
            time.sleep(0.1)
    except KeyboardInterrupt:
        show.think(False)
        show.end_status()
        show.write(show.rgb(ORANGE, "  Run stopped."))
        end = None
    finally:
        silent.__exit__()
        show.think(False)
        if end is not None:
            # Nach dem Ende schreibt das Programm noch seine Abschlusszeile mit Tokens und Kosten: kurz darauf warten
            # statt sie abzuschneiden; Strg-C kürzt nur das Warten, aufgeräumt wird trotzdem (Codex-Review 17.12.2026)
            try:
                proc.wait(timeout=AGENT_GRACE)
            except (subprocess.TimeoutExpired, KeyboardInterrupt):
                pass
        end_group(proc)
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            end_group(proc, force=True)
            proc.wait()
        reader.join(timeout=2)
        shutil.rmtree(work, ignore_errors=True)
    if end is None:
        show.end_status()
        if stats.get("agent_error"):
            # Die eigene Meldung des Programms (etwa „Not logged in“) statt roher Zeilen
            show.write(show.rgb(RED, "  %s stopped: %s" % (player["label"], stats["agent_error"])))
        elif output and not stats.get("asked"):
            show.write(show.rgb(RED, "  %s stopped before the run began. Last output:" % player["label"]))
            for line in output[-6:]:
                show.write("  " + show.rgb(GREY, safe(line, 200)))
        else:
            show.write(show.rgb(ORANGE, "  %s stopped before the end of the run, nothing saved." % player["label"]))
        return None
    end["model"] = show.model
    end["stats"] = {**stats, "seconds": round(stats["seconds"], 1)}
    show.end(end)
    return end


def play(screen, rules, prefs):
    player = choose_player(screen)
    if player is None:
        return
    chosen = setup(screen, rules, player, prefs)
    if chosen is None:
        return
    save_json(SETTINGS_FILE, prefs)
    if player["kind"] in ("claude", "codex"):
        end = run_agent(screen, rules, player, chosen, prefs)
    else:
        end = run_direct(screen, rules, player, chosen, prefs)
    if end and end.get("replay_path") and not end.get("aborted"):
        hint = player.get("model_name") or (player.get("model") if player["kind"] == "api" else "")
        # Name von einem fremden Server: ohne Steuerzeichen, bevor er im Terminal steht (Codex-Review 17.12.2026)
        hint = safe(str(hint or ""), 40)
        if player["kind"] == "human":
            hint = "human"
        try:
            td_cli_share.interactive(end["replay_path"], model_hint=hint, hint_first=True)
        except (KeyboardInterrupt, EOFError):
            print("")
    screen.pause("press any key for the menu")


# Bestenliste, Replays, Einstellungen -----------------------------------------------------------------------------------

def leaderboard(screen):
    screen.header("AI leaderboard")
    print("  " + screen.color(GREY, "loading %s ..." % td_cli_share.LEADERBOARD))
    data = fetch_json(LEADERBOARD_JSON, timeout=10)
    screen.header("AI leaderboard")
    runs = data.get("runs") if isinstance(data, dict) else None
    if not isinstance(runs, list):
        print("  " + screen.color(RED, "Could not load the leaderboard."))
        screen.pause()
        return
    print("  " + screen.color(WHITE, "AI leaderboard · %s" % safe(data.get("map", ""), 30), bold=True))
    print("")
    print("  " + screen.color(GREY, "%4s  %-16s  %-28s  %7s  %-9s  %s" % ("#", "nickname", "model", "score", "clock", "")))
    for run in runs[:25]:
        if not isinstance(run, dict):
            continue
        mark = screen.color(GREEN, "verified") if run.get("verified") else screen.color(GREY, "unverified")
        score = run.get("score") if isinstance(run.get("score"), int) else 0
        line = "%4s  %-16s  %-28s  %7s  %-9s  " % (safe(run.get("rank", ""), 4), safe(run.get("nickname", ""), 16),
                                                   safe(run.get("model", ""), 28), "{:,}".format(score),
                                                   safe(run.get("clock", ""), 9))
        print("  " + (screen.color(GOLD, line) if run.get("won") else line) + mark)
    print("")
    print("  " + screen.color(GREY, "Every run with its replay: %s" % td_cli_share.LEADERBOARD))
    screen.pause()


def replay_files():
    folder = td_cli_mcp.REPLAYS
    try:
        names = [n for n in os.listdir(folder) if n.startswith("run-") and n.endswith(".json")
                 and not n.endswith(".share.json")]
    except OSError:
        return []
    paths = [os.path.join(folder, n) for n in names]
    return sorted(paths, key=lambda p: os.path.getmtime(p), reverse=True)[:40]


def replay_line(path):
    """Ein Eintrag der Replay-Liste; was nicht passt (kaputte Datei, Felder mit falschem Typ), steht als unlesbar da
    statt die App zu beenden (Codex-Review 17.12.2026)."""
    try:
        replay = td_cli_share.load(path)
        result, setting = replay["result"], replay["settings"]
        hero, place = setting["hero"], setting["map"]
        if not all(isinstance(value, str) for value in (hero, place)):
            raise ValueError("hero and map must be text")
        td_cli_share.summary(replay)  # was später Teilen und Prüfen lesen, muss hier schon gehen (Codex-Review)
        when = time.strftime("%d.%m. %H:%M", time.localtime(os.path.getmtime(path)))
        hero = td_cli_mcp.NAMES.get(("hero", hero), hero)
        place = td_cli_mcp.NAMES.get(("map", place), place)
        score = result.get("score")
        text = "%s  %-18s %-9s %-6s %s" % (when, safe(place, 18), safe(hero, 9), "won" if result.get("won") else "lost",
                                           ("score " + "{:,}".format(score)) if isinstance(score, int) else "no score")
        return text, "shared" if td_cli_share.shared(path) else "", True
    except Exception:  # noqa: BLE001 – kaputte Datei: als solche zeigen
        return safe(os.path.basename(path), 60), "unreadable", False


def replays(screen):
    while True:
        paths = replay_files()
        if not paths:
            screen.header("replays")
            print("  " + screen.color(GREY, "No replays yet in %s." % td_cli_mcp.REPLAYS))
            screen.pause()
            return
        items = [replay_line(path) for path in paths]
        if not any(ok for _text, _extra, ok in items):
            # Nur unlesbare: sagen statt kommentarlos zurück (das Menü ohne wählbaren Eintrag kehrt sofort zurück)
            screen.header("replays")
            print("  " + screen.color(GREY, "%d replay file(s) in %s, none readable." % (len(paths),
                                                                                        td_cli_mcp.REPLAYS)))
            screen.pause()
            return
        pick = screen.menu("Your replays", items, subtitle="replays")
        if pick is None:
            return
        replay_actions(screen, paths[pick])


def replay_actions(screen, path):
    known = td_cli_share.shared(path)
    items = [("Share on the AI leaderboard" if not known else "Open the shared page", "", True),
             ("Check the replay (plays it again)", "about a minute", True)]
    if known:
        items.append(("Delete it from the leaderboard", "", True))
    pick = screen.menu(os.path.basename(path), items, subtitle="replays")
    if pick is None:
        return
    screen.header("replays")
    if pick == 0 and not known:
        try:
            td_cli_share.interactive(path, hint_first=True)
        except (KeyboardInterrupt, EOFError):
            print("")
    elif pick == 0:
        print("  " + safe(known.get("url", ""), 200))
    elif pick == 1:
        print("  " + screen.color(GREY, "Playing the replay again ..."))
        try:
            verdict = td_cli_mcp.once(["--verify=%s" % os.path.abspath(path)])
        except RuntimeError as error:
            verdict = {"ok": False, "reason": str(error)}
        if verdict.get("ok"):
            result = verdict.get("result", {})
            print("  " + screen.color(GREEN, "✓ The replay ends exactly like the recording (score %s)." % (
                "{:,}".format(result["score"]) if isinstance(result.get("score"), int) else "none")))
        else:
            print("  " + screen.color(RED, "✗ %s" % safe(verdict.get("reason", "does not match"), 200)))
    elif pick == 2:
        sure = screen.menu("Delete %s from the leaderboard?" % known.get("id", ""), [("Keep it", "", True),
                                                                                     ("Delete", "", True)])
        screen.header("replays")
        if sure == 1:
            try:
                td_cli_share.delete(known.get("id"))
                print("  " + screen.color(GREEN, "Deleted from the leaderboard."))
            except td_cli_share.ShareError as error:
                print("  " + screen.color(RED, "Not deleted: %s" % error))
    screen.pause()


def preferences(screen, rules, prefs):
    while True:
        checkin = prefs.get("checkin", rules["defaults"]["checkin"])
        items = [("Animation", "on" if prefs.get("motion", True) else "off", True),
                 ("Reasons from the model", "on" if prefs.get("reasons", True) else "off", True),
                 ("Decisions", "one line each" if prefs.get("decisions", "lines") == "lines" else "as cards", True),
                 ("Check-in every", "%s game seconds%s" % (checkin, " (none)" if checkin == 0 else ""), True),
                 ("Replays folder", td_cli_mcp.REPLAYS, False),
                 ("Your models", MODELS_FILE, False)]
        pick = screen.menu("Settings", items, subtitle="settings", hint="enter: change · esc back")
        if pick is None:
            save_json(SETTINGS_FILE, prefs)
            return
        if pick == 0:
            prefs["motion"] = not prefs.get("motion", True)
        elif pick == 1:
            prefs["reasons"] = not prefs.get("reasons", True)
        elif pick == 2:
            prefs["decisions"] = "cards" if prefs.get("decisions", "lines") == "lines" else "lines"
        elif pick == 3:
            steps = [30, 60, 120, 240, 0]
            prefs["checkin"] = steps[(steps.index(checkin) + 1) % len(steps)] if checkin in steps else 60


def absolute_paths(env=os.environ, cwd=None):
    """Relative Pfade in TD_REPLAYS, TD_PROJECT und TD_GODOT gelten ab dem Ordner, in dem td gestartet wurde; Claude
    Code und Codex laufen in einem leeren Ordner, den die App danach löscht (samt Replay darin; Codex-Review
    17.12.2026). TD_GODOT ohne Schrägstrich ist ein Befehl im PATH und bleibt."""
    cwd = cwd or os.getcwd()
    for key in ("TD_REPLAYS", "TD_PROJECT", "TD_GODOT"):
        value = env.get(key)
        if not value or os.path.isabs(value) or (key == "TD_GODOT" and os.sep not in value):
            continue
        env[key] = os.path.normpath(os.path.join(cwd, os.path.expanduser(value)))
    # td_cli_mcp und td_cli_share lasen die Pfade schon beim Import: dieselben auch hier, sonst suchte die Replay-Liste
    # woanders als der Agent speichert (Codex-Review 17.12.2026)
    if env is os.environ:
        for module in (td_cli_mcp, td_cli_share):
            if env.get("TD_REPLAYS"):
                module.REPLAYS = env["TD_REPLAYS"]
        if env.get("TD_PROJECT"):
            td_cli_mcp.PROJECT = env["TD_PROJECT"]
        if env.get("TD_GODOT"):
            td_cli_mcp.GODOT = env["TD_GODOT"]


def main():
    global CONSOLE
    if not sys.stdin.isatty() or not sys.stdout.isatty():
        raise SystemExit("td needs a terminal. Without one: td-cli (JSON lines) or td-play.")
    if os.name == "nt":
        CONSOLE = WinConsole()
        with CONSOLE, td_win.KeepTitle():
            return app()
    return app()


def app():
    absolute_paths()
    show = td_cli_show.Show(stream=sys.stdout, show="always")
    print(show.rgb(GREY, "Loading Token Defenders ..."))
    try:
        rules = td_cli_mcp.once(["--info"])
    except (RuntimeError, OSError) as error:
        raise SystemExit("Could not start Token Defenders (%s). Is Godot 4.7.2 installed (TD_GODOT)?" % error)
    problem = td_cli_llm.rules_problem(rules)
    if problem:
        raise SystemExit("Token Defenders sent unusable rules (%s); is the package complete?" % problem)
    td_cli_mcp.remember_names(rules)
    prefs = settings()
    screen = Screen(show, rules.get("version", ""))
    entries = [("Play a run", "", True), ("Models", "", True), ("AI leaderboard", "", True), ("Replays", "", True),
               ("Settings", "", True), ("Quit", "", True)]
    last = 0
    try:
        while True:
            pick = screen.menu("", entries, start=last, hint="↑↓ move · enter pick · q quit")
            if pick is None or pick == 5:
                break
            last = pick
            [lambda: play(screen, rules, prefs), lambda: manage_models(screen), lambda: leaderboard(screen),
             lambda: replays(screen), lambda: preferences(screen, rules, prefs)][pick]()
    except KeyboardInterrupt:
        pass
    finally:
        sys.stdout.write("\x1b[?25h\n")
        sys.stdout.flush()


if __name__ == "__main__":
    main()
