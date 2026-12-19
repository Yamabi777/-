"""Генерация процедурных ассетов: нормали воды/облаков, карточки листвы, лица, пузыри эмоций."""
from __future__ import annotations
import math, random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
TEX = ROOT / 'assets/textures'
(TEX / 'proc').mkdir(parents=True, exist_ok=True)
(TEX / 'faces').mkdir(exist_ok=True)
(TEX / 'emotions').mkdir(exist_ok=True)


def font(size, bold=True):
    for p in [('C:/Windows/Fonts/arialbd.ttf' if bold else 'C:/Windows/Fonts/arial.ttf'), 'C:/Windows/Fonts/DejaVuSans-Bold.ttf']:
        try:
            return ImageFont.truetype(p, size)
        except Exception:
            pass
    return ImageFont.load_default()


def tile_noise(size, seed, octaves=6, base=4):
    r = np.random.default_rng(seed)
    out = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    total = 0.0
    freq = base
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size
    for _ in range(octaves):
        g = r.random((freq, freq)).astype(np.float32)
        fx = xx * freq
        fy = yy * freq
        ix = np.floor(fx).astype(int)
        iy = np.floor(fy).astype(int)
        tx = fx - ix
        ty = fy - iy
        tx = tx * tx * (3 - 2 * tx)
        ty = ty * ty * (3 - 2 * ty)
        v00 = g[iy % freq, ix % freq]
        v10 = g[iy % freq, (ix + 1) % freq]
        v01 = g[(iy + 1) % freq, ix % freq]
        v11 = g[(iy + 1) % freq, (ix + 1) % freq]
        v = (v00 * (1 - tx) + v10 * tx) * (1 - ty) + (v01 * (1 - tx) + v11 * tx) * ty
        out += v * amp
        total += amp
        amp *= 0.5
        freq *= 2
    return out / total


def normal_from_height(h, strength=2.0):
    dx = np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)
    dy = np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)
    nx = -dx * strength * h.shape[1] / 64.0
    ny = -dy * strength * h.shape[0] / 64.0
    nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    arr = np.stack(((nx / l * 0.5 + 0.5), (1 - (ny / l * 0.5 + 0.5)), (nz / l * 0.5 + 0.5)), axis=-1)
    return Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), 'RGB')


def gen_water_clouds():
    S = 512
    for n, seed in [('water_normal_a', 11), ('water_normal_b', 29)]:
        h = tile_noise(S, seed, octaves=5, base=3)
        h = 0.65 * h + 0.35 * tile_noise(S, seed + 7, octaves=4, base=9)
        normal_from_height(h, 3.2).save(TEX / 'proc' / f'{n}.png')
    h = tile_noise(S, 71, octaves=6, base=2)
    h = (h - h.min()) / (h.max() - h.min() + 1e-6)
    cloud = np.clip((h - 0.42) * 3.2, 0, 1)
    img = Image.fromarray((cloud * 255).astype(np.uint8), 'L').convert('RGB')
    img.save(TEX / 'proc' / 'clouds.png')


def leaf_shape(draw, cx, cy, length, width, angle, fill, outline=None):
    ca, sa = math.cos(angle), math.sin(angle)
    pts = []
    for t in np.linspace(0, 2 * math.pi, 18, endpoint=False):
        x = math.cos(t) * length * 0.5
        y = math.sin(t) * width * 0.5 * (1 - 0.35 * abs(math.cos(t)))
        pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    draw.polygon(pts, fill=fill, outline=outline)


def vary(c, amt, rng):
    return tuple(max(0, min(255, int(v + rng.randint(-amt, amt)))) for v in c[:3]) + ((c[3] if len(c) > 3 else 255),)


