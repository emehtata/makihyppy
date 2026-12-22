from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parent
repo = root.parent
workspace_tool = root.parents[1] / ".tools/lua51/extracted/usr/bin/lua5.1"
lua = os.environ.get("LUA51") or shutil.which("lua5.1") or str(workspace_tool)
subprocess.run([sys.executable, str(root / "build.py")], check=True, cwd=repo)
subprocess.run([lua, "zen/test.lua"], check=True, cwd=repo)
with tempfile.TemporaryDirectory() as temporary:
    native = []
    for name in ("MAIN", "GAME", "SPRITES"):
        destination = Path(temporary) / (name + ".luac")
        subprocess.run(
            [sys.executable, str(root / "chunk_convert.py"),
             str(root / "dist/Makihyppy" / (name + ".LUA")), str(destination), "8"],
            check=True,
        )
        native.append(str(destination))
    subprocess.run([lua, "zen/test_runtime.lua", *native], check=True, cwd=repo)
node = shutil.which("node")
if node:
    subprocess.run(
        [node, "zen/test_parity.js"], check=True, cwd=repo,
        env={**os.environ, "LUA51": lua},
    )
else:
    print("Browser/Zen parity test skipped: Node.js not found")
