"""Convert little-endian Lua 5.1 chunks between 32- and 64-bit size_t."""
import struct
import sys

data = open(sys.argv[1], "rb").read()
source_size = data[8]
target_size = int(sys.argv[3])
if data[:8] != b"\x1bLua\x51\x00\x01\x04" or data[9:12] != b"\x04\x08\x00":
    raise ValueError("unsupported Lua bytecode format")
if source_size not in (4, 8) or target_size not in (4, 8):
    raise ValueError("unsupported size_t")
pos = 12
out = bytearray(data[:8] + bytes([target_size]) + data[9:12])


def take(n):
    global pos
    result = data[pos:pos + n]
    if len(result) != n:
        raise ValueError("truncated chunk")
    pos += n
    return result


def copy(n):
    out.extend(take(n))


def integer():
    raw = take(4)
    out.extend(raw)
    return struct.unpack("<I", raw)[0]


def string():
    size = int.from_bytes(take(source_size), "little")
    out.extend(size.to_bytes(target_size, "little"))
    copy(size)


def function():
    string()
    copy(12)
    copy(integer() * 4)
    for _ in range(integer()):
        tag = take(1)
        out.extend(tag)
        if tag == b"\x01":
            copy(1)
        elif tag == b"\x03":
            copy(8)
        elif tag == b"\x04":
            string()
        elif tag != b"\x00":
            raise ValueError(f"unknown constant tag: {tag!r}")
    for _ in range(integer()):
        function()
    copy(integer() * 4)
    for _ in range(integer()):
        string()
        copy(8)
    for _ in range(integer()):
        string()


function()
if pos != len(data):
    raise ValueError("trailing data")
open(sys.argv[2], "wb").write(out)
