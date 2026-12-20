using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;
using UnityEngine.Rendering;
using Random = UnityEngine.Random;

namespace Otradnaya
{
    /// <summary>Загрузчик экспортированного из Godot мира: меши по чанкам, мультимеши, коллайдеры, таблички, фонари, двери и качели.</summary>
    public class WorldLoader : MonoBehaviour
    {
        public class LampEntry
        {
            public Light light;
            public float baseEnergy = 1f;
        }

        public class InstancedBatch
        {
            public string name;
            public Mesh mesh;
            public Material[] mats;
            public List<Matrix4x4[]> slices = new List<Matrix4x4[]>();
            public float visEnd;
            public Bounds bounds;
        }

        public class ChunkData
        {
            public string key;
            public GameObject go;
            public Vector3 center;
            public bool visible = true;
            public List<InstancedBatch> batches = new List<InstancedBatch>();
        }

        public class BuiltMesh
        {
            public Mesh mesh;
            public Material[] mats;
        }

        public Transform worldRoot;
        public Transform chunksRoot;
        public WorldInfo info;
        public List<LampEntry> lamps = new List<LampEntry>();
        public List<Door> doors = new List<Door>();
        public List<RingSwing> rings = new List<RingSwing>();
        public readonly Dictionary<string, ChunkData> chunks = new Dictionary<string, ChunkData>();
        public int meshNodeCount;
        public int instancedBatchCount;
        public int colliderCount;
        public int labelCount;
        public float streamRadius = 650f;

        private byte[] _bin;
        private readonly List<ChunkData> _chunkList = new List<ChunkData>();
        private Plane[] _frustumPlanes = new Plane[6];
        private readonly Dictionary<Mesh, List<Matrix4x4>> _batchesByMesh = new Dictionary<Mesh, List<Matrix4x4>>();

        public static WorldLoader Create(WorldInfo info, string streamingAssetsDir)
        {
            MatLib.Init(Path.Combine(streamingAssetsDir, "world"));
            var go = new GameObject("World");
            var loader = go.AddComponent<WorldLoader>();
            loader.info = info;
            loader.Build(streamingAssetsDir);
            return loader;
        }

