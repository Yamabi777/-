"""Подготовка офлайн-данных мира Отрадной для Godot.
Вход: data/otradnaya_center.osm.json (Overpass, ODbL).
Выход: data/world_data.json в локальных метрах (x — восток, z — юг, y — вверх).
"""
from __future__ import annotations
import json, math, hashlib, re, collections
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
D = json.loads((ROOT/'data/otradnaya_center.osm.json').read_text(encoding='utf-8'))
META = json.loads((ROOT/'data/otradnaya_center.meta.json').read_text(encoding='utf-8'))
S, W, N, E = META['bbox']
LAT0 = (S + N) / 2.0
LON0 = (W + E) / 2.0
MLAT = META['meters_per_deg_lat']
MLON = META['meters_per_deg_lon']
MIN_X = (W - LON0) * MLON
MAX_X = (E - LON0) * MLON
MIN_Z = (LAT0 - N) * MLAT
MAX_Z = (LAT0 - S) * MLAT
MARGIN = 30.0

def xz(lat, lon):
    return [(lon - LON0) * MLON, (LAT0 - lat) * MLAT]

def xz1(lat, lon):
    x, z = xz(lat, lon)
    return [x, z]

def rdp(points, eps):
    if len(points) < 3: return points
    def perp(p, a, b):
        ax, az = a; bx, bz = b; px, pz = p
        dx, dz = bx - ax, bz - az
        L2 = dx * dx + dz * dz
        if L2 < 1e-9: return math.hypot(px - ax, pz - az)
        t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L2))
        return math.hypot(px - (ax + t * dx), pz - (az + t * dz))
    def rec(lo, hi, keep):
        if hi <= lo + 1: return
        a, b = points[lo], points[hi]
        md, mi = -1.0, -1
        for i in range(lo + 1, hi):
            d = perp(points[i], a, b)
            if d > md: md, mi = d, i
        if md > eps:
            keep.add(mi); rec(lo, mi, keep); rec(mi, hi, keep)
    keep = {0, len(points) - 1}
    rec(0, len(points) - 1, keep)
    return [points[i] for i in sorted(keep)]

def clip_polygon(poly, xmin, xmax, zmin, zmax):
    def clip_edge(points, inside, intersect):
        if not points: return []
        out = []
        prev = points[-1]; prev_in = inside(prev)
        for cur in points:
            cur_in = inside(cur)
            if cur_in:
                if not prev_in: out.append(intersect(prev, cur))
                out.append(cur)
            elif prev_in:
                out.append(intersect(prev, cur))
            prev, prev_in = cur, cur_in
        return out
    def ix(xc):
        return lambda a, b: [xc, a[1] + (b[1] - a[1]) * (xc - a[0]) / (b[0] - a[0] + 1e-12)]
    def iz(zc):
        return lambda a, b: [a[0] + (b[0] - a[0]) * (zc - a[1]) / (b[1] - a[1] + 1e-12), zc]
    pts = poly
    for inside, inter in [
        (lambda p: p[0] >= xmin, ix(xmin)), (lambda p: p[0] <= xmax, ix(xmax)),
        (lambda p: p[1] >= zmin, iz(zmin)), (lambda p: p[1] <= zmax, iz(zmax)),
    ]:
        pts = clip_edge(pts, inside, inter)
        if not pts: return []
    # remove duplicate vertices
    out = []
    for p in pts:
        if not out or math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) > 0.05:
            out.append(p)
    if len(out) > 1 and math.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) < 0.05:
        out.pop()
    return out if len(out) >= 3 else []

def clip_segment(a, b, xmin, xmax, zmin, zmax):
    # Liang–Barsky
    dx, dz = b[0] - a[0], b[1] - a[1]
    t0, t1 = 0.0, 1.0
    for p, q in [(-dx, a[0] - xmin), (dx, xmax - a[0]), (-dz, a[1] - zmin), (dz, zmax - a[1])]:
        if abs(p) < 1e-12:
            if q < 0: return None
        else:
            r = q / p
            if p < 0:
                if r > t1: return None
                if r > t0: t0 = r
            else:
                if r < t0: return None
                if r < t1: t1 = r
    return ([a[0] + t0 * dx, a[1] + t0 * dz], [a[0] + t1 * dx, a[1] + t1 * dz])

