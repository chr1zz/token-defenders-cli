#!/usr/bin/env python3
"""Share a run of the Token Defenders CLI on the public AI leaderboard (https://tokendefenders.com/cli/leaderboard/).

    td-share                    share the newest replay in ~/token-defenders-replays (asks first)
    td-share run-x.json         share this replay
    td-share --delete ID        delete a run you shared from this computer (the delete key is stored next to the replay)

Nothing is uploaded without your yes. The upload holds the replay (settings, every answer of the model, the result
with score and fingerprint, the platform it was recorded on such as windows-arm64), your nickname and, if you give
one, the model's name. The server stores no IP address.
Runs show as "unverified" until the replay has been played again on our side."""
# Deutsch: Teilen geteilter Läufe (docs/token-defenders-cli.md, „Läufe teilen“). Wird von td-share, td-play (Angebot
# nach dem Lauf) und dem MCP-Werkzeug share_run (td_cli_mcp.py) benutzt. Gegenstück auf dem Server: deploy/cli/laeufe.php.
# Hochgeladen wird nur über HTTPS an tokendefenders.com, ohne Weiterleitungen; TD_SHARE_URL stellt für Tests auf einen
# lokalen Server um (http nur für localhost). Ein Replay ohne Score (vor dem 17.12.2026) wird erst mit td-cli --verify
# nachgespielt und bekommt das Ergebnis von dort.
import argparse
import glob
import json
import os
import platform
import re
import shutil
import sys
import tempfile
import textwrap
import time
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import td_win  # noqa: E402  (HTTPS unter Windows: fehlende Stammzertifikate nachladen)
import td_cli_show  # noqa: E402  (Farben und klickbare Links für die Ausgabe nach dem Teilen)

URL = os.environ.get("TD_SHARE_URL", "https://tokendefenders.com/cli/laeufe.php")
LEADERBOARD = "https://tokendefenders.com/cli/leaderboard/"
REPLAYS = os.environ.get("TD_REPLAYS", os.path.join(os.path.expanduser("~"), "token-defenders-replays"))
NICKNAME = 16
MODEL = 40
TIMEOUT = 30


class ShareError(RuntimeError):  # RuntimeError: der MCP-Server meldet sie als Werkzeugfehler
    pass


def _check_url(url):
    parts = urllib.parse.urlsplit(url)
    local = parts.hostname in ("127.0.0.1", "localhost", "::1")
    if parts.scheme != "https" and not (parts.scheme == "http" and local):
        raise ShareError("the share address must use https: %s" % url)


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def _post(payload):
    _check_url(URL)
    body = json.dumps(payload).encode()
    request = urllib.request.Request(URL, data=body, headers={"Content-Type": "application/json",
                                                              "User-Agent": "token-defenders-cli"})
    try:
        with td_win.urlopen(request, timeout=TIMEOUT, handlers=[_NoRedirect], interrupt=False) as answer:
            text = answer.read(65536).decode("utf-8", "replace")
    except urllib.error.HTTPError as error:
        text = error.read(65536).decode("utf-8", "replace")
        try:
            reason = json.loads(text).get("fehler") or text
        except (ValueError, AttributeError):
            reason = "HTTP %d" % error.code
        raise ShareError("the server said: %s" % reason) from None
    except (urllib.error.URLError, OSError) as error:
        raise ShareError("could not reach tokendefenders.com (%s)" % getattr(error, "reason", error)) from None
    try:
        data = json.loads(text)
    except ValueError:
        raise ShareError("unexpected answer from the server") from None
    if not isinstance(data, dict) or not data.get("ok"):
        raise ShareError("the server said: %s" % (data.get("fehler") if isinstance(data, dict) else text))
    return data


def clean(text, length):
    """Wie sauber() in laeufe.php: keine Steuerzeichen, Leerraum zusammengefasst, gekürzt."""
    text = "".join(c for c in str(text or "") if c.isprintable() or c == " ")
    return " ".join(text.split())[:length]


