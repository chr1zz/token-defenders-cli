"""Anzeige der Token Defenders CLI im Terminal (docs/token-defenders-cli.md): Pixel-Logo, Statuszeile mit Bürouhr,
Leben und einem Drehzeichen, solange das Modell denkt, Aufstiegskarten als Kästen, Endbild.

Nur für Menschen am Terminal: schreibt auf stderr und nur, wenn dort ein Terminal hängt (oder show="always"). Die
JSON-Zeilen für Modelle und das Ergebnis auf stdout bleiben unberührt. Nur Standardbibliothek; NO_COLOR schaltet Farben
ab, motion=False die Bewegung (Aufbau des Logos, Drehzeichen).
"""

import os
import re
import shutil
import sys
import textwrap
import threading
import time
import unicodedata

# 5 Zeilen je Zeichen, „#“ gesetzt. Gezeichnet mit Halbblöcken: ein Pixel ist eine Spalte breit und eine halbe Zeile
# hoch, also etwa quadratisch wie die Pixelgrafik des Spiels.
FONT = {
    "A": [" ## ", "#  #", "####", "#  #", "#  #"], "B": ["### ", "#  #", "### ", "#  #", "### "],
    "C": [" ###", "#   ", "#   ", "#   ", " ###"], "D": ["### ", "#  #", "#  #", "#  #", "### "],
    "E": ["####", "#   ", "### ", "#   ", "####"], "F": ["####", "#   ", "### ", "#   ", "#   "],
    "G": [" ###", "#   ", "# ##", "#  #", " ###"], "H": ["#  #", "#  #", "####", "#  #", "#  #"],
    "I": ["###", " # ", " # ", " # ", "###"], "J": ["  ##", "   #", "   #", "#  #", " ## "],
    "K": ["#  #", "# # ", "##  ", "# # ", "#  #"], "L": ["#   ", "#   ", "#   ", "#   ", "####"],
    "M": ["#   #", "## ##", "# # #", "#   #", "#   #"], "N": ["#   #", "##  #", "# # #", "#  ##", "#   #"],
    "O": [" ## ", "#  #", "#  #", "#  #", " ## "], "P": ["### ", "#  #", "### ", "#   ", "#   "],
    "Q": [" ## ", "#  #", "#  #", "# # ", " # #"], "R": ["### ", "#  #", "### ", "# # ", "#  #"],
    "S": [" ###", "#   ", " ## ", "   #", "### "], "T": ["#####", "  #  ", "  #  ", "  #  ", "  #  "],
    "U": ["#  #", "#  #", "#  #", "#  #", " ## "], "V": ["#   #", "#   #", "#   #", " # # ", "  #  "],
    "W": ["#   #", "#   #", "# # #", "## ##", "#   #"], "X": ["#  #", "#  #", " ## ", "#  #", "#  #"],
    "Y": ["#   #", " # # ", "  #  ", "  #  ", "  #  "], "Z": ["####", "   #", " ## ", "#   ", "####"],
    "!": ["#", "#", "#", " ", "#"], " ": ["  ", "  ", "  ", "  ", "  "], "-": ["   ", "   ", "###", "   ", "   "],
}

GOLD = (255, 205, 60)
ORANGE = (255, 120, 40)
RED = (235, 70, 70)
GREEN = (110, 220, 120)
GREY = (140, 140, 150)
GUTTER = 22  # Breite der linken Spalte in der Zeilenansicht: „Lv 13  10:30 AM  2.0s “
CYAN = (110, 200, 230)
SPIN = "▖▘▝▗"
DAY = 900.0  # 9 bis 17 Uhr in Spielsekunden
# Kennungen der Regeln sind deutsch, die Anzeige englisch wie die README
WORDS = {"niedrig": "low", "mittel": "medium", "hoch": "high", "max": "max", "ohne": "none", "halb": "half",
         "voll": "full"}