def clip_polyline(points, xmin, xmax, zmin, zmax):
    out = []
    for a, b in zip(points, points[1:]):
        seg = clip_segment(a, b, xmin, xmax, zmin, zmax)
        if not seg: continue
        s, e = seg
        if not out or math.hypot(out[-1][0] - s[0], out[-1][1] - s[1]) > 0.05:
            out.append(s)
        out.append(e)
    return out

def area(poly):
    a = 0.0
    for i in range(len(poly)):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % len(poly)]
        a += x1 * z2 - x2 * z1
    return a * 0.5

def centroid(poly):
    a = area(poly)
    if abs(a) < 1e-6:
        return [sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)]
    cx = cz = 0.0
    for i in range(len(poly)):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % len(poly)]
        f = x1 * z2 - x2 * z1
        cx += (x1 + x2) * f; cz += (z1 + z2) * f
    return [cx / (6 * a), cz / (6 * a)]

def obb(poly):
    best = None
    n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % n]
        ang = math.atan2(z2 - z1, x2 - x1)
        ux, uz = math.cos(ang), math.sin(ang)
        vx, vz = -uz, ux
        us = [p[0] * ux + p[1] * uz for p in poly]
        vs = [p[0] * vx + p[1] * vz for p in poly]
        minu, maxu, minv, maxv = min(us), max(us), min(vs), max(vs)
        ar = (maxu - minu) * (maxv - minv)
        if best is None or ar < best[0]:
            cu, cv = (minu + maxu) / 2, (minv + maxv) / 2
            cx, cz = cu * ux + cv * vx, cu * uz + cv * vz
            best = (ar, cx, cz, ux, uz, vx, vz, maxu - minu, maxv - minv, ang)
    ar, cx, cz, ux, uz, vx, vz, w, d, ang = best
    # ensure width >= depth for predictable roofs: swap axes if needed
    if d > w:
        w, d = d, w
        ux, uz, vx, vz = vx, vz, -ux, -uz
        ang = math.atan2(uz, ux)
    return {'cx': cx, 'cz': cz, 'w': w, 'd': d, 'phi': ang, 'ux': ux, 'uz': uz, 'vx': vx, 'vz': vz,
            'area_box': ar, 'fill': abs(area(poly)) / ar if ar > 1e-6 else 0.0}

def hnum(s, default=0.0):
    try:
        m = re.search(r'[-+]?\d+(?:[.,]\d+)?', str(s))
        return float(m.group(0).replace(',', '.')) if m else default
    except Exception:
        return default

def hsh(osm_id, salt=''):
    return int(hashlib.md5(f'{osm_id}:{salt}'.encode()).hexdigest()[:8], 16)

def kind_of(t):
    b = t.get('building', '')
    if t.get('amenity') == 'place_of_worship' or b in ('church', 'chapel', 'cathedral') or t.get('religion'): return 'church'
    if t.get('amenity') == 'school' or b == 'school': return 'school'
    if t.get('amenity') == 'hospital' or t.get('healthcare') or b == 'hospital': return 'hospital'
    if t.get('shop') or b in ('retail', 'commercial', 'supermarket'): return 'retail'
    if t.get('amenity') in ('community_centre', 'theatre', 'cinema', 'arts_centre', 'public_building', 'townhall', 'cafe', 'restaurant', 'bank', 'post_office', 'pharmacy', 'kindergarten', 'library', 'courthouse', 'police') or t.get('office') or t.get('tourism') in ('museum', 'hotel'): return 'public'
    if b in ('apartments', 'dormitory', 'residential'): return 'apartments'
    if b in ('garage', 'garages', 'shed', 'hut', 'roof', 'carport', 'farm_auxiliary', 'greenhouse', 'service', 'transformer_tower', 'kiosk'): return 'outbuilding'
    if b == 'house' or b == 'detached' or b == 'semidetached_house' or b == 'terrace': return 'house'
    return 'house' if b in ('yes', '') else 'public'