        public void Build(string streamingAssetsDir)
        {
            string worldDir = Path.Combine(streamingAssetsDir, "world");
            float t0 = Time.realtimeSinceStartup;
            _bin = File.ReadAllBytes(Path.Combine(worldDir, "world.bin"));
            string nodesText = File.ReadAllText(Path.Combine(worldDir, "nodes.json"));
            string sceneText = File.ReadAllText(Path.Combine(worldDir, "scene.json"));
            var nodesDoc = Json.Obj(Json.Parse(nodesText));
            var sceneDoc = Json.Obj(Json.Parse(sceneText));

            // материалы
            foreach (var mo in Json.L(nodesDoc, "materials"))
            {
                MatLib.FromDescriptor(Json.Obj(mo));
            }
            worldRoot = transform;
            chunksRoot = new GameObject("Chunks").transform;
            chunksRoot.SetParent(transform, false);
            var rootStatic = new GameObject("RootStatic");
            rootStatic.transform.SetParent(transform, false);

            // узлы
            foreach (var no in Json.L(nodesDoc, "nodes"))
            {
                var nd = Json.Obj(no);
                string name = Json.S(nd, "name", "node");
                string chunkKey = Json.S(nd, "chunk", "root");
                var parts = Json.L(nd, "parts");
                var built = BuildMeshFromParts(parts, _bin);
                bool isMm = Json.B(nd, "mm");
                if (isMm)
                {
                    int count = Json.I(nd, "count");
                    var xfs = Json.L(nd, "xforms");
                    var ch = GetChunk(chunkKey);
                    var batch = new InstancedBatch();
                    batch.name = name;
                    batch.mesh = built.mesh;
                    batch.mats = built.mats;
                    batch.visEnd = Json.F(nd, "vis_end", 0f);
                    batch.slices = SliceMatrices(xfs, count, built.mesh.bounds, out batch.bounds);
                    ch.batches.Add(batch);
                    instancedBatchCount++;
                }
                else
                {
                    GameObject go = new GameObject(name);
                    Transform parent = chunkKey == "root" ? rootStatic.transform : GetChunkGo(chunkKey);
                    go.transform.SetParent(parent, false);
                    var mf = go.AddComponent<MeshFilter>();
                    mf.sharedMesh = built.mesh;
                    var mr = go.AddComponent<MeshRenderer>();
                    mr.sharedMaterials = built.mats;
                    mr.receiveShadows = true;
                    bool noShadow = name.Contains("Land") || name.Contains("Water") || name.Contains("Overlay") || name.Contains("FarGround") || name.Contains("Stream");
                    mr.shadowCastingMode = noShadow ? ShadowCastingMode.Off : ShadowCastingMode.On;
                    meshNodeCount++;
                }
            }

            // коллайдеры
            var colRoot = new GameObject("Colliders").transform;
            colRoot.SetParent(transform, false);
            foreach (var co in Json.L(sceneDoc, "colliders"))
            {
                var cd = Json.Obj(co);
                string type = Json.S(cd, "type", "box");
                Vector3 pos = Json.V3(cd, "pos");
                Quaternion rot = JUtil.EulerRadians(cd.ContainsKey("euler") ? cd["euler"] : null);
                var go = new GameObject("Col_" + type);
                go.transform.SetParent(colRoot, false);
                go.transform.position = pos;
                go.transform.rotation = rot;
                if (type == "box")
                {
                    Vector3 size = Json.V3(cd, "size", Vector3.one);
                    var bc = go.AddComponent<BoxCollider>();
                    bc.size = new Vector3(Mathf.Abs(size.x), Mathf.Abs(size.y), Mathf.Abs(size.z));
                }
                else if (type == "cylinder")
                {
                    var cc = go.AddComponent<CapsuleCollider>();
                    float r = Json.F(cd, "radius", 0.5f);
                    float h = Json.F(cd, "height", 2f);
                    cc.radius = r;
                    cc.height = h;
                }
                colliderCount++;
            }

            // таблички
            var labelsRoot = new GameObject("Labels").transform;
            labelsRoot.SetParent(transform, false);
            foreach (var lo in Json.L(sceneDoc, "labels"))
            {
                var ld = Json.Obj(lo);
                BuildLabel(ld, labelsRoot);
                labelCount++;
            }

            // фонари и свет
            var lightsRoot = new GameObject("Lights").transform;
            lightsRoot.SetParent(transform, false);
            foreach (var lgo in Json.L(sceneDoc, "lights"))
            {
                var ld = Json.Obj(lgo);
                BuildLight(ld, lightsRoot);
            }

            // двери
            var doorsRoot = new GameObject("Doors").transform;
            doorsRoot.SetParent(transform, false);
            foreach (var doo in Json.L(sceneDoc, "doors"))
            {
                BuildDoor(Json.Obj(doo), doorsRoot);
            }

            // кольца-качели
            var ringsRoot = new GameObject("Rings").transform;
            ringsRoot.SetParent(transform, false);
            foreach (var ro in Json.L(sceneDoc, "rings"))
            {
                BuildRing(Json.Obj(ro), ringsRoot);
            }

            // эффекты (фонтан, Вечный огонь)
            var fxRoot = new GameObject("Fx").transform;
            fxRoot.SetParent(transform, false);
            foreach (var fo in Json.L(sceneDoc, "fx"))
            {
                BuildFx(Json.Obj(fo), fxRoot);
            }

            _frustumPlanes = new Plane[6];
            Debug.Log(string.Format("[WorldLoader] built in {0:F2}s: meshNodes={1}, instancedBatches={2}, colliders={3}, labels={4}, lights={5}, doors={6}, rings={7}",
                Time.realtimeSinceStartup - t0, meshNodeCount, instancedBatchCount, colliderCount, labelCount, lamps.Count, doors.Count, rings.Count));
        }

