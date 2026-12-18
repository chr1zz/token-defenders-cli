#!/usr/bin/env python3
"""Windows part of the Token Defenders CLI (docs/token-defenders-cli.md, "Windows").

    python td_win.py install --new DIR --dest DIR --work DIR   install.ps1, before the swap: Godot, checks, starters
    python td_win.py finish --dest DIR                          install.ps1, after the swap: PATH, what to type next
    python td_win.py cli [options of td_cli.gd]                 td-cli.cmd: the CLI without MCP (JSON lines)
    python td_win.py play [claude|codex|ollama MODEL|lmstudio MODEL]   td-play.cmd

Deutsch: Unter macOS und Linux erledigen das install.sh und Shell-Starter. Windows hat kein sh und meist kein Python:
install.ps1 holt das eingebettete Python von python.org und das Paket, dieses Skript den Rest (Godot von GitHub mit
SHA-512, Import, Prüfung der Regeln und des MCP-Servers, Starter als .cmd in bin\\, PATH des Kontos). Die Starter
nennen keinen Pfad des Kontos (Umlaute im Benutzernamen verträgt cmd nur in seiner Codepage): Sie gehen über %~dp0,
die Engine steht in engine.path (relativ zum Installationsordner, wenn sie darin liegt). Nur Standardbibliothek.
"""

import hashlib
import json
import ntpath
import os
import platform
import shutil
import signal
import socket
import ssl
import subprocess
import sys
import tempfile
import threading
import urllib.error
import urllib.parse
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

GODOT_VERSION = "4.7.2"
GODOT_BASE = "https://github.com/godotengine/godot/releases/download/4.7.2-stable"
# SHA-512 aus SHA512-SUMS.txt von 4.7.2-stable (geprüft 18.12.2026). Im Archiv liegen Godot und sein Konsolenstarter
# (…_console.exe, startet die Godot-exe daneben und hängt sie an die Konsole); die CLI nimmt den Konsolenstarter
GODOT_BUILDS = {
    "AMD64": ("Godot_v4.7.2-stable_win64",
              "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6"
              "847747694621c6ecf5da2259993"),
    "ARM64": ("Godot_v4.7.2-stable_windows_arm64",
              "683f8dd9fb087db79dfbbc52d5b2209df98218a4fef0d10d8478ec2230ae8db6032a36929677479b9f9c5a6aa0c51ee359d7e"
              "57eb5abbcb6cef4998526dec5a6"),
}
COMMANDS = ("td", "td-play", "td-cli", "td-share", "td-mcp")
PY = ["-I", "-B", "-X", "utf8"]  # wie install.sh (-I -B), dazu UTF-8 für Dateien und Pipes (cp1252 sonst)
ASK = ("Play one run of Token Defenders with the token-defenders tools: call rules, then start_run with only the "
       "argument model set to your own exact model name and version, then call decide for every decision until the run "
       "ends, without asking me anything. At the end show me the show_user text of the last answer exactly as given.")
# Zeichen, die cmd.exe in Argumenten eines .cmd-Programms (npm-Starter von Claude Code oder Codex) selbst auswertet
CMD_SPECIAL = set('%!^&|<>\r\n')


def say(text=""):
    print(text, flush=True)


# Engine ----------------------------------------------------------------------------------------------------------------

def engine_path(root=ROOT):
    """Godot dieser Installation aus engine.path (relativ zum Installationsordner oder absolut), sonst None."""
    try:
        with open(os.path.join(root, "engine.path"), encoding="utf-8") as source:
            value = source.read().strip()
    except OSError:
        return None
    if not value:
        return None
    return value if os.path.isabs(value) or ntpath.isabs(value) else os.path.join(root, value)


def godot_command(root=ROOT):
    return os.environ.get("TD_GODOT") or engine_path(root) or "godot"


def console_sibling(path):
    """Zu Godot.exe (Fenster-Programm) den Konsolenstarter daneben, wenn es ihn gibt: nur der hängt an Pipes und
    Konsole wie ein Kommandozeilenprogramm."""
    stem, ext = os.path.splitext(path)
    if ext.lower() == ".exe" and not stem.lower().endswith("_console"):
        sibling = stem + "_console.exe"
        if os.path.isfile(sibling):
            return sibling
    return path


def godot_version_ok(path):
    try:
        out = subprocess.run([path, "--version"], capture_output=True, timeout=60).stdout
    except (OSError, subprocess.SubprocessError):
        return False
    return out.decode("utf-8", "replace").strip().startswith(GODOT_VERSION + ".stable")