nodes = {e['id']: (e['lat'], e['lon']) for e in D['elements'] if e['type'] == 'node'}
ways = [e for e in D['elements'] if e['type'] == 'way' and e.get('tags')]
way_by_id = {w['id']: w for w in ways}

def way_local_pts(w, close=True):
    pts = []
    for nid in w.get('nodes', []):
        if nid in nodes:
            p = xz1(*nodes[nid])
            if not pts or math.hypot(p[0] - pts[-1][0], p[1] - pts[-1][1]) > 0.02:
                pts.append(p)
    if close and len(pts) > 2 and math.hypot(pts[0][0] - pts[-1][0], pts[0][1] - pts[-1][1]) < 0.1:
        pts.pop()
    return pts

# ---------- roads first (for facade orientation) ----------
ROAD_WIDTHS = {'tertiary': 8.6, 'tertiary_link': 5.5, 'secondary': 9.5, 'primary': 11.0, 'residential': 6.0,
               'unclassified': 6.0, 'service': 4.0, 'living_street': 4.5, 'pedestrian': 5.0, 'footway': 2.2,
               'path': 1.9, 'steps': 1.9, 'track': 4.0, 'cycleway': 2.2}
roads = []
for w in ways:
    t = w['tags']; hw = t.get('highway')
    if hw not in ROAD_WIDTHS: continue
    pts = way_local_pts(w, close=False)
    if len(pts) < 2: continue
    pts = clip_polyline(pts, MIN_X - MARGIN, MAX_X + MARGIN, MIN_Z - MARGIN, MAX_Z + MARGIN)
    if len(pts) < 2: continue
    pts = rdp(pts, 0.25 if hw in ('footway', 'path', 'steps') else 0.45)
    width = hnum(t.get('width'), ROAD_WIDTHS[hw])
    if width <= 0 or width > 25: width = ROAD_WIDTHS[hw]
    surface = t.get('surface', '')
    if hw in ('pedestrian', 'footway', 'path', 'steps'): surface = surface or 'paving'
    elif hw in ('tertiary', 'tertiary_link', 'secondary', 'primary', 'residential', 'unclassified', 'service'): surface = surface or 'asphalt'
    else: surface = surface or 'ground'
    roads.append({'id': w['id'], 'name': t.get('name', ''), 'type': hw, 'pts': [[round(p[0], 2), round(p[1], 2)] for p in pts],
                  'width': round(width, 2), 'surface': surface, 'bridge': t.get('bridge') == 'yes' or t.get('bridge') in ('viaduct', 'boardwalk'),
                  'layer': int(hnum(t.get('layer'), 0)), 'oneway': t.get('oneway', '')})
road_segments = []
for r in roads:
    if r['type'] in ('footway', 'path', 'steps', 'track'): continue
    for a, b in zip(r['pts'], r['pts'][1:]):
        road_segments.append((a, b, r['width']))

def nearest_road_info(cx, cz, max_dist=40.0):
    best = None
    for a, b, wd in road_segments:
        dx, dz = b[0] - a[0], b[1] - a[1]; L2 = dx * dx + dz * dz
        if L2 < 1e-6: continue
        t = max(0.0, min(1.0, ((cx - a[0]) * dx + (cz - a[1]) * dz) / L2))
        px, pz = a[0] + t * dx, a[1] + t * dz
        d = math.hypot(cx - px, cz - pz) - wd * 0.5
        if best is None or d < best[0]: best = (d, px, pz)
    if best is None or best[0] > max_dist: return None
    return best

