#!/usr/bin/env python3
"""Deterministic 1024 icon and synthesized audio for Hidden Ones: The Salt Mosaic."""
import math
import os
import random
import wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
AUDIO = os.path.join(ASSETS, "audio")
FONT_BOLD = os.path.join(ASSETS, "fonts", "DejaVuSerif-Bold.ttf")
FONT_SERIF = os.path.join(ASSETS, "fonts", "DejaVuSerif.ttf")
os.makedirs(AUDIO, exist_ok=True)

TILE_COLORS = [
    (46, 140, 204), (230, 214, 173), (38, 161, 143), (237, 158, 51),
    (209, 77, 71), (138, 92, 194), (209, 179, 77),
]


def _rot_rect(cx, cy, w, h, ang, fill, outline=None, width=2):
    """Return polygon points for a rectangle rotated around its centre."""
    ca, sa = math.cos(ang), math.sin(ang)
    pts = []
    for dx, dy in [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]:
        pts.append((cx + dx * ca - dy * sa, cy + dx * sa + dy * ca))
    return pts


def make_icon():
    S = 1024
    rng = random.Random(20261219)
    yy, xx = np.mgrid[0:S, 0:S]
    t = yy / float(S)
    arr = np.zeros((S, S, 3), dtype=np.float32)
    arr[:, :, 0] = 6 + 18 * t
    arr[:, :, 1] = 13 + 32 * t
    arr[:, :, 2] = 27 + 50 * t

    def glow(cx, cy, radius, color, strength):
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        a = np.clip(1.0 - d / radius, 0, 1) ** 2 * strength
        for i in range(3):
            arr[:, :, i] += (color[i] - arr[:, :, i]) * a

    glow(512, 390, 690, (32, 112, 168), 0.56)
    glow(512, 390, 430, (238, 174, 62), 0.24)
    glow(170, 180, 420, (92, 70, 40), 0.30)
    glow(860, 690, 480, (28, 96, 122), 0.30)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # Sea horizon and abbey silhouettes.
    d.rectangle([0, 676, S, S], fill=(8, 22, 38, 240))
    for i in range(7):
        y = 700 + i * 17
        amp = 0.5 + 0.5 * math.sin(i * 1.7)
        d.line([(0, y), (S, y + 4)], fill=(36, 100, 134, int(18 + 12 * amp)), width=2)
    d.polygon([(0, 704), (80, 676), (150, 690), (205, 662), (250, 690), (250, 760), (0, 760)], fill=(7, 15, 28, 235))
    d.polygon([(790, 704), (850, 654), (884, 676), (910, 610), (932, 676), (962, 646), (1024, 690), (1024, 760), (790, 760)], fill=(7, 15, 28, 235))
    # Abbey bell tower near the right edge.
    d.rectangle([894, 584, 922, 720], fill=(7, 15, 28, 240))
    d.polygon([(888, 588), (908, 540), (928, 588)], fill=(7, 15, 28, 240))
    d.line([(908, 540), (908, 520)], fill=(198, 158, 92, 180), width=3)

    # Slanting rain.
    for i in range(90):
        rx = (i * 137 + 29) % 1024
        ry = (i * 211 + 17) % 690
        ln = 22 + (i % 5) * 9
        d.line([(rx, ry), (rx - ln * 0.26, ry + ln)], fill=(164, 204, 234, 30), width=2)

    # Pointed gothic arch behind the wheel.
    def arch_points(top, bottom, halfw, shoulder, cycle=108, apex_y=None):
        apex_y = top if apex_y is None else apex_y
        left = []
        # Quadratic bezier from left shoulder to apex.
        for k in range(cycle + 1):
            u = k / float(cycle)
            bx = (1 - u) ** 2 * (512 - halfw) + 2 * (1 - u) * u * (512 - halfw * 0.44) + u ** 2 * 512
            by = (1 - u) ** 2 * shoulder + 2 * (1 - u) * u * (top + (shoulder - top) * 0.18) + u ** 2 * apex_y
            left.append((bx, by))
        right = [(1024 - x, y) for x, y in reversed(left)]
        pts = [(512 - halfw, bottom)] + left + right + [(512 + halfw, bottom)]
        return pts

    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow, "RGBA")
    outer_arch = arch_points(58, 706, 368, 292)
    sd.polygon([(x + 6, y + 16) for x, y in outer_arch], fill=(0, 0, 0, 175))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(22)))
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon(outer_arch, fill=(64, 49, 34, 255))
    d.line(outer_arch + [outer_arch[0]], fill=(194, 148, 84, 255), width=12)
    inner_arch = arch_points(92, 682, 326, 292)
    d.polygon(inner_arch, fill=(13, 23, 38, 255))
    d.line(inner_arch + [inner_arch[0]], fill=(226, 174, 96, 255), width=7)
    # Inner carved arch lines.
    inner2 = arch_points(118, 658, 286, 296)
    d.line(inner2, fill=(96, 76, 48, 150), width=4)
    # Wall joints along the arch jambs.
    for side in (-1, 1):
        xj = 512 + side * 348
        for k in range(7):
            yj = 340 + k * 52
            d.line([(xj - 22, yj), (xj + 22, yj)], fill=(42, 32, 22, 180), width=3)

    # Halo behind the wheel.
    halo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo, "RGBA")
    ccx, ccy = 512, 380
    for rr, aa in [(340, 30), (286, 52), (214, 62), (140, 56)]:
        hd.ellipse([ccx - rr, ccy - rr, ccx + rr, ccy + rr], fill=(72, 170, 224, aa))
    halo = halo.filter(ImageFilter.GaussianBlur(46))
    img.alpha_composite(halo)
    d = ImageDraw.Draw(img, "RGBA")
    # Gold underglow.
    halo2 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd2 = ImageDraw.Draw(halo2, "RGBA")
    hd2.ellipse([ccx - 236, ccy - 236, ccx + 236, ccy + 236], fill=(238, 170, 60, 72))
    img.alpha_composite(halo2.filter(ImageFilter.GaussianBlur(30)))
    d = ImageDraw.Draw(img, "RGBA")

    # Rays.
    for k in range(24):
        ang = k * math.tau / 24.0
        x1, y1 = ccx + math.cos(ang) * 262, ccy + math.sin(ang) * 262
        x2, y2 = ccx + math.cos(ang) * 470, ccy + math.sin(ang) * 470
        d.line([(x1, y1), (x2, y2)], fill=(250, 204, 118, 22), width=6)

    # Outer stone and gold rings.
    R = 276.0
    d.ellipse([ccx - R - 20, ccy - R - 20, ccx + R + 20, ccy + R + 20], fill=(48, 38, 28, 255), outline=(190, 144, 80, 255), width=10)
    d.ellipse([ccx - R, ccy - R, ccx + R, ccy + R], fill=(10, 18, 32, 255))
    d.ellipse([ccx - R + 8, ccy - R + 8, ccx + R - 8, ccy + R - 8], outline=(240, 194, 108, 255), width=8)
    d.ellipse([ccx - R + 23, ccy - R + 23, ccx + R - 23, ccy + R - 23], fill=(9, 16, 28, 255), outline=(66, 52, 34, 255), width=5)
    # Tide ring arcs just inside the rim.
    for k, (a0, a1, col) in enumerate([(-2.45, -0.8, (80, 170, 220)), (-0.55, 0.7, (240, 194, 108)), (0.95, 2.6, (80, 170, 220))]):
        d.arc([ccx - 246, ccy - 246, ccx + 246, ccy + 246], math.degrees(a0), math.degrees(a1), fill=col + (150,), width=4)

    # Mosaic tessera rings.
    rings = [
        (188.0, 238.0, 16, 1),   # outer ring, skip tile 1 (top-right) -> missing shard
        (124.0, 178.0, 12, None),
        (64.0, 114.0, 8, None),
    ]
    missing = []
    for ri, (r0, r1, count, skip) in enumerate(rings):
        for k in range(count):
            a0 = k * math.tau / count + ri * 0.21
            a1 = (k + 1) * math.tau / count + ri * 0.21
            gap = 0.045 if ri == 0 else 0.055
            aa0, aa1 = a0 + gap, a1 - gap
            rad_gap = 5.0
            rr0, rr1 = r0 + rad_gap, r1 - rad_gap
            pts = [
                (ccx + math.cos(aa0) * rr0, ccy + math.sin(aa0) * rr0),
                (ccx + math.cos(aa0) * rr1, ccy + math.sin(aa0) * rr1),
                (ccx + math.cos(aa1) * rr1, ccy + math.sin(aa1) * rr1),
                (ccx + math.cos(aa1) * rr0, ccy + math.sin(aa1) * rr0),
            ]
            if skip is not None and k == skip:
                missing.append((pts, (a0 + a1) * 0.5, ri, k))
                d.polygon(pts, fill=(5, 10, 18, 255))
                d.line(pts + [pts[0]], fill=(150, 116, 62, 180), width=3)
                # Broken mortar crumbs inside the empty socket.
                for m in range(3):
                    mx = (pts[0][0] + pts[2][0]) * 0.5 + (m - 1) * 10
                    my = (pts[0][1] + pts[2][1]) * 0.5 + (m - 1) * 7
                    d.ellipse([mx - 3, my - 3, mx + 3, my + 3], fill=(74, 112, 140, 155))
                continue
            ci = (k * 3 + ri * 5 + (1 if k % 4 == 0 else 0)) % len(TILE_COLORS)
            col = TILE_COLORS[ci]
            # Soft colour glow.
            d.polygon(pts, fill=(col[0], col[1], col[2], 255))
            # Bevel: bright outer edge and dark inner edge.
            d.line([pts[0], pts[1], pts[2]], fill=tuple(min(255, int(c * 1.30 + 18)) for c in col) + (235,), width=6)
            d.line([pts[2], pts[3], pts[0]], fill=tuple(int(c * 0.55) for c in col) + (235,), width=5)
            # Glassy facet highlight near the outer edge.
            mid0 = (ccx + math.cos((aa0 + aa1) * 0.5) * (rr1 - 10), ccy + math.sin((aa0 + aa1) * 0.5) * (rr1 - 10))
            d.ellipse([mid0[0] - 5, mid0[1] - 5, mid0[0] + 5, mid0[1] + 5], fill=(255, 246, 214, 185))
            d.line(pts + [pts[0]], fill=(242, 200, 120, 175), width=2)

    # Centre sun disc / compass.
    d.ellipse([ccx - 62, ccy - 62, ccx + 62, ccy + 62], fill=(248, 226, 176, 255), outline=(122, 92, 48, 255), width=7)
    d.ellipse([ccx - 46, ccy - 46, ccx + 46, ccy + 46], fill=(255, 244, 214, 255), outline=(198, 156, 88, 255), width=4)
    for k in range(8):
        ang = k * math.tau / 8.0 - math.pi / 2
        rr = 38 if k % 2 == 0 else 25
        tip = (ccx + math.cos(ang) * rr, ccy + math.sin(ang) * rr)
        a_l = ang + 2.5
        a_r = ang - 2.5
        p_l = (ccx + math.cos(a_l) * 10, ccy + math.sin(a_l) * 10)
        p_r = (ccx + math.cos(a_r) * 10, ccy + math.sin(a_r) * 10)
        d.polygon([p_l, tip, p_r], fill=(192, 140, 58, 255) if k % 2 == 0 else (222, 174, 86, 255))
    d.ellipse([ccx - 9, ccy - 9, ccx + 9, ccy + 9], fill=(92, 62, 28, 255))

    # Missing shard fragments drifting out of the wheel (top-right).
    if missing:
        _, ma, _, _ = missing[0]
        for i, (rad, sz, col) in enumerate([(286, 38, (245, 198, 98)), (344, 30, (236, 152, 66)), (402, 24, (250, 226, 170)), (454, 16, (102, 190, 230))]):
            px = ccx + math.cos(ma + 0.10 + i * 0.06) * rad
            py = ccy + math.sin(ma + 0.10 + i * 0.06) * rad
            ang = ma + i * 0.52
            pts = _rot_rect(px, py, sz, sz, ang, col)
            # Glow under fragment.
            gl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            gd = ImageDraw.Draw(gl, "RGBA")
            gd.polygon(pts, fill=col + (130,))
            img.alpha_composite(gl.filter(ImageFilter.GaussianBlur(13)))
            d = ImageDraw.Draw(img, "RGBA")
            d.polygon(pts, fill=col + (255,))
            d.line(pts + [pts[0]], fill=(255, 246, 210, 235), width=3)
            d.line([pts[3], pts[2], pts[1]], fill=tuple(int(c * 0.55) for c in col) + (235,), width=3)

    # Small drifting salt motes around the wheel.
    for i in range(34):
        ang = rng.random() * math.tau
        rr = 280 + rng.random() * 130
        px, py = ccx + math.cos(ang) * rr, ccy + math.sin(ang) * rr
        if py > 660:
            continue
        s = 2 + rng.random() * 3
        d.ellipse([px - s, py - s, px + s, py + s], fill=(255, 228, 168, 70 + rng.randint(0, 80)))

    # Water reflection streaks under the arch.
    for i in range(7):
        y = 692 + i * 4
        ww = 200 - i * 22
        d.line([(512 - ww, y), (512 + ww, y)], fill=(240, 194, 108, max(8, 72 - i * 9)), width=3)
        d.line([(512 - ww * 0.7, y + 1), (512 + ww * 0.7, y + 1)], fill=(86, 168, 210, max(8, 54 - i * 7)), width=2)

    # Wordmark.
    try:
        f_small = ImageFont.truetype(FONT_SERIF, 38)
        f_big = ImageFont.truetype(FONT_BOLD, 74)
        f_tiny = ImageFont.truetype(FONT_SERIF, 26)

        def center_text(text, font, y, fill):
            bb = d.textbbox((0, 0), text, font=font)
            d.text((512 - (bb[2] - bb[0]) / 2 - bb[0], y), text, font=font, fill=fill)

        center_text("HIDDEN ONES", f_small, 752, (232, 200, 140, 240))
        center_text("THE SALT MOSAIC", f_big, 796, (253, 241, 210, 252))
        d.line([(164, 904), (860, 904)], fill=(202, 162, 96, 210), width=4)
        center_text("EVERY SHARD REMEMBERS", f_tiny, 922, (154, 218, 228, 230))
    except Exception:
        pass

    # Vignette + finish.
    vig = Image.new("L", (S, S), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-240, -240, S + 240, S + 240], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(120))
    black = Image.new("RGBA", (S, S), (4, 10, 18, 255))
    img = Image.composite(img, black, vig)
    img = img.filter(ImageFilter.UnsharpMask(radius=2, percent=82, threshold=3))
    img.convert("RGB").save(os.path.join(ASSETS, "icon.png"))
    img.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(ASSETS, "icon_512.png"))
    print("icon written")


