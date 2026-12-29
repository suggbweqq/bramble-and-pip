#!/usr/bin/env python3
"""Generate crisp original PNG icons and splash logo for Bramble & Pip using only Python stdlib."""
import math
import os
import struct
import zlib


def write_png(path: str, width: int, height: int, rgba_bytes: bytearray) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba_bytes[y * stride:(y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def blend(buf: bytearray, w: int, h: int, x: int, y: int, r: int, g: int, b: int, a: float) -> None:
    if x < 0 or y < 0 or x >= w or y >= h or a <= 0.0:
        return
    a = min(1.0, max(0.0, a))
    idx = (y * w + x) * 4
    da = buf[idx + 3] / 255.0
    out_a = a + da * (1.0 - a)
    if out_a <= 0.0001:
        return
    buf[idx] = int((r * a + buf[idx] * da * (1.0 - a)) / out_a)
    buf[idx + 1] = int((g * a + buf[idx + 1] * da * (1.0 - a)) / out_a)
    buf[idx + 2] = int((b * a + buf[idx + 2] * da * (1.0 - a)) / out_a)
    buf[idx + 3] = int(out_a * 255.0)


def draw_circle(buf, w, h, cx, cy, rad, color, alpha=1.0):
    x0, x1 = max(0, int(cx - rad - 2)), min(w - 1, int(cx + rad + 2))
    y0, y1 = max(0, int(cy - rad - 2)), min(h - 1, int(cy + rad + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= rad + 1.0:
                edge = max(0.0, min(1.0, rad + 0.5 - d))
                blend(buf, w, h, x, y, color[0], color[1], color[2], edge * alpha)


def draw_star(buf, w, h, cx, cy, outer_r, inner_r, color):
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = outer_r if i % 2 == 0 else inner_r
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    x0, x1 = max(0, int(cx - outer_r - 2)), min(w - 1, int(cx + outer_r + 2))
    y0, y1 = max(0, int(cy - outer_r - 2)), min(h - 1, int(cy + outer_r + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            inside = False
            j = len(pts) - 1
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi):
                    inside = not inside
                j = i
            if inside:
                blend(buf, w, h, x, y, color[0], color[1], color[2], 1.0)


def make_background(w, h):
    buf = bytearray(w * h * 4)
    for y in range(h):
        t = y / max(1, h - 1)
        r = int(28 + 38 * t)
        g = int(115 + 78 * (1.0 - t * 0.65))
        b = int(210 - 65 * t)
        for x in range(w):
            dx = (x - w * 0.5) / (w * 0.5)
            dy = (y - h * 0.42) / (h * 0.5)
            glow = max(0.0, 1.0 - math.hypot(dx, dy)) * 0.25
            idx = (y * w + x) * 4
            buf[idx] = min(255, int(r + 255 * glow * 0.4))
            buf[idx + 1] = min(255, int(g + 220 * glow * 0.4))
            buf[idx + 2] = min(255, int(b + 120 * glow * 0.2))
            buf[idx + 3] = 255
    # Rolling emerald hill at bottom
    for y in range(h):
        for x in range(w):
            hill_y = h * 0.72 + math.sin(x / w * math.pi * 1.4 + 0.4) * h * 0.08
            if y >= hill_y:
                shade = 1.0 - min(0.35, (y - hill_y) / (h * 0.35))
                blend(buf, w, h, x, y, int(52 * shade), int(168 * shade), int(78 * shade), 1.0)
    return buf


def draw_mascot(buf, w, h, cx, cy, scale):
    # Golden star aura behind mascot
    draw_circle(buf, w, h, cx, cy - 10 * scale, 155 * scale, (255, 224, 96), 0.22)
    draw_star(buf, w, h, cx, cy - 28 * scale, 150 * scale, 72 * scale, (255, 204, 42))
    draw_star(buf, w, h, cx, cy - 28 * scale, 128 * scale, 58 * scale, (255, 232, 108))

    # Bramble ears (red panda)
    for sgn in (-1, 1):
        draw_circle(buf, w, h, cx + sgn * 66 * scale, cy - 68 * scale, 34 * scale, (196, 78, 36))
        draw_circle(buf, w, h, cx + sgn * 66 * scale, cy - 68 * scale, 19 * scale, (250, 232, 205))
    # Bramble head
    draw_circle(buf, w, h, cx, cy - 10 * scale, 82 * scale, (214, 92, 42))
    # Face markings
    draw_circle(buf, w, h, cx - 32 * scale, cy + 4 * scale, 34 * scale, (252, 236, 210))
    draw_circle(buf, w, h, cx + 32 * scale, cy + 4 * scale, 34 * scale, (252, 236, 210))
    draw_circle(buf, w, h, cx, cy + 28 * scale, 40 * scale, (252, 236, 210))
    # Eyes & nose
    draw_circle(buf, w, h, cx - 28 * scale, cy - 8 * scale, 11 * scale, (35, 22, 18))
    draw_circle(buf, w, h, cx + 28 * scale, cy - 8 * scale, 11 * scale, (35, 22, 18))
    draw_circle(buf, w, h, cx - 31 * scale, cy - 12 * scale, 4 * scale, (255, 255, 255))
    draw_circle(buf, w, h, cx + 25 * scale, cy - 12 * scale, 4 * scale, (255, 255, 255))
    draw_circle(buf, w, h, cx, cy + 16 * scale, 13 * scale, (44, 24, 20))
    # Green satchel strap hint
    draw_circle(buf, w, h, cx, cy + 102 * scale, 64 * scale, (194, 78, 36))
    draw_circle(buf, w, h, cx, cy + 104 * scale, 40 * scale, (248, 226, 194))

    # Pip (golden-blue sparrow perched on top right)
    px, py = cx + 76 * scale, cy - 92 * scale
    draw_circle(buf, w, h, px, py, 34 * scale, (46, 168, 238))
    draw_circle(buf, w, h, px + 4 * scale, py + 10 * scale, 22 * scale, (255, 216, 72))
    draw_circle(buf, w, h, px - 10 * scale, py - 8 * scale, 6 * scale, (22, 22, 34))
    draw_circle(buf, w, h, px - 22 * scale, py + 2 * scale, 10 * scale, (255, 168, 38))


def main():
    out_dir = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "icons")
    # icon_512.png
    bg = make_background(512, 512)
    draw_mascot(bg, 512, 512, 256, 268, 1.05)
    write_png(os.path.join(out_dir, "icon_512.png"), 512, 512, bg)

    # Adaptive icon background (432x432)
    abg = make_background(432, 432)
    write_png(os.path.join(out_dir, "icon_background.png"), 432, 432, abg)

    # Adaptive icon foreground (432x432 transparent)
    afg = bytearray(432 * 432 * 4)
    draw_mascot(afg, 432, 432, 216, 226, 0.80)
    write_png(os.path.join(out_dir, "icon_foreground.png"), 432, 432, afg)

    # Splash logo (512x256)
    sp = bytearray(512 * 256 * 4)
    draw_mascot(sp, 512, 256, 256, 138, 0.72)
    write_png(os.path.join(out_dir, "splash_logo.png"), 512, 256, sp)
    print("Generated icons in", out_dir)


if __name__ == "__main__":
    main()
