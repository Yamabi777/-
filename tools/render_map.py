"""Отрисовка карты центра Отрадной из данных OSM (world_data.json) и геометрии 3D-мира.

Выход:
  assets/ui/map_otradnaya.png       — подробная карта с подписями (большая карта по M), 1700×1959
  assets/ui/map_otradnaya_small.png — та же карта 850×980
  assets/ui/map_otradnaya_mini.png  — чистая подложка без подписей для мини-карты, 1700×1959

География на карте совпадает с 3D-миром: границы, парк, река Уруп, старицы и пруды,
поля (FIELD_RECTS из scripts/world_ground.gd) и дорожки парка берутся из тех же данных.
"""
from __future__ import annotations
import json
import math
import random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
D = json.loads((ROOT / 'data/world_data.json').read_text(encoding='utf-8'))
b = D['bounds']
W, H = 1700, 1959  # пропорции 1792.47 × 2066.83 м
OUT = ROOT / 'assets/ui'
OUT.mkdir(parents=True, exist_ok=True)
SPAN_X = b['max_x'] - b['min_x']
SPAN_Z = b['max_z'] - b['min_z']
PX = W / SPAN_X  # пикселей на метр (~0.948)

# Поля повторяют WorldGround.FIELD_RECTS (scripts/world_ground.gd), [x0, z0, x1, z1]
FIELDS = [
    {"name": "sunflower_south", "rect": [520.0, 530.0, 706.0, 760.0], "crop": "sunflower", "label": ["Поля", "подсолнухов"]},
    {"name": "wheat_south", "rect": [536.0, 800.0, 706.0, 990.0], "crop": "wheat", "label": ["Пшеничные", "поля"]},
    {"name": "wheat_north", "rect": [312.0, -440.0, 472.0, -160.0], "crop": "wheat", "label": ["Пшеничные", "поля"]},
]

WATER_RIVER = (54, 122, 172, 255)
WATER_POND = (64, 138, 186, 255)
WATER_EDGE = (150, 208, 238, 255)
LAND = (40, 64, 50)


def P(x, z):
    return ((x - b['min_x']) / SPAN_X * W, (z - b['min_z']) / SPAN_Z * H)


