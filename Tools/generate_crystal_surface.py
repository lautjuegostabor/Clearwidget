#!/usr/bin/env python3
"""Static transparent bevel for the original 1480x708 Medium.
No screenshot, wallpaper, blur, or external dependencies. Rendered once in CI."""
import math
import struct
import sys
import zlib
from pathlib import Path

W, H = 1480, 708
RADIUS = 125.0
INSET = 3.0

def pixel(x, y):
    # Signed distance to the rounded rectangle and its outward normal.
    qx = abs(x + .5 - W / 2) - (W / 2 - RADIUS - INSET)
    qy = abs(y + .5 - H / 2) - (H / 2 - RADIUS - INSET)
    ox, oy = max(qx, 0.0), max(qy, 0.0)
    length = math.hypot(ox, oy)
    distance = length + min(max(qx, qy), 0.0) - RADIUS
    coverage = max(0.0, min(1.0, .5 - distance))
    if coverage == 0:
        return (0, 0, 0, 0)
    depth = max(0.0, -distance)
    sx = 1 if x >= W/2 else -1
    sy = 1 if y >= H/2 else -1
    if length > 1e-6:
        nx, ny = sx * ox/length, sy * oy/length
    elif qx > qy:
        nx, ny = sx, 0.0
    else:
        nx, ny = 0.0, sy
    # Broad, very faint veil; no opaque white background.
    a = .075 + .018 * (1-y/H)
    premult = [v*a for v in (231, 239, 245)]
    def over(rgb, strength):
        nonlocal a, premult
        strength = min(1.0, max(0.0, strength))
        premult = [rgb[i]*strength + premult[i]*(1-strength) for i in range(3)]
        a = strength + a*(1-strength)
    if depth < 50:
        # Thin rim, a recessed band and a wider specular shoulder.
        light = max(0.0, -.35*nx-.94*ny)
        counter = max(0.0, .55*nx+.83*ny)
        over((29, 42, 59), (.10+.11*counter)*math.exp(-((depth-3)/3.2)**2))
        over((250, 253, 255), (.12+.33*light+.10*counter)*math.exp(-((depth-7)/4.0)**2))
        over((53, 65, 83), (.025+.07*counter)*math.exp(-((depth-15)/6.0)**2))
        over((225, 240, 255), (.035+.12*light+.05*counter)*math.exp(-((depth-23)/10.0)**2))
    return (*[round(v/a) for v in premult], round(255*a*coverage))

def chunk(name, data):
    return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name+data)&0xffffffff)

def main():
    assert pixel(0,0)[3] == 0 and pixel(W-1,H-1)[3] == 0
    assert 15 <= pixel(W//2,H//2)[3] <= 28
    assert pixel(W//2,10)[3] > pixel(W//2,H//2)[3]
    assert pixel(W//2,10)[3] > pixel(W//2,H-11)[3]
    rows = bytearray()
    for y in range(H):
        rows.append(0)
        for x in range(W):
            rows.extend(pixel(x,y))
    assert len(rows) == H*(1+4*W)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB",W,H,8,6,0,0,0)) + chunk(b"IDAT",zlib.compress(rows,9)) + chunk(b"IEND",b"")
    Path(sys.argv[1]).write_bytes(data)
    print("Crystal: 1480x708 RGBA, transparent corners, bounded central tint, directional bevel.")

if __name__ == "__main__":
    main()