def which(program, path=None):
    """shutil.which, unter Windows aber nur in den absoluten Ordnern des PATH: Windows sucht sonst zuerst im
    aktuellen Ordner, und ein dort liegendes godot.exe oder claude.cmd liefe ungefragt (Codex-Review PR #96)."""
    if os.name != "nt" or os.path.dirname(program):
        return shutil.which(program) if path is None else shutil.which(program, path=path)
    path = os.environ.get("PATH", "") if path is None else path
    extensions = [ext for ext in os.environ.get("PATHEXT", ".COM;.EXE;.BAT;.CMD").split(";") if ext]
    names = [program] if os.path.splitext(program)[1].upper() in (ext.upper() for ext in extensions) else []
    names += [program + ext.lower() for ext in extensions]
    for folder in path.split(os.pathsep):
        folder = os.path.expandvars(folder.strip().strip('"'))
        if not folder or not ntpath.isabs(folder):
            continue
        for name in names:
            candidate = os.path.join(folder, name)
            if os.path.isfile(candidate):
                return candidate
    return None


def inside(path, folder):
    """path liegt in folder (anderes Laufwerk: nein)."""
    folder = os.path.abspath(folder)
    try:
        return os.path.commonpath([folder, os.path.abspath(path)]) == folder
    except ValueError:
        return False


def find_godot(dest, new):
    """Godot 4.7.2 aus TD_GODOT, PATH oder der früheren Installation (deren engine\\ zieht in die neue um). Gibt den
    Eintrag für engine.path zurück (relativ für eine Engine in der Installation) oder None."""
    old = engine_path(dest) if os.path.isfile(os.path.join(dest, ".token-defenders-cli")) else None
    for candidate in (os.environ.get("TD_GODOT"), which("godot"), old):
        if not candidate:
            continue
        candidate = console_sibling(os.path.abspath(candidate))
        if not os.path.isfile(candidate) or not godot_version_ok(candidate):
            continue
        engine = os.path.join(os.path.abspath(dest), "engine")
        try:
            inside = os.path.commonpath([engine, candidate]) == engine
        except ValueError:  # anderes Laufwerk (D:\Godot neben C:\Users\…): eine Engine von außen
            inside = False
        if inside:
            shutil.copytree(engine, os.path.join(new, "engine"))
            return os.path.relpath(candidate, os.path.abspath(dest))
        return candidate
    return None


def architecture(env=os.environ):
    """Architektur des Geräts: aus der Registry (ein emulierter x64-Prozess auf ARM meldet in der Umgebung AMD64,
    gesehen in der VM am 18.12.2026), sonst aus der Umgebung."""
    if os.name == "nt":
        try:
            import winreg
            with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE,
                                r"SYSTEM\CurrentControlSet\Control\Session Manager\Environment") as key:
                return str(winreg.QueryValueEx(key, "PROCESSOR_ARCHITECTURE")[0]).upper()
        except OSError:
            pass
    return (env.get("PROCESSOR_ARCHITEW6432") or env.get("PROCESSOR_ARCHITECTURE") or platform.machine()).upper()


# HTTPS unter Windows -------------------------------------------------------------------------------------------------

class _Seen(urllib.request.HTTPSHandler):
    """Merkt sich jede https-Adresse, auch nach Weiterleitungen (GitHub schickt Downloads auf einen anderen Host)."""

    def __init__(self):
        super().__init__()
        self.urls = []

    def https_open(self, req):
        self.urls.append(req.full_url)
        return super().https_open(req)


def warm_roots(host, port=443):
    """Windows lädt Stammzertifikate erst nach, wenn die eigene Zertifikatsprüfung sie braucht (Automatic Root
    Certificates Update); Python liest nur, was schon im Speicher liegt. Auf einem frischen Windows scheiterte so der
    Download von GitHub mit CERTIFICATE_VERIFY_FAILED (VM, 18.12.2026). Hier baut Windows selbst die Kette zum
    Zertifikat des Servers (CertGetCertificateChain) und holt dabei das fehlende Stammzertifikat. Prüft nichts und
    vertraut nichts: Danach prüft Python ganz normal. True, wenn die Kette gebaut wurde."""
    if os.name != "nt" or not host:
        return False
    import ctypes
    from ctypes import wintypes
    try:
        pem = ssl.get_server_certificate((host, port), timeout=20)
    except TypeError:  # Python vor 3.10 ohne timeout
        pem = ssl.get_server_certificate((host, port))
    der = ssl.PEM_cert_to_DER_cert(pem)

    class Usage(ctypes.Structure):
        _fields_ = [("cUsageIdentifier", wintypes.DWORD), ("rgpszUsageIdentifier", ctypes.c_void_p)]

    class Match(ctypes.Structure):
        _fields_ = [("dwType", wintypes.DWORD), ("Usage", Usage)]

    class Para(ctypes.Structure):
        _fields_ = [("cbSize", wintypes.DWORD), ("RequestedUsage", Match)]

    crypt = ctypes.WinDLL("crypt32")
    crypt.CertCreateCertificateContext.restype = ctypes.c_void_p
    crypt.CertCreateCertificateContext.argtypes = [wintypes.DWORD, ctypes.c_char_p, wintypes.DWORD]
    crypt.CertGetCertificateChain.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p,
                                              ctypes.POINTER(Para), wintypes.DWORD, ctypes.c_void_p,
                                              ctypes.POINTER(ctypes.c_void_p)]
    crypt.CertFreeCertificateChain.argtypes = [ctypes.c_void_p]
    crypt.CertFreeCertificateContext.argtypes = [ctypes.c_void_p]
    context = crypt.CertCreateCertificateContext(0x00010001, der, len(der))  # X509_ASN | PKCS_7_ASN
    if not context:
        return False
    para = Para()
    para.cbSize = ctypes.sizeof(para)
    chain = ctypes.c_void_p()
    try:
        return bool(crypt.CertGetCertificateChain(None, context, None, None, ctypes.byref(para), 0, None,
                                                  ctypes.byref(chain)))
    finally:
        if chain:
            crypt.CertFreeCertificateChain(chain)
        crypt.CertFreeCertificateContext(context)