def gen_leaf_card(name, kind, seed, S=512):
    rng = random.Random(seed)
    im = Image.new('RGBA', (S * 2, S * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    scale = S * 2

    def P(x, y):
        return (x * S * 2, y * S * 2)

    if kind == 'poplar':
        palette = [(46, 92, 42), (62, 112, 48), (78, 132, 56), (92, 148, 64), (54, 100, 44)]
        stems = [((0.5, 0.98), (0.28, 0.35)), ((0.5, 0.98), (0.50, 0.08)), ((0.5, 0.98), (0.72, 0.35)),
                 ((0.5, 0.98), (0.18, 0.55)), ((0.5, 0.98), (0.82, 0.55))]
        for a, b in stems:
            dr.line([P(*a), P(*b)], fill=(72, 58, 40, 255), width=int(scale * 0.012))
        for _ in range(420):
            sx = rng.uniform(0.08, 0.92)
            sy = rng.uniform(0.05, 0.95)
            dx = (sx - 0.5) / 0.43
            dy = (sy - 0.48) / 0.45
            if dx * dx + dy * dy > 1.0:
                continue
            ang = rng.uniform(0, 2 * math.pi)
            ln = rng.uniform(0.055, 0.10) * scale
            wd = ln * rng.uniform(0.55, 0.75)
            col = vary(rng.choice(palette), 14, rng)
            shade = 0.72 + 0.38 * (1 - sy)
            col = (int(col[0] * shade), int(col[1] * shade), int(col[2] * shade), 255)
            leaf_shape(dr, sx * scale, sy * scale, ln, wd, ang, col)
    elif kind == 'acacia':
        palette = [(68, 118, 52), (86, 136, 58), (104, 150, 66), (56, 102, 46), (120, 158, 72)]
        stems = [((0.5, 0.96), (0.22, 0.42)), ((0.5, 0.96), (0.48, 0.10)), ((0.5, 0.96), (0.76, 0.36)),
                 ((0.5, 0.96), (0.12, 0.62)), ((0.5, 0.96), (0.88, 0.60)), ((0.5, 0.96), (0.68, 0.18)),
                 ((0.5, 0.96), (0.31, 0.20))]
        for a, b in stems:
            dr.line([P(*a), P(*b)], fill=(80, 66, 48, 255), width=int(scale * 0.009))
            for k in range(20):
                t = k / 20 + rng.uniform(-0.01, 0.01)
                bx = a[0] + (b[0] - a[0]) * t
                by = a[1] + (b[1] - a[1]) * t
                side = rng.choice([-1, 1])
                twig_len = rng.uniform(0.04, 0.09)
                ang = math.atan2(b[1] - a[1], b[0] - a[0]) + side * rng.uniform(0.6, 1.1)
                end = (bx + math.cos(ang) * twig_len, by + math.sin(ang) * twig_len)
                dr.line([P(bx, by), P(*end)], fill=(86, 104, 58, 255), width=max(1, int(scale * 0.003)))
                for j in range(7):
                    u = 0.15 + 0.85 * j / 7
                    lx = bx + (end[0] - bx) * u
                    ly = by + (end[1] - by) * u
                    for sgn in (-1, 1):
                        col = vary(rng.choice(palette), 12, rng)
                        leaf_shape(dr, lx * scale, ly * scale, 0.034 * scale, 0.015 * scale, ang + sgn * 1.0, col)
    elif kind == 'walnut':
        palette = [(38, 84, 38), (50, 102, 44), (64, 116, 48), (74, 124, 54), (44, 90, 40)]
        stems = [((0.5, 0.98), (0.20, 0.45)), ((0.5, 0.98), (0.50, 0.08)), ((0.5, 0.98), (0.80, 0.42)),
                 ((0.5, 0.98), (0.34, 0.20)), ((0.5, 0.98), (0.66, 0.22)), ((0.5, 0.98), (0.10, 0.66)),
                 ((0.5, 0.98), (0.90, 0.64))]
        for a, b in stems:
            dr.line([P(*a), P(*b)], fill=(66, 54, 40, 255), width=int(scale * 0.013))
        for _ in range(52):
            sx = rng.uniform(0.10, 0.90)
            sy = rng.uniform(0.10, 0.90)
            if ((sx - 0.5) / 0.43) ** 2 + ((sy - 0.5) / 0.42) ** 2 > 1:
                continue
            ang = rng.uniform(0, 2 * math.pi)
            L = rng.uniform(0.10, 0.17) * scale
            ex = sx * scale + math.cos(ang) * L
            ey = sy * scale + math.sin(ang) * L
            dr.line([(sx * scale, sy * scale), (ex, ey)], fill=(60, 92, 48, 255), width=max(2, int(scale * 0.006)))
            nleaf = rng.randint(4, 7)
            for j in range(nleaf):
                u = (j + 1) / nleaf
                lx = sx * scale + (ex - sx * scale) * u
                ly = sy * scale + (ey - sy * scale) * u
                for sgn in (-1, 1):
                    col = vary(rng.choice(palette), 13, rng)
                    leaf_shape(dr, lx, ly, L * rng.uniform(0.36, 0.5), L * rng.uniform(0.2, 0.28),
                               ang + sgn * rng.uniform(0.9, 1.2), col)
            leaf_shape(dr, ex, ey, L * 0.48, L * 0.24, ang, vary(rng.choice(palette), 12, rng))
    elif kind == 'fir':
        palette = [(24, 68, 44), (32, 82, 50), (40, 96, 58), (28, 74, 48)]
        dr.line([P(0.5, 0.99), P(0.5, 0.04)], fill=(62, 48, 34, 255), width=int(scale * 0.02))
        for k in range(52):
            t = 0.05 + 0.92 * (k / 52)
            bx = 0.5
            by = 0.99 + (0.04 - 0.99) * t
            L = (0.12 + 0.38 * (1 - t) ** 0.8) * rng.uniform(0.82, 1.12)
            for sgn in (-1, 1):
                ang = sgn * (0.25 + 0.8 * (1 - t)) + rng.uniform(-0.08, 0.08)
                ex = bx + math.sin(ang) * L
                ey = by - math.cos(ang) * L * 0.55
                col = vary(rng.choice(palette), 10, rng)
                dr.line([P(bx, by), P(ex, ey)], fill=col, width=max(2, int(scale * 0.012)))
                for j in range(14):
                    u = 0.12 + 0.88 * j / 14
                    nx = bx + (ex - bx) * u
                    ny = by + (ey - by) * u
                    nl = (0.045 + 0.06 * (1 - u)) * rng.uniform(0.8, 1.2)
                    a2 = ang + sgn * 0.95 + rng.uniform(-0.25, 0.25)
                    dr.line([P(nx, ny), P(nx + math.sin(a2) * nl, ny + math.cos(a2) * nl * 0.75)],
                            fill=vary(col, 10, rng), width=max(2, int(scale * 0.006)))
                    a3 = ang - sgn * 0.85 + rng.uniform(-0.25, 0.25)
                    dr.line([P(nx, ny), P(nx + math.sin(a3) * nl * 0.85, ny + math.cos(a3) * nl * 0.65)],
                            fill=vary(col, 10, rng), width=max(2, int(scale * 0.005)))
    elif kind == 'grass':
        palette = [(72, 116, 44), (88, 132, 52), (104, 144, 62), (58, 98, 38), (118, 148, 72)]
        for _ in range(90):
            bx = 0.5 + rng.gauss(0, 0.09)
            by = 0.99
            ang = rng.uniform(-0.75, 0.75)
            L = rng.uniform(0.35, 0.88)
            ex = bx + math.sin(ang) * L
            ey = by - math.cos(ang) * L
            mx = bx + math.sin(ang * 0.55) * L * 0.55 + rng.uniform(-0.04, 0.04)
            my = by - L * 0.55
            col = vary(rng.choice(palette), 14, rng)
            pts = [P(bx - 0.012, by), P(mx - 0.008, my), P(ex, ey), P(mx + 0.008, my), P(bx + 0.012, by)]
            dr.polygon(pts, fill=col)
    im = im.resize((S, S), Image.LANCZOS)
    im.save(TEX / 'proc' / f'{name}.png')


def draw_stem(dr, pts, fill, w):
    for a, b in zip(pts, pts[1:]):
        dr.line([a, b], fill=fill, width=w)


def gen_sunflower():
    S = 1024
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    rng = random.Random(41)
    heads = [(0.50, 0.48, 0.27, 1.0), (0.37, 0.31, 0.38, 0.78), (0.64, 0.68, 0.36, 0.85), (0.45, 0.59, 0.44, 0.62)]
    for bx, topx, topy, sc in heads:
        stem_pts = []
        sway = rng.uniform(-0.025, 0.025)
        for i in range(9):
            t = i / 8
            x = (bx + (topx - bx) * t + math.sin(t * math.pi) * sway) * S
            y = (0.985 + (topy - 0.985) * t) * S
            stem_pts.append((x, y))
        draw_stem(dr, stem_pts, (70, 112, 42, 255), int(S * 0.016 * sc))
        for t in (0.25, 0.45, 0.65):
            p = stem_pts[int(t * 8)]
            sgn = rng.choice([-1, 1])
            L = S * 0.17 * sc
            cx = p[0] + sgn * L * 0.55
            cy = p[1] - L * 0.15
            col = vary((52, 102, 40), 12, rng)
            leaf_shape(dr, cx, cy, L, L * 0.52, math.atan2(cy - p[1], cx - p[0]), col)
            dr.line([p, (cx, cy)], fill=(60, 108, 44, 255), width=int(S * 0.006))
        fx, fy = stem_pts[-1]
        R = S * 0.088 * sc
        for k in range(22):
            a = 2 * math.pi * k / 22 + rng.uniform(-0.04, 0.04)
            pc = (fx + math.cos(a) * R * 0.92, fy + math.sin(a) * R * 0.92)
            col = vary((236, 184, 28), 18, rng)
            leaf_shape(dr, pc[0], pc[1], R * 1.25, R * 0.42, a, col, outline=(150, 108, 20, 255))
        for k in range(16):
            a = 2 * math.pi * k / 16 + 0.2
            col = vary((246, 202, 42), 14, rng)
            leaf_shape(dr, fx + math.cos(a) * R * 0.62, fy + math.sin(a) * R * 0.62, R * 0.85, R * 0.32, a, col)
        dr.ellipse([fx - R * 0.56, fy - R * 0.56, fx + R * 0.56, fy + R * 0.56], fill=(72, 46, 24, 255),
                   outline=(46, 30, 16, 255), width=max(2, int(S * 0.006)))
        for _ in range(170):
            a = rng.uniform(0, 2 * math.pi)
            rr = math.sqrt(rng.random()) * R * 0.5
            x = fx + math.cos(a) * rr
            y = fy + math.sin(a) * rr
            d = S * 0.006 * sc
            dr.ellipse([x - d, y - d, x + d, y + d], fill=rng.choice([(104, 66, 30, 255), (52, 34, 18, 255), (128, 82, 36, 255)]))
    im.resize((512, 512), Image.LANCZOS).save(TEX / 'proc' / 'sunflower.png')


def gen_wheat():
    S = 1024
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    rng = random.Random(52)
    cols = [(186, 154, 72), (204, 170, 82), (168, 138, 62), (216, 184, 96), (156, 128, 58)]
    for _ in range(24):
        bx = rng.uniform(0.10, 0.90)
        lean = rng.uniform(-0.16, 0.16)
        L = rng.uniform(0.62, 0.94)
        pts = [(bx * S, 0.99 * S), ((bx + lean * 0.35) * S, (0.99 - L * 0.45) * S),
               ((bx + lean * 0.7) * S, (0.99 - L * 0.72) * S), ((bx + lean) * S, (0.99 - L) * S)]
        draw_stem(dr, pts, vary(rng.choice(cols), 18, rng), max(2, int(S * 0.005)))
        tx, ty = pts[-1]
        px, py = pts[-2]
        dx, dy = tx - px, ty - py
        ln = math.hypot(dx, dy)
        ux, uy = dx / ln, dy / ln
        nx, ny = -uy, ux
        for j in range(16):
            t = j / 16
            cxp = tx + ux * ln * t + nx * math.sin(j * 1.3) * S * 0.004
            cyp = ty + uy * ln * t + ny * math.sin(j * 1.3) * S * 0.004
            for sgn in (-1, 1):
                col = vary(rng.choice(cols), 18, rng)
                leaf_shape(dr, cxp + nx * sgn * S * 0.012, cyp + ny * sgn * S * 0.012, S * 0.035, S * 0.020,
                           math.atan2(uy, ux) + sgn * 0.55, col)
            for sgn in (-1, 1):
                dr.line([(cxp, cyp), (cxp + ux * S * 0.065 + nx * sgn * S * 0.03, cyp + uy * S * 0.065 + ny * sgn * S * 0.03)],
                        fill=vary((222, 196, 120), 14, rng), width=2)
        leaf_shape(dr, tx + ux * ln * 1.02, ty + uy * ln * 1.02, S * 0.04, S * 0.018, math.atan2(uy, ux),
                   vary(rng.choice(cols), 10, rng))
    im.resize((512, 512), Image.LANCZOS).save(TEX / 'proc' / 'wheat.png')


FEAT_BROW = (58, 42, 32, 255)
FEAT_DARK = (40, 30, 26, 255)
FEAT_LINE = (86, 46, 40, 255)
FEAT_WHITE = (250, 248, 242, 255)
FEAT_IRIS = (72, 92, 108, 255)
FEAT_TONGUE = (190, 86, 86, 255)


def face_expression(expr):
    S = 1024
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)

    class D:
        def line(self, p, q, fill, width):
            dr.line([(p[0] * 2, p[1] * 2), (q[0] * 2, q[1] * 2)], fill=fill, width=int(width * 2))

        def arc(self, b, a0, a1, fill, width):
            dr.arc([b[0] * 2, b[1] * 2, b[2] * 2, b[3] * 2], a0, a1, fill=fill, width=int(width * 2))

        def ellipse(self, b, fill=None, outline=None, width=0):
            dr.ellipse([b[0] * 2, b[1] * 2, b[2] * 2, b[3] * 2], fill=fill, outline=outline, width=int(width * 2))

        def polygon(self, pts, fill):
            dr.polygon([(p[0] * 2, p[1] * 2) for p in pts], fill=fill)

        def pieslice(self, b, a0, a1, fill=None, outline=None, width=0):
            dr.pieslice([b[0] * 2, b[1] * 2, b[2] * 2, b[3] * 2], a0, a1, fill=fill, outline=outline, width=int(width * 2))

    d = D()
    el, er, ey, by, my, cx0 = 176, 336, 212, 158, 348, 256
    eye_l = eye_r = 'open'
    brow_mode = 'normal'
    mouth = 'smile'
    look = (0, 0)
    blush = False
    tears = False
    extra = None
    if expr == 'neutral':
        mouth = 'smile_small'
        look = (0, 2)
    elif expr == 'joy':
        eye_l = eye_r = 'closed_happy'; brow_mode = 'up'; mouth = 'big_smile'; blush = True; extra = 'sparkle'
    elif expr == 'sad':
        eye_l = eye_r = 'down'; brow_mode = 'sad'; mouth = 'frown'; tears = True; look = (0, 4)
    elif expr == 'angry':
        eye_l = eye_r = 'narrow'; brow_mode = 'angry'; mouth = 'angry_open'; blush = True
    elif expr == 'surprise':
        eye_l = eye_r = 'wide'; brow_mode = 'up'; mouth = 'o'
    elif expr == 'laugh':
        eye_l = eye_r = 'closed_happy'; brow_mode = 'up'; mouth = 'laugh'; blush = True; extra = 'laugh_lines'
    elif expr == 'greet':
        brow_mode = 'up'; mouth = 'smile'; blush = True; look = (0, -1)
    elif expr == 'dance':
        eye_l = 'closed_happy'; eye_r = 'open'; mouth = 'smirk'; blush = True; look = (2, 0)
    elif expr == 'bow':
        eye_l = eye_r = 'closed_sad'; mouth = 'smile_small'

    def eye(cx, mode):
        w, h = 54, 34
        if mode == 'closed_happy':
            d.arc([cx - w * 0.55, ey - h * 0.35, cx + w * 0.55, ey + h * 0.75], 200, 340, FEAT_DARK, 7)
            d.line((cx - w * 0.7, ey + h * 0.16), (cx - w * 0.55, ey + h * 0.16), FEAT_DARK, 4)
        elif mode == 'closed_sad':
            d.arc([cx - w * 0.55, ey - h * 0.25, cx + w * 0.55, ey + h * 0.9], 20, 160, FEAT_DARK, 7)
        elif mode == 'wide':
            d.ellipse([cx - w * 0.62, ey - h * 0.78, cx + w * 0.62, ey + h * 0.78], FEAT_WHITE, FEAT_DARK, 4)
            d.ellipse([cx - 13 + look[0], ey - 13 + look[1], cx + 13 + look[0], ey + 13 + look[1]], FEAT_IRIS)
            d.ellipse([cx - 6.5 + look[0], ey - 6.5 + look[1], cx + 6.5 + look[0], ey + 6.5 + look[1]], (20, 16, 14, 255))
            d.ellipse([cx - 8 + look[0], ey - 10 + look[1], cx - 2 + look[0], ey - 4 + look[1]], (255, 255, 255, 240))
        elif mode == 'narrow':
            d.ellipse([cx - w * 0.52, ey - h * 0.32, cx + w * 0.52, ey + h * 0.32], FEAT_WHITE, FEAT_DARK, 4)
            d.ellipse([cx - 12 + look[0], ey - 10 + look[1], cx + 12 + look[0], ey + 10 + look[1]], FEAT_IRIS)
            d.ellipse([cx - 6 + look[0], ey - 5 + look[1], cx + 6 + look[0], ey + 5 + look[1]], (20, 16, 14, 255))
            d.line((cx - w * 0.62, ey), (cx + w * 0.62, ey), FEAT_DARK, 5)
        elif mode == 'down':
            d.ellipse([cx - w * 0.5, ey - h * 0.28, cx + w * 0.5, ey + h * 0.5], FEAT_WHITE, FEAT_DARK, 4)
            d.ellipse([cx - 13, ey - 6, cx + 13, ey + 20], FEAT_IRIS)
            d.ellipse([cx - 6, ey - 1, cx + 6, ey + 12], (20, 16, 14, 255))
            d.ellipse([cx - 7, ey + 4, cx - 2, ey + 9], (255, 255, 255, 230))
            d.arc([cx - w * 0.58, ey - h * 0.5, cx + w * 0.58, ey + h * 0.5], 200, 340, FEAT_DARK, 6)
        else:
            d.ellipse([cx - w * 0.55, ey - h * 0.56, cx + w * 0.55, ey + h * 0.56], FEAT_WHITE, FEAT_DARK, 4)
            d.ellipse([cx - 15 + look[0], ey - 15 + look[1], cx + 15 + look[0], ey + 15 + look[1]], FEAT_IRIS)
            d.ellipse([cx - 7 + look[0], ey - 7 + look[1], cx + 7 + look[0], ey + 7 + look[1]], (20, 16, 14, 255))
            d.ellipse([cx - 9 + look[0], ey - 11 + look[1], cx - 2 + look[0], ey - 4 + look[1]], (255, 255, 255, 240))
            d.arc([cx - w * 0.56, ey - h * 0.6, cx + w * 0.56, ey + h * 0.6], 200, 340, FEAT_DARK, 5)

    eye(el, eye_l)
    eye(er, eye_r)

    def brow(cx, side, mode):
        inner = cx - side * 38
        outer = cx + side * 36
        if mode == 'angry':
            d.line((inner, by + 10), (outer, by - 8), FEAT_BROW, 11)
        elif mode == 'sad':
            d.line((inner, by - 10), (outer, by + 7), FEAT_BROW, 10)
        elif mode == 'up':
            pts = [(inner, by - 12), (cx - side * 10, by - 22), (cx + side * 14, by - 21), (outer, by - 10)]
            for a, b in zip(pts, pts[1:]):
                d.line(a, b, FEAT_BROW, 10)
        else:
            pts = [(inner, by + 2), (cx, by - 5), (outer, by + 1)]
            d.line(pts[0], pts[1], FEAT_BROW, 10)
            d.line(pts[1], pts[2], FEAT_BROW, 10)

    brow(el, -1, brow_mode)
    brow(er, 1, brow_mode)

    def mouth_draw(mode):
        if mode == 'smile':
            d.arc([cx0 - 64, my - 42, cx0 + 64, my + 30], 20, 160, FEAT_LINE, 9)
            d.line((cx0 - 62, my - 8), (cx0 - 66, my - 17), FEAT_LINE, 7)
            d.line((cx0 + 62, my - 8), (cx0 + 66, my - 17), FEAT_LINE, 7)
        elif mode == 'smile_small':
            d.arc([cx0 - 42, my - 28, cx0 + 42, my + 18], 25, 155, FEAT_LINE, 8)
            d.line((cx0 - 40, my - 4), (cx0 - 44, my - 10), FEAT_LINE, 6)
            d.line((cx0 + 40, my - 4), (cx0 + 44, my - 10), FEAT_LINE, 6)
        elif mode == 'big_smile':
            d.pieslice([cx0 - 78, my - 52, cx0 + 78, my + 78], 0, 180, fill=(58, 24, 24, 255), outline=FEAT_LINE, width=8)
            d.pieslice([cx0 - 58, my + 16, cx0 + 58, my + 76], 0, 180, fill=FEAT_TONGUE)
            d.pieslice([cx0 - 62, my - 18, cx0 + 62, my + 32], 0, 180, fill=FEAT_WHITE)
            d.arc([cx0 - 78, my - 52, cx0 + 78, my + 78], 0, 180, FEAT_LINE, 10)
            d.line((cx0 - 74, my + 13), (cx0 - 80, my + 2), FEAT_LINE, 6)
            d.line((cx0 + 74, my + 13), (cx0 + 80, my + 2), FEAT_LINE, 6)
        elif mode == 'frown':
            d.arc([cx0 - 54, my + 2, cx0 + 54, my + 76], 200, 340, FEAT_LINE, 9)
        elif mode == 'o':
            d.ellipse([cx0 - 25, my - 16, cx0 + 25, my + 46], (60, 26, 26, 255), FEAT_LINE, 8)
        elif mode == 'angry_open':
            d.pieslice([cx0 - 56, my - 14, cx0 + 56, my + 58], 180, 360, fill=(58, 22, 22, 255), outline=FEAT_LINE, width=8)
            d.polygon([(cx0 - 44, my + 8), (cx0 + 44, my + 8), (cx0 + 38, my + 18), (cx0 - 38, my + 18)], FEAT_WHITE)
            d.line((cx0, my + 22), (cx0, my + 46), FEAT_LINE, 5)
        elif mode == 'smirk':
            d.arc([cx0 - 56, my - 38, cx0 + 76, my + 30], 25, 150, FEAT_LINE, 9)
            d.line((cx0 + 70, my - 6), (cx0 + 80, my - 16), FEAT_LINE, 7)
        elif mode == 'laugh':
            d.pieslice([cx0 - 84, my - 54, cx0 + 84, my + 84], 0, 180, fill=(52, 20, 20, 255), outline=FEAT_LINE, width=9)
            d.pieslice([cx0 - 66, my + 14, cx0 + 66, my + 82], 0, 180, fill=FEAT_TONGUE)
            d.pieslice([cx0 - 68, my - 18, cx0 + 68, my + 34], 0, 180, fill=FEAT_WHITE)
            d.arc([cx0 - 84, my - 54, cx0 + 84, my + 84], 0, 180, FEAT_LINE, 11)
            d.line((cx0 - 80, my + 10), (cx0 - 88, my - 4), FEAT_LINE, 6)
            d.line((cx0 + 80, my + 10), (cx0 + 88, my - 4), FEAT_LINE, 6)

    if blush:
        d.ellipse([138 - 38, 292 - 18, 138 + 38, 292 + 18], (226, 118, 108, 72))
        d.ellipse([374 - 38, 292 - 18, 374 + 38, 292 + 18], (226, 118, 108, 72))
    if tears:
        for tx in (156, 378):
            d.polygon([(tx, ey + 18), (tx - 9, ey + 38), (tx, ey + 64), (tx + 9, ey + 38)], (96, 166, 228, 205))
            d.ellipse([tx - 4, ey + 34, tx + 4, ey + 46], (220, 240, 255, 200))
    if extra == 'sparkle':
        for sx, sy in [(84, 120), (446, 112), (432, 412)]:
            d.line((sx - 10, sy), (sx + 10, sy), (226, 196, 72, 200), 4)
            d.line((sx, sy - 10), (sx, sy + 10), (226, 196, 72, 200), 4)
    if extra == 'laugh_lines':
        for sx, sy, r in [(92, 330, 1), (430, 326, -1), (100, 380, 1), (424, 372, -1)]:
            d.arc([sx - 24, sy - 20, sx + 24, sy + 20], 20 if r > 0 else 120, 140 if r > 0 else 240, FEAT_LINE, 5)
    mouth_draw(mouth)
    im.resize((512, 512), Image.LANCZOS).save(TEX / 'faces' / f'face_{expr}.png')


EMOTES = [('joy', 'РАДОСТЬ'), ('sad', 'ГРУСТЬ'), ('angry', 'ЗЛОСТЬ'), ('surprise', 'УДИВЛЕНИЕ'),
          ('laugh', 'СМЕХ'), ('greet', 'ПРИВЕТ'), ('dance', 'ТАНЕЦ'), ('bow', 'ПОКЛОН'), ('vibe', 'ТРЕНД')]


def gen_bubbles():
    S = 512
    for eid, label in EMOTES:
        im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        dr = ImageDraw.Draw(im)
        dr.rounded_rectangle([52, 42, 460, 356], radius=62, fill=(0, 0, 0, 70))
        dr.rounded_rectangle([42, 28, 450, 342], radius=62, fill=(248, 246, 238, 244), outline=(90, 82, 72, 255), width=7)
        dr.polygon([(214, 336), (256, 420), (298, 336)], fill=(248, 246, 238, 244))
        dr.line([(212, 338), (256, 421), (300, 338)], fill=(90, 82, 72, 255), width=7, joint='curve')
        cx, cy = 246, 150
        if eid == 'joy':
            dr.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(250, 196, 52, 255), outline=(120, 86, 24, 255), width=6)
            dr.ellipse([cx - 36, cy - 26, cx - 20, cy - 10], fill=(50, 40, 30, 255))
            dr.ellipse([cx + 20, cy - 26, cx + 36, cy - 10], fill=(50, 40, 30, 255))
            dr.arc([cx - 44, cy - 8, cx + 44, cy + 46], 15, 165, fill=(90, 50, 30, 255), width=10)
        elif eid == 'sad':
            dr.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(120, 166, 214, 255), outline=(44, 78, 118, 255), width=6)
            dr.ellipse([cx - 38, cy - 22, cx - 20, cy - 4], fill=(32, 40, 56, 255))
            dr.ellipse([cx + 20, cy - 22, cx + 38, cy - 4], fill=(32, 40, 56, 255))
            dr.arc([cx - 46, cy + 12, cx + 46, cy + 62], 200, 340, fill=(32, 40, 56, 255), width=10)
            dr.polygon([(cx + 36, cy - 4), (cx + 24, cy + 30), (cx + 36, cy + 48), (cx + 48, cy + 30)], fill=(214, 236, 255, 255))
        elif eid == 'angry':
            dr.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(220, 82, 62, 255), outline=(108, 32, 24, 255), width=6)
            for s in (-1, 1):
                dr.line([(cx + s * 18, cy - 36), (cx + s * 54, cy - 8)], fill=(54, 18, 14, 255), width=12)
                dr.line([(cx + s * 18, cy - 36), (cx + s * 48, cy - 14)], fill=(54, 18, 14, 255), width=12)
            dr.ellipse([cx - 36, cy - 6, cx - 16, cy + 6], fill=(54, 18, 14, 255))
            dr.ellipse([cx + 16, cy - 6, cx + 36, cy + 6], fill=(54, 18, 14, 255))
            dr.arc([cx - 44, cy + 16, cx + 44, cy + 66], 195, 345, fill=(54, 18, 14, 255), width=11)
            for s in (-1, 1):
                dr.arc([cx + s * 92 - 24, cy - 42, cx + s * 92 + 24, cy + 10], 270 if s > 0 else 90, 90 if s > 0 else 270,
                       fill=(190, 52, 40, 255), width=12)
        elif eid == 'surprise':
            dr.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(250, 176, 58, 255), outline=(116, 72, 18, 255), width=6)
            dr.ellipse([cx - 42, cy - 40, cx - 14, cy - 8], fill=(255, 255, 250, 255), outline=(54, 36, 24, 255), width=4)
            dr.ellipse([cx + 14, cy - 40, cx + 42, cy - 8], fill=(255, 255, 250, 255), outline=(54, 36, 24, 255), width=4)
            dr.ellipse([cx - 31, cy - 29, cx - 21, cy - 19], fill=(42, 28, 18, 255))
            dr.ellipse([cx + 21, cy - 29, cx + 31, cy - 19], fill=(42, 28, 18, 255))
            dr.ellipse([cx - 20, cy + 16, cx + 20, cy + 62], fill=(66, 30, 24, 255), outline=(54, 26, 18, 255), width=4)
        elif eid == 'laugh':
            dr.ellipse([cx - 72, cy - 68, cx + 72, cy + 68], fill=(252, 206, 64, 255), outline=(122, 86, 20, 255), width=6)
            dr.arc([cx - 48, cy - 34, cx - 14, cy - 4], 200, 340, fill=(54, 36, 24, 255), width=11)
            dr.arc([cx + 14, cy - 34, cx + 48, cy - 4], 200, 340, fill=(54, 36, 24, 255), width=11)
            dr.pieslice([cx - 52, cy - 2, cx + 52, cy + 58], 0, 180, fill=(88, 34, 24, 255), outline=(54, 30, 22, 255), width=5)
            dr.pieslice([cx - 35, cy + 22, cx + 35, cy + 52], 0, 180, fill=(224, 110, 100, 255))
            for s in (-1, 1):
                dr.line([(cx + s * 86, cy - 24), (cx + s * 104, cy - 38)], fill=(214, 160, 44, 255), width=8)
                dr.line([(cx + s * 88, cy + 2), (cx + s * 108, cy + 2)], fill=(214, 160, 44, 255), width=8)
        elif eid == 'greet':
            dr.rounded_rectangle([cx - 34, cy - 12, cx + 34, cy + 64], radius=22, fill=(240, 194, 152, 255), outline=(92, 58, 38, 255), width=6)
            for k in range(4):
                dr.rounded_rectangle([cx - 34 + k * 18, cy - 64 + abs(k - 1.5) * 6, cx - 16 + k * 18, cy + 4], radius=9,
                                     fill=(240, 194, 152, 255), outline=(92, 58, 38, 255), width=5)
            dr.rounded_rectangle([cx - 62, cy + 2, cx - 24, cy + 28], radius=12, fill=(240, 194, 152, 255), outline=(92, 58, 38, 255), width=6)
            dr.arc([cx - 98, cy - 26, cx - 56, cy + 20], 250, 130, fill=(238, 164, 48, 255), width=8)
            dr.arc([cx + 58, cy - 52, cx + 96, cy + 4], 230, 90, fill=(238, 164, 48, 255), width=8)
        elif eid == 'dance':
            dr.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(154, 112, 202, 255), outline=(64, 40, 100, 255), width=6)
            dr.ellipse([cx - 42, cy + 20, cx - 10, cy + 44], fill=(255, 255, 250, 255))
            dr.line([(cx - 12, cy + 32), (cx - 12, cy - 42), (cx + 26, cy - 52), (cx + 26, cy + 22)], fill=(255, 255, 250, 255), width=12)
            dr.ellipse([cx + 12, cy + 2, cx + 44, cy + 26], fill=(255, 255, 250, 255))
            dr.ellipse([cx + 38, cy + 32, cx + 62, cy + 50], fill=(255, 236, 142, 255))
            dr.line([(cx + 60, cy + 40), (cx + 60, cy - 10)], fill=(255, 236, 142, 255), width=9)
        elif eid == 'bow':
            dr.ellipse([cx - 12, cy - 66, cx + 24, cy - 30], fill=(236, 192, 154, 255), outline=(80, 52, 36, 255), width=5)
            dr.polygon([(cx - 4, cy - 30), (cx + 38, cy - 12), (cx + 66, cy + 22), (cx + 38, cy + 56), (cx - 4, cy + 40), (cx - 16, cy + 4)],
                       fill=(84, 116, 164, 255))
            dr.line([(cx + 4, cy - 12), (cx + 30, cy + 36)], fill=(248, 246, 238, 255), width=9)
            dr.line([(cx + 46, cy + 22), (cx + 76, cy + 46)], fill=(236, 192, 154, 255), width=10)
            dr.arc([cx - 92, cy - 10, cx - 44, cy + 60], 250, 100, fill=(238, 164, 48, 255), width=7)
        elif eid == 'vibe':
            dr.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(212, 80, 138, 255), outline=(104, 30, 62, 255), width=6)
            # звезда-танец: фигурка с разведёнными руками и ногами
            dr.ellipse([cx - 15, cy - 54, cx + 15, cy - 24], fill=(255, 255, 250, 255))
            dr.line([(cx, cy - 22), (cx, cy + 14)], fill=(255, 255, 250, 255), width=13)
            dr.line([(cx - 48, cy - 38), (cx, cy - 8), (cx + 48, cy - 38)], fill=(255, 255, 250, 255), width=12, joint='curve')
            dr.line([(cx, cy + 12), (cx - 28, cy + 46)], fill=(255, 255, 250, 255), width=12)
            dr.line([(cx, cy + 12), (cx + 28, cy + 46)], fill=(255, 255, 250, 255), width=12)
            for s in (-1, 1):
                dr.arc([cx + s * 96 - 22, cy - 44, cx + s * 96 + 22, cy + 10], 270 if s > 0 else 90, 90 if s > 0 else 270,
                       fill=(255, 226, 120, 255), width=9)
        f = font(48, True)
        bbox = dr.textbbox((0, 0), label, font=f)
        tw = bbox[2] - bbox[0]
        dr.text((246 - tw / 2, 266), label, font=f, fill=(48, 42, 38, 255))
        im.resize((256, 256), Image.LANCZOS).save(TEX / 'emotions' / f'bubble_{eid}.png')


def gen_misc():
    S = 256
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    cx = cy = 128
    pts = []
    for t in np.linspace(0, 4.3 * math.pi, 120):
        r = 8 + t * 4.2
        pts.append((cx + math.cos(t) * r * 1.05, cy + math.sin(t) * r * 0.8))
    dr.line(pts, fill=(38, 42, 48, 255), width=14)
    dr.line([(cx + 50, cy - 24), (cx + 92, cy - 42)], fill=(38, 42, 48, 255), width=14)
    im.save(TEX / 'faces' / 'naruto_plate.png')


def main():
    gen_water_clouds()
    gen_leaf_card('leaf_poplar', 'poplar', 101)
    gen_leaf_card('leaf_acacia', 'acacia', 102)
    gen_leaf_card('leaf_walnut', 'walnut', 103)
    gen_leaf_card('leaf_fir', 'fir', 104)
    gen_leaf_card('grass_tuft', 'grass', 105)
    gen_sunflower()
    gen_wheat()
    for e in ['neutral', 'joy', 'sad', 'angry', 'surprise', 'laugh', 'greet', 'dance', 'bow']:
        face_expression(e)
    gen_bubbles()
    gen_misc()
    print('procedural textures done')


if __name__ == '__main__':
    main()
