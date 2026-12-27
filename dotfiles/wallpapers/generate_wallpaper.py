#!/usr/bin/env python3
import sys
import struct
import zlib
import numpy as np

def generate_aurora_png(output_path: str, width: int = 1920, height: int = 1080) -> None:
    y, x = np.mgrid[0:height, 0:width].astype(np.float32)
    nx = x / width
    ny = y / height

    # پس‌زمینه پایه Catppuccin Crust/Base (#11111b -> #1e1e2e)
    r = 17.0 + 18.0 * ny
    g = 17.0 + 16.0 * ny
    b = 27.0 + 26.0 * ny

    # هاله بنفش Mauve (#cba6f7) در بالا-چپ
    glow1 = np.exp(-((nx - 0.25) ** 2 / 0.14 + (ny - 0.28) ** 2 / 0.16))
    r += 115.0 * glow1
    g += 75.0 * glow1
    b += 155.0 * glow1

    # هاله آبی Sapphire/Blue (#89b4fa) در پایین-راست
    glow2 = np.exp(-((nx - 0.78) ** 2 / 0.18 + (ny - 0.72) ** 2 / 0.18))
    r += 45.0 * glow2
    g += 95.0 * glow2
    b += 165.0 * glow2

    # موج لطیف صورتی Flamingo (#f5c2e7) در مرکز
    wave = np.exp(-((ny - (0.5 + 0.12 * np.sin(nx * 4.5))) ** 2) / 0.015) * 0.35
    r += 90.0 * wave
    g += 55.0 * wave
    b += 110.0 * wave

    rgb = np.clip(np.stack([r, g, b], axis=-1), 0, 255).astype(np.uint8)

    # ساخت باینری استاندارد PNG
    raw_rows = np.hstack([np.zeros((height, 1), dtype=np.uint8), rgb]).tobytes()
    compressed = zlib.compress(raw_rows, level=6)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png_bytes = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")

    with open(output_path, "wb") as f:
        f.write(png_bytes)

if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "aurora-mocha.png"
    generate_aurora_png(target)