def localhost_variants(request):
    """Für http://localhost: dieselbe Anfrage an 127.0.0.1 und an [::1] (Host-Kopf bleibt localhost), sonst None.
    Windows versucht bei localhost erst ::1 und braucht für die Ablehnung 2 s, bevor es 127.0.0.1 nimmt: Jede Frage
    an Ollama oder LM Studio (lauschen auf IPv4) kostete so 2 s extra (gemessen in der VM am 18.12.2026)."""
    url = request.full_url if isinstance(request, urllib.request.Request) else request
    parts = urllib.parse.urlsplit(url)
    # Nur http: bei https prüfte TLS sonst gegen die Adresse statt gegen den Namen localhost (Codex-Review PR #96)
    if parts.scheme != "http" or parts.hostname != "localhost" or parts.username or parts.password:
        return None
    port = ":%d" % parts.port if parts.port else ""
    out = []
    for host in ("127.0.0.1", "[::1]"):
        new = urllib.parse.urlunsplit(parts._replace(netloc=host + port))
        if isinstance(request, urllib.request.Request):
            copy = urllib.request.Request(new, data=request.data, headers=request.headers,
                                          method=request.get_method())
            for key, value in request.unredirected_hdrs.items():
                copy.add_unredirected_header(key, value)
        else:
            copy = urllib.request.Request(new)
        copy.add_header("Host", "localhost" + port)
        out.append(copy)
    return out


def urlopen(request, timeout=None, handlers=(), interrupt=True):
    """urllib.request.urlopen (mit handlers wie build_opener). Unter Windows localhost zuerst als 127.0.0.1 (dann
    [::1], localhost_variants) und bis zu zweimal neu, wenn ein Stammzertifikat fehlte (warm_roots für den Host, der
    scheiterte); sonst genau wie vorher."""
    if os.name != "nt":
        if handlers:
            return urllib.request.build_opener(*handlers).open(request, timeout=timeout)
        return urllib.request.urlopen(request, timeout=timeout)
    if not interrupt:
        # Zustandsändernde Anfragen (td-share lädt hoch): nie im Hintergrund weiterlaufen lassen, sonst ginge der
        # Löschschlüssel nach Strg-C verloren, während der Lauf doch öffentlich wird (Codex-Review PR #96)
        return _windows_open(request, timeout, handlers)
    return interruptible(_windows_open, request, timeout, handlers)


def urlopen_json(request, timeout=None):
    """urlopen und json.load der Antwort; unter Windows beides abbrechbar (ein Modellserver kann die Kopfzeilen
    sofort schicken und den Körper erst nach Minuten, Codex-Review PR #96)."""
    def fetch():
        with urlopen(request, timeout=timeout, interrupt=False) as response:
            return json.load(response)
    return interruptible(fetch) if os.name == "nt" else fetch()


LOOPBACK = ("localhost", "127.0.0.1", "::1")


def _windows_open(request, timeout, handlers):
    url = request.full_url if isinstance(request, urllib.request.Request) else request
    if urllib.parse.urlsplit(url).hostname in LOOPBACK:
        # Nie über einen Proxy: die Anfrage an den eigenen Rechner (samt Schlüssel) ginge sonst an ihn; localhost
        # umgeht ihn zwar über NO_PROXY oder <local>, 127.0.0.1 und ::1 nicht (Codex-Review PR #96, zwei Runden)
        handlers = (urllib.request.ProxyHandler({}),) + tuple(handlers)
    variants = localhost_variants(request)
    if variants:
        try:
            return _open_windows(variants[0], timeout, handlers)
        except urllib.error.URLError as error:
            # Abgelehnt, oder (nur ohne Körper, nichts wurde gesendet) Frist um: Windows braucht für eine Ablehnung
            # gut 2 s, die Modellsuche wartet 1 s (Codex-Review PR #96); dann ::1
            if not (isinstance(error.reason, ConnectionRefusedError)
                    or (_no_body(variants[0]) and isinstance(error.reason, (TimeoutError, socket.timeout)))):
                raise
        except (TimeoutError, socket.timeout):  # vor Python 3.10 ist socket.timeout kein TimeoutError
            if not _no_body(variants[0]):
                raise
        return _open_windows(variants[1], timeout, handlers)
    return _open_windows(request, timeout, handlers)


def _no_body(request):
    return request.data is None and request.get_method() in ("GET", "HEAD")