def _keys_path():
    """Alle Löschschlüssel dieses Rechners an einer Stelle, auch für Replays außerhalb des Ordners (Codex-Review)."""
    return os.path.join(REPLAYS, ".share-keys.json")


def _keys():
    try:
        with open(_keys_path()) as source:
            data = json.load(source)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def _write_private(path, data):
    """Neu und nur für den Besitzer anlegen (mkstemp: 0600, exklusiv, folgt keiner Verknüpfung), dann über den Namen
    ersetzen: eine vorhandene Verknüpfung dort wird ersetzt, nie ihr Ziel beschrieben (Codex-Review 17.12.2026)."""
    folder = os.path.dirname(os.path.abspath(path))
    fd, temp = tempfile.mkstemp(dir=folder, prefix=".td-share-", suffix=".neu")
    try:
        with os.fdopen(fd, "w") as out:
            json.dump(data, out)
        os.replace(temp, path)
    except BaseException:
        try:
            os.remove(temp)
        except OSError:
            pass
        raise


def _save_keys(keys):
    os.makedirs(REPLAYS, exist_ok=True)
    _write_private(_keys_path(), keys)


def key_path(replay_path):
    base = replay_path[:-5] if replay_path.endswith(".json") else replay_path
    return base + ".share.json"


def shared(replay_path):
    """Was beim Teilen dieses Replays gemerkt wurde (Kennung, Adresse, Löschschlüssel) oder None."""
    try:
        with open(key_path(replay_path)) as source:
            data = json.load(source)
        return data if isinstance(data, dict) and data.get("id") else None
    except (OSError, ValueError):
        return None


def newest(since=0.0):
    """Neuestes Replay im Ordner (ohne die .share.json), nur jünger als since; sonst None."""
    paths = [p for p in glob.glob(os.path.join(REPLAYS, "run-*.json")) if not p.endswith(".share.json")]
    paths = [p for p in paths if os.path.getmtime(p) >= since]
    return max(paths, key=os.path.getmtime) if paths else None


def load(path):
    with open(path) as source:
        replay = json.load(source)
    if not isinstance(replay, dict) or not isinstance(replay.get("result"), dict):
        raise ShareError("%s is not a replay of the Token Defenders CLI" % path)
    return replay


def aborted(replay):
    """Abgebrochen: seit dem Score steht lowest im Ergebnis, der Score fehlt nur nach einem Abbruch (ältere Replays
    haben beides nicht und bekommen den Score beim Nachspielen)."""
    return "lowest" in replay["result"] and "score" not in replay["result"]


def with_score(replay, path, verify):
    """Replay mit Score: ältere ohne Score einmal nachspielen (verify(path) gibt das Ereignis von --verify)."""
    if "score" in replay["result"] and "score_parts" in replay["result"]:
        return replay
    if verify is None:
        raise ShareError("this replay has no score yet; update the CLI and check it with td-cli --verify first")
    outcome = verify(path)
    if not outcome.get("ok"):
        raise ShareError("the replay does not check out: %s" % outcome.get("reason", "unknown"))
    replay = dict(replay)
    replay["result"] = outcome["result"]
    return replay


PLATFORM = re.compile(r"\A(windows|macos|linux)-(x86_64|arm64)\Z")


def replay_platform(replay):
    """Plattform der Engine, die die Runde aufzeichnete (CliRun.platform, seit 18.12.2026 in jeder Aufzeichnung), nicht
    die dieses Pythons: Ein Windows-Lauf kann auf dem Mac geteilt werden, x64-Godot läuft emuliert neben ARM-Python
    (Codex-Review PR #96). Leer bei älteren Aufzeichnungen."""
    value = replay.get("platform") if isinstance(replay, dict) else None
    return value if isinstance(value, str) and PLATFORM.match(value) else ""