        public ChunkData GetChunk(string key)
        {
            ChunkData ch;
            if (chunks.TryGetValue(key, out ch)) return ch;
            ch = new ChunkData();
            ch.key = key;
            if (key.StartsWith("Chunk_"))
            {
                string[] parts = key.Split('_');
                int cx = 0, cz = 0;
                if (parts.Length >= 3)
                {
                    int.TryParse(parts[1], out cx);
                    int.TryParse(parts[2], out cz);
                }
                ch.center = new Vector3(info.minX + (cx + 0.5f) * 256f, 0f, info.minZ + (cz + 0.5f) * 256f);
                var go = new GameObject(key);
                go.transform.SetParent(chunksRoot, false);
                ch.go = go;
            }
            else
            {
                ch.center = Vector3.zero;
                ch.go = null;
            }
            chunks[key] = ch;
            _chunkList.Add(ch);
            return ch;
        }

        private Transform GetChunkGo(string key)
        {
            var ch = GetChunk(key);
            return ch.go != null ? ch.go.transform : chunksRoot;
        }

        // ---------------- Меши ----------------
        private struct PartMeta
        {
            public int mat, vcount, icount, off;
            public bool hasColor, hasUv;
        }

        public BuiltMesh BuildMeshFromParts(List<object> parts, byte[] bin)
        {
            int pc = parts.Count;
            var pmeta = new PartMeta[pc];
            int totalV = 0, totalI = 0;
            bool anyColor = false, anyUv = false;
            for (int i = 0; i < pc; i++)
            {
                var d = Json.Obj(parts[i]);
                var pm = new PartMeta();
                pm.mat = Json.I(d, "mat");
                pm.vcount = Json.I(d, "vcount");
                pm.icount = Json.I(d, "icount");
                pm.hasColor = Json.B(d, "has_color");
                pm.hasUv = Json.B(d, "has_uv");
                pm.off = Json.I(d, "off");
                pmeta[i] = pm;
                totalV += pm.vcount;
                totalI += pm.icount;
                anyColor |= pm.hasColor;
                anyUv |= pm.hasUv;
            }
            var verts = new Vector3[totalV];
            var norms = new Vector3[totalV];
            Color[] cols = anyColor ? new Color[totalV] : null;
            Vector2[] uvs = anyUv ? new Vector2[totalV] : null;
            var mats = new Material[pc];
            var subTris = new int[pc][];
            int vBase = 0;
            for (int i = 0; i < pc; i++)
            {
                var pm = pmeta[i];
                int stride = 6 + (pm.hasColor ? 4 : 0) + (pm.hasUv ? 2 : 0);
                var tmp = new float[pm.vcount * stride];
                Buffer.BlockCopy(bin, pm.off, tmp, 0, tmp.Length * 4);
                int p = 0;
                for (int v = 0; v < pm.vcount; v++)
                {
                    int gi = vBase + v;
                    verts[gi] = new Vector3(tmp[p], tmp[p + 1], tmp[p + 2]);
                    norms[gi] = new Vector3(tmp[p + 3], tmp[p + 4], tmp[p + 5]);
                    p += 6;
                    if (pm.hasColor)
                    {
                        if (cols == null) cols = new Color[totalV];
                        cols[gi] = new Color(tmp[p], tmp[p + 1], tmp[p + 2], tmp[p + 3]);
                        p += 4;
                    }
                    else if (cols != null)
                    {
                        cols[gi] = Color.white;
                    }
                    if (pm.hasUv)
                    {
                        if (uvs == null) uvs = new Vector2[totalV];
                        uvs[gi] = new Vector2(tmp[p], tmp[p + 1]);
                        p += 2;
                    }
                }
                int idxOff = pm.off + pm.vcount * stride * 4;
                var tris = new int[pm.icount];
                for (int k = 0; k + 2 < pm.icount; k += 3)
                {
                    int a = (int)BitConverter.ToUInt32(bin, idxOff + k * 4);
                    int b = (int)BitConverter.ToUInt32(bin, idxOff + (k + 1) * 4);
                    int c = (int)BitConverter.ToUInt32(bin, idxOff + (k + 2) * 4);
                    // разворот обхода под левостороннюю систему Unity
                    tris[k] = vBase + a;
                    tris[k + 1] = vBase + c;
                    tris[k + 2] = vBase + b;
                }
                subTris[i] = tris;
                mats[i] = MatLib.GetById(pm.mat);
                if (mats[i] == null) mats[i] = MatLib.GetById(0);
                vBase += pm.vcount;
            }
            var mesh = new Mesh();
            mesh.name = "WorldMesh";
            mesh.indexFormat = totalV > 65000 ? IndexFormat.UInt32 : IndexFormat.UInt16;
            mesh.subMeshCount = pc;
            mesh.vertices = verts;
            mesh.normals = norms;
            if (cols != null) mesh.colors = cols;
            if (uvs != null) mesh.uv = uvs;
            for (int i = 0; i < pc; i++)
            {
                if (subTris[i] != null) mesh.SetTriangles(subTris[i], i);
            }
            mesh.RecalculateBounds();
            MatLib.RegisterMeshMaterials(mesh, mats);
            var bm = new BuiltMesh();
            bm.mesh = mesh;
            bm.mats = mats;
            return bm;
        }

