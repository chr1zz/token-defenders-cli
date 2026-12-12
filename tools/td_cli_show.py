"""Anzeige der Token Defenders CLI im Terminal (docs/token-defenders-cli.md): Pixel-Logo, Statuszeile mit Bürouhr,
Leben und einem Drehzeichen, solange das Modell denkt, Aufstiegskarten als Kästen, Endbild.

Nur für Menschen am Terminal: schreibt auf stderr und nur, wenn dort ein Terminal hängt (oder show="always"). Die
JSON-Zeilen für Modelle und das Ergebnis auf stdout bleiben unberührt. Nur Standardbibliothek; NO_COLOR schaltet Farben
ab, motion=False die Bewegung (Aufbau des Logos, Drehzeichen).
"""

import os
import shutil
import sys
import textwrap
import threading
import time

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


def number(n):
    return "{:,}".format(int(n))


class Show:
    def __init__(self, stream=None, show="auto", motion=True):
        self.out = stream or sys.stderr
        tty = self.out.isatty()
        self.on = show == "always" or (show == "auto" and tty)
        self.color = self.on and "NO_COLOR" not in os.environ
        self.true = os.environ.get("COLORTERM", "") in ("truecolor", "24bit")
        self.motion = motion and self.on and tty
        self.width = max(60, min(140, shutil.get_terminal_size((100, 30)).columns))
        self.lock = threading.Lock()
        self.state = None
        self.model = ""
        self.thinking = None
        self.spin = 0
        self.timer = None
        self.status_shown = False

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

    def start(self, event, names):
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
        line = "%s 9▕%s▏17  HP %s %s  Lv %s  kills %s" % (
            self.rgb((230, 230, 230), "%-8s" % e.get("clock", ""), bold=True), day, self.bar(share, 10, hp_color),
            self.rgb(hp_color, "%d/%d" % (hp, top)), self.rgb(GOLD, str(e.get("level", 0)), bold=True),
            self.rgb((230, 230, 230), number(e.get("kills", 0))))
        if self.thinking is not None:
            line += "  " + self.rgb(CYAN, "%s %s thinking %.1fs" % (
                SPIN[self.spin % len(SPIN)] if self.motion else "…", self.model, time.time() - self.thinking))
        return line

    def update(self, event):
        if not self.on:
            return
        self.state = event
        with self.lock:
            self._draw_status()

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

    def levelup(self, event, reply, seconds):
        if not self.on:
            return
        options = event.get("options", [])
        title = "LEVEL UP · Lv %s · %s" % (event.get("level"), event.get("clock"))
        if event.get("rerolls"):
            title += " · rerolls %d" % event["rerolls"]
        self.write(self.rgb(GOLD, "★ ", bold=True) + self.rgb((230, 230, 230), title, bold=True)
                   + self.rgb(GREY, "  (%.1fs)" % seconds))
        if reply.get("reroll"):
            self.write(self.rgb(CYAN, "  ↻ reroll"))
            return
        pick = reply.get("pick", 0)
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
        if reply.get("tactics"):
            self.tactics(reply["tactics"])

    def tactics(self, tactics):
        self.write(self.rgb(CYAN, "  ⚙ tactics ") + self.rgb((230, 230, 230), "  ".join(
            "%s %s" % (key, value) for key, value in tactics.items())))

    def checkin(self, event, reply):
        if not self.on:
            return
        gear = []
        for w in event.get("weapons", []):
            mark = "★" if w.get("evolved") else ""
            gear.append(self.rgb(GOLD if w.get("evolved") else (230, 230, 230), "%s %s%s" % (w["name"], w["level"], mark)))
        self.write(self.rgb(GREY, "  %-8s " % event.get("clock", "")) + self.rgb(GREY, "│ ") + " · ".join(gear))
        if reply.get("tactics"):
            self.tactics(reply["tactics"])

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
        rows = [("time", "%s (%ss)" % (result.get("clock"), result.get("time"))), ("level", result.get("level")),
                ("kills", number(result.get("kills", 0))), ("tokens", number(result.get("tokens", 0))),
                ("model", "%s · %d answers · %.1fs each · %d fallbacks" % (
                    end.get("model", self.model), stats.get("asked", 0), stats.get("seconds", 0.0) / asked,
                    stats.get("fallbacks", 0))),
                ("fingerprint", str(result.get("fingerprint", ""))[:16] + "…"),
                ("replay", end.get("replay_path", ""))]
        if end.get("aborted"):
            rows.insert(0, ("aborted", end["aborted"]))
        for key, value in rows:
            self.write("  " + self.rgb(GREY, "%-12s" % key) + self.rgb((230, 230, 230), str(value), bold=key == "time"))
        self.write()
