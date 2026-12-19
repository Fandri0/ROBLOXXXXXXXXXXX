"""Compile and run Luau tests with local engine stubs. No external side effects."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

TESTS = Path(__file__).resolve().parent
BASE = TESTS.parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(BASE))
from package import build


def execute(exe, *args):
    tool = shutil.which(exe, path=os.environ.get("LUAU_BIN") or os.environ.get("PATH"))
    if not tool:
        raise RuntimeError(f"Install Luau CLI and put {exe} in PATH or set LUAU_BIN")
    subprocess.run([tool, *args], cwd=BASE, check=True)


def load(path):
    return (BASE / path).read_text(encoding="utf-8")


execute("luau-compile", "--null", "src")
execute("luau-analyze", "src/ServerScriptService/PassLogic.luau")
lines = [
    "local providedLogic = (function()",
    load("src/ServerScriptService/PassLogic.luau"),
    "end)()",
    "do", load("tests/logic.luau"), "end",
    load("tests/engine.mock.luau"),
]
for name, path in {
    "readCatalog": "ReplicatedStorage/NeuroPassCatalog.luau",
    "startServer": "ServerScriptService/NeuroPasses.luau",
    "startClient": "StarterPlayer/StarterPlayerScripts/NeuroShop.client.luau",
}.items():
    lines.append(f"local function {name}()\n{load('src/' + path)}\nend")
lines.append(load("tests/integration.luau"))
kit = Path(os.environ.get("PROJECT_STUDIO", BASE.parent / "ProjectKit" / "Studio"))
if (kit / "Economy.luau").is_file() and (kit / "Balance.luau").is_file():
    functions = (kit / "Economy.luau").read_text(encoding="utf8")
    functions = functions.replace('local B = if script then require(script.Parent.Balance) else require("./Balance")','')
    lines.extend(["do", "local B=(function()", (kit / "Balance.luau").read_text(encoding="utf8"), "end)()",
        "local E=(function()",functions,"end)()", "local makeBridge=(function()",
        load("src/ServerScriptService/PassEconomy.luau"),"end)()",load("tests/bridge.luau"),"end"])
else:
    print("SKIP economy integration: set PROJECT_STUDIO to ProjectKit/Studio")
with tempfile.NamedTemporaryFile(dir=TESTS, delete=False, suffix=".luau") as stream:
    stream.write("\n".join(lines).encode("utf-8"))
path = Path(stream.name)
try:
    execute("luau", str(path.relative_to(BASE)))
finally:
    path.unlink()
assert build() == (BASE / "Gamepasses.rbxmx").read_bytes(), "Rebuild using package.py"
print("PASS all six sources in the Studio model match src")