        private List<Matrix4x4[]> SliceMatrices(List<object> xforms, int count, Bounds localBounds, out Bounds worldBounds)
        {
            // returns slices of up to 1023 matrices each
            return SliceMatricesImpl(xforms, count, localBounds, out worldBounds);
        }

        private List<Matrix4x4[]> SliceMatricesImpl(List<object> xforms, int count, Bounds localBounds, out Bounds worldBounds)
        {
            var slices = new List<Matrix4x4[]>();
            int maxPer = 1023;
            Vector3 min = new Vector3(float.MaxValue, float.MaxValue, float.MaxValue);
            Vector3 max = new Vector3(float.MinValue, float.MinValue, float.MinValue);
            Matrix4x4[] cur = null;
            int ci = 0;
            for (int i = 0; i < count; i++)
            {
                int k = i * 16;
                var m = Matrix4x4.identity;
                if (k + 15 < xforms.Count)
                {
                    m.m00 = Json.Num(xforms[k]); m.m01 = Json.Num(xforms[k + 1]); m.m02 = Json.Num(xforms[k + 2]); m.m03 = Json.Num(xforms[k + 3]);
                    m.m10 = Json.Num(xforms[k + 4]); m.m11 = Json.Num(xforms[k + 5]); m.m12 = Json.Num(xforms[k + 6]); m.m13 = Json.Num(xforms[k + 7]);
                    m.m20 = Json.Num(xforms[k + 8]); m.m21 = Json.Num(xforms[k + 9]); m.m22 = Json.Num(xforms[k + 10]); m.m23 = Json.Num(xforms[k + 11]);
                    m.m30 = 0f; m.m31 = 0f; m.m32 = 0f; m.m33 = 1f;
                }
                if (cur == null || ci >= maxPer)
                {
                    cur = new Matrix4x4[Mathf.Min(maxPer, count - i)];
                    slices.Add(cur);
                    ci = 0;
                }
                cur[ci] = m;
                ci++;
                Vector3 c = m.MultiplyPoint3x4(localBounds.center);
                float r = localBounds.extents.magnitude * Mathf.Max(1f, Mathf.Max(Mathf.Abs(m.m00), Mathf.Abs(m.m22)));
                min = Vector3.Min(min, c - new Vector3(r, r, r));
                max = Vector3.Max(max, c + new Vector3(r, r, r));
            }
            worldBounds = new Bounds();
            if (count > 0)
            {
                worldBounds.SetMinMax(min, max);
            }
            return slices;
        }

