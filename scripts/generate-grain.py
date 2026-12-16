"""Generate the original, repeatable LCD micrograin RGBA texture."""
import random
import struct
import zlib
from pathlib import Path

SIZE = 256
rng = random.Random(0x4C4344)
rows = bytearray()
for _ in range(SIZE):
    rows.append(0)  # PNG filter: none
    for _ in range(SIZE):
        sample = max(-1.0, min(1.0, rng.gauss(0, 0.42)))
        shade = 255 if sample > 0 else 0
        rows.extend((shade, shade, shade, round(abs(sample) * 96)))


def chunk(kind, data):
    payload = kind + data
    return (struct.pack(">I", len(data)) + payload +
            struct.pack(">I", zlib.crc32(payload) & 0xffffffff))


png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(rows, 9))
png += chunk(b"IEND", b"")
(Path(__file__).resolve().parent.parent / "assets" / "grain.png").write_bytes(png)