def font(sz, bold=False):
    for p in [('C:/Windows/Fonts/arialbd.ttf' if bold else 'C:/Windows/Fonts/arial.ttf'), 'C:/Windows/Fonts/DejaVuSans.ttf']:
        try:
            return ImageFont.truetype(p, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def pip(x, y, pts):
    """Точка внутри полигона (список [x, z])."""
    c = False
    n = len(pts)
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c


def xs_at(z, pts):
    """Пересечения горизонтали z с полигоном — для подписи реки по руслу."""
    xs = []
    n = len(pts)
    for i in range(n):
        x1, z1 = pts[i]
        x2, z2 = pts[(i + 1) % n]
        if (z1 <= z < z2) or (z2 <= z < z1):
            xs.append(x1 + (z - z1) / (z2 - z1) * (x2 - x1))
    return sorted(xs)


def river_poly(name):
    for wp in D['water_polygons']:
        if wp.get('name') == name:
            return wp['pts']
    return None


def river_center_x(poly, z):
    xs = xs_at(z, poly)
    if not xs:
        return None
    return (xs[0] + xs[-1]) * 0.5


def draw_poly(dr, pts, fill=None, outline=None, width=0):
    if len(pts) > 2 and fill is not None:
        dr.polygon(pts, fill=fill)
    if outline is not None and width > 0:
        dr.line(pts + [pts[0]], fill=outline, width=width, joint='curve')


def field_tile(wpx, hpx, kind):
    if kind == 'sunflower':
        base = (126, 116, 48, 232)
        line = (98, 90, 36, 150)
        border = (214, 196, 98, 255)
    else:
        base = (150, 134, 62, 232)
        line = (116, 102, 42, 150)
        border = (222, 204, 124, 255)
    radius = 12
    tile = Image.new('RGBA', (wpx, hpx), (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    td.rounded_rectangle([0, 0, wpx - 1, hpx - 1], radius=radius, fill=base)
    hatch = Image.new('RGBA', (wpx, hpx), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hatch)
    for k in range(-hpx, wpx + 1, 11):
        hd.line([(k, hpx), (k + hpx, 0)], fill=line, width=2)
    mask = Image.new('L', (wpx, hpx), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, wpx - 1, hpx - 1], radius=radius, fill=255)
    hatch.putalpha(ImageChops.multiply(hatch.getchannel('A'), mask))
    tile.alpha_composite(hatch)
    td.rounded_rectangle([0, 0, wpx - 1, hpx - 1], radius=radius, outline=border, width=3)
    return tile


def rotated_text(text, fnt, fill, stroke, stroke_w, ccw_deg):
    probe = ImageDraw.Draw(Image.new('RGBA', (8, 8)))
    bb = probe.multiline_textbbox((0, 0), text, font=fnt, stroke_width=stroke_w, align='center')
    w = bb[2] - bb[0] + 12
    h = bb[3] - bb[1] + 12
    timg = Image.new('RGBA', (int(w), int(h)), (0, 0, 0, 0))
    td = ImageDraw.Draw(timg)
    td.multiline_text((w * 0.5, h * 0.5), text, font=fnt, fill=fill, stroke_width=stroke_w,
                      stroke_fill=stroke, anchor='mm', align='center', spacing=4)
    return timg.rotate(ccw_deg, expand=True, resample=Image.BICUBIC)


def draw_base():
    rng = random.Random(12)
    img = Image.new('RGB', (W, H), LAND)
    dr = ImageDraw.Draw(img, 'RGBA')
    # лёгкая текстура подложки
    for _ in range(5000):
        x, y = rng.randrange(W), rng.randrange(H)
        c = rng.choice([(46, 72, 56, 55), (34, 56, 44, 60), (52, 78, 58, 45)])
        dr.ellipse([x - 14, y - 14, x + 14, y + 14], fill=c)

    # леса
    for f in D['forests']:
        pts = [P(*p) for p in f['pts']]
        draw_poly(dr, pts, (30, 66, 44, 205), (46, 90, 58, 255), 2)
    # луга, спортплощадки, детские площадки, эстрады
    for g in D['grass']:
        pts = [P(*p) for p in g['pts']]
        if len(pts) < 3:
            continue
        k = g.get('kind', 'grass')
        if k == 'pitch':
            draw_poly(dr, pts, (54, 116, 88, 205), (116, 188, 152, 255), 2)
        elif k == 'playground':
            draw_poly(dr, pts, (148, 124, 90, 205), (198, 172, 128, 255), 2)
        elif k in ('bandstand', 'bleachers'):
            draw_poly(dr, pts, (152, 128, 98, 205), (204, 178, 136, 255), 2)
        else:
            draw_poly(dr, pts, (64, 98, 62, 175), (92, 126, 76, 255), 2)
    # пляжи
    for be in D['beaches']:
        pts = [P(*p) for p in be['pts']]
        draw_poly(dr, pts, (204, 188, 138, 228), (232, 216, 168, 255), 2)
    # промзона
    for ind in D['industrial']:
        pts = [P(*p) for p in ind['pts']]
        draw_poly(dr, pts, (92, 92, 98, 220), (140, 140, 148, 255), 2)

    # поля (как в 3D-мире)
    for fld in FIELDS:
        x0, z0, x1, z1 = fld['rect']
        p0 = P(x0, z0)
        p1 = P(x1, z1)
        wpx = int(round(p1[0] - p0[0]))
        hpx = int(round(p1[1] - p0[1]))
        tile = field_tile(wpx, hpx, fld['crop'])
        img.paste(tile, (int(round(p0[0])), int(round(p0[1]))), tile)

    # вода: малые реки (Уруп уже задан полигоном natural=water, как и в 3D-мире)
    for r in D['rivers']:
        if r.get('name') == 'Уруп':
            continue
        pts = [P(*p) for p in r['pts']]
        if len(pts) < 2:
            continue
        wd = max(5, int(round(r['width'] * PX)))
        dr.line(pts, fill=(176, 160, 116, 225), width=wd + 6, joint='curve')
        dr.line(pts, fill=(58, 126, 172, 255), width=wd, joint='curve')
    # вода: полигоны — Уруп, старицы, пруды
    for wp in D['water_polygons']:
        pts = [P(*p) for p in wp['pts']]
        if len(pts) < 3:
            continue
        col = WATER_RIVER if wp.get('name') == 'Уруп' else WATER_POND
        dr.polygon(pts, fill=col)
    for wp in D['water_polygons']:
        pts = [P(*p) for p in wp['pts']]
        if len(pts) < 3:
            continue
        dr.line(pts + [pts[0]], fill=WATER_EDGE, width=3, joint='curve')

    # парк Японской софоры: газон, деревья, контур
    park_world = D['parks'][0]['pts']
    park_pts = [P(*p) for p in park_world]
    draw_poly(dr, park_pts, (50, 114, 66, 255))
    pxs = [p[0] for p in park_world]
    pzs = [p[1] for p in park_world]
    for _ in range(1700):
        x = rng.uniform(min(pxs), max(pxs))
        z = rng.uniform(min(pzs), max(pzs))
        if not pip(x, z, park_world):
            continue
        cx, cy = P(x, z)
        r = rng.uniform(3.0, 8.0)
        col = rng.choice([(36, 86, 52, 185), (44, 98, 60, 165), (60, 122, 76, 150), (30, 76, 46, 195)])
        dr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    draw_poly(dr, park_pts, None, (148, 208, 132, 255), 5)

    # здания: жилые, затем общественные
    houses = []
    public = []
    for bd in D['buildings']:
        pts = [P(*q) for q in bd['pts']]
        if len(pts) < 3:
            continue
        (houses if bd['kind'] in ('house', 'outbuilding') else public).append((bd, pts))
    for bd, pts in houses:
        if bd['kind'] == 'house':
            dr.polygon(pts, fill=(132, 108, 92, 235), outline=(172, 146, 122, 255))
        else:
            dr.polygon(pts, fill=(104, 92, 82, 200), outline=(140, 124, 108, 255))
    for bd, pts in public:
        dr.polygon(pts, fill=(188, 132, 76, 245), outline=(246, 204, 144, 255))

    # дороги: обводка + полотно
    road_order = {'footway': 0, 'path': 0, 'steps': 0, 'service': 1, 'residential': 2, 'unclassified': 2,
                  'pedestrian': 2, 'tertiary': 3, 'tertiary_link': 3}
    for r in sorted(D['roads'], key=lambda r: road_order.get(r['type'], 1)):
        pts = [P(*p) for p in r['pts']]
        if len(pts) < 2:
            continue
        hw = r['type']
        wd = max(2, int(round(r['width'] * PX)))
        if hw in ('footway', 'path', 'steps'):
            # дорожки парка и тротуары: светлые, чтобы читалась звезда аллей
            wd = max(3, int(round(wd * 1.35)))
            dr.line(pts, fill=(22, 34, 24, 130), width=wd + 2, joint='curve')
            dr.line(pts, fill=(224, 204, 152, 242), width=wd, joint='curve')
            continue
        if hw == 'pedestrian':
            col, casing, extra = (208, 190, 150, 255), (86, 82, 74, 255), 4
        elif hw in ('tertiary', 'tertiary_link'):
            col, casing, extra = (64, 66, 72, 255), (226, 200, 130, 255), 6
        elif hw == 'service':
            col, casing, extra = (92, 94, 96, 255), (58, 60, 62, 255), 2
        else:
            col, casing, extra = (82, 84, 88, 255), (150, 142, 128, 255), 4
        dr.line(pts, fill=casing, width=wd + extra, joint='curve')
        dr.line(pts, fill=col, width=wd, joint='curve')

    # мосты поверх воды
    for br in D['bridges']:
        if br['type'] in ('footway', 'path', 'steps') or br.get('width', 0) < 4.5:
            continue
        pts = [P(*p) for p in br['pts']]
        if len(pts) < 2:
            continue
        wd = max(6, int(round(br['width'] * PX)))
        dr.line(pts, fill=(22, 24, 28, 255), width=wd + 8, joint='curve')
        dr.line(pts, fill=(92, 94, 100, 255), width=wd, joint='curve')
    return img


def put_plate(dr, cx, cy, lines, fnt, fg=(244, 238, 212, 255), bg=(12, 20, 16, 200),
              border=(226, 208, 166, 232), pad_x=14, pad_y=8, gap=4, radius=12, border_w=2):
    widths = []
    for ln in lines:
        bb = dr.textbbox((0, 0), ln, font=fnt)
        widths.append(bb[2] - bb[0])
    tw = max(widths)
    lh = int(fnt.size)
    total_h = len(lines) * lh + (len(lines) - 1) * gap + pad_y * 2
    total_w = tw + pad_x * 2
    dr.rounded_rectangle([cx - total_w * 0.5, cy - total_h * 0.5, cx + total_w * 0.5, cy + total_h * 0.5],
                         radius=radius, fill=bg, outline=border, width=border_w)
    for i, ln in enumerate(lines):
        y = cy - total_h * 0.5 + pad_y + lh * 0.5 + i * (lh + gap)
        dr.text((cx, y), ln, font=fnt, fill=fg, anchor='mm')


def draw_labels(img):
    dr = ImageDraw.Draw(img, 'RGBA')
    # --- подписи улиц ---
    f_st = font(22, True)
    seen = {}
    for r in D['roads']:
        nm = r['name']
        if not nm or r['type'] in ('footway', 'path', 'steps', 'service', 'tertiary_link') or not r['pts']:
            continue
        if seen.get(nm, 0) >= 2:
            continue
        pts = r['pts']
        best = max(zip(pts, pts[1:]), key=lambda ab: math.hypot(ab[1][0] - ab[0][0], ab[1][1] - ab[0][1]))
        if math.hypot(best[1][0] - best[0][0], best[1][1] - best[0][1]) < 55:
            continue
        mx, mz = (best[0][0] + best[1][0]) / 2, (best[0][1] + best[1][1]) / 2
        x, y = P(mx, mz)
        ang = -math.degrees(math.atan2(best[1][1] - best[0][1], best[1][0] - best[0][0]))
        if ang > 90:
            ang -= 180
        if ang < -90:
            ang += 180
        txt = Image.new('RGBA', (max(200, len(nm) * 16), 38), (0, 0, 0, 0))
        td = ImageDraw.Draw(txt)
        bb = td.textbbox((0, 0), nm, font=f_st)
        td.text(((txt.width - (bb[2] - bb[0])) / 2, 3), nm, font=f_st, fill=(240, 226, 190, 255),
                stroke_width=3, stroke_fill=(20, 22, 24, 255))
        txt = txt.rotate(ang, expand=True, resample=Image.BICUBIC)
        img.paste(txt, (int(x - txt.width / 2), int(y - txt.height / 2)), txt)
        seen[nm] = seen.get(nm, 0) + 1

    # --- подписи ключевых объектов OSM ---
    f_poi = font(19, True)
    for p in D['pois']:
        t = p['tags']
        nm = p['name']
        if not nm:
            continue
        show = t.get('amenity') in ('place_of_worship', 'fountain', 'marketplace', 'townhall', 'cafe', 'hospital',
                                    'pharmacy', 'cinema') or t.get('historic')
        if not show:
            continue
        x, y = P(p['x'], p['z'])
        if not (20 < x < W - 20 and 20 < y < H - 20):
            continue
        col = (250, 232, 192, 255) if t.get('amenity') != 'fountain' else (170, 228, 255, 255)
        label = nm
        if 'Рождества' in nm:
            label = 'Храм Рождества Пресвятой Богородицы'
        if '100-летия' in nm:
            label = 'Стела 100-летия станицы'
        if 'Кинотеатр' in nm:
            label = 'Кинотеатр'
        bb = dr.textbbox((0, 0), label, font=f_poi)
        tw = bb[2] - bb[0]
        # кинотеатр в центре парка подписываем снизу, стелу у западного края парка — слева
        if 'Кинотеатр' in nm:
            bx0, by0 = x - tw * 0.5 - 8, y + 12
            dr.rectangle([bx0, by0, bx0 + tw + 16, by0 + 30], fill=(18, 22, 24, 200))
            dr.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(230, 92, 62, 255), outline=(255, 240, 210, 255), width=2)
            dr.text((bx0 + 8, by0 + 3), label, font=f_poi, fill=col)
            continue
        if '100-летия' in nm:
            bx1, by0 = x - 12, y - 24
            dr.rectangle([bx1 - tw - 16, by0, bx1, by0 + 34], fill=(18, 22, 24, 195))
            dr.ellipse([x - 10, y + 2, x + 2, y + 14], fill=(230, 92, 62, 255), outline=(255, 240, 210, 255), width=2)
            dr.text((bx1 - 8 - tw, by0 + 4), label, font=f_poi, fill=col)
            continue
        dr.rectangle([x - 8, y - 23, x + tw + 12, y + 9], fill=(18, 22, 24, 195))
        dr.ellipse([x - 10, y + 2, x + 2, y + 14], fill=(230, 92, 62, 255), outline=(255, 240, 210, 255), width=2)
        dr.text((x + 4, y - 20), label, font=f_poi, fill=col)

    # --- объекты 3D-мира, которых нет в OSM-подписях ---
    f_extra = font(17, True)
    extras = [
        {"pos": (176.7, 295.38), "label": "Вечный огонь", "side": "right", "col": (255, 170, 120, 255)},
        {"pos": (19.0, 231.0), "label": "Ёлка", "side": "right", "col": (255, 208, 120, 255)},
        {"pos": (-150.5, 327.5), "label": "Эстрада", "side": "above", "col": (236, 214, 160, 255)},
        {"pos": (124.0, 304.0), "label": "Детские площадки", "side": "below", "col": (150, 226, 140, 255)},
    ]
    for ex in extras:
        x, y = P(*ex['pos'])
        bb = dr.textbbox((0, 0), ex['label'], font=f_extra)
        tw = bb[2] - bb[0]
        side = ex['side']
        if side == 'left':
            dr.rectangle([x - 14 - tw - 12, y - 17, x - 14, y + 15], fill=(18, 22, 24, 195))
            dr.text((x - 14 - tw - 6, y - 15), ex['label'], font=f_extra, fill=ex['col'])
            dot = (x, y)
        elif side == 'right':
            dr.rectangle([x + 12, y - 17, x + 12 + tw + 14, y + 15], fill=(18, 22, 24, 195))
            dr.text((x + 18, y - 15), ex['label'], font=f_extra, fill=ex['col'])
            dot = (x, y)
        elif side == 'below':
            bx0 = x - tw * 0.5 - 8
            dr.rectangle([bx0, y + 12, bx0 + tw + 16, y + 42], fill=(18, 22, 24, 195))
            dr.text((bx0 + 8, y + 15), ex['label'], font=f_extra, fill=ex['col'])
            dot = (x, y)
        else:
            bx0 = x - tw * 0.5 - 8
            dr.rectangle([bx0, y - 46, bx0 + tw + 16, y - 14], fill=(18, 22, 24, 195))
            dr.text((bx0 + 8, y - 42), ex['label'], font=f_extra, fill=ex['col'])
            dot = (x, y)
        dr.ellipse([dot[0] - 5, dot[1] - 5, dot[0] + 5, dot[1] + 5], fill=(240, 196, 96, 255), outline=(30, 26, 20, 255), width=2)

    # --- подписи водных объектов (по самим данным) ---
    f_water = font(26, True)
    f_water_small = font(20, True)
    # Уруп: подпись вдоль русла, в самой широкой части
    upoly = river_poly('Уруп')
    if upoly:
        z1, z2 = 250.0, 410.0
        c1 = river_center_x(upoly, z1)
        c2 = river_center_x(upoly, z2)
        p1 = P(c1, z1)
        p2 = P(c2, z2)
        mid = ((p1[0] + p2[0]) * 0.5, (p1[1] + p2[1]) * 0.5)
        ccw = -math.degrees(math.atan2(p2[1] - p1[1], p2[0] - p1[0]))
        timg = rotated_text('р. Уруп', font(34, True), (214, 240, 255, 255), (8, 28, 44, 255), 4, ccw)
        img.paste(timg, (int(mid[0] - timg.width * 0.5), int(mid[1] - timg.height * 0.5)), timg)
    # Большой Тегинь: подпись вдоль русла на западе
    for r in D['rivers']:
        if r.get('name') != 'Большой Тегинь':
            continue
        pts = r['pts']
        ang_pt = sorted(pts, key=lambda q: q[1])
        z1, z2 = 260.0, 620.0
        xz1 = min(ang_pt, key=lambda q: abs(q[1] - z1))
        xz2 = min(ang_pt, key=lambda q: abs(q[1] - z2))
        p1 = P(*xz1)
        p2 = P(*xz2)
        mid = ((p1[0] + p2[0]) * 0.5, (p1[1] + p2[1]) * 0.5)
        # небольшой сдвиг вправо от русла, чтобы буквы не тонули в линии реки
        mid = (mid[0] + 16.0, mid[1])
        ccw = -math.degrees(math.atan2(p2[1] - p1[1], p2[0] - p1[0]))
        timg = rotated_text('Большой\nТегинь', font(24, True), (206, 234, 252, 255), (8, 26, 40, 255), 3, ccw)
        img.paste(timg, (int(mid[0] - timg.width * 0.5), int(mid[1] - timg.height * 0.5)), timg)
    # узкая изогнутая старица к северо-западу от Урупа: подпись вдоль русла старицы
    # (точка (279, -687) лежит внутри полигона, направление — по касательной к излучине)
    px, py = P(279.0, -687.0)
    timg = rotated_text('старица', font(22, True), (206, 234, 252, 255), (8, 26, 40, 255), 3, -74.0)
    img.paste(timg, (int(px - timg.width * 0.5), int(py - timg.height * 0.5)), timg)
    # мелкие вытянутые пруды (например, к востоку от парка): подпись вдоль берега
    for wp in D['water_polygons']:
        if wp.get('name'):
            continue
        xs = [q[0] for q in wp['pts']]
        zs = [q[1] for q in wp['pts']]
        cx, cz = (min(xs) + max(xs)) * 0.5, (min(zs) + max(zs)) * 0.5
        wdt, hgt = max(xs) - min(xs), max(zs) - min(zs)
        if 15 < wdt < 30 and 90 < hgt < 160:
            timg = rotated_text('пруд', f_water_small, (200, 232, 250, 255), (8, 26, 40, 255), 3, -90.0)
            px, py = P(cx, cz)
            img.paste(timg, (int(px - timg.width * 0.5), int(py - timg.height * 0.5)), timg)
    # цепочка стариц вдоль Урупа
    c1 = P(714.0, 470.0)
    c2 = P(766.0, 692.0)
    mid = ((c1[0] + c2[0]) * 0.5, (c1[1] + c2[1]) * 0.5)
    ccw = -math.degrees(math.atan2(c2[1] - c1[1], c2[0] - c1[0]))
    timg = rotated_text('старицы Урупа', font(21, True), (200, 232, 250, 255), (8, 26, 40, 255), 3, ccw)
    img.paste(timg, (int(mid[0] - timg.width * 0.5), int(mid[1] - timg.height * 0.5)), timg)

    # --- районы и ключевые подписи (координаты привязаны к 3D-миру) ---
    park_px = P(10.0, 207.0)
    put_plate(dr, park_px[0], park_px[1], ['Парк Японской софоры'], font(23, True),
              fg=(236, 250, 222, 255), bg=(12, 38, 24, 190), border=(150, 214, 136, 235), pad_x=12, pad_y=6)
    sq_px = P(-268.0, 304.0)
    put_plate(dr, sq_px[0], sq_px[1], ['Центральная', 'площадь'], font(24, True),
              fg=(255, 236, 176, 255), bg=(34, 26, 14, 195), border=(236, 208, 140, 235), pad_x=12, pad_y=7)
    # мост через Уруп по данным OSM (первый мост — ул. Балахонова)
    br = D['bridges'][0]
    bmx = (br['pts'][0][0] + br['pts'][1][0]) * 0.5
    bmz = (br['pts'][0][1] + br['pts'][1][1]) * 0.5
    br_px = P(bmx + 150.0, bmz + 18.0)
    put_plate(dr, br_px[0], br_px[1], ['мост через Уруп', 'ул. Балахонова'], font(20, True),
              fg=(236, 242, 250, 255), bg=(14, 24, 32, 200), border=(170, 204, 228, 235), pad_x=12, pad_y=7)
    # поля
    for fld in FIELDS:
        x0, z0, x1, z1 = fld['rect']
        px = P((x0 + x1) * 0.5, (z0 + z1) * 0.5)
        put_plate(dr, px[0], px[1], fld['label'], font(22, True),
                  fg=(252, 240, 190, 255), bg=(44, 38, 14, 175), border=(206, 184, 96, 220), pad_x=10, pad_y=6, radius=10)

    # --- рамка, заголовок и легенда в одном блоке внизу слева ---
    dr.rectangle([0, 0, W - 1, H - 1], outline=(226, 208, 166, 255), width=8)
    px0, py0, px1, py1 = 50, H - 212, 640, H - 38
    dr.rounded_rectangle([px0, py0, px1, py1], radius=18, fill=(18, 22, 24, 212), outline=(226, 208, 166, 255), width=3)
    dr.text((px0 + 26, py0 + 14), 'СТАНИЦА ОТРАДНАЯ · ЦЕНТР', font=font(36, True), fill=(246, 230, 190, 255))
    dr.text((px0 + 28, py0 + 62), 'OSM © OpenStreetMap contributors (ODbL 1.0) · север сверху', font=font(19), fill=(196, 206, 196, 255))
    dr.line([(px0 + 26, py0 + 96), (px1 - 26, py0 + 96)], fill=(226, 208, 166, 120), width=2)
    legend = [
        (WATER_POND, 'Вода'),
        ((56, 122, 72, 255), 'Парк'),
        ((150, 134, 62, 255), 'Поля'),
        ((172, 128, 88, 255), 'Дома'),
        ((110, 112, 118, 255), 'Дороги'),
    ]
    f_leg = font(17, True)
    lx = px0 + 26
    ly = py0 + 112
    for ccol, txt in legend:
        dr.rounded_rectangle([lx, ly, lx + 26, ly + 24], radius=5, fill=ccol, outline=(226, 208, 166, 220), width=2)
        dr.text((lx + 33, ly + 1), txt, font=f_leg, fill=(232, 228, 212, 255))
        bb = dr.textbbox((0, 0), txt, font=f_leg)
        lx += 33 + (bb[2] - bb[0]) + 20


def main():
    # подробная карта с подписями
    big = draw_base()
    draw_labels(big)
    big.save(OUT / 'map_otradnaya.png')
    big.resize((850, 980), Image.LANCZOS).save(OUT / 'map_otradnaya_small.png')
    # чистая подложка для мини-карты (без надписей, рамок и легенды)
    mini = draw_base()
    mini.save(OUT / 'map_otradnaya_mini.png')
    print('map saved', big.size, 'mini saved', mini.size)


if __name__ == '__main__':
    main()
