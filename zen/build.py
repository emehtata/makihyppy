"""Build the ZEN X-Fi2 app using Lua 5.1 and Python's standard library."""
from pathlib import Path
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

root = Path(__file__).resolve().parent
workspace_tool = root.parents[1] / ".tools/lua51/extracted/usr/bin/luac5.1"
compiler = os.environ.get("LUAC51") or shutil.which("luac5.1") or str(workspace_tool)
output = root / "dist/Makihyppy"
output.mkdir(parents=True, exist_ok=True)

with tempfile.TemporaryDirectory() as temporary:
    native = Path(temporary) / "native.luac"
    browser = (root.parent / "web/game.js").read_text(encoding="utf-8")
    raw = re.search(r"const SPRITE_DATA_RAW = \[(.*?)\]\s*\.join", browser, re.S)
    if not raw:
        raise ValueError("Browser sprite data not found")
    numbers = [int(value) for value in ",".join(re.findall(r'"([\d,]+)"', raw[1])).split(",")]
    if len(numbers) != 13 * 32 or any(not 0 <= value <= 255 for value in numbers):
        raise ValueError("Expected 13 complete browser sprites")
    sprite_source = Path(temporary) / "sprites.lua"
    sprite_source.write_text(
        "return {\n" + "\n".join(
            "{" + ",".join(str(value) for value in numbers[i:i + 32]) + "},"
            for i in range(0, len(numbers), 32)
        ) + "\n}\n",
        encoding="ascii",
    )
    for name, source in (("main", root / "main.lua"), ("game", root / "game.lua"), ("sprites", sprite_source)):
        subprocess.run([compiler, "-o", str(native), str(source)], check=True)
        subprocess.run(
            [sys.executable, str(root / "chunk_convert.py"), str(native), str(output / f"{name.upper()}.LUA"), "4"],
            check=True,
        )


def png_chunk(kind, payload):
    return (struct.pack(">I", len(payload)) + kind + payload
            + struct.pack(">I", zlib.crc32(kind + payload)))


pixels = bytearray()
for y in range(42):
    pixels.append(0)
    for x in range(42):
        skier = (11 <= x < 15 and 8 <= y < 14) or (15 <= x < 20 and 14 <= y < 25)
        skier |= abs((x - 6) - (y - 24)) <= 1 and 23 <= y <= 34
        skier |= 7 <= x < 34 and 33 <= y < 36
        pixels.extend((255, 255, 255, 255) if skier else (34, 102, 150, 255))
png = (b"\x89PNG\r\n\x1a\n"
       + png_chunk(b"IHDR", struct.pack(">IIBBBBB", 42, 42, 8, 6, 0, 0, 0))
       + png_chunk(b"IDAT", zlib.compress(bytes(pixels)))
       + png_chunk(b"IEND", b""))
(output / "ICON.PNG").write_bytes(png)
shutil.copyfile(root.parent / "LICENSE", output / "LICENSE.TXT")
print(f"Built {output}")