        // ---------------- Таблички ----------------
        private void BuildLabel(Dictionary<string, object> ld, Transform parent)
        {
            string text = Json.S(ld, "text");
            if (string.IsNullOrEmpty(text)) return;
            Vector3 pos = Json.V3(ld, "pos");
            Quaternion rot = JUtil.EulerRadians(ld.ContainsKey("euler") ? ld["euler"] : null);
            float fontPx = Json.F(ld, "font_size", 96f);
            float pixel = Json.F(ld, "pixel_size", 0.005f);
            Color col = Json.Col(ld, "modulate", Color.white);
            Color outline = Json.Col(ld, "outline_color", new Color(0f, 0f, 0f, 0.8f));
            int outlineSize = Json.I(ld, "outline", 0);
            int billboard = Json.I(ld, "billboard", 0);
            float targetH = fontPx * pixel;
            var go = new GameObject("Label_" + text.Substring(0, Mathf.Min(12, text.Length)));
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            // TextMesh читается со стороны -Z, а Label3D в Godot — со стороны +Z
            go.transform.rotation = rot * Quaternion.Euler(0f, 180f, 0f);
            var tm = go.AddComponent<TextMesh>();
            var font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            tm.font = font;
            tm.fontSize = 64;
            tm.characterSize = 0.1f;
            tm.anchor = TextAnchor.MiddleCenter;
            tm.alignment = TextAlignment.Center;
            tm.lineSpacing = 0.95f;
            tm.text = text;
            tm.color = col;
            var mr = go.GetComponent<MeshRenderer>();
            mr.sharedMaterial = font.material;
            mr.shadowCastingMode = ShadowCastingMode.Off;
            mr.receiveShadows = false;
            // высота строки TextMesh ≈ fontSize * characterSize * 0.1 (эмпирически), масштабируем к targetH
            float baseHeight = tm.fontSize * tm.characterSize * 0.1f;
            float s = targetH / Mathf.Max(0.05f, baseHeight);
            go.transform.localScale = Vector3.one * s;
            var wl = go.AddComponent<WorldLabel>();
            if (billboard != 0)
            {
                wl.billboard = true;
                wl.billboardY = billboard == 2;
            }
            else
            {
                wl.cullBack = true;
                wl.rend = mr;
            }
        }

        // ---------------- Свет ----------------
        private void BuildLight(Dictionary<string, object> ld, Transform parent)
        {
            Vector3 pos = Json.V3(ld, "pos");
            var go = new GameObject(Json.S(ld, "name", "Light"));
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            var l = go.AddComponent<Light>();
            l.type = LightType.Point;
            Color c = Json.Col(ld, "color", Color.white);
            l.color = new Color(c.r, c.g, c.b);
            l.range = Json.F(ld, "range", 12f);
            float energy = Json.F(ld, "energy", 1f);
            bool isLamp = Json.B(ld, "lamp");
            float lampEnergy = Json.F(ld, "lamp_energy", energy);
            l.shadows = LightShadows.None;
            l.renderMode = LightRenderMode.Auto;
            if (isLamp)
            {
                l.intensity = 0f;
                l.enabled = false;
                lamps.Add(new LampEntry { light = l, baseEnergy = lampEnergy });
            }
            else
            {
                l.intensity = energy * 1.4f;
            }
        }

        // ---------------- Двери ----------------
        private void BuildDoor(Dictionary<string, object> dd, Transform parent)
        {
            Vector3 pos = Json.V3(dd, "pos");
            Quaternion rot = JUtil.EulerRadians(dd.ContainsKey("euler") ? dd["euler"] : null);
            var go = new GameObject("Door_" + Json.S(dd, "title", ""));
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            go.transform.rotation = rot;
            var dr = go.AddComponent<Door>();
            dr.title = Json.S(dd, "title", "Дверь");
            dr.swingAngle = Json.F(dd, "swing", -1.82f);
            var leafGo = new GameObject("Leaf");
            leafGo.transform.SetParent(go.transform, false);
            var parts = Json.L(dd, "parts");
            if (parts.Count > 0)
            {
                var built = BuildMeshFromParts(parts, _bin);
                var mf = leafGo.AddComponent<MeshFilter>();
                mf.sharedMesh = built.mesh;
                var mr = leafGo.AddComponent<MeshRenderer>();
                mr.sharedMaterials = built.mats;
            }
            Vector3 center = Json.V3(dd, "center", new Vector3(0.5f, 1.06f, 0f));
            var bc = leafGo.AddComponent<BoxCollider>();
            bc.center = center;
            bc.size = new Vector3(Json.F(dd, "width", 1f), Json.F(dd, "height", 2.1f), 0.14f);
            dr.leaf = leafGo.transform;
            doors.Add(dr);
        }