def interruptible(function, *args):
    """function(*args) in einem Hilfsfaden, der Hauptfaden wartet in kurzen Schritten: Unter Windows bricht
    Strg-C (td: _thread.interrupt_main) einen blockierten Socket nicht ab, das Warten hier schon. Der Hilfsfaden
    endet mit seiner Frist (Codex-Review PR #96)."""
    box = {}

    def run():
        try:
            box["value"] = function(*args)
        except BaseException as error:  # im Hauptfaden wieder werfen
            box["error"] = error

    worker = threading.Thread(target=run, daemon=True)
    worker.start()
    while worker.is_alive():
        worker.join(0.1)
    if "error" in box:
        raise box["error"]
    return box["value"]


def _open_windows(request, timeout, handlers):
    for attempt in range(3):
        seen = _Seen()
        try:
            return urllib.request.build_opener(seen, *handlers).open(request, timeout=timeout)
        except urllib.error.URLError as error:
            if attempt == 2 or not isinstance(error.reason, ssl.SSLCertVerificationError) or not seen.urls:
                raise
            parts = urllib.parse.urlsplit(seen.urls[-1])
            try:
                if not warm_roots(parts.hostname, parts.port or 443):
                    raise
            except (OSError, ValueError):
                raise error from None


def download(url, target):
    request = urllib.request.Request(url, headers={"User-Agent": "token-defenders-cli-install"})
    with urlopen(request, timeout=120) as response, open(target, "wb") as out:
        if not response.geturl().startswith("https://"):
            raise SystemExit("Download left https: %s" % url)
        shutil.copyfileobj(response, out, 1 << 20)