# ----------------------------------------------------------------- audio synth

SR = 22050


def _write_wav(name, samples):
    samples = np.asarray(samples, dtype=np.float64)
    peak = np.max(np.abs(samples)) if samples.size else 1.0
    if peak > 0:
        samples = samples / peak * 0.82
    # Gentle short fades to prevent clicks.
    n = len(samples)
    fi = min(int(SR * 0.004), n // 4)
    fo = min(int(SR * 0.03), n // 3)
    if fi > 0:
        samples[:fi] *= np.linspace(0, 1, fi)
    if fo > 0:
        samples[-fo:] *= np.linspace(1, 0, fo)
    data = np.clip(samples * 32767.0, -32768, 32767).astype(np.int16)
    path = os.path.join(AUDIO, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def _t(dur):
    return np.arange(int(SR * dur)) / float(SR)


def _bell(freq, dur, amp=1.0, decay=3.0, partials=(1.0, 2.01, 3.02, 4.2)):
    t = _t(dur)
    y = np.zeros_like(t)
    for i, p in enumerate(partials):
        y += np.sin(2 * np.pi * freq * p * t) * (0.62 ** i) * np.exp(-t * decay * (0.65 + i * 0.42))
    return y * amp


def make_audio():
    # Seamless 12 s storm-and-tide ambient bed.
    dur = 12.0
    N = int(SR * dur)
    t = np.arange(N) / float(SR)
    y = np.zeros(N)
    y += 0.42 * np.sin(2 * np.pi * 55.0 * t) * (0.72 + 0.20 * np.sin(2 * np.pi * t * (2 / dur) + 0.4))
    y += 0.24 * np.sin(2 * np.pi * 82.5 * t + 0.8) * (0.66 + 0.24 * np.sin(2 * np.pi * t * (3 / dur) + 1.9))
    y += 0.12 * np.sin(2 * np.pi * 110.0 * t + 2.1) * (0.55 + 0.30 * np.sin(2 * np.pi * t * (5 / dur)))
    y += 0.07 * np.sin(2 * np.pi * 164.0 * t + 0.2) * (0.5 + 0.5 * np.sin(2 * np.pi * t * (4 / dur) + 1.2))
    rng = np.random.default_rng(20261219)
    # Periodic surf: sum of low partials with slow envelopes.
    for k in range(34):
        f = 0.5 * (k + 1) / dur * 3.0 + 0.25
        ph = rng.uniform(0, math.tau)
        env = 0.55 + 0.45 * np.sin(2 * np.pi * t * ((2 + k % 3) / dur) + rng.uniform(0, math.tau))
        y += 0.055 * np.sin(2 * np.pi * f * t + ph) * env / (1.0 + k * 0.06)
    # Distant bell partial, very quiet.
    y += 0.035 * np.sin(2 * np.pi * 196.0 * t + 0.3) * (0.45 + 0.35 * np.sin(2 * np.pi * t * (3 / dur) + 2.0))
    y += 0.03 * np.sin(2 * np.pi * 392.0 * t + 1.0) * (0.4 + 0.3 * np.sin(2 * np.pi * t * (2 / dur) + 0.5))
    _write_wav("storm_drone.wav", y * 0.55)

    # Tile placement: soft glass tick with a low body.
    t = _t(0.22)
    y = np.sin(2 * np.pi * 620 * t) * np.exp(-t * 24) * 0.50
    y += np.sin(2 * np.pi * 930 * t) * np.exp(-t * 34) * 0.28
    y += np.sin(2 * np.pi * 170 * t) * np.exp(-t * 28) * 0.42
    y += rng.normal(0, 1, len(t)) * np.exp(-t * 90) * 0.10
    _write_wav("set.wav", y)

    # Denied tap: muted thud.
    t = _t(0.20)
    y = np.sin(2 * np.pi * (150 - 40 * t) * t) * np.exp(-t * 26) * 0.9
    y += rng.normal(0, 1, len(t)) * np.exp(-t * 75) * 0.14
    _write_wav("deny.wav", y)

    # UI click.
    t = _t(0.08)
    y = np.sin(2 * np.pi * 880 * t) * np.exp(-t * 55) * 0.6 + rng.normal(0, 1, len(t)) * np.exp(-t * 180) * 0.12
    _write_wav("click.wav", y)

    # Band lifted: rising glass arpeggio.
    y = np.zeros(int(SR * 0.62))
    for i, (f, at) in enumerate([(659.25, 0.0), (987.77, 0.075), (1318.5, 0.15)]):
        b = _bell(f, 0.52, 0.55 - i * 0.08, 6.5, (1.0, 2.0, 3.0, 4.08))
        start = int(SR * at)
        y[start:start + len(b)] += b[:len(y) - start]
    _write_wav("clear.wav", y)

    # Combo: richer four-note shimmer.
    y = np.zeros(int(SR * 0.9))
    for i, (f, at) in enumerate([(783.99, 0.0), (987.77, 0.06), (1174.66, 0.12), (1567.98, 0.18)]):
        b = _bell(f, 0.78, 0.52 - i * 0.05, 5.2, (1.0, 2.0, 3.01, 4.12, 5.4))
        start = int(SR * at)
        y[start:start + len(b)] += b[:len(y) - start]
    _write_wav("combo.wav", y)

    # Hint: clear little bell.
    t = _t(0.5)
    y = np.sin(2 * np.pi * 1174.66 * t) * np.exp(-t * 7) * 0.55
    y += np.sin(2 * np.pi * 1760 * t) * np.exp(-t * 10) * 0.30
    y += np.sin(2 * np.pi * 587.33 * t) * np.exp(-t * 8) * 0.25
    _write_wav("hint.wav", y)

    # Undo: soft descending two-tone.
    y = np.zeros(int(SR * 0.42))
    for i, (f, at) in enumerate([(622.25, 0.0), (415.3, 0.085)]):
        b = _bell(f, 0.34, 0.55, 9.0, (1.0, 2.0, 3.01))
        start = int(SR * at)
        y[start:start + len(b)] += b[:len(y) - start]
    _write_wav("undo.wav", y)

    # Open reading: single bright tide bell.
    y = np.zeros(int(SR * 1.7))
    for f, amp in [(196.0, 0.55), (392.0, 0.38), (587.33, 0.28), (659.25, 0.16)]:
        b = _bell(f, 1.66, amp, 2.4, (1.0, 2.0, 2.98, 4.05, 5.2))
        y[:len(b)] += b
    shimmer = np.sin(2 * np.pi * 1567.98 * _t(1.6)) * np.exp(-_t(1.6) * 6.0) * 0.12
    y[:len(shimmer)] += shimmer
    _write_wav("open.wav", y)

    # Seal: stone thud plus low bell.
    y = np.zeros(int(SR * 1.6))
    t = _t(0.35)
    thud = np.sin(2 * np.pi * (92 - 30 * t) * t) * np.exp(-t * 15) * 0.85
    thud += rng.normal(0, 1, len(t)) * np.exp(-t * 40) * 0.18
    y[:len(thud)] += thud
    for f, amp in [(110.0, 0.50), (164.81, 0.32), (220.0, 0.24), (330.0, 0.12)]:
        b = _bell(f, 1.55, amp, 2.7, (1.0, 2.0, 3.0, 4.1))
        st = int(SR * 0.02)
        y[st:st + len(b)] += b[:len(y) - st]
    _write_wav("seal.wav", y)

    # Panel restored: four-note bell grand arpeggio.
    y = np.zeros(int(SR * 1.5))
    for i, (f, at) in enumerate([(392.0, 0.0), (523.25, 0.11), (659.25, 0.22), (1046.5, 0.35)]):
        b = _bell(f, 1.12, 0.48 - i * 0.04, 3.2, (1.0, 2.0, 3.0, 4.05, 5.3))
        st = int(SR * at)
        y[st:st + len(b)] += b[:len(y) - st]
    _write_wav("chime.wav", y)
    print("audio written:", len(os.listdir(AUDIO)), "files")


if __name__ == "__main__":
    make_icon()
    make_audio()