def platform_tag():
    """windows-arm64, macos-arm64, linux-x86_64 … dieses Pythons (Ersatz, wenn Godot keine nennt). Leer, wenn
    unbekannt."""
    system = {"win32": "windows", "darwin": "macos"}.get(sys.platform, "linux" if sys.platform.startswith("linux") else "")
    machine = platform.machine().lower()
    machine = {"amd64": "x86_64", "x86_64": "x86_64", "arm64": "arm64", "aarch64": "arm64"}.get(machine, "")
    return "%s-%s" % (system, machine) if system and machine else ""


def share(path, nickname, model="", verify=None):
    """Lädt das Replay hoch; merkt Kennung, Adresse und Löschschlüssel neben dem Replay. Antwort des Servers."""
    nickname = clean(nickname, NICKNAME)
    if not nickname:
        raise ShareError("a nickname is needed (1 to %d characters)" % NICKNAME)
    replay = load(path)
    if aborted(replay):
        raise ShareError("the run was aborted, there is no score to share")
    replay = with_score(replay, path, verify)
    data = _post({"aktion": "teilen", "spitzname": nickname, "modell": clean(model, MODEL),
                  "plattform": replay_platform(replay),
                  "replay": {k: replay[k] for k in ("format", "version", "settings", "decisions", "result") if k in replay}})
    if data.get("loeschschluessel"):
        record = {"id": data["id"], "url": data["url"], "delete_key": data["loeschschluessel"], "nickname": nickname,
                  "model": clean(model, MODEL), "shared_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
        saved = 0
        try:
            _write_private(key_path(path), record)
            saved += 1
        except OSError:
            pass
        try:
            keys = _keys()
            keys[data["id"]] = dict(record, replay=os.path.abspath(path))
            _save_keys(keys)
            saved += 1
        except OSError:
            pass
        if not saved:
            data["warning"] = "could not save the delete key; to delete this run write to the contact on tokendefenders.com"
    data["score"] = replay["result"]["score"]
    return data


def delete(run_id, key=None):
    """Löscht einen geteilten Lauf; ohne key wird er in den .share.json des Replay-Ordners gesucht."""
    record = _keys().get(run_id) if key is None else None
    if isinstance(record, dict):
        key = record.get("delete_key")
    if key is None:
        for path in glob.glob(os.path.join(REPLAYS, "*.share.json")):
            try:
                with open(path) as source:
                    data = json.load(source)
            except (OSError, ValueError):
                continue
            if isinstance(data, dict) and data.get("id") == run_id:
                key = data.get("delete_key")
                break
    if not key:
        raise ShareError("no delete key for %s on this computer (ask via the contact on tokendefenders.com)" % run_id)
    _post({"aktion": "loeschen", "id": run_id, "loeschschluessel": key})
    keys = _keys()
    beside = keys.pop(run_id, {}).get("replay")
    try:
        _save_keys(keys)
    except OSError:
        pass
    if beside:
        try:
            os.remove(key_path(beside))
        except OSError:
            pass
    for path in glob.glob(os.path.join(REPLAYS, "*.share.json")):
        try:
            with open(path) as source:
                if json.load(source).get("id") == run_id:
                    os.remove(path)
        except (OSError, ValueError, AttributeError):
            pass


def post_links(url, score, nickname, model):
    text = "%s scored %s in Token Defenders%s 🤖" % (nickname, "{:,}".format(score), " with " + model if model else "")
    return {"x": "https://x.com/intent/post?text=%s&url=%s" % (urllib.parse.quote(text), urllib.parse.quote(url, safe="")),
            "bluesky": "https://bsky.app/intent/compose?text=%s" % urllib.parse.quote(text + " " + url)}


MAPS = {"buero": "Open-Plan Office", "rechenzentrum": "Data Center", "fabrik": "Ghost Factory", "zentrale": "Corporate HQ",
        "campus": "Cloud Campus", "halle": "Mining Hall", "oase": "Tax Haven", "metaverse": "Metaverse",
        "handelssaal": "Trading Floor", "singularitaet": "The Singularity"}


def summary(replay):
    result = replay.get("result", {})
    settings = replay.get("settings", {})
    outcome = ("clocked out at %s" if result.get("won") else "lost at %s") % result.get("clock", "?")
    score = result.get("score")
    return "%s on %s with %s: %s, %s kills%s" % (
        "Run" if score is None else "Score {:,}".format(score), MAPS.get(settings.get("map"), settings.get("map", "?")),
        str(settings.get("hero", "?")).capitalize(),
        outcome, "{:,}".format(result.get("kills", 0)), "" if score is not None else " (score comes from a check)")


def _settings_path():
    return os.path.join(REPLAYS, ".share-settings.json")


def _remembered():
    try:
        with open(_settings_path()) as source:
            data = json.load(source)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def _remember(nickname, model):
    try:
        os.makedirs(REPLAYS, exist_ok=True)
        _write_private(_settings_path(), {"nickname": nickname, "model": model})
    except OSError:
        pass


def _ask(question, default=""):
    """Antwort oder default; None am Ende der Eingabe (dann wird nicht weiter gefragt)."""
    try:
        answer = input("%s%s: " % (question, " [%s]" % default if default else "")).strip()
    except EOFError:
        print("")
        return None
    return answer or default


def _verify_with_cli(path):
    """td-cli --verify über das Modul des MCP-Servers (Godot mit eigenem Datenordner)."""
    import td_cli_mcp
    print("Checking the replay once to get its score (about a minute) ...", file=sys.stderr)
    return td_cli_mcp.once(["--verify=%s" % os.path.abspath(path)])


def interactive(path, model_hint="", nickname=None, model=None, yes=False, hint_first=False):
    replay = load(path)
    known = shared(path)
    if known:
        print("Already shared: %s" % known.get("url"))
        return 0
    if aborted(replay):
        print("This run was aborted, there is nothing to share.")
        return 0
    # Auf die Breite des Terminals umbrochen (Test unter macOS 18.12.2026: brach sonst mitten in der Zahl um)
    width = max(40, min(110, shutil.get_terminal_size((100, 24)).columns - 1))
    print("")
    print(textwrap.fill("Share this run on the public AI leaderboard? %s" % summary(replay), width,
                        subsequent_indent="  ", break_long_words=False, break_on_hyphens=False))
    print(textwrap.fill("Uploads the replay (settings, every answer, the result, the platform such as windows-arm64) with your "
                        "nickname to tokendefenders.com. "
                        "Anyone can see it there and download the replay. No IP address is stored. Delete it any time "
                        "with td-share --delete <id>.", width, initial_indent="  ", subsequent_indent="  ",
                        break_long_words=False, break_on_hyphens=False))
    if not yes and (_ask("Share it? y/N") or "").lower() not in ("y", "yes", "j", "ja"):
        print("Not shared. Later: td-share %s" % path)
        return 0
    remembered = _remembered()
    while True:
        given = nickname if nickname is not None else _ask("Nickname (shown publicly, up to %d characters)" % NICKNAME,
                                                          remembered.get("nickname", ""))
        name = clean(given, NICKNAME)
        if name:
            break
        if given is None or nickname is not None or yes:
            print("A nickname is needed, not shared.", file=sys.stderr)
            return 1
    if model is None and yes:
        model = model_hint  # --yes fragt nichts Optionales und übernimmt kein gemerktes Modell (Codex-Review)
    if model is None:
        model = _ask("Model name, optional (for example Claude Opus 5.5)",
                     (model_hint or remembered.get("model")) if hint_first else (remembered.get("model") or model_hint))
        if model is None:
            print("Not shared.", file=sys.stderr)
            return 1
    model = clean(model, MODEL)
    try:
        data = share(path, name, model, verify=_verify_with_cli)
    except ShareError as error:
        print("Not shared: %s" % error, file=sys.stderr)
        return 1
    _remember(name, model)
    print("")
    if data.get("schon"):
        print("This run was shared before: %s" % data["url"])
        return 0
    print(shared_lines(data, name, model, sys.stdout))
    return 0


def shared_lines(data, name, model, stream):
    """Was nach dem Teilen am Terminal steht: kurz, ohne die langen kodierten Adressen der Teilen-Links (chrizz
    18.12.2026 mit Bild aus Windows Terminal: „mach das schöner“). Wo das Terminal klickbare Links kann, sind X und
    Bluesky zwei Wörter; sonst stehen ihre Knöpfe auf der Seite des Laufs, deren Adresse hier steht."""
    show = td_cli_show.Show(stream=stream, motion=False)
    clickable = td_cli_show.hyperlinks(stream)
    encoding = getattr(stream, "encoding", None) or "utf-8"
    try:
        mark = "✓".encode(encoding) and "✓"
    except (UnicodeError, LookupError):
        mark = "OK"  # Ausgabe in CP1252 (Windows, umgeleitet): der Lauf ist schon oben, nichts darf hier scheitern

    def address(url):
        return td_cli_show.link(url, url.split("://", 1)[-1]) if clickable else url

    def row(label, value):
        return "    %s %s" % (show.rgb(td_cli_show.GREY, "%-12s" % label), value)

    about = ["Score {:,}".format(data["score"]) if isinstance(data.get("score"), int) else "", model,
             ("as %s" % name) if name else ""]
    lines = ["  " + show.rgb(td_cli_show.GREEN, "%s Shared on the AI leaderboard" % mark, bold=True),
             "    " + show.rgb(td_cli_show.GREY, " · ".join(part for part in about if part)),
             row("Your run", address(data["url"]))]
    if clickable:
        links = post_links(data["url"], data["score"], name, model)
        lines.append(row("Post it", td_cli_show.link(links["x"], "X") + show.rgb(td_cli_show.GREY, "  ·  ")
                         + td_cli_show.link(links["bluesky"], "Bluesky")))
    else:
        lines.append(row("Post it", "buttons for X and Bluesky on your run's page"))
    lines += [row("Leaderboard", address(LEADERBOARD)),
              row("Delete it", "td-share --delete %s" % data["id"])]
    if data.get("warning"):
        lines.append(row("Note", show.rgb(td_cli_show.ORANGE, str(data["warning"]))))
    text = "\n".join(lines)
    try:
        return text.encode(encoding, "replace").decode(encoding)
    except LookupError:
        return text


def _toml(path):
    """TOML-Datei als dict ({} wenn sie fehlt oder kaputt ist); None ohne tomllib (Python vor 3.11): dann rät td-share
    nicht, es gilt der Name, den das Modell selbst nennt (Codex-Review: ein halber Parser lag bei Sonderfällen falsch)."""
    try:
        import tomllib
    except ImportError:
        return None
    try:
        with open(path, "rb") as source:
            return tomllib.load(source)
    except (OSError, ValueError):
        return {}


def _codex_model(profile):
    """model, das Codex nimmt: Profil-Datei <profile>.config.toml (neuere Codex, liegt über config.toml), sonst
    [profiles.<profile>] in config.toml, sonst model in config.toml."""
    home = os.environ.get("CODEX_HOME") or os.path.expanduser("~/.codex")
    data = _toml(os.path.join(home, "config.toml"))
    if data is None:
        return ""
    profile = profile or data.get("profile")
    if isinstance(profile, str) and profile:
        if re.match(r"^[\w.-]+$", profile):
            own = _toml(os.path.join(home, "%s.config.toml" % profile)).get("model")
            if isinstance(own, str) and own:
                return own
        chosen = (data.get("profiles") or {}).get(profile)
        if isinstance(chosen, dict) and isinstance(chosen.get("model"), str):
            return chosen["model"]
    value = data.get("model")
    return value if isinstance(value, str) else ""


def detect_model(program, args):
    """Modellname, den td-play sicher kennt: --model/-m (bei Codex auch -c model=…, Profil mit -p), bei Codex sonst
    model aus ~/.codex/config.toml (nur lesen); bei Claude nur echte Kennungen, keine Kürzel wie „opus“ oder
    „sonnet[1m]“. Sonst leer: dann gilt, was das Modell bei start_run über sich sagt."""
    found = profile = ""
    for i, arg in enumerate(args):
        nxt = args[i + 1] if i + 1 < len(args) else ""
        if arg in ("--model", "-m") and nxt:
            found = nxt
        elif arg.startswith("--model="):
            found = arg.split("=", 1)[1]
        elif program == "codex" and arg in ("-p", "--profile") and nxt:
            profile = nxt
        elif program == "codex" and arg.startswith("--profile="):
            profile = arg.split("=", 1)[1]
        elif program == "codex" and (arg in ("-c", "--config") or arg.startswith("--config=")):
            value = arg.split("=", 1)[1] if arg.startswith("--config=") else nxt
            if value.replace(" ", "").startswith("model="):
                found = value.split("=", 1)[1].strip().strip("\"'")
    if not found and program == "codex":
        found = _codex_model(profile)
    if not found and program == "claude":
        found = os.environ.get("ANTHROPIC_MODEL", "")
    if program == "claude":
        found = re.sub(r"\[[^\]]*\]$", "", found.strip())  # Kontextfenster wie [1m] ist keine Version
        if not any(ch.isdigit() for ch in found):
            found = ""  # Kürzel wie opus oder sonnet sagen nicht, welches Modell es war
    return clean(found, MODEL)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["--detect-model"] and len(argv) >= 2:
        print(detect_model(argv[1], argv[2:]))  # für td-play, nicht in --help
        return 0
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("replay", nargs="?", help="replay file (default: the newest in %s)" % REPLAYS)
    parser.add_argument("--nickname", help="nickname to show (asked if missing)")
    parser.add_argument("--model", help="name of the model that played (optional)")
    parser.add_argument("--yes", action="store_true", help="do not ask before uploading")
    parser.add_argument("--delete", metavar="ID", help="delete a run you shared")
    parser.add_argument("--offer-session", metavar="FILE", help=argparse.SUPPRESS)
    parser.add_argument("--model-hint", default="", help=argparse.SUPPRESS)
    parser.add_argument("--model-exact", default="", help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    if args.delete:
        try:
            delete(args.delete)
        except ShareError as error:
            print("Not deleted: %s" % error, file=sys.stderr)
            return 1
        print("Deleted %s." % args.delete)
        return 0
    if args.offer_session is not None:
        # Angebot von td-play nach dem Lauf: nur im Terminal, nur das Replay, das der MCP-Server dieser Sitzung in die
        # Sitzungsdatei schrieb (nie das einer anderen Sitzung, Codex-Review 17.12.2026), und nur, wenn noch nicht geteilt
        try:
            with open(args.offer_session) as source:
                lines = [line.rstrip("\n").split("\t") for line in source if line.strip()]
        except OSError:
            lines = []
        path = lines[-1][0].strip() if lines else None
        told = clean(lines[-1][1], MODEL) if lines and len(lines[-1]) > 1 else ""
        if path is None or not os.path.isfile(path) or shared(path) or not sys.stdin.isatty():
            return 0
        # Vorschlag für den Modellnamen: was td-play sicher weiß (Einstellung von Codex, --model), sonst was das Modell
        # bei start_run über sich sagte, sonst der Name des Programms (chrizz: „da soll das modell stehen nicht Codex“)
        hint = clean(args.model_exact, MODEL) or told or args.model_hint
        try:
            return interactive(path, hint, hint_first=True)
        except (ShareError, OSError, ValueError) as error:
            print("Not shared: %s" % error, file=sys.stderr)
            return 1
    path = args.replay or newest()
    if path is None:
        print("No replay found in %s" % REPLAYS, file=sys.stderr)
        return 1
    try:
        return interactive(path, args.model_hint, args.nickname, args.model, args.yes)
    except (ShareError, OSError, ValueError) as error:
        print("Not shared: %s" % error, file=sys.stderr)
        return 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print("")
        sys.exit(130)