# ---------- buildings ----------
buildings = []
for w in ways:
    t = w['tags']
    if 'building' not in t and 'building:part' not in t: continue
    if t.get('building') == 'no': continue
    poly = way_local_pts(w, close=True)
    if len(poly) < 3: continue
    ar = abs(area(poly))
    if ar < 8 or ar > 16000: continue
    c = centroid(poly)
    if not (MIN_X - 8 <= c[0] <= MAX_X + 8 and MIN_Z - 8 <= c[1] <= MAX_Z + 8): continue
    clip = clip_polygon(poly, MIN_X - 20, MAX_X + 20, MIN_Z - 20, MAX_Z + 20)
    if len(clip) < 3 or abs(area(clip)) < 6: continue
    kind = kind_of(t)
    lv_tag = t.get('building:levels')
    if lv_tag:
        levels = max(1, int(round(hnum(lv_tag, 1))))
    else:
        h = hsh(w['id'])
        if kind == 'house': levels = 2 if (h % 11 == 0) else 1
        elif kind == 'apartments': levels = 3 + (h % 3)
        elif kind == 'school': levels = 3
        elif kind == 'hospital': levels = 3
        elif kind == 'public': levels = 1 + (h % 3)
        elif kind == 'church': levels = 4
        elif kind == 'outbuilding': levels = 1
        else: levels = 1 + (h % 2)
    levels = min(levels, 9)
    h_tag = t.get('height')
    wall_h = hnum(h_tag, levels * 3.0 + 0.25) if h_tag else levels * 3.0 + 0.25
    wall_h = max(2.7, min(wall_h, 32.0))
    if kind == 'house' and levels > 2: levels = 2
    if kind == 'outbuilding': wall_h = min(wall_h, 2.7)
    o = obb(clip)
    h = hsh(w['id'], 'style')
    rs = t.get('roof:shape', '').lower()
    flat_like = rs in ('flat', 'skillion') or kind in ('outbuilding',)
    if not flat_like and o['fill'] < 0.72: flat_like = True
    if kind == 'church': roof_kind = 'flat'
    elif flat_like: roof_kind = 'flat' if (h % 3) else 'skillion'
    else:
        opts = ['gable', 'gable', 'gable', 'hip', 'gable', 'shed'] if kind == 'house' else ['hip', 'gable', 'flat', 'hip']
        roof_kind = opts[h % len(opts)]
    if rs in ('gable', 'gabled', 'hipped', 'hip', 'half-hipped', 'pyramidal', 'skillion', 'flat') and not (o['fill'] < 0.6):
        roof_kind = {'gabled': 'gable', 'hipped': 'hip', 'pyramidal': 'hip', 'skillion': 'skillion', 'flat': 'flat'}.get(rs, rs)
    roof_h = 0.35 if roof_kind in ('flat', 'skillion') else (1.9 + (h % 5) * 0.12 + (0.35 if o['d'] > 9 else 0.0))
    # roof material: slate (grey asbestos), metal, tile
    rm = t.get('roof:material', '').lower()
    if 'tile' in rm or 'череп' in rm: roof_mat = 'tile'
    elif 'metal' in rm or 'желез' in rm or 'профлист' in rm: roof_mat = 'metal'
    elif rm: roof_mat = 'slate'
    else:
        rh = hsh(w['id'], 'roofmat') % 100
        roof_mat = 'slate' if rh < 46 else ('metal' if rh < 80 else 'tile')
    if kind in ('public', 'school', 'hospital', 'retail') and roof_kind == 'flat': roof_mat = 'flat'
    # facade material
    fm = (t.get('building:material', '') + ' ' + t.get('facade:material', '')).lower()
    if kind in ('church',): facade = 'brick_red'
    elif 'brick' in fm or 'кирпич' in fm: facade = 'brick_red' if h % 2 else 'brick_light'
    elif 'wood' in fm or 'дерев' in fm: facade = 'wood'
    elif fm.strip() and fm.strip() not in ('', 'plaster'): facade = 'plaster_cream'
    else:
        fh = hsh(w['id'], 'facade') % 100
        if kind in ('public', 'school', 'hospital', 'retail'):
            facade = ['plaster_cream', 'plaster_white', 'plaster_beige', 'brick_red', 'plaster_lightblue'][fh % 5]
        elif kind == 'apartments':
            facade = ['brick_red', 'brick_light', 'plaster_beige', 'plaster_cream'][fh % 4]
        elif kind == 'house':
            facade = ('brick_red' if fh < 14 else 'brick_light' if fh < 24 else 'wood' if fh < 32 else
                      ['plaster_cream', 'plaster_beige', 'plaster_white', 'plaster_olive', 'plaster_pink', 'plaster_lightblue', 'plaster_yellow'][fh % 7])
        else:
            facade = ['wood', 'corrugated', 'brick_light'][fh % 3]
    if facade == 'wood' and roof_mat == 'flat': roof_mat = 'slate'
    # front side
    info = nearest_road_info(c[0], c[1], 32.0)
    front = 'nz'
    if info:
        _, px, pz = info
        dx, dz = px - o['cx'], pz - o['cz']
        lu = dx * o['ux'] + dz * o['uz']; lv = dx * o['vx'] + dz * o['vz']
        if abs(lu) / max(o['w'], 1) > abs(lv) / max(o['d'], 1):
            front = 'px' if lu >= 0 else 'nx'
        else:
            front = 'pz' if lv >= 0 else 'nz'
    name = t.get('name', '')
    addr = ' '.join(x for x in [t.get('addr:street', ''), t.get('addr:housenumber', '')] if x).strip()
    small = ar < 16 or kind == 'outbuilding'
    buildings.append({
        'id': w['id'], 'kind': kind, 'name': name, 'addr': addr,
        'levels': levels, 'wall_h': round(wall_h, 2), 'roof_h': round(roof_h, 2),
        'roof_kind': roof_kind, 'roof_mat': roof_mat, 'facade': facade,
        'pts': [[round(p[0], 2), round(p[1], 2)] for p in clip],
        'cx': round(o['cx'], 2), 'cz': round(o['cz'], 2), 'w': round(o['w'], 2), 'd': round(o['d'], 2),
        'phi': round(o['phi'], 5), 'rot_y': round(-o['phi'], 5), 'fill': round(o['fill'], 3),
        'front': front, 'area': round(ar, 1), 'small': small,
        'amenity': t.get('amenity', ''), 'shop': t.get('shop', ''), 'tourism': t.get('tourism', ''),
        'office': t.get('office', ''), 'religion': t.get('religion', ''), 'description': t.get('description', ''),
        'website': t.get('website', ''), 'phone': t.get('phone', ''),
    })
