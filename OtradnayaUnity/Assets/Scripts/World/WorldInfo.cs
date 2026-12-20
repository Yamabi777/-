using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Otradnaya
{
    public class RoadData
    {
        public int id;
        public string name = "";
        public string type = "";
        public string surface = "asphalt";
        public float width = 6f;
        public bool bridge;
        public Vector2[] pts;
    }

    public class BuildingInfo
    {
        public int id;
        public string name = "";
        public string kind = "";
        public string facade = "";
        public string roofMat = "";
        public string addr = "";
        public float cx, cz, w, d, rotY, wallH, roofH, levels;
        public string roofKind = "";
        public string front = "";
        public bool enterable;
        public bool small;
    }

    /// <summary>Загруженные данные мира (world_data.json + info.json из экспорта).</summary>
    public class WorldInfo
    {
        public Dictionary<string, object> rawData = new Dictionary<string, object>();
        public Dictionary<string, object> rawInfo = new Dictionary<string, object>();
        public float minX, maxX, minZ, maxZ;
        public List<RoadData> roads = new List<RoadData>();
        public List<BuildingInfo> buildings = new List<BuildingInfo>();
        public Dictionary<int, BuildingInfo> buildingById = new Dictionary<int, BuildingInfo>();
        public List<Vector2[]> waterPolygons = new List<Vector2[]>();
        public List<string> waterNames = new List<string>();
        public List<Vector2[]> parks = new List<Vector2[]>();
        public List<Dictionary<string, object>> pois = new List<Dictionary<string, object>>();
        public Vector3[] navSpots = new Vector3[0];
        public List<Dictionary<string, object>> parkedSpots = new List<Dictionary<string, object>>();
        public Dictionary<string, object> landmarks = new Dictionary<string, object>();
        public Dictionary<string, Dictionary<string, object>> enterables = new Dictionary<string, Dictionary<string, object>>();
        public List<MarkerData> markers = new List<MarkerData>();

        public class MarkerData
        {
            public Vector2 pos;
            public string label;
            public Color color;
            public bool major;
            public float minSpan;
        }

        public static WorldInfo Load(string streamingAssets)
        {
            var wi = new WorldInfo();
            string worldDir = Path.Combine(streamingAssets, "world");
            string dataPath = Path.Combine(streamingAssets, "data", "world_data.json");
            wi.rawData = Json.Obj(Json.Parse(File.ReadAllText(dataPath)));
            wi.rawInfo = Json.Obj(Json.Parse(File.ReadAllText(Path.Combine(worldDir, "info.json"))));
            var bounds = Json.O(wi.rawData, "bounds");
            wi.minX = Json.F(bounds, "min_x");
            wi.maxX = Json.F(bounds, "max_x");
            wi.minZ = Json.F(bounds, "min_z");
            wi.maxZ = Json.F(bounds, "max_z");

            foreach (var o in Json.L(wi.rawData, "roads"))
            {
                var rd = Json.Obj(o);
                var r = new RoadData();
                r.id = Json.I(rd, "id");
                r.name = Json.S(rd, "name");
                r.type = Json.S(rd, "type");
                r.surface = Json.S(rd, "surface", "asphalt");
                r.width = Json.F(rd, "width", 6f);
                r.bridge = Json.B(rd, "bridge");
                var pts = Json.L(rd, "pts");
                var arr = new Vector2[pts.Count];
                for (int i = 0; i < pts.Count; i++) arr[i] = Json.V2(pts[i]);
                r.pts = arr;
                wi.roads.Add(r);
            }
            foreach (var o in Json.L(wi.rawInfo, "buildings"))
            {
                var bd = Json.Obj(o);
                var b = new BuildingInfo();
                b.id = Json.I(bd, "id");
                b.name = Json.S(bd, "name");
                b.kind = Json.S(bd, "kind");
                b.facade = Json.S(bd, "facade");
                b.roofMat = Json.S(bd, "roof_mat");
                b.addr = Json.S(bd, "addr");
                b.cx = Json.F(bd, "cx");
                b.cz = Json.F(bd, "cz");
                b.w = Json.F(bd, "w");
                b.d = Json.F(bd, "d");
                b.rotY = Json.F(bd, "rot_y");
                b.wallH = Json.F(bd, "wall_h");
                b.roofH = Json.F(bd, "roof_h");
                b.levels = Json.F(bd, "levels", 1f);
                b.roofKind = Json.S(bd, "roof_kind");
                b.front = Json.S(bd, "front");
                b.enterable = Json.B(bd, "enterable");
                b.small = Json.B(bd, "small");
                wi.buildings.Add(b);
                wi.buildingById[b.id] = b;
            }
            foreach (var o in Json.L(wi.rawData, "water_polygons"))
            {
                var wp = Json.Obj(o);
                var pts = Json.L(wp, "pts");
                var arr = new Vector2[pts.Count];
                for (int i = 0; i < pts.Count; i++) arr[i] = Json.V2(pts[i]);
                if (arr.Length >= 3)
                {
                    wi.waterPolygons.Add(arr);
                    wi.waterNames.Add(Json.S(wp, "name"));
                }
            }
            foreach (var o in Json.L(wi.rawData, "parks"))
            {
                var pts = Json.L(Json.Obj(o), "pts");
                var arr = new Vector2[pts.Count];
                for (int i = 0; i < pts.Count; i++) arr[i] = Json.V2(pts[i]);
                if (arr.Length >= 3) wi.parks.Add(arr);
            }
            foreach (var o in Json.L(wi.rawData, "pois"))
            {
                wi.pois.Add(Json.Obj(o));
            }
            var navList = Json.L(wi.rawInfo, "nav_spots");
            wi.navSpots = new Vector3[navList.Count];
            for (int i = 0; i < navList.Count; i++) wi.navSpots[i] = Json.V3(navList[i], new Vector3(0, 0.06f, 0));
            foreach (var o in Json.L(wi.rawInfo, "parked_spots"))
            {
                wi.parkedSpots.Add(Json.Obj(o));
            }
            wi.landmarks = Json.O(wi.rawInfo, "landmarks");
            var ent = Json.O(wi.rawInfo, "enterables");
            foreach (var kv in ent)
            {
                wi.enterables[kv.Key] = Json.Obj(kv.Value);
            }
            wi.BuildMarkers();
            return wi;
        }

        public Vector3 LandmarkVec(string key)
        {
            object v;
            if (landmarks.TryGetValue(key, out v))
            {
                var d = v as Dictionary<string, object>;
                if (d != null) return new Vector3(Json.F(d, "x"), Json.F(d, "y"), Json.F(d, "z"));
            }
            return Vector3.zero;
        }

        public bool HasLandmark(string key)
        {
            return landmarks.ContainsKey(key);
        }

        private void BuildMarkers()
        {
            var labels = new Dictionary<int, string>
            {
                { 854251642, "Пятёрочка" }, { 96914106, "Аптека" }, { 94158161, "Администрация" }, { 854304519, "Кафе «Софора»" }
            };
            foreach (var kv in labels)
            {
                BuildingInfo b;
                if (buildingById.TryGetValue(kv.Key, out b))
                    markers.Add(new MarkerData { pos = new Vector2(b.cx, b.cz), label = kv.Value, color = new Color(0.95f, 0.55f, 0.32f), major = true });
            }
            if (HasLandmark("square"))
            {
                var sq = Json.O(landmarks, "square");
                markers.Add(new MarkerData { pos = new Vector2(Json.F(sq, "x"), Json.F(sq, "z")), label = "Площадь", color = new Color(1f, 0.82f, 0.35f), major = true });
            }
            if (HasLandmark("church"))
            {
                var ch = Json.O(landmarks, "church");
                markers.Add(new MarkerData { pos = new Vector2(Json.F(ch, "x"), Json.F(ch, "z")), label = "Храм Рождества", color = new Color(0.98f, 0.90f, 0.60f), major = true });
            }
            var seen = new HashSet<string>();
            foreach (var poi in pois)
            {
                string pn = Json.S(poi, "name");
                if (pn == "") continue;
                string labelOut = "";
                Color col = new Color(0.76f, 0.84f, 0.94f);
                if (pn.Contains("Кинотеатр")) { labelOut = "Кинотеатр «Заря»"; col = new Color(0.92f, 0.68f, 0.98f); }
                else if (pn == "Музей") { labelOut = "Музей"; col = new Color(0.92f, 0.82f, 0.56f); }
                else if (pn == "РДК") { labelOut = "РДК"; col = new Color(0.82f, 0.72f, 0.96f); }
                else if (pn.Contains("СОШ") && pn.Contains("1")) { labelOut = "Школа №1"; col = new Color(0.56f, 0.84f, 0.92f); }
                else if (pn == "ЦРБ") { labelOut = "ЦРБ"; col = new Color(0.94f, 0.52f, 0.52f); }
                if (labelOut != "" && seen.Add(labelOut))
                {
                    markers.Add(new MarkerData { pos = new Vector2(Json.F(poi, "x"), Json.F(poi, "z")), label = labelOut, color = col, major = false });
                }
            }
            if (HasLandmark("market"))
            {
                var mk = Json.O(landmarks, "market");
                markers.Add(new MarkerData { pos = new Vector2(Json.F(mk, "x"), Json.F(mk, "z")), label = "Рынок", color = new Color(0.86f, 0.55f, 0.38f), major = true });
            }
            if (HasLandmark("fountain"))
            {
                var ft = Json.O(landmarks, "fountain");
                markers.Add(new MarkerData { pos = new Vector2(Json.F(ft, "x"), Json.F(ft, "z")), label = "Фонтан", color = new Color(0.45f, 0.78f, 0.96f), major = false });
            }
            if (HasLandmark("stele"))
            {
                var st = Json.O(landmarks, "stele");
                markers.Add(new MarkerData { pos = new Vector2(Json.F(st, "x"), Json.F(st, "z")), label = "Стела", color = new Color(0.60f, 0.80f, 0.95f), major = false });
            }
            if (HasLandmark("war_memorial"))
            {
                var wm = Json.O(landmarks, "war_memorial");
                markers.Add(new MarkerData { pos = new Vector2(Json.F(wm, "x"), Json.F(wm, "z")), label = "Мемориал", color = new Color(0.92f, 0.45f, 0.40f), major = false });
            }
            if (HasLandmark("park_zone"))
            {
                var pz = Json.O(landmarks, "park_zone");
                var yg = Json.V2(pz.ContainsKey("yellow") ? pz["yellow"] : null, new Vector2(116f, 304f));
                var gr = Json.V2(pz.ContainsKey("green") ? pz["green"] : null, new Vector2(132.75f, 304.5f));
                markers.Add(new MarkerData { pos = (yg + gr) * 0.5f, label = "Детские площадки", color = new Color(0.55f, 0.86f, 0.50f) });
                var tr = Json.V2(pz.ContainsKey("tree") ? pz["tree"] : null, new Vector2(19f, 231f));
                markers.Add(new MarkerData { pos = tr, label = "Ёлка", color = new Color(1f, 0.72f, 0.35f) });
                AddParkMarker(pz, "tank", new Vector2(166.5f, 296f), "Танк-памятник", new Color(0.80f, 0.62f, 0.40f));
                AddParkMarker(pz, "flame", new Vector2(148f, 260f), "Вечный огонь", new Color(0.96f, 0.56f, 0.42f));
                AddParkMarker(pz, "rings", new Vector2(142f, 286f), "Кольца-качели", new Color(0.60f, 0.86f, 0.60f));
                AddParkMarker(pz, "stage", new Vector2(62.7f, 224.8f), "Эстрада в парке", new Color(0.92f, 0.80f, 0.56f));
                AddParkMarker(pz, "sports", new Vector2(56.9f, 310.7f), "Спортплощадка", new Color(0.56f, 0.82f, 0.92f));
                AddParkMarker(pz, "cafe", new Vector2(-105.5f, 354.3f), "Кафе «Софора»", new Color(0.94f, 0.72f, 0.46f));
            }
            foreach (var kv in landmarks)
            {
                if (kv.Key.StartsWith("entrance_"))
                {
                    var en = Json.Obj(kv.Value);
                    markers.Add(new MarkerData { pos = new Vector2(Json.F(en, "x"), Json.F(en, "z")), label = "Отрадная", color = new Color(0.92f, 0.88f, 0.74f), major = false, minSpan = 700f });
                }
            }
        }

        private void AddParkMarker(Dictionary<string, object> pz, string key, Vector2 def, string label, Color col)
        {
            object v;
            Vector2 p = def;
            if (pz.TryGetValue(key, out v)) p = Json.V2(v, def);
            markers.Add(new MarkerData { pos = p, label = label, color = col, major = false });
        }

        public Vector3 NearestNavSpot(Vector3 around, float radius, System.Random rng)
        {
            if (navSpots.Length == 0) return around;
            int best = -1;
            float bestD = float.MaxValue;
            for (int i = 0; i < 14; i++)
            {
                int idx = rng.Next(navSpots.Length);
                var p = navSpots[idx];
                float d = Vector2.Distance(new Vector2(p.x, p.z), new Vector2(around.x, around.z));
                if (d <= radius && d < bestD) { bestD = d; best = idx; }
            }
            if (best >= 0) return navSpots[best];
            for (int i = 0; i < navSpots.Length; i++)
            {
                var p2 = navSpots[i];
                float d2 = Vector2.Distance(new Vector2(p2.x, p2.z), new Vector2(around.x, around.z));
                if (d2 <= radius * 1.8f && d2 < bestD) { bestD = d2; best = i; }
            }
            if (best >= 0) return navSpots[best];
            return navSpots[navSpots.Length / 2];
        }

        public string SurfaceAt(Vector3 pos)
        {
            // внутри домов с интерьером
            foreach (var kv in enterables)
            {
                BuildingInfo bd;
                int bid;
                if (!int.TryParse(kv.Key, out bid) || !buildingById.TryGetValue(bid, out bd)) continue;
                float dx = pos.x - bd.cx, dz = pos.z - bd.cz;
                float ang = -bd.rotY;
                float lx = dx * Mathf.Cos(ang) - dz * Mathf.Sin(ang);
                float lz = dx * Mathf.Sin(ang) + dz * Mathf.Cos(ang);
                if (Mathf.Abs(lx) < bd.w * 0.5f && Mathf.Abs(lz) < bd.d * 0.5f && pos.y > -0.5f && pos.y < 6.5f)
                {
                    string role = Json.S(kv.Value, "role");
                    if (role == "house" || role == "cafe") return "wood";
                    return "tile";
                }
            }
            float best = 1e9f;
            string bestType = "";
            foreach (var r in roads)
            {
                if (r.type == "footway" || r.type == "path" || r.type == "steps") continue;
                float w = r.width * 0.5f + 1.5f;
                for (int i = 0; i < r.pts.Length - 1; i++)
                {
                    Vector2 a = r.pts[i], b = r.pts[i + 1];
                    float dx = b.x - a.x, dz = b.y - a.y;
                    float l2 = dx * dx + dz * dz;
                    if (l2 < 0.01f) continue;
                    float t = Mathf.Clamp01(((pos.x - a.x) * dx + (pos.z - a.y) * dz) / l2);
                    float d = new Vector2(pos.x - (a.x + dx * t), pos.z - (a.y + dz * t)).magnitude - w;
                    if (d < best) { best = d; bestType = r.type; }
                }
            }
            if (best < 0.5f)
            {
                return bestType == "pedestrian" ? "tile" : "asphalt";
            }
            return "grass";
        }

        public Dictionary<string, object> NearestRoadPoint(float x, float z, bool skipFootways = true)
        {
            var best = new Dictionary<string, object>
            {
                { "dist", 1e9f }, { "x", x }, { "z", z }, { "name", "" }, { "type", "" },
                { "dir", new Vector2(1, 0) }, { "width", 6f }, { "bridge", false }, { "id", 0 }
            };
            foreach (var r in roads)
            {
                if (skipFootways && (r.type == "footway" || r.type == "path" || r.type == "steps")) continue;
                for (int i = 0; i < r.pts.Length - 1; i++)
                {
                    Vector2 a = r.pts[i], b = r.pts[i + 1];
                    float dx = b.x - a.x, dz = b.y - a.y;
                    float l2 = dx * dx + dz * dz;
                    if (l2 < 0.01f) continue;
                    float t = Mathf.Clamp01(((x - a.x) * dx + (z - a.y) * dz) / l2);
                    float px = a.x + dx * t, pz = a.y + dz * t;
                    float d = Vector2.Distance(new Vector2(x, z), new Vector2(px, pz));
                    if (d < (float)best["dist"])
                    {
                        best["dist"] = d; best["x"] = px; best["z"] = pz;
                        best["name"] = r.name; best["type"] = r.type;
                        best["dir"] = Vector2.Distance(new Vector2(px, pz), new Vector2(px + dx, pz + dz)) > 0 ? new Vector2(dx, dz).normalized : Vector2.right;
                        best["width"] = r.width; best["bridge"] = r.bridge; best["id"] = r.id;
                    }
                }
            }
            return best;
        }

        public string LocationName(Vector3 pos)
        {
            Vector2 p2 = new Vector2(pos.x, pos.z);
            if (HasLandmark("square"))
            {
                var sq = Json.O(landmarks, "square");
                if (Vector2.Distance(p2, new Vector2(Json.F(sq, "x"), Json.F(sq, "z"))) < 62f) return "центральная площадь";
            }
            if (HasLandmark("church"))
            {
                var ch = Json.O(landmarks, "church");
                if (Vector2.Distance(p2, new Vector2(Json.F(ch, "x"), Json.F(ch, "z"))) < 75f) return "храм";
            }
            if (HasLandmark("market"))
            {
                var mk = Json.O(landmarks, "market");
                if (Vector2.Distance(p2, new Vector2(Json.F(mk, "x"), Json.F(mk, "z"))) < 70f) return "рынок";
            }
            foreach (var pk in parks)
            {
                if (PointInPoly(p2, pk)) return "парк Японской софоры";
            }
            for (int i = 0; i < waterPolygons.Count; i++)
            {
                if (waterNames[i] == "Уруп")
                {
                    if (PointInPoly(p2, waterPolygons[i]) || DistToPoly(p2, waterPolygons[i]) < 42f) return "река Уруп";
                }
            }
            var nr = NearestRoadPoint(pos.x, pos.z);
            float dist = (float)nr["dist"];
            float width = (float)nr["width"];
            string nm = (string)nr["name"];
            if (dist < width * 0.5f + 22f && nm != "")
            {
                string low = nm.ToLowerInvariant();
                if (low.StartsWith("улица") || low.StartsWith("пер") || low.StartsWith("переулок")) return nm;
                return "ул. " + nm;
            }
            return "Отрадная";
        }

        public static bool PointInPoly(Vector2 p, Vector2[] poly)
        {
            bool inside = false;
            int n = poly.Length;
            int j = n - 1;
            for (int i = 0; i < n; i++)
            {
                Vector2 pi = poly[i], pj = poly[j];
                if (((pi.y > p.y) != (pj.y > p.y)) && p.x < (pj.x - pi.x) * (p.y - pi.y) / (pj.y - pi.y) + pi.x)
                    inside = !inside;
                j = i;
            }
            return inside;
        }

        public static float DistToPoly(Vector2 p, Vector2[] poly)
        {
            float best = 1e9f;
            int n = poly.Length;
            int j = n - 1;
            for (int i = 0; i < n; i++)
            {
                best = Mathf.Min(best, DistPointSeg(p, poly[j], poly[i]));
                j = i;
            }
            return best;
        }

        public static float DistPointSeg(Vector2 p, Vector2 a, Vector2 b)
        {
            Vector2 ab = b - a;
            float l2 = ab.sqrMagnitude;
            if (l2 < 0.0001f) return Vector2.Distance(p, a);
            float t = Mathf.Clamp01(Vector2.Dot(p - a, ab) / l2);
            return Vector2.Distance(p, a + ab * t);
        }
    }
}