        // ---------------- Кольца-качели ----------------
        private void BuildRing(Dictionary<string, object> rd, Transform parent)
        {
            Vector3 pos = Json.V3(rd, "pos");
            float yaw = Json.F(rd, "yaw", 0f) * Mathf.Rad2Deg;
            float hang = Json.F(rd, "hang", 2.4f);
            var go = new GameObject("RingSwing");
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            go.transform.rotation = Quaternion.Euler(0f, yaw, 0f);
            var rs = go.AddComponent<RingSwing>();
            var pivotGo = new GameObject("Pivot");
            pivotGo.transform.SetParent(go.transform, false);
            var parts = Json.L(rd, "parts");
            if (parts.Count > 0)
            {
                var built = BuildMeshFromParts(parts, _bin);
                var rodsGo = new GameObject("Rods");
                rodsGo.transform.SetParent(pivotGo.transform, false);
                var mf = rodsGo.AddComponent<MeshFilter>();
                mf.sharedMesh = built.mesh;
                var mr = rodsGo.AddComponent<MeshRenderer>();
                mr.sharedMaterials = built.mats;
            }
            var ringGo = new GameObject("Ring");
            ringGo.transform.SetParent(pivotGo.transform, false);
            ringGo.transform.localPosition = new Vector3(0f, -hang, 0f);
            ringGo.transform.localRotation = Quaternion.Euler(90f, 0f, 0f);
            var mf2 = ringGo.AddComponent<MeshFilter>();
            mf2.sharedMesh = BuildTorusMesh(0.42f, 0.62f, 28, 12);
            var mr2 = ringGo.AddComponent<MeshRenderer>();
            Color rc = Json.Col(rd, "ring_color", new Color(0.2f, 0.6f, 0.3f, 1f));
            mr2.sharedMaterial = MatLib.Flat(new Color(rc.r, rc.g, rc.b), 0.25f, 0.15f);
            rs.Setup(hang, Json.F(rd, "facing", 0f), pivotGo.transform, ringGo.transform, Random.value * 6.28f);
            rings.Add(rs);
        }

        public static Mesh BuildTorusMesh(float innerR, float outerR, int rings, int segs)
        {
            float R = (innerR + outerR) * 0.5f;
            float r = (outerR - innerR) * 0.5f;
            var verts = new Vector3[(rings + 1) * (segs + 1)];
            var norms = new Vector3[verts.Length];
            var uvs = new Vector2[verts.Length];
            var tris = new int[rings * segs * 6];
            int vi = 0;
            for (int i = 0; i <= rings; i++)
            {
                float a = TAU * i / rings;
                float ca = Mathf.Cos(a), sa = Mathf.Sin(a);
                for (int j = 0; j <= segs; j++)
                {
                    float b = TAU * j / segs;
                    float cb = Mathf.Cos(b), sb = Mathf.Sin(b);
                    float rr = R + r * cb;
                    verts[vi] = new Vector3(rr * ca, r * sb, rr * sa);
                    norms[vi] = new Vector3(cb * ca, sb, cb * sa).normalized;
                    uvs[vi] = new Vector2((float)i / rings, (float)j / segs);
                    vi++;
                }
            }
            int ti = 0;
            for (int i = 0; i < rings; i++)
            {
                for (int j = 0; j < segs; j++)
                {
                    int a0 = i * (segs + 1) + j;
                    int a1 = a0 + 1;
                    int b0 = (i + 1) * (segs + 1) + j;
                    int b1 = b0 + 1;
                    tris[ti++] = a0; tris[ti++] = b0; tris[ti++] = a1;
                    tris[ti++] = a1; tris[ti++] = b0; tris[ti++] = b1;
                }
            }
            var m = new Mesh();
            m.vertices = verts;
            m.normals = norms;
            m.uv = uvs;
            m.triangles = tris;
            m.RecalculateBounds();
            return m;
        }