print('buildings', len(buildings), collections.Counter(b['kind'] for b in buildings))

# ---------- water polygons, rivers, green areas ----------
water_polys, rivers, parks, forests, grass, beaches, industrial = [], [], [], [], [], [], []
for w in ways:
    t = w['tags']; wid = w['id']
    is_water = t.get('natural') == 'water' or t.get('water') == 'river' or t.get('waterway') == 'riverbank'
    if is_water:
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X - 25, MAX_X + 25, MIN_Z - 25, MAX_Z + 25)
            if len(cl) >= 3 and abs(area(cl)) > 35:
                cl = rdp(cl + [cl[0]], 0.9)[:-1] or cl
                water_polys.append({'id': wid, 'name': t.get('name', ''), 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
        continue
    if t.get('waterway') in ('river', 'stream', 'canal'):
        pts = way_local_pts(w, close=False)
        cl = clip_polyline(pts, MIN_X - 20, MAX_X + 20, MIN_Z - 20, MAX_Z + 20)
        if len(cl) >= 2:
            cl = rdp(cl, 2.5)
            rivers.append({'id': wid, 'name': t.get('name', ''), 'type': t.get('waterway'), 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl],
                           'width': round(hnum(t.get('width'), 8.0 if t.get('waterway') == 'river' else 3.5), 2)})
        continue
    if t.get('leisure') == 'park':
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X, MAX_X, MIN_Z, MAX_Z)
            if len(cl) >= 3: parks.append({'id': wid, 'name': t.get('name', 'Парк'), 'kind': 'park', 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
        continue
    if t.get('leisure') in ('pitch', 'playground', 'garden', 'bandstand', 'bleachers') or t.get('landuse') == 'grass':
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X, MAX_X, MIN_Z, MAX_Z)
            if len(cl) >= 3 and abs(area(cl)) > 15:
                grass.append({'id': wid, 'name': t.get('name', ''), 'kind': t.get('leisure', t.get('landuse', 'grass')), 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
        continue
    if t.get('natural') == 'wood' or t.get('landuse') == 'forest':
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X, MAX_X, MIN_Z, MAX_Z)
            if len(cl) >= 3 and abs(area(cl)) > 120:
                cl = rdp(cl + [cl[0]], 2.5)[:-1] or cl
                forests.append({'id': wid, 'name': t.get('name', ''), 'kind': 'forest', 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
        continue
    if t.get('natural') in ('grassland', 'scrub'):
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X, MAX_X, MIN_Z, MAX_Z)
            if len(cl) >= 3 and abs(area(cl)) > 80: grass.append({'id': wid, 'name': '', 'kind': 'meadow', 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
    if t.get('natural') == 'beach':
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X, MAX_X, MIN_Z, MAX_Z)
            if len(cl) >= 3: beaches.append({'id': wid, 'name': '', 'kind': 'beach', 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
    if t.get('landuse') == 'industrial':
        poly = way_local_pts(w, close=True)
        if len(poly) >= 3:
            cl = clip_polygon(poly, MIN_X, MAX_X, MIN_Z, MAX_Z)
            if len(cl) >= 3: industrial.append({'id': wid, 'pts': [[round(p[0], 2), round(p[1], 2)] for p in cl]})
print('water', len(water_polys), 'rivers', len(rivers), 'parks', len(parks), 'forests', len(forests), 'grass', len(grass))

# ---------- POIs ----------
pois = []
for e in D['elements']:
    t = e.get('tags', {})
    if not t: continue
    if e['type'] == 'node': lat, lon = e['lat'], e['lon']
    elif e['type'] == 'way':
        ps = [nodes[i] for i in e.get('nodes', []) if i in nodes]
        if not ps: continue
        lat = sum(p[0] for p in ps) / len(ps); lon = sum(p[1] for p in ps) / len(ps)
    else: continue
    x, z = xz(lat, lon)
    if not (MIN_X <= x <= MAX_X and MIN_Z <= z <= MAX_Z): continue
    keys = ('amenity', 'shop', 'tourism', 'historic', 'leisure', 'office', 'healthcare', 'place_of_worship', 'memorial', 'bridge', 'highway', 'waterway', 'natural', 'barrier', 'man_made')
    if not any(k in t for k in keys): continue
    if e['type'] == 'way' and 'highway' in t and not t.get('name') and 'bridge' not in t: continue
    pois.append({'id': e['id'], 'type': e['type'], 'name': t.get('name', ''), 'x': round(x, 2), 'z': round(z, 2),
                 'tags': {k: v for k, v in t.items() if k in keys or k in ('name', 'opening_hours', 'phone', 'website', 'addr:street', 'addr:housenumber')}})
print('pois', len(pois))

bridges = [{'id': r['id'], 'name': r['name'], 'type': r['type'], 'pts': r['pts'], 'width': r['width']} for r in roads if r['bridge']]

data = {
    'source': 'OpenStreetMap contributors, ODbL 1.0',
    'bbox_wgs84': [S, W, N, E], 'center': {'lat': LAT0, 'lon': LON0},
    'meters_per_deg': {'lat': MLAT, 'lon': MLON},
    'bounds': {'min_x': round(MIN_X, 2), 'max_x': round(MAX_X, 2), 'min_z': round(MIN_Z, 2), 'max_z': round(MAX_Z, 2),
               'width': round(MAX_X - MIN_X, 2), 'height': round(MAX_Z - MIN_Z, 2)},
    'buildings': buildings, 'roads': roads, 'water_polygons': water_polys, 'rivers': rivers,
    'parks': parks, 'forests': forests, 'grass': grass, 'beaches': beaches, 'industrial': industrial,
    'pois': pois, 'bridges': bridges,
}
out = ROOT / 'data/world_data.json'
out.write_text(json.dumps(data, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
print('saved', out, out.stat().st_size, 'bytes')