def file_hash(algo, path):
    h = hashlib.new(algo)
    with open(path, "rb") as source:
        for block in iter(lambda: source.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def fetch_godot(new, work, arch=None):
    """Offizielles Godot von GitHub, geprüft gegen SHA-512, nach new\\engine. Gibt den Eintrag für engine.path zurück."""
    arch = arch or architecture()
    if arch not in GODOT_BUILDS:
        raise SystemExit("No Godot build for Windows on %s; install Godot %s and set TD_GODOT" % (arch, GODOT_VERSION))
    name, sha512 = GODOT_BUILDS[arch]
    archive = name + ".exe.zip"
    say("› Godot %s not found, downloading %s from github.com/godotengine (about 85 MB)" % (GODOT_VERSION, archive))
    target = os.path.join(work, "godot.zip")
    download(GODOT_BASE + "/" + archive, target)
    if file_hash("sha512", target) != sha512:
        raise SystemExit("Checksum mismatch for %s, nothing installed" % archive)
    engine = os.path.join(new, "engine")
    os.makedirs(engine, exist_ok=True)
    with zipfile.ZipFile(target) as z:
        for member in (name + ".exe", name + "_console.exe"):
            with z.open(member) as source, open(os.path.join(engine, member), "wb") as out:
                shutil.copyfileobj(source, out, 1 << 20)
    os.remove(target)
    return os.path.join("engine", name + "_console.exe")


# Prüfungen -------------------------------------------------------------------------------------------------------------

def throwaway_env(home):
    """Godot schreibt Editor-Einstellungen und user:// unter Windows nach APPDATA und LOCALAPPDATA: alles in einen
    Wegwerf-Ordner (wie das Wegwerf-HOME von install.sh)."""
    os.makedirs(home, exist_ok=True)
    return dict(os.environ, APPDATA=home, LOCALAPPDATA=home, XDG_DATA_HOME=home, XDG_CONFIG_HOME=home,
                XDG_CACHE_HOME=home, HOME=home)


def check_cli(godot, new, work):
    """Import und --info wie install.sh: Die Antwort muss vollständige Regeln sein, wie der Treiber sie prüft."""
    from td_cli_llm import rules_problem
    env = throwaway_env(os.path.join(work, "home"))
    project = os.path.join(new, "godot")
    say("› Importing (about 10 seconds)")
    imported = subprocess.run([godot, "--headless", "--path", project, "--import"], env=env, capture_output=True,
                              timeout=900)
    if imported.returncode != 0:
        tail(imported)
        raise SystemExit("Godot could not import the project")
    info = subprocess.run([godot, "--headless", "--path", project, "-s", "tools/cli/td_cli.gd", "--", "--info"],
                          env=env, capture_output=True, timeout=300)
    lines = [line[4:] for line in info.stdout.decode("utf-8", "replace").splitlines() if line.startswith("@td ")]
    try:
        rules = json.loads(lines[0]) if len(lines) == 1 else None
    except ValueError:
        rules = None
    problem = rules_problem(rules)
    if info.returncode != 0 or problem:
        tail(info)
        raise SystemExit("The CLI does not answer with valid rules: %s" % (problem or "exit %s" % info.returncode))


def tail(result):
    text = (result.stdout or b"").decode("utf-8", "replace") + (result.stderr or b"").decode("utf-8", "replace")
    for line in text.splitlines()[-20:]:
        print(line, file=sys.stderr)


def check_mcp(new, work, python=sys.executable):
    """Der MCP-Server genau so, wie td-mcp ihn startet, aus einem eigenen Ordner: Er muss seine Werkzeuge nennen."""
    lines = [{"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
        "protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "install.ps1", "version": "1"}}},
        {"jsonrpc": "2.0", "method": "notifications/initialized"}, {"jsonrpc": "2.0", "id": 2, "method": "tools/list"}]
    data = "".join(json.dumps(line) + "\n" for line in lines).encode()
    result = subprocess.run([python] + PY + [os.path.join(new, "tools", "td_cli_mcp.py")], input=data, cwd=work,
                            capture_output=True, timeout=120)
    tools = []
    for line in result.stdout.decode("utf-8", "replace").splitlines():
        try:
            msg = json.loads(line)
        except ValueError:
            continue
        if isinstance(msg, dict) and msg.get("id") == 2:
            tools = [t.get("name") for t in (msg.get("result") or {}).get("tools") or [] if isinstance(t, dict)]
    if not {"rules", "start_run", "decide"} <= set(tools):
        tail(result)
        raise SystemExit("The MCP server for td-play does not start")


# Starter ---------------------------------------------------------------------------------------------------------------

STARTERS = {
    "td": ("pick who plays and watch the run", ["tools\\td_app.py"]),
    "td-play": ("one run with Claude Code, Codex, Ollama or LM Studio in its own program", ["tools\\td_win.py", "play"]),
    "td-cli": ("the CLI without MCP, JSON lines on stdin and stdout", ["tools\\td_win.py", "cli"]),
    "td-share": ("share a run on the AI leaderboard, asks first", ["tools\\td_cli_share.py"]),
    "td-mcp": ("MCP server over stdio", ["tools\\td_cli_mcp.py"]),
}


def starter_text(name, python):
    """Inhalt eines .cmd-Starters. python: None für das eingebettete Python der Installation (python\\python.exe),
    sonst ein absoluter Pfad (TD_PYTHON). setlocal: nichts bleibt in einer aufrufenden cmd-Sitzung hängen."""
    what, args = STARTERS[name]
    exe = '"%~dp0..\\python\\python.exe"' if python is None else '"%s"' % python
    script = '"%~dp0..\\' + args[0] + '"'
    return "\r\n".join([
        "@echo off",
        "rem Token Defenders CLI: %s; written by install.ps1" % what,
        "setlocal",
        " ".join([exe] + PY + [script] + args[1:] + ["%*"]),
        "exit /b %errorlevel%",
        ""])


def write_starters(new, engine, python=None):
    """bin\\*.cmd, engine.path und die Ordner für Benutzerdaten und Agenten. python: Pfad eines eigenen Pythons
    (TD_PYTHON) oder None für das eingebettete."""
    if python is not None:
        # Nur ASCII: cmd.exe liest Batchdateien in der OEM-Codepage (850), Python schriebe in der ANSI-Codepage
        # (1252), aus „ü“ würde „³“ (Codex-Review PR #96). Das eingebettete Python braucht das nicht (%~dp0).
        if not python.isascii():
            raise SystemExit("TD_PYTHON path has non-ASCII characters cmd cannot read reliably: %s" % python)
    binary = os.path.join(new, "bin")
    os.makedirs(binary, exist_ok=True)
    for name in COMMANDS:
        text = starter_text(name, python)
        with open(os.path.join(binary, name + ".cmd"), "w", encoding="ascii", newline="") as out:
            out.write(text)
    with open(os.path.join(new, "engine.path"), "w", encoding="utf-8") as out:
        out.write(engine + "\n")
    for folder in ("userdata", "play"):
        os.makedirs(os.path.join(new, folder), exist_ok=True)


def install(new, dest, work, python=None):
    godot_entry = find_godot(dest, new) or fetch_godot(new, work)
    godot = godot_entry if os.path.isabs(godot_entry) else os.path.join(new, godot_entry)
    check_cli(godot, new, work)
    check_mcp(new, work)
    # Der geprüfte Interpreter ist dieser Prozess: absolut, auch wenn TD_PYTHON relativ war (Codex-Review PR #96)
    own = os.path.abspath(sys.executable) if python else None
    if own and inside(own, dest):
        raise SystemExit("TD_PYTHON lies in the install folder, which the update replaces; use a Python outside %s"
                         % dest)
    write_starters(new, godot_entry, own)
    with open(os.path.join(new, ".token-defenders-cli"), "w") as out:
        out.write("")


# PATH ------------------------------------------------------------------------------------------------------------------

def _norm(entry):
    return ntpath.normcase(ntpath.normpath(ntpath.expandvars(entry.strip().strip('"')))).rstrip("\\")


def path_with(raw, folder):
    """PATH des Kontos mit folder hinten dran; None, wenn er schon drin ist. Andere Einträge bleiben wörtlich
    (auch %USERPROFILE%-Einträge, deshalb nie den aufgelösten Wert zurückschreiben)."""
    entries = [e for e in (raw or "").split(";") if e.strip()]
    if any(_norm(e) == _norm(folder) for e in entries):
        return None
    return ";".join(entries + [folder])


def shadowing(path_value, folder):
    """Ordner im PATH vor folder, in denen schon ein td-Befehl liegt (der käme dann zuerst)."""
    found = []
    for entry in (path_value or "").split(";"):
        if not entry.strip():
            continue
        if _norm(entry) == _norm(folder):
            break
        for name in COMMANDS:
            for ext in (".cmd", ".bat", ".exe", ".ps1", ""):
                candidate = os.path.join(ntpath.expandvars(entry.strip().strip('"')), name + ext)
                if os.path.isfile(candidate):
                    found.append(candidate)
    return found


def add_to_user_path(folder):
    """folder in den PATH des Kontos (HKCU\\Environment, kein Admin), Art des Werts bleibt (REG_EXPAND_SZ), danach
    WM_SETTINGCHANGE, damit neue Fenster ihn kennen. Gibt True zurück, wenn er neu dazukam."""
    import winreg
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment", 0, winreg.KEY_READ | winreg.KEY_WRITE) as key:
        try:
            raw, kind = winreg.QueryValueEx(key, "Path")
        except FileNotFoundError:
            raw, kind = "", winreg.REG_EXPAND_SZ
        if kind not in (winreg.REG_SZ, winreg.REG_EXPAND_SZ):
            raise OSError("the PATH of this account is not text")
        value = path_with(raw, folder)
        if value is None:
            return False
        winreg.SetValueEx(key, "Path", 0, kind, value)
    try:
        import ctypes
        # Ergebnis ungenutzt: None statt eines Puffers (PDWORD_PTR ist 8 Byte, c_ulong nur 4, Codex-Review PR #96)
        ctypes.windll.user32.SendMessageTimeoutW(0xFFFF, 0x001A, 0, "Environment", 0x0002, 5000, None)
    except (OSError, AttributeError):
        pass
    return True


def finish(dest):
    """Nach dem Austausch (install.ps1): bin\\ in den PATH des Kontos, außer TD_CLI_BIN=none; dann was man tippt."""
    try:
        import td_cli_show
        td_cli_show.enable_vt(sys.stdout)
    except Exception:
        pass
    color = sys.stdout.isatty() and "NO_COLOR" not in os.environ

    def c(code, text):
        return "\x1b[%sm%s\x1b[0m" % (code, text) if color else text

    binary = os.path.join(dest, "bin")
    short = True
    say(c("32", "✓ Installed to %s" % dest))
    if os.environ.get("TD_CLI_BIN", "") == "none":
        short = False
        say(c("33", "Not added to PATH (TD_CLI_BIN=none): use the full paths below"))
    else:
        try:
            added = add_to_user_path(binary)
            say(c("32", "✓ %s %s" % ("Added to your PATH:" if added else "Already on your PATH:", binary)))
        except OSError as error:
            short = False
            say(c("33", "Could not add %s to your PATH (%s): use the full paths below" % (binary, error)))
        for other in shadowing(os.environ.get("PATH", ""), binary):
            short = False
            say(c("33", "Another command comes first in your PATH (%s); use the full paths below" % other))
    cmd = "" if short else binary + "\\"
    say()
    say(c("1;36", "▶ Start") + c("2", "  (menus: who plays, map and hero, the run, the result, sharing)"))
    say()
    say("    " + c("32", quote_ps(cmd + "td")))
    say()
    found = [name for name in ("claude", "codex") if which(name)]
    say(c("2", "  Plays: you, Claude Code and Codex (found: %s), models in Ollama and LM Studio, and any"
               % (" ".join(found) or "none")))
    say(c("2", "  OpenAI-compatible API you add in the menu (Gemini, OpenRouter, Groq, Mistral, ...)."))
    say()
    say(c("1;36", "▶ Rather inside Claude Code or Codex?") + c("2", "  (the model plays in its own chat)"))
    say()
    say("    " + c("32", quote_ps(cmd + "td-play") + " claude") + "    " + c("32", quote_ps(cmd + "td-play") + " codex"))
    say()
    say(c("1;36", "▶ Share a run") + c("2", "  (asks first: nickname, then it uploads the replay)"))
    say()
    say("    " + c("32", quote_ps(cmd + "td-share")))
    say(c("2", "  AI leaderboard: https://tokendefenders.com/cli/leaderboard/"))
    say()
    say(c("1;36", "▶ Your own chat app instead?") + c("2", "  (Claude Desktop, Cursor, LM Studio, ...)"))
    say()
    say("  1. Add this MCP server:")
    for line in json.dumps({"mcpServers": {"token-defenders": mcp_server(dest)}}, indent=2).splitlines():
        say("     " + c("32", line))
    say("  2. Paste the prompt from https://tokendefenders.com/cli/ into the chat.")
    say()
    say(c("2", "Replays: %s   More: %s" % (os.path.join(os.path.expanduser("~"), "token-defenders-replays"),
                                         os.path.join(dest, "README.md"))))
    if short:
        say(c("2", "New terminal windows know td; this one does too."))
    return 0


def mcp_server(dest):
    """MCP-Eintrag für Chat-Apps: Python direkt, nicht td-mcp.cmd (Node startet .cmd nicht ohne Shell)."""
    python = os.path.join(dest, "python", "python.exe")
    if not os.path.isfile(python):
        python = sys.executable
    return {"command": python, "args": PY + [os.path.join(dest, "tools", "td_cli_mcp.py")]}


def quote_ps(text):
    """Befehl zum Kopieren in PowerShell: ohne Sonderzeichen wie er ist, sonst in '' mit &."""
    if text and all(ch.isalnum() or ch in "\\/:._-" for ch in text):
        return text
    return "& '%s'" % text.replace("'", "''")


class KeepTitle:
    """Fenstertitel der Konsole sichern und am Ende zurückschreiben: Godots Konsolenstarter setzt bei jedem Start
    „Godot Engine (Console)“ und lässt ihn stehen (VM, 18.12.2026). Außerhalb von Windows ohne Wirkung."""

    def __enter__(self):
        self.old = None
        if os.name == "nt":
            try:
                import ctypes
                buffer = ctypes.create_unicode_buffer(1024)
                if ctypes.windll.kernel32.GetConsoleTitleW(buffer, 1024):
                    self.old = buffer.value
            except (OSError, AttributeError):
                pass
        return self

    def __exit__(self, *_):
        if self.old is not None:
            try:
                import ctypes
                ctypes.windll.kernel32.SetConsoleTitleW(self.old)
            except (OSError, AttributeError):
                pass


# td-cli ----------------------------------------------------------------------------------------------------------------

def cli_args(argv, cwd=None):
    """Godot läuft mit --path im Paket: ein relativer Pfad bei --verify= gilt ab dem Ordner des Aufrufs."""
    cwd = cwd or os.getcwd()
    out = []
    for arg in argv:
        if arg.startswith("--verify="):
            value = arg.split("=", 1)[1]
            if value and not os.path.isabs(value):
                arg = "--verify=" + os.path.normpath(os.path.join(cwd, value))
        out.append(arg)
    return out


def cli(argv, root=ROOT):
    """td-cli: Godot mit eigenem Benutzerordner (userdata in der Installation, schreibgeschützt ein eigener im
    Temp-Ordner), Konsole und Pipes gehen direkt an Godot."""
    data = os.path.join(root, "userdata")
    if not (os.path.isdir(data) and os.access(data, os.W_OK)):
        data = tempfile.mkdtemp(prefix="td-cli-")
    env = dict(os.environ, APPDATA=data, LOCALAPPDATA=data, XDG_DATA_HOME=data)
    if sys.platform == "darwin":
        env["HOME"] = data
    command = [godot_command(root), "--headless", "--path", os.path.join(root, "godot"), "-s", "tools/cli/td_cli.gd",
               "--"] + cli_args(argv)
    # Strg-C gilt Godot (gleiche Konsole); dieses Python wartet auf dessen Ende und gibt seinen Code weiter
    signal.signal(signal.SIGINT, signal.SIG_IGN)
    try:
        with KeepTitle():
            return subprocess.call(command, env=env)
    except OSError as error:
        print("Could not start Godot (%s): %s" % (command[0], error), file=sys.stderr)
        return 1


# td-play ---------------------------------------------------------------------------------------------------------------

def resolve(program):
    """Volle Adresse eines Programms (unter Windows mit PATHEXT: claude.exe, codex.cmd …) oder None."""
    return which(program)


def cmd_safe(command):
    """Ein .cmd/.bat-Programm läuft über cmd.exe, das %, ^, &, |, <, > in Argumenten selbst auswertet. Gibt das erste
    Argument zurück, das so nicht sicher ankommt, sonst None."""
    if os.path.splitext(command[0])[1].lower() not in (".cmd", ".bat"):
        return None
    for arg in command[1:]:
        if CMD_SPECIAL & set(arg):
            return arg
    return None


def absolute_settings(env, cwd):
    """Relative TD_REPLAYS, TD_PROJECT, TD_GODOT gelten ab dem Ordner des Aufrufs (td-play wechselt in play\\)."""
    for key in ("TD_REPLAYS", "TD_PROJECT", "TD_GODOT"):
        value = env.get(key)
        if not value or os.path.isabs(value) or (key == "TD_GODOT" and not any(s in value for s in "/\\")):
            continue
        env[key] = os.path.normpath(os.path.join(cwd, value))


def mcp_args(session, root=ROOT):
    return [sys.executable] + PY + [os.path.join(root, "tools", "td_cli_mcp.py"), "--no-share",
                                    "--session=" + session]


def play_command(model, rest, session, root=ROOT, env=None):
    """Befehl für Claude Code oder Codex mit dem MCP-Server nur für diese Sitzung (wie td-play unter macOS/Linux).
    TD_GODOT, TD_REPLAYS, TD_PROJECT aus env gehen ausdrücklich an den Server: Codex reicht die Umgebung nicht
    verlässlich weiter (wie td_app.agent_command, Codex-Review PR #96)."""
    server = mcp_args(session, root)
    extra = {key: env[key] for key in ("TD_GODOT", "TD_REPLAYS", "TD_PROJECT") if env and env.get(key)}
    if model == "claude":
        entry = {"command": server[0], "args": server[1:]}
        if extra:
            entry["env"] = extra
        config = json.dumps({"mcpServers": {"token-defenders": entry}})
        # Auftrag vor den Listen-Optionen (sie nehmen jedes folgende Wort)
        return [resolve("claude") or "claude"] + rest + [ASK, "--mcp-config", config, "--allowedTools",
                                                         "mcp__token-defenders"]
    return [resolve("codex") or "codex",
            "-c", "mcp_servers.token-defenders.command=" + json.dumps(server[0], ensure_ascii=False),
            "-c", "mcp_servers.token-defenders.args=" + json.dumps(server[1:], ensure_ascii=False),
            "-c", 'mcp_servers.token-defenders.default_tools_approval_mode="approve"'] + [
        piece for key, value in extra.items()
        for piece in ("-c", "mcp_servers.token-defenders.env.%s=%s" % (key, json.dumps(value, ensure_ascii=False)))
    ] + rest + [ASK]


def run_child(command, env=None, cwd=None):
    """Kind im selben Fenster; Strg-C gilt ihm, dieses Python wartet."""
    old = signal.signal(signal.SIGINT, signal.SIG_IGN)
    try:
        return subprocess.call(command, env=env, cwd=cwd)
    except OSError as error:
        print("Could not start %s: %s" % (command[0], error), file=sys.stderr)
        return 1
    finally:
        signal.signal(signal.SIGINT, old)


def play(argv, root=ROOT):
    import td_cli_share
    model = argv[0] if argv else ""
    rest = list(argv[1:])
    if not model:
        model = next((name for name in ("claude", "codex") if resolve(name)), "")
        if not model:
            print("Neither claude nor codex found. Install one, or: td-play ollama MODEL", file=sys.stderr)
            return 1
    if model not in ("claude", "codex", "ollama", "lmstudio"):
        print("Usage: td-play [claude|codex|ollama MODEL|lmstudio MODEL]", file=sys.stderr)
        return 1
    if model in ("ollama", "lmstudio") and not rest:
        print("Usage: td-play %s MODEL   (for example: td-play ollama qwen3:14b)" % model, file=sys.stderr)
        return 1
    fd, session = tempfile.mkstemp(prefix="td-play-")
    os.close(fd)
    env = dict(os.environ)
    absolute_settings(env, os.getcwd())
    try:
        if model in ("claude", "codex"):
            if not resolve(model):
                print("%s not found in PATH" % model, file=sys.stderr)
                return 1
            # Teilen fragt td-play selbst (unten), das Modell bekommt share_run nicht (--no-share, TD_SHARE_TOOL=0)
            env["TD_SHARE_TOOL"] = "0"
            work = os.path.join(root, "play")
            os.makedirs(work, exist_ok=True)
            command = play_command(model, rest, session, root, env)
            bad = cmd_safe(command)
            if bad is not None:
                print("%s is a .cmd starter and cmd.exe would change this argument: %s" % (command[0], bad),
                      file=sys.stderr)
                return 1
            exact = td_cli_share.detect_model(model, rest)
            status = run_child(command, env=env, cwd=work)
            hint = "Claude Code" if model == "claude" else "Codex"
        else:
            url = "http://localhost:11434/v1" if model == "ollama" else "http://localhost:1234/v1"
            name, rest = rest[0], rest[1:]
            env["TD_PLAY_SESSION"] = session
            env.setdefault("TD_GODOT", godot_command(root))
            status = run_child([sys.executable] + PY + [os.path.join(root, "tools", "td_cli_llm.py"), "--url", url,
                                                       "--model", name] + rest, env=env)
            exact = hint = name
        if sys.stdin.isatty():
            td_cli_share.main(["--offer-session", session, "--model-hint", hint, "--model-exact", exact or ""])
        return status
    finally:
        try:
            os.remove(session)
        except OSError:
            pass


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if not argv:
        print(__doc__, file=sys.stderr)
        return 2
    what, rest = argv[0], argv[1:]
    if what == "cli":
        return cli(rest)
    if what == "play":
        with KeepTitle():
            return play(rest)
    if what in ("install", "finish"):
        import argparse
        parser = argparse.ArgumentParser(prog="td_win.py " + what)
        parser.add_argument("--dest", required=True)
        if what == "install":
            parser.add_argument("--new", required=True)
            parser.add_argument("--work", required=True)
            parser.add_argument("--python", help="own Python for the starters (TD_PYTHON), default the embedded one")
        args = parser.parse_args(rest)
        if what == "finish":
            return finish(os.path.abspath(args.dest))
        install(os.path.abspath(args.new), os.path.abspath(args.dest), os.path.abspath(args.work), args.python)
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(130)