        private const float TAU = Mathf.PI * 2f;

        // ---------------- Эффекты ----------------
        private void BuildFx(Dictionary<string, object> fd, Transform parent)
        {
            string kind = Json.S(fd, "kind", "");
            Vector3 pos = Json.V3(fd, "pos");
            var go = new GameObject("Fx_" + kind);
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            if (kind == "EternalFlame")
            {
                var ps = go.AddComponent<ParticleSystem>();
                var main = ps.main;
                main.startLifetime = 0.7f;
                main.startSpeed = new ParticleSystem.MinMaxCurve(0.4f, 1.1f);
                main.startSize = new ParticleSystem.MinMaxCurve(0.18f, 0.36f);
                main.startColor = new ParticleSystem.MinMaxGradient(new Color(1f, 0.75f, 0.25f, 0.95f), new Color(1f, 0.35f, 0.08f, 0.9f));
                main.simulationSpace = ParticleSystemSimulationSpace.World;
                main.maxParticles = 60;
                main.gravityModifier = -0.25f;
                var em = ps.emission;
                em.rateOverTime = 38f;
                var shape = ps.shape;
                shape.shapeType = ParticleSystemShapeType.Cone;
                shape.angle = 10f;
                shape.radius = 0.12f;
                shape.rotation = new Vector3(-90f, 0f, 0f);
                var col = ps.colorOverLifetime;
                col.enabled = true;
                var grad = new Gradient();
                grad.SetKeys(new[] { new GradientColorKey(new Color(1f, 0.9f, 0.5f), 0f), new GradientColorKey(new Color(1f, 0.3f, 0.05f), 0.6f), new GradientColorKey(new Color(0.3f, 0.05f, 0.0f), 1f) },
                    new[] { new GradientAlphaKey(1f, 0f), new GradientAlphaKey(0.8f, 0.5f), new GradientAlphaKey(0f, 1f) });
                col.color = grad;
                var pr = go.GetComponent<ParticleSystemRenderer>();
                pr.sharedMaterial = MatLib.Unlit(new Color(1f, 0.6f, 0.2f, 0.9f));
                pr.renderMode = ParticleSystemRenderMode.Billboard;
                pr.shadowCastingMode = ShadowCastingMode.Off;
                var lgo = new GameObject("FlameLight");
                lgo.transform.SetParent(go.transform, false);
                lgo.transform.localPosition = new Vector3(0f, 0.3f, 0f);
                var l = lgo.AddComponent<Light>();
                l.type = LightType.Point;
                l.color = new Color(1f, 0.58f, 0.25f);
                l.range = 7f;
                l.intensity = 2.4f;
                var ff = lgo.AddComponent<FlameFlicker>();
                ff.targetLight = l;
                ff.baseIntensity = 2.4f;
            }
            else if (kind == "WaterJets")
            {
                var ps = go.AddComponent<ParticleSystem>();
                var main = ps.main;
                main.startLifetime = 1.3f;
                main.startSpeed = new ParticleSystem.MinMaxCurve(3.5f, 6.5f);
                main.startSize = new ParticleSystem.MinMaxCurve(0.05f, 0.12f);
                main.startColor = new Color(0.85f, 0.93f, 1f, 0.75f);
                main.gravityModifier = 0.8f;
                main.simulationSpace = ParticleSystemSimulationSpace.World;
                main.maxParticles = 600;
                var em = ps.emission;
                em.rateOverTime = 420f;
                var shape = ps.shape;
                shape.shapeType = ParticleSystemShapeType.Cone;
                shape.angle = 9f;
                shape.radius = 0.05f;
                shape.rotation = new Vector3(-90f, 0f, 0f);
                var pr = go.GetComponent<ParticleSystemRenderer>();
                pr.sharedMaterial = MatLib.Unlit(new Color(0.85f, 0.93f, 1f, 0.7f));
                pr.shadowCastingMode = ShadowCastingMode.Off;
            }
        }