def pixel_rows(text):
    rows = [""] * 5
    for ch in text.upper():
        glyph = FONT.get(ch, FONT[" "])
        for r in range(5):
            rows[r] += glyph[r] + " "
    return [row[:-1] for row in rows]


def half_blocks(rows):
    """5 Pixelzeilen zu 3 Terminalzeilen aus ▀ ▄ █."""
    rows = rows + [" " * len(rows[0])]
    return ["".join("█" if a == "#" and b == "#" else "▀" if a == "#" else "▄" if b == "#" else " "
                    for a, b in zip(rows[r], rows[r + 1])) for r in range(0, 6, 2)]


ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def char_width(ch):
    """Spalten eines Zeichens im Terminal: breite ostasiatische Zeichen zwei, kombinierende null."""
    if unicodedata.combining(ch):
        return 0
    return 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1


# Leerzeichen innerhalb eines Namens (Coffee Mug, Expert Report 8★): flow bricht dort nicht um und schreibt ein normales
# Leerzeichen (Test unter macOS 18.12.2026: Namen standen sonst halb am Zeilenende)
GLUE = "\u00a0"


def glued(text):
    return str(text).replace(" ", GLUE)


def visible_width(text):
    return sum(char_width(ch) for ch in ANSI.sub("", text))


def number(n):
    return "{:,}".format(int(n))


def usage_text(stats):
    """Verbrauch eines Laufs für das Endbild: Tokens (OpenAI-Schnittstelle, Claude Code, Codex) und Kosten, soweit
    bekannt; sonst leer."""
    parts = []
    if stats.get("tokens_in") or stats.get("tokens_out"):
        parts.append("tokens in %s · out %s" % (number(stats.get("tokens_in", 0)), number(stats.get("tokens_out", 0))))
    if stats.get("cost") is not None:
        parts.append("$%.2f" % stats["cost"])
    return " · ".join(parts)


# Steuer- und Richtungszeichen: Text von außen (Modelle, Server) kommt nur ohne sie ins Terminal
CONTROL = re.compile(r"[\x00-\x1f\x7f-\x9f​-‏‪-‮⁦-⁩]")


def enable_vt(stream):
    """Windows-Konsole: Farben und Cursorbefehle einschalten (ENABLE_VIRTUAL_TERMINAL_PROCESSING; Windows Terminal und
    conhost ab Windows 10 können es, Python schaltet es nicht selbst ein). True, wenn sie gehen; außerhalb von Windows
    immer True."""
    if os.name != "nt":
        return True
    try:
        import ctypes
        import msvcrt
        handle = msvcrt.get_osfhandle(stream.fileno())
        kernel = ctypes.windll.kernel32
        mode = ctypes.c_ulong()
        if not kernel.GetConsoleMode(handle, ctypes.byref(mode)):
            return False
        return bool(mode.value & 0x0004) or bool(kernel.SetConsoleMode(handle, mode.value | 0x0004))
    except (OSError, ValueError, AttributeError):
        return False


# Terminals, die klickbare Links mit eigenem Text zeigen (OSC 8); andere zeigen die Adresse selbst, die die meisten
# beim Klicken erkennen. FORCE_HYPERLINK=1/0 übersteuert (Brauch anderer Werkzeuge). Terminal.app fehlt mit Absicht:
# es übergeht OSC 8, der Text bliebe ohne Link.
LINK_PROGRAMS = ("iTerm.app", "WezTerm", "vscode", "ghostty", "Hyper", "Tabby", "rio", "zed")


def hyperlinks(stream):
    force = os.environ.get("FORCE_HYPERLINK")
    if force is not None:
        return force.strip() not in ("", "0", "false")
    try:
        tty = stream.isatty()
    except (AttributeError, ValueError):
        tty = False
    if not tty or os.environ.get("TERM") == "dumb" or os.environ.get("TERM_PROGRAM") == "tmux":
        return False
    if os.environ.get("WT_SESSION"):  # Windows Terminal; die alte Konsole kann es nicht
        return True
    if os.environ.get("TERM_PROGRAM") in LINK_PROGRAMS or os.environ.get("KITTY_WINDOW_ID") \
            or os.environ.get("KONSOLE_VERSION") or os.environ.get("WEZTERM_EXECUTABLE"):
        return True
    vte = os.environ.get("VTE_VERSION", "")
    if vte.isdigit() and int(vte) >= 5000:  # GNOME-Terminal und andere VTE-Terminals
        return True
    return any(name in os.environ.get("TERM", "") for name in ("kitty", "ghostty", "wezterm", "alacritty", "foot"))


