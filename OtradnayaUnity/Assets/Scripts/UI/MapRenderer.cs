using System.Collections.Generic;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Отрисовка миникарты и большой карты в текстуры (растр: вода, парки, дороги, дома, метки, игрок).</summary>
    public class MapRenderer
    {
        public const int MINI_SIZE = 256;
        public const int BIG_SIZE = 1024;
        public const float MINI_RADIUS = 130f;

        public Texture2D Minimap { get; private set; }
        public Texture2D BigMap { get; private set; }

        private Color32[] _buf;
        private int _size;
        private float _centerX, _centerZ, _scale, _ox, _oy;
        private bool _originsTopDown;
        private readonly List<float> _xs = new List<float>();

        private static readonly Color32 CGrass = new Color32(78, 96, 62, 255);
        private static readonly Color32 CGrassPark = new Color32(88, 122, 70, 255);
        private static readonly Color32 CWater = new Color32(58, 112, 152, 255);
        private static readonly Color32 CRoadMinor = new Color32(132, 128, 116, 255);
        private static readonly Color32 CRoad = new Color32(168, 162, 150, 255);
        private static readonly Color32 CRoadMain = new Color32(196, 188, 170, 255);
        private static readonly Color32 CPed = new Color32(210, 200, 176, 255);
        private static readonly Color32 CBuilding = new Color32(196, 184, 162, 255);
        private static readonly Color32 CBuildingRoof = new Color32(172, 156, 138, 255);
        private static readonly Color32 CPlayer = new Color32(255, 214, 92, 255);

        public void Init()
        {
            Minimap = new Texture2D(MINI_SIZE, MINI_SIZE, TextureFormat.RGBA32, false);
            Minimap.wrapMode = TextureWrapMode.Clamp;
            Minimap.filterMode = FilterMode.Bilinear;
            BigMap = new Texture2D(BIG_SIZE, BIG_SIZE, TextureFormat.RGBA32, false);
            BigMap.wrapMode = TextureWrapMode.Clamp;
            BigMap.filterMode = FilterMode.Bilinear;
            _buf = new Color32[MINI_SIZE * MINI_SIZE];
            ClearBuffer(CGrass);
            Minimap.SetPixels32(_buf);
            Minimap.Apply(false);
        }

        private void ClearBuffer(Color32 c)
        {
            for (int i = 0; i < _buf.Length; i++) _buf[i] = c;
        }

        private void BeginFrame(Color32 bg, int size, float centerX, float centerZ, float scale, float ox, float oy)
        {
            _size = size;
            if (_buf == null || _buf.Length != size * size) _buf = new Color32[size * size];
            _centerX = centerX; _centerZ = centerZ; _scale = scale; _ox = ox; _oy = oy;
            for (int i = 0; i < _buf.Length; i++) _buf[i] = bg;
        }

        private Vector2 ToMap(float wx, float wz)
        {
            // буфер построен в координатах "сверху вниз": y=0 — верх карты (север, -Z)
            return new Vector2(_ox + (wx - _centerX) * _scale, _oy + (wz - _centerZ) * _scale);
        }

        private void Apply(Texture2D tex, int size)
        {
            // _buf построен в координатах "сверху вниз" (y=0 — верх карты), а Texture2D ждёт y=0 — низ → переворачиваем строки
            var flipped = new Color32[size * size];
            for (int y = 0; y < size; y++)
            {
                int srcRow = y * size;
                int dstRow = (size - 1 - y) * size;
                System.Array.Copy(_buf, srcRow, flipped, dstRow, size);
            }
            tex.SetPixels32(flipped);
            tex.Apply(false);
        }

        private static float Cross2(Vector2 a, Vector2 b, Vector2 c)
        {
            return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
        }

        private void FillPoly(Vector2[] pts, Color32 col)
        {
            int n = pts.Length;
            if (n < 3) return;
            // нормализуем точки под систему буфера (ToMap уже даёт y-вниз)
            float minY = float.MaxValue, maxY = float.MinValue;
            for (int i = 0; i < n; i++)
            {
                if (pts[i].y < minY) minY = pts[i].y;
                if (pts[i].y > maxY) maxY = pts[i].y;
            }
            int y0 = Mathf.Clamp(Mathf.FloorToInt(minY), 0, _size - 1);
            int y1 = Mathf.Clamp(Mathf.CeilToInt(maxY), 0, _size - 1);
            for (int y = y0; y <= y1; y++)
            {
                float sy = y + 0.5f;
                _xs.Clear();
                for (int i = 0; i < n; i++)
                {
                    Vector2 a = pts[i];
                    Vector2 b = pts[(i + 1) % n];
                    if ((a.y <= sy && b.y > sy) || (b.y <= sy && a.y > sy))
                    {
                        float t = (sy - a.y) / (b.y - a.y);
                        _xs.Add(a.x + (b.x - a.x) * t);
                    }
                }
                _xs.Sort();
                for (int k = 0; k + 1 < _xs.Count; k += 2)
                {
                    int xa = Mathf.Clamp(Mathf.CeilToInt(_xs[k] - 0.5f), 0, _size - 1);
                    int xb = Mathf.Clamp(Mathf.FloorToInt(_xs[k + 1] - 0.5f), 0, _size - 1);
                    int row = y * _size;
                    for (int x = xa; x <= xb; x++) _buf[row + x] = col;
                }
            }
        }

        private void FillWorldPoly(Vector2[] worldPts, Color32 col)
        {
            var pts = new Vector2[worldPts.Length];
            for (int i = 0; i < worldPts.Length; i++) pts[i] = ToMap(worldPts[i].x, worldPts[i].y);
            FillPoly(pts, col);
        }

        private void DrawWorldSegment(Vector2 a, Vector2 b, float widthMeters, Color32 col)
        {
            Vector2 pa = ToMap(a.x, a.y);
            Vector2 pb = ToMap(b.x, b.y);
            Vector2 dir = pb - pa;
            float len = dir.magnitude;
            if (len < 0.01f) return;
            float half = Mathf.Max(0.5f, widthMeters * _scale * 0.5f);
            Vector2 n = new Vector2(-dir.y, dir.x) / len * half;
            var quad = new[] { pa - n, pb - n, pb + n, pa + n };
            FillPoly(quad, col);
        }

        private void DrawCircle(Vector2 c, float r, Color32 col)
        {
            int x0 = Mathf.Clamp(Mathf.FloorToInt(c.x - r), 0, _size - 1);
            int x1 = Mathf.Clamp(Mathf.CeilToInt(c.x + r), 0, _size - 1);
            int y0 = Mathf.Clamp(Mathf.FloorToInt(c.y - r), 0, _size - 1);
            int y1 = Mathf.Clamp(Mathf.CeilToInt(c.y + r), 0, _size - 1);
            float r2 = r * r;
            for (int y = y0; y <= y1; y++)
            {
                float dy = y + 0.5f - c.y;
                int row = y * _size;
                for (int x = x0; x <= x1; x++)
                {
                    float dx = x + 0.5f - c.x;
                    if (dx * dx + dy * dy <= r2) _buf[row + x] = col;
                }
            }
        }

        private void DrawWorldCircle(float wx, float wz, float rMeters, Color32 col)
        {
            DrawCircle(ToMap(wx, wz), Mathf.Max(1.5f, rMeters * _scale), col);
        }

        private bool InWindow(float wx, float wz, float marginMeters)
        {
            float m = marginMeters * _scale;
            return true; // фильтрация по пикселям в FillPoly не нужна для 256²
        }

        private void DrawWorld(WorldInfo info, bool big)
        {
            // вода и парки
            for (int i = 0; i < info.waterPolygons.Count; i++) FillWorldPoly(info.waterPolygons[i], CWater);
            foreach (var pk in info.parks) FillWorldPoly(pk, CGrassPark);
            // дороги: сначала мелкие, затем крупные
            foreach (var r in info.roads)
            {
                if (r.pts == null || r.pts.Length < 2) continue;
                Color32 col = CRoad;
                float w = r.width;
                switch (r.type)
                {
                    case "footway": case "path": case "steps": col = CRoadMinor; w = Mathf.Max(1.2f, r.width * 0.45f); break;
                    case "pedestrian": col = CPed; break;
                    case "service": case "track": col = CRoadMinor; break;
                    case "residential": col = CRoad; break;
                    case "tertiary": case "secondary": case "primary": col = CRoadMain; break;
                    default: col = CRoad; break;
                }
                for (int i = 0; i < r.pts.Length - 1; i++)
                {
                    DrawWorldSegment(r.pts[i], r.pts[i + 1], w, col);
                }
            }
            // здания
            float bScale = _scale;
            for (int bi = 0; bi < info.buildings.Count; bi++)
            {
                var b = info.buildings[bi];
                // быстрый отсев по расстоянию в мире
                float margin = Mathf.Max(b.w, b.d) * 0.75f + 4f;
                if (Mathf.Abs(b.cx - _centerX) * _scale > _size * 0.5f + margin * _scale + 8f) continue;
                if (Mathf.Abs(b.cz - _centerZ) * _scale > _size * 0.5f + margin * _scale + 8f) continue;
                float c = Mathf.Cos(b.rotY), s = Mathf.Sin(b.rotY);
                float hw = b.w * 0.5f, hd = b.d * 0.5f;
                var corners = new[]
                {
                    new Vector2(b.cx + (-hw) * c + (-hd) * s, b.cz - (-hw) * s + (-hd) * c),
                    new Vector2(b.cx + (hw) * c + (-hd) * s, b.cz - (hw) * s + (-hd) * c),
                    new Vector2(b.cx + (hw) * c + (hd) * s, b.cz - (hw) * s + (hd) * c),
                    new Vector2(b.cx + (-hw) * c + (hd) * s, b.cz - (-hw) * s + (hd) * c),
                };
                var pts = new Vector2[4];
                for (int k = 0; k < 4; k++) pts[k] = ToMap(corners[k].x, corners[k].y);
                FillPoly(pts, b.enterable ? CBuildingRoof : CBuilding);
            }
            // метки
            foreach (var m in info.markers)
            {
                float r = (m.major ? 5.5f : 3.8f) * (big ? 1.3f : 1f);
                if (!big && Vector2.Distance(new Vector2(m.pos.x, m.pos.y), new Vector2(_centerX, _centerZ)) > MINI_RADIUS * 1.15f) continue;
                DrawCircle(ToMap(m.pos.x, m.pos.y), r, m.color);
            }
        }

        public void RenderMinimap(WorldInfo info, Vector3 focus, float yawDeg)
        {
            float scale = (MINI_SIZE * 0.5f) / MINI_RADIUS;
            BeginFrame(CGrass, MINI_SIZE, focus.x, focus.z, scale, MINI_SIZE * 0.5f, MINI_SIZE * 0.5f);
            DrawWorld(info, false);
            // машины
            if (GameRoot.Instance != null)
            {
                foreach (var v in GameRoot.Instance.vehicles)
                {
                    if (v == null) continue;
                    Vector3 vp = v.transform.position;
                    if (Vector2.Distance(new Vector2(vp.x, vp.z), new Vector2(focus.x, focus.z)) > MINI_RADIUS) continue;
                    DrawCircle(ToMap(vp.x, vp.z), v.accessible ? 3.2f : 2.2f, v.accessible ? new Color32(96, 190, 255, 255) : new Color32(150, 150, 150, 255));
                }
            }
            // стрелка игрока в центре
            DrawPlayerArrow(focus, yawDeg, MINI_SIZE * 0.5f, MINI_SIZE * 0.5f, 1f);
            Apply(Minimap, MINI_SIZE);
        }

        private void DrawPlayerArrow(Vector3 pos, float yawDeg, float cx, float cy, float scaleMul)
        {
            // на карте y растёт вниз (север -Z сверху); направление взгляда (sin yaw, cos yaw) в (x,z) → на карте (sin, cos)
            float rad = yawDeg * Mathf.Deg2Rad;
            Vector2 f = new Vector2(Mathf.Sin(rad), Mathf.Cos(rad)) * (9f * scaleMul);
            Vector2 r = new Vector2(-f.y, f.x) * 0.55f;
            Vector2 c = new Vector2(cx, cy);
            var pts = new[] { c + f, c - f * 0.55f + r, c - f * 0.25f, c - f * 0.55f - r };
            FillPoly(pts, CPlayer);
        }

        public void RenderBigMap(WorldInfo info)
        {
            float w = info.maxX - info.minX;
            float h = info.maxZ - info.minZ;
            float span = Mathf.Max(w, h) * 1.02f;
            float scale = BIG_SIZE / span;
            BeginFrame(CGrass, BIG_SIZE, (info.minX + info.maxX) * 0.5f, (info.minZ + info.maxZ) * 0.5f, scale, BIG_SIZE * 0.5f, BIG_SIZE * 0.5f);
            DrawWorld(info, true);
            if (GameRoot.Instance != null)
            {
                foreach (var v in GameRoot.Instance.vehicles)
                {
                    if (v == null) continue;
                    Vector3 vp = v.transform.position;
                    DrawCircle(ToMap(vp.x, vp.z), v.accessible ? 4.5f : 3.0f, v.accessible ? new Color32(96, 190, 255, 255) : new Color32(150, 150, 150, 255));
                }
            }
            Apply(BigMap, BIG_SIZE);
        }

        /// <summary>Мировые координаты → UV (0..1) большой карты для меток и игрока в UI.</summary>
        public Vector2 BigMapUV(WorldInfo info, float wx, float wz)
        {
            float span = Mathf.Max(info.maxX - info.minX, info.maxZ - info.minZ) * 1.02f;
            float cx = (info.minX + info.maxX) * 0.5f, cz = (info.minZ + info.maxZ) * 0.5f;
            float u = 0.5f + (wx - cx) / span;
            float v = 0.5f - (wz - cz) / span; // v сверху
            return new Vector2(u, v);
        }
    }
}
