"""Загрузка открытых данных OpenStreetMap для центра станицы Отрадная.
Источник: Overpass API (зеркало maps.mail.ru), лицензия данных ODbL 1.0.
"""
from __future__ import annotations
import json, urllib.parse, urllib.request, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
BBOX = (44.3907, 41.5155, 44.4093, 41.5380)  # центр, храм, рынок, русло Урупа и мост (~1.79 x 2.07 км)
ENDPOINTS = [
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass-api.de/api/interpreter",
]

def build_query(bbox):
    s, w, n, e = bbox
    bb = f"{s},{w},{n},{e}"
    parts = []
    selectors = [
        '["building"]', '["highway"]', '["waterway"]', '["natural"]', '["landuse"]',
        '["leisure"]', '["amenity"]', '["shop"]', '["tourism"]', '["historic"]',
        '["barrier"]', '["man_made"]', '["bridge"]', '["place_of_worship"]',
        '["office"]', '["healthcare"]', '["railway"]', '["power"]', '["name"]',
    ]
    for sel in selectors:
        parts.append(f"nwr{sel}({bb});")
    return "[out:json][timeout:180];\n(\n" + "\n".join("  " + p for p in parts) + "\n);\nout body;\n>;\nout skel qt;"

def main():
    DATA.mkdir(exist_ok=True)
    q = build_query(BBOX)
    (DATA / "overpass_query.overpassql").write_text(q, encoding="utf-8")
    last = None
    for ep in ENDPOINTS:
        for attempt in range(3):
            try:
                print(f"Запрос OSM: {ep} (попытка {attempt+1})", flush=True)
                req = urllib.request.Request(ep, data=urllib.parse.urlencode({"data": q}).encode(),
                                             headers={"User-Agent": "MultiTool-Otradnaya-Game/1.0 (offline game data)"})
                raw = urllib.request.urlopen(req, timeout=180).read()
                data = json.loads(raw)
                if "elements" not in data:
                    raise RuntimeError(str(data)[:300])
                out = DATA / "otradnaya_center.osm.json"
                out.write_bytes(raw)
                meta = {"bbox": BBOX, "source": ep, "license": "ODbL 1.0, © OpenStreetMap contributors",
                        "elements": len(data["elements"]), "osm3s": data.get("osm3s", {})}
                (DATA / "otradnaya_center.meta.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
                print("Сохранено:", out, "элементов:", len(data["elements"]), "байт:", len(raw))
                return
            except Exception as ex:
                last = ex
                print("Ошибка:", ex, flush=True)
                time.sleep(4)
    raise SystemExit(f"Не удалось загрузить OSM: {last}")

if __name__ == "__main__":
    main()