def link(url, text):
    """Klickbarer Text (OSC 8, nur wenn hyperlinks() das Terminal kennt)."""
    return "\x1b]8;;%s\x1b\\%s\x1b]8;;\x1b\\" % (url, text)


class Show:
    def __init__(self, stream=None, show="auto", motion=True, layout="cards"):
        self.out = stream or sys.stderr
        # "cards": Karten nebeneinander; "lines": jede Entscheidung eine Zeile (td, Wunsch chrizz 17.12.2026)
        self.layout = layout
        tty = self.out.isatty()
        vt = enable_vt(self.out) if tty else True  # ohne VT (sehr alte Windows-Konsole) keine Farben und Bewegung
        self.on = show == "always" or (show == "auto" and tty)
        self.color = self.on and vt and "NO_COLOR" not in os.environ
        # Windows Terminal setzt kein COLORTERM, kann aber 24 Bit (WT_SESSION ist dort immer gesetzt)
        self.true = os.environ.get("COLORTERM", "") in ("truecolor", "24bit") or bool(os.environ.get("WT_SESSION"))
        self.motion = motion and self.on and tty and vt
        self.width = max(60, min(140, shutil.get_terminal_size((100, 30)).columns))
        self.lock = threading.Lock()
        self.state = None
        self.model = ""
        self.thinking = None
        self.spin = 0
        self.timer = None
        self.status_shown = False
        self.gear = None  # Waffen beim letzten Ereignis: Entwicklungen und Fusionen dazwischen als eigene Zeile

    # Farben ---------------------------------------------------------------------------------------------------------

    def rgb(self, color, text, bold=False, dim=False):
        if not self.color or not text:
            return text
        r, g, b = color
        if self.true:
            code = "38;2;%d;%d;%d" % (r, g, b)
        else:
            code = "38;5;%d" % (16 + 36 * round(r / 255 * 5) + 6 * round(g / 255 * 5) + round(b / 255 * 5))
        return "\x1b[%s%s%sm%s\x1b[0m" % ("1;" if bold else "", "2;" if dim else "", code, text)

    def blend(self, a, b, f):
        return tuple(round(a[k] + (b[k] - a[k]) * f) for k in range(3))

    def gradient(self, line, a, b):
        if not self.color:
            return line
        n = max(1, len(line) - 1)
        return "".join(self.rgb(self.blend(a, b, k / n), ch) if ch != " " else " " for k, ch in enumerate(line))

    # Ausgabe --------------------------------------------------------------------------------------------------------

    def _put(self, text):
        self.out.write(text)
        self.out.flush()

    def _clear_status(self):
        if self.status_shown:
            self._put("\r\x1b[K")
            self.status_shown = False

    def _draw_status(self):
        if self.state is None:
            return
        self._put("\r\x1b[K" + self.status_line())
        self.status_shown = True

    def write(self, text=""):
        """Zeilen über der Statuszeile ausgeben."""
        if not self.on:
            return
        with self.lock:
            self._clear_status()
            self._put(text + "\n")
            self._draw_status()

    # Teile ----------------------------------------------------------------------------------------------------------

    def big(self, text, a, b, reveal=True):
        lines = half_blocks(pixel_rows(text))
        if len(lines[0]) > self.width - 2:
            return False
        lines = ["  " + line for line in lines]
        with self.lock:
            self._clear_status()
            if reveal and self.motion:
                full = len(lines[0])
                for step in range(4, full + 8, 6):
                    self._put("\n".join(self.gradient(line[:step], a, b) + "\x1b[K" for line in lines) + "\n")
                    time.sleep(0.025)
                    self._put("\x1b[%dA" % len(lines))
            self._put("\n".join(self.gradient(line, a, b) + "\x1b[K" for line in lines) + "\n")
        return True

    def logo(self, version, model):
        if not self.on:
            return
        self.model = model
        self.write()
        if not self.big("Token Defenders", GOLD, ORANGE):
            self.big("Token", GOLD, ORANGE)
            self.big("Defenders", GOLD, ORANGE)
        self.write("  " + self.rgb(GREY, "CLI %s · survive the office day · coached by " % version)
                   + self.rgb(CYAN, model, bold=True))
        self.write()

    def title(self):
        """Fenstertitel: Unter Windows setzt Godots Konsolenstarter bei jedem Start „Godot Engine (Console)“ (VM,
        18.12.2026); danach wieder unser Name. Nur dort, nur am Terminal."""
        if os.name == "nt" and self.on and self.out.isatty():
            with self.lock:
                self.out.write("\x1b]0;Token Defenders\x07")
                self.out.flush()

    def start(self, event, names):
        self.title()
        settings = event.get("settings", {})
        parts = [names.get(("map", settings.get("map")), settings.get("map")),
                 names.get(("hero", settings.get("hero")), settings.get("hero")),
                 "effort %s" % WORDS.get(settings.get("effort"), settings.get("effort")),
                 "seed %s" % settings.get("seed"),
                 "training %s" % WORDS.get(settings.get("training"), settings.get("training"))]
        self.write(self.rgb(GOLD, "▶ ", bold=True) + self.rgb((230, 230, 230), " · ".join(str(p) for p in parts), bold=True))
        self.update(event)

    def bar(self, part, cells, color, empty=(60, 60, 70)):
        part = max(0.0, min(1.0, part))
        full = int(round(part * cells))
        return self.rgb(color, "█" * full) + self.rgb(empty, "░" * (cells - full))

    def status_line(self):
        e = self.state
        t = float(e.get("t", 0.0))
        day = self.bar(t / DAY, 16, GOLD if t <= DAY else ORANGE)
        hp, top = e.get("hp", 0), max(1, e.get("max_hp", 1))
        share = hp / top
        hp_color = GREEN if share > 0.5 else (GOLD if share > 0.25 else RED)
        width = self.columns() - 1  # nie bis in die letzte Spalte: manche Terminals brechen dort schon um
        # Nur ganze Teile: was nicht passt, fällt weg (Test unter macOS 18.12.2026: bei 60 Spalten stand „Lv 2“ statt 28)
        line = "%s 9▕%s▏17" % (self.rgb((230, 230, 230), "%-8s" % e.get("clock", ""), bold=True), day)
        for part in ("HP %s %s" % (self.bar(share, 10, hp_color), self.rgb(hp_color, "%d/%d" % (hp, top))),
                     "Lv %s" % self.rgb(GOLD, str(e.get("level", 0)), bold=True),
                     "kills %s" % self.rgb((230, 230, 230), number(e.get("kills", 0)))):
            if visible_width(line) + 2 + visible_width(part) <= width:
                line += "  " + part
        if self.thinking is not None:
            # Lang, kürzer, nur Zeit, nur Drehzeichen: das Längste, das noch passt
            spin = SPIN[self.spin % len(SPIN)] if self.motion else "…"
            seconds = "%.1fs" % (time.time() - self.thinking)
            for text in ("%s %s thinking %s" % (spin, self.model, seconds), "%s %s %s" % (spin, self.model, seconds),
                         "%s %s" % (spin, seconds), spin):
                if visible_width(line) + 2 + visible_width(text) <= width:
                    line += "  " + self.rgb(CYAN, text)
                    break
        return self.cut(line, width)

    def columns(self):
        """Spalten des Terminals, in das die Anzeige schreibt (stderr, nicht stdout); COLUMNS geht vor."""
        try:
            return max(1, int(os.environ["COLUMNS"]))
        except (KeyError, ValueError):
            pass
        try:
            return os.get_terminal_size(self.out.fileno()).columns
        except (AttributeError, OSError, ValueError):
            return shutil.get_terminal_size((100, 30)).columns

    def cut(self, line, width):
        """Kürzt auf width sichtbare Spalten; Farbcodes zählen nicht und bleiben heil, am Ende wird zurückgesetzt."""
        if visible_width(line) <= width:
            return line
        out, used, k = [], 0, 0
        while k < len(line):
            match = ANSI.match(line, k)
            if match:
                out.append(match.group())
                k = match.end()
                continue
            wide = char_width(line[k])
            if used + wide > width:
                break
            out.append(line[k])
            used += wide
            k += 1
        return "".join(out) + ("\x1b[0m" if self.color else "")

    def update(self, event):
        if not self.on:
            return
        self.state = event
        self.changes(event)
        with self.lock:
            self._draw_status()

    def changes(self, event):
        """Entwicklungen und Fusionen seit dem letzten Ereignis (sie kommen aus Koffern, nicht von Karten)."""
        weapons = [w for w in event.get("weapons") or [] if isinstance(w, dict)]
        before = self.gear
        self.gear = {(w.get("id"), bool(w.get("fusion"))): bool(w.get("evolved")) for w in weapons}
        if before is None:
            return
        for w in weapons:
            key = (w.get("id"), bool(w.get("fusion")))
            if w.get("fusion") and key not in before:
                self.write(self.rgb(GOLD, "  ✦ fusion ", bold=True) + self.rgb((230, 230, 230), str(w.get("name", ""))))
            elif w.get("evolved") and not before.get(key, False):
                self.write(self.rgb(GOLD, "  ✦ evolved ", bold=True) + self.rgb((230, 230, 230), str(w.get("name", ""))))

    def note(self, text):
        """Hinweis wie ein Serverfehler: in der Anzeige, sonst auf stderr."""
        if self.on:
            self.write(self.rgb(ORANGE, "  ! " + text))
        else:
            print(text, file=sys.stderr)

    def why(self, text):
        if text and self.on and self.layout == "lines":
            line = " ".join(CONTROL.sub("", str(text)).split())
            if len(line) > 600:
                line = line[:599] + "…"
            _lead, cont = self.gutter()
            self.flow([("why:", GREY, False), (line, GREY, False)], indent=2, hang=7, lead=cont,
                      cont=(cont[0] + "     ", cont[1] + 5) if cont else None)
            return
        if text and self.on:
            width = max(20, self.columns() - 10)
            # Text vom Modell: ohne Steuer- und Richtungszeichen, ein ESC darin baute sonst das Terminal um
            # (Codex-Review 17.12.2026)
            line = " ".join(CONTROL.sub("", str(text)).split())
            if len(line) > width:
                line = line[:width - 1] + "…"
            self.write(self.rgb(GREY, "  why: " + line))

    def think(self, busy):
        """Drehzeichen, solange das Modell antwortet."""
        if not self.on:
            return
        if busy:
            self.thinking = time.time()
            if self.motion:
                stop = threading.Event()
                self.timer = stop

                def tick():
                    while not stop.wait(0.12):
                        with self.lock:
                            self.spin += 1
                            self._draw_status()
                threading.Thread(target=tick, daemon=True).start()
        else:
            if self.timer:
                self.timer.set()
                self.timer = None
            self.thinking = None
        with self.lock:
            self._draw_status()

    def card(self, option, width, picked):
        inner = width - 4
        head = "[%d] %s" % (option["i"], option["name"])
        badge = option.get("badge", "")
        text = textwrap.wrap(option.get("text", ""), inner)[:4]
        lines = [head[:inner], badge[:inner]] + text + [""] * (4 - len(text))
        if option.get("hallucinated"):
            lines[1] = (badge + " · hallucinated?")[:inner]
        frame = GOLD if picked else (90, 90, 100)
        label = " ◀ pick " if picked else ""
        top = "╭" + "─" * (width - 2) + "╮"
        bottom = "╰" + label + "─" * (width - 2 - len(label)) + "╯"
        out = [self.rgb(frame, top)]
        for k, line in enumerate(lines):
            pad = line + " " * (inner - len(line))
            if k == 0:
                pad = self.rgb(GOLD if picked else (230, 230, 230), pad, bold=True)
            elif k == 1:
                pad = self.rgb((200, 120, 255) if option.get("hallucinated") else CYAN, pad)
            else:
                pad = self.rgb((200, 200, 200) if picked else GREY, pad)
            out.append(self.rgb(frame, "│ ") + pad + self.rgb(frame, " │"))
        out.append(self.rgb(frame, bottom))
        return out

    def flow(self, segments, indent=2, hang=4, lead=None, cont=None):
        """Segmente (Text, Farbe, fett) als Wörter auf Zeilen der Terminalbreite verteilen, Farben bleiben je Wort;
        Folgezeilen eingerückt. Nichts wird abgeschnitten (Codex-Review 17.12.2026: Kartentexte fehlten sonst).
        lead/cont: fertige Anfänge der ersten und der Folgezeilen (die Spalte mit dem Strich), statt Leerzeichen."""
        width = max(12, self.columns() - 1)
        if lead is not None:
            indent, hang = lead[1], cont[1]
        else:
            hang = min(hang, width // 3)
            indent = min(indent, width // 3)
        words = []
        for text, color, bold in segments:
            for word in str(text).split(" "):
                # Überbreite Wörter (etwa chinesischer Text ohne Leerzeichen) in Stücke, die in eine Folgezeile passen
                piece, used = "", 0
                for ch in word:
                    w = char_width(ch)
                    if used + w > width - hang and piece:
                        words.append((piece, color, bold))
                        piece, used = "", 0
                    piece += ch
                    used += w
                if piece:
                    words.append((piece, color, bold))
        lines, line, used = [], [(lead[0] if lead else " " * indent, None)], indent
        for word, color, bold in words:
            w = visible_width(word)
            if used > indent and used + 1 + w > width:
                if word == "│":  # der Trenner beginnt keine Folgezeile, dort steht schon der Strich der Spalte
                    continue
                lines.append(line)
                line, used = [(cont[0] if cont else " " * hang, None)], hang
            if used > (indent if not lines else hang):
                line.append((" ", (color, bold)))
                used += 1
            line.append((word, (color, bold)))
            used += w
        lines.append(line)
        for parts in lines:
            # Gleich gefärbte Wörter am Stück: ein Farbcode je Lauf statt je Wort
            out, run, style = [], "", None
            for text, st in parts + [("", "end")]:
                if st != style and run:
                    out.append(self.rgb(style[0], run, bold=style[1]) if style and style[0] else run)
                    run = ""
                style = st if st != "end" else style
                run += text.replace(GLUE, " ")
            self.write("".join(out))

    def gutter(self, level="", clock="", seconds=None):
        """Linke Spalte der Zeilenansicht (chrizz 17.12.2026: „geordneter mit pipes“): Stufe, Uhr, Antwortzeit, dann ein
        Strich; Folgezeilen und Gründe stehen hinter demselben Strich. Zu schmal: (None, None), alte Einrückung."""
        if self.columns() - 1 < GUTTER + 30:
            return None, None
        parts = [("Lv %s" % level if level != "" else "", 6, (230, 230, 230), True),
                 (str(clock), 8, (230, 230, 230), False),
                 ("%.1fs" % seconds if seconds is not None else "", 5, GREY, False)]
        text = ""
        for k, (value, room, color, bold) in enumerate(parts):
            gap = " " * max(0, room - visible_width(value))
            value = gap + value if k == len(parts) - 1 else value + gap  # Antwortzeit rechtsbündig
            text += (self.rgb(color, value, bold=bold) if value.strip() else value) + " "
        used = sum(room for _v, room, _c, _b in parts) + len(parts)
        pipe = self.rgb(GREY, "│ ")
        return (text + pipe, used + 2), (" " * used + pipe, used + 2)

    def option_segments(self, option, picked=False):
        """Eine Karte als Segmente: Name, Art (Stufe, Extra, Neu) und Wirkung."""
        out = [(str(option.get("name", "")), GOLD if picked else (230, 230, 230), True)]
        badge = str(option.get("badge", ""))
        if option.get("hallucinated") and "hallucinat" not in badge.lower():
            badge = (badge + " · " if badge else "") + "hallucinated?"
        if badge:
            out.append(("· " + badge, (200, 120, 255) if option.get("hallucinated") else CYAN, False))
        text = " ".join(str(option.get("text", "")).split())
        if text:
            out.append(("· " + text, (200, 200, 200) if picked else GREY, False))
        return out

    def decision_line(self, event, reply, seconds):
        """Aufstieg als eine Zeile (umgebrochen, wenn sie nicht passt): Stufe, Uhr, die Wahl mit Wirkung, dahinter grau
        die anderen Karten."""
        options = event.get("options", [])
        lead, cont = self.gutter(event.get("level", ""), event.get("clock", ""), seconds)
        if lead:
            segs = []
        else:
            segs = [("★", GOLD, True), ("Lv %s · %s" % (event.get("level"), event.get("clock")), (230, 230, 230), True)]
            if seconds is not None:
                segs.append(("(%.1fs)" % seconds, GREY, False))
        if reply.get("reroll"):
            segs.append(("↻ reroll", CYAN, False))
            if lead:
                segs.append(("│", GREY, False))
            segs.append(("✗ " + " · ".join(glued(o.get("name", "")) for o in options), GREY, False))
        else:
            pick = reply.get("pick", 0)
            chosen = [o for o in options if o.get("i") == pick]
            others = [glued(o.get("name", "")) for o in options if o.get("i") != pick]
            segs.append(("▸", GOLD, False))
            segs += self.option_segments(chosen[0], True) if chosen else [("?", GOLD, False)]
            if others:
                if lead:
                    segs.append(("│", GREY, False))
                segs.append(("✗ " + " · ".join(others), GREY, False))
        self.flow(segs, indent=0, hang=4, lead=lead, cont=cont)

    def levelup(self, event, reply, seconds, why=""):
        if not self.on:
            return
        if self.layout == "lines":
            self.decision_line(event, reply, seconds)
            self.why(why)
            if reply.get("tactics") and not reply.get("reroll"):
                self.tactics(reply["tactics"])
            return
        self.offer(event, seconds)
        if reply.get("reroll"):
            self.write(self.rgb(CYAN, "  ↻ reroll"))
            self.why(why)
            return
        self.cards(event.get("options", []), reply.get("pick", 0))
        self.why(why)
        if reply.get("tactics"):
            self.tactics(reply["tactics"])

    def offer(self, event, seconds=None):
        """Überschrift eines Aufstiegs."""
        title = "LEVEL UP · Lv %s · %s" % (event.get("level"), event.get("clock"))
        if event.get("rerolls"):
            title += " · rerolls %d" % event["rerolls"]
        self.write(self.rgb(GOLD, "★ ", bold=True) + self.rgb((230, 230, 230), title, bold=True)
                   + (self.rgb(GREY, "  (%.1fs)" % seconds) if seconds is not None else ""))

    def cards(self, options, pick):
        """Die Karten nebeneinander (oder untereinander, wenn sie nicht passen); pick None: noch keine gewählt."""
        if self.layout == "lines":
            for o in options:
                picked = o["i"] == pick
                self.flow(([("▸", GOLD, False)] if picked else [])
                          + [("[%d]" % o["i"], GOLD if picked else (230, 230, 230), True)]
                          + self.option_segments(o, picked), indent=2 if picked else 4, hang=8)
            return
        n = max(1, len(options))
        width = min(30, (self.width - 2 - (n - 1)) // n)
        if width >= 18:
            cards = [self.card(o, width, o["i"] == pick) for o in options]
            for row in zip(*cards):
                self.write("  " + " ".join(row))
        else:
            for o in options:
                for line in self.card(o, min(self.width - 2, 60), o["i"] == pick):
                    self.write("  " + line)

    def tactics(self, tactics, why=""):
        text = "  ".join("%s %s" % (key, value) for key, value in tactics.items())
        _lead, cont = self.gutter() if self.layout == "lines" else (None, None)
        if cont:
            self.flow([("⚙ tactics", CYAN, False), (text, (230, 230, 230), False)], lead=cont, cont=cont)
        else:
            self.write(self.rgb(CYAN, "  ⚙ tactics ") + self.rgb((230, 230, 230), text))
        self.why(why)

    def checkin(self, event, reply, why=""):
        if not self.on:
            return
        # Umgebrochen wie die Entscheidungen (Test unter macOS 18.12.2026: lief sonst über den Rand, mitten im Wort)
        segs = []
        for w in event.get("weapons", []):
            mark = "★" if w.get("evolved") else ""
            if segs:
                segs.append(("·", GREY, False))
            segs.append((glued("%s %s%s" % (w["name"], w["level"], mark)), GOLD if w.get("evolved") else (230, 230, 230),
                         False))
        lead, cont = self.gutter("", event.get("clock", "")) if self.layout == "lines" else (None, None)
        if not lead:
            pipe = self.rgb(GREY, "│ ")
            lead = (self.rgb(GREY, "  %-8s " % event.get("clock", "")) + pipe, 13)
            cont = (" " * 11 + pipe, 13)
        self.flow(segs, lead=lead, cont=cont)
        if reply.get("tactics"):
            self.tactics(reply["tactics"], why)
        else:
            self.why(why)

    def end_status(self):
        """Statuszeile und Drehzeichen weg (Lauf abgebrochen, ohne Endbild)."""
        if not self.on:
            return
        if self.timer:
            self.timer.set()
        self.thinking = None
        self.state = None
        with self.lock:
            self._clear_status()

    def end(self, end):
        if not self.on:
            return
        result = end.get("result", {})
        won = result.get("won")
        if self.timer:
            self.timer.set()
        self.thinking = None
        self.state = None
        with self.lock:
            self._clear_status()
        self.write()
        if won:
            self.big("Clocked out!", GREEN, GOLD)
        else:
            self.big("Downsized!", RED, ORANGE)
        stats = end.get("stats", {})
        asked = max(1, stats.get("asked", 0))
        rows = []
        if result.get("score") is not None:
            parts = result.get("score_parts") or {}
            rows.append(("score", "%s   clock-out %s · speed %s · efficiency %s · health %s · ×%s" % (
                number(result["score"]), *(number(parts.get(k, 0)) for k in ("clock_out", "speed", "efficiency",
                                                                              "health")), parts.get("factor", 1))))
        rows += [("time", "%s (%ss)" % (result.get("clock"), result.get("time"))), ("level", result.get("level")),
                ("kills", number(result.get("kills", 0))), ("tokens", number(result.get("tokens", 0))),
                ("model", "%s · %d answers · %.1fs each · %d fallbacks" % (
                    end.get("model", self.model), stats.get("asked", 0), stats.get("seconds", 0.0) / asked,
                    stats.get("fallbacks", 0))),
                ("fingerprint", str(result.get("fingerprint", ""))[:16] + "…"),
                ("usage", usage_text(stats)),
                ("replay", end.get("replay_path") or end.get("replay_error", ""))]
        if end.get("aborted"):
            rows.insert(0, ("aborted", end["aborted"]))
        for key, value in rows:
            if value == "":
                continue
            self.write("  " + self.rgb(GREY, "%-12s" % key) + self.rgb((230, 230, 230), str(value), bold=key == "time"))
        self.write()