        // ---------------- Стриминг чанков и отрисовка инстансов ----------------
        public void UpdateStreaming(Vector3 pos, bool forceAll = false)
        {
            foreach (var ch in _chunkList)
            {
                if (ch.go == null) continue;
                float dx = Mathf.Max(0f, Mathf.Abs(pos.x - ch.center.x) - 128f);
                float dz = Mathf.Max(0f, Mathf.Abs(pos.z - ch.center.z) - 128f);
                float d = Mathf.Sqrt(dx * dx + dz * dz);
                bool vis = forceAll || d <= streamRadius;
                if (ch.visible != vis)
                {
                    ch.visible = vis;
                    if (ch.go != null) ch.go.SetActive(vis);
                }
            }
        }

        private void LateUpdate()
        {
            Camera cam = Camera.main;
            if (cam == null) return;
            Vector3 camPos = cam.transform.position;
            GeometryUtility.CalculateFrustumPlanes(cam, _frustumPlanes);
            float camFar = cam.farClipPlane;
            _batchesByMesh.Clear();
            foreach (var ch in _chunkList)
            {
                if (ch.batches.Count == 0) continue;
                if (ch.go != null)
                {
                    float cdx = Mathf.Max(0f, Mathf.Abs(camPos.x - ch.center.x) - 128f);
                    float cdz = Mathf.Max(0f, Mathf.Abs(camPos.z - ch.center.z) - 128f);
                    if (Mathf.Sqrt(cdx * cdx + cdz * cdz) > streamRadius + 1f) continue;
                }
                foreach (var b in ch.batches)
                {
                    if (b.visEnd > 0f && b.visEnd < 1e6f)
                    {
                        float dist = Vector3.Distance(camPos, b.bounds.center) - b.bounds.extents.magnitude;
                        if (dist > b.visEnd + 25f) continue;
                    }
                    if (!GeometryUtility.TestPlanesAABB(_frustumPlanes, b.bounds)) continue;
                    if (b.bounds.SqrDistance(camPos) > camFar * camFar) continue;
                    List<Matrix4x4> list;
                    if (!_batchesByMesh.TryGetValue(b.mesh, out list))
                    {
                        list = new List<Matrix4x4>();
                        _batchesByMesh[b.mesh] = list;
                    }
                    foreach (var slice in b.slices) list.AddRange(slice);
                }
            }
            Matrix4x4[][] args = new Matrix4x4[1023][];
            foreach (var kv in _batchesByMesh)
            {
                Mesh mesh = kv.Key;
                var all = kv.Value;
                if (all.Count == 0) continue;
                for (int si = 0; si < mesh.subMeshCount; si++)
                {
                    Material mat = MatLib.GetSubMeshMaterial(mesh, si);
                    if (mat == null) mat = MatLib.FirstMaterial(mesh);
                    if (mat == null) continue;
                    int off = 0;
                    while (off < all.Count)
                    {
                        int n = Mathf.Min(1023, all.Count - off);
                        if (args[n] == null) args[n] = new Matrix4x4[n];
                        var arr = args[n];
                        for (int k = 0; k < n; k++) arr[k] = all[off + k];
                        Graphics.DrawMeshInstanced(mesh, si, mat, arr, n, null, ShadowCastingMode.Off, true, 0, null, LightProbeUsage.Off, null);
                        off += n;
                    }
                }
            }
        }
    }
}
