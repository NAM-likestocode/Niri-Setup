#!/usr/bin/env python3
"""Generate the original Midnight wallpaper using only Python's standard library."""

from __future__ import annotations

import math
import pathlib
import struct
import zlib

WIDTH = 1920
HEIGHT = 1080
OUTPUT = pathlib.Path(__file__).resolve().parent.parent / "wallpapers" / "midnight.png"


def chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)


def clamp(value: float) -> int:
    return max(0, min(255, round(value)))


def glow(x: float, y: float, cx: float, cy: float, radius: float) -> float:
    distance = math.hypot(x - cx, y - cy) / radius
    return math.exp(-(distance * distance) * 2.2)


def main() -> None:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    compressor = zlib.compressobj(level=9)
    compressed = bytearray()

    for py in range(HEIGHT):
        y = py / (HEIGHT - 1)
        row = bytearray([0])
        for px in range(WIDTH):
            x = px / (WIDTH - 1)
            diagonal = 0.58 * x + 0.42 * (1.0 - y)
            cyan = glow(x, y, 0.82, 0.18, 0.55)
            blue = glow(x, y, 0.20, 0.78, 0.62)
            violet = glow(x, y, 0.62, 0.65, 0.46)
            wave = 0.5 + 0.5 * math.sin((x * 3.2 + y * 2.1) * math.pi)
            grain = (((px * 73856093) ^ (py * 19349663)) & 255) / 255.0 - 0.5

            r = 9 + 10 * diagonal + 7 * blue + 18 * violet + 2 * wave + grain * 2.2
            g = 14 + 17 * diagonal + 26 * cyan + 9 * blue + 3 * wave + grain * 2.0
            b = 22 + 26 * diagonal + 34 * cyan + 28 * blue + 15 * violet + grain * 2.5

            # Subtle curved ribbon through the composition.
            ribbon_y = 0.52 + 0.12 * math.sin(x * math.pi * 1.35 - 0.5)
            ribbon = math.exp(-((y - ribbon_y) / 0.028) ** 2)
            r += ribbon * 8
            g += ribbon * 15
            b += ribbon * 24
            row.extend((clamp(r), clamp(g), clamp(b)))
        compressed.extend(compressor.compress(bytes(row)))

    compressed.extend(compressor.flush())
    header = struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", bytes(compressed)) + chunk(b"IEND", b"")
    OUTPUT.write_bytes(png)
    print(OUTPUT)


if __name__ == "__main__":
    main()
