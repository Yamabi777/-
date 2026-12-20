using System.Collections.Generic;
using System.IO;
using UnityEngine;
using UnityEngine.Rendering;

namespace Otradnaya
{
    /// <summary>Библиотека материалов Unity-порта: строит материалы из описаний экспорта мира и кэширует их.</summary>
    public static class MatLib
    {
        private static Shader _lit, _foliage, _water, _unlit;
        private static string _texRoot;
        private static readonly Dictionary<string, Texture2D> _texCache = new Dictionary<string, Texture2D>();
        private static readonly Dictionary<string, Material> _cache = new Dictionary<string, Material>();
        private static readonly List<Material> _glassMats = new List<Material>();
        private static readonly List<Material> _lampMats = new List<Material>();
        private static bool _inited;

        public static Shader LitShader => _lit;
        public static Shader UnlitShader => _unlit;

        public static void Init(string worldDir)
        {
            if (_inited) return;
            _inited = true;
            _texRoot = Path.Combine(worldDir, "textures");
            _lit = Resources.Load<Shader>("Shaders/OtradnayaLit");
            _foliage = Resources.Load<Shader>("Shaders/OtradnayaFoliage");
            _water = Resources.Load<Shader>("Shaders/OtradnayaWater");
            _unlit = Resources.Load<Shader>("Shaders/OtradnayaUnlit");
            if (_lit == null) _lit = Shader.Find("Standard");
            if (_foliage == null) _foliage = _lit;
            if (_water == null) _water = _lit;
            if (_unlit == null) _unlit = Shader.Find("Unlit/Color");
        }

        public static Texture2D LoadTex(string rel)
        {
            if (string.IsNullOrEmpty(rel)) return null;
            Texture2D tex;
            if (_texCache.TryGetValue(rel, out tex)) return tex;
            string path = Path.Combine(_texRoot, rel.Replace('/', Path.DirectorySeparatorChar));
            if (File.Exists(path))
            {
                byte[] bytes = File.ReadAllBytes(path);
                tex = new Texture2D(2, 2, TextureFormat.RGBA32, true);
                tex.LoadImage(bytes, false);
                tex.wrapMode = TextureWrapMode.Repeat;
                tex.filterMode = FilterMode.Trilinear;
                tex.anisoLevel = 4;
                tex.name = Path.GetFileNameWithoutExtension(rel);
            }
            else
            {
                Debug.LogWarning("MatLib: текстура не найдена: " + path);
                tex = null;
            }
            _texCache[rel] = tex;
            return tex;
        }

        public static Material FromDescriptor(Dictionary<string, object> d)
        {
            int id = Json.I(d, "id");
            string name = Json.S(d, "name", "mat" + id);
            Color albedo = Json.Col(d, "albedo", Color.white);
            string texRel = Json.S(d, "texture");
            float roughness = Json.F(d, "roughness", 0.8f);
            float metallic = Json.F(d, "metallic", 0f);
            Color emission = Json.Col(d, "emission", Color.black);
            float emissionEnergy = Json.F(d, "emission_energy", 0f);
            int transparency = Json.I(d, "transparency", 0);
            float scissor = Json.F(d, "scissor", 0f);
            int cullMode = Json.I(d, "cull_mode", 0);
            bool triplanar = Json.B(d, "triplanar");
            bool isWater = Json.B(d, "is_water");
            bool isGlass = Json.B(d, "is_glass");
            bool isLamp = Json.B(d, "is_lamp_lens");
            float uvScale = 0.3f;
            var uvs = Json.L(d, "uv_scale");
            if (uvs.Count >= 1) uvScale = Json.Num(uvs[0], 0.3f);

            Material m;
            if (isWater)
            {
                m = new Material(_water);
                m.name = "Water";
                m.SetColor("_Color", new Color(0.06f, 0.30f, 0.42f, 0.82f));
                m.SetFloat("_Glossiness", 0.92f);
                _cache["id" + id] = m;
                return m;
            }
            if (transparency == 2)
            {
                m = new Material(_foliage);
                m.name = string.IsNullOrEmpty(name) ? "Foliage" + id : name;
                m.SetColor("_Color", albedo);
                m.SetFloat("_Glossiness", Mathf.Clamp01(1f - roughness));
                m.SetFloat("_Cutoff", scissor > 0.001f ? scissor : 0.35f);
                var tex = LoadTex(texRel);
                if (tex != null) m.SetTexture("_MainTex", tex);
                m.SetFloat("_EmissionBoost", 0f);
                m.SetInt("_Cull", 0);
                m.enableInstancing = true;
            }
            else
            {
                m = new Material(_lit);
                m.name = string.IsNullOrEmpty(name) ? "World_" + id : name;
                m.SetColor("_Color", albedo);
                var tex = LoadTex(texRel);
                if (tex != null) m.SetTexture("_MainTex", tex);
                m.SetFloat("_Glossiness", Mathf.Clamp01(1f - roughness));
                m.SetFloat("_Metallic", Mathf.Clamp01(metallic));
                m.SetColor("_EmissionColor", emission);
                m.SetFloat("_EmissionBoost", emissionEnergy);
                m.SetFloat("_Triplanar", (triplanar && tex != null) ? 1f : 0f);
                m.SetFloat("_Scale", uvScale);
                m.SetFloat("_VertexColor", 0f);
                m.SetInt("_Cull", cullMode == 2 ? 0 : 2);
                m.enableInstancing = true;
                if (isGlass) { _glassMats.Add(m); m.SetFloat("_EmissionBoost", 0f); }
                if (isLamp) { _lampMats.Add(m); m.SetFloat("_EmissionBoost", 0.25f); }
            }
            _cache["id" + id] = m;
            return m;
        }

        public static Material GetById(int id)
        {
            Material m;
            _cache.TryGetValue("id" + id, out m);
            return m;
        }

        private static readonly Dictionary<Mesh, Material[]> _meshMats = new Dictionary<Mesh, Material[]>();

        public static void RegisterMeshMaterials(Mesh mesh, Material[] mats)
        {
            if (mesh == null || mats == null) return;
            _meshMats[mesh] = mats;
        }

        public static Material GetSubMeshMaterial(Mesh mesh, int si)
        {
            Material[] mats;
            if (mesh != null && _meshMats.TryGetValue(mesh, out mats) && si >= 0 && si < mats.Length) return mats[si];
            return null;
        }

        public static Material FirstMaterial(Mesh mesh)
        {
            Material[] mats;
            if (mesh != null && _meshMats.TryGetValue(mesh, out mats) && mats.Length > 0) return mats[0];
            return null;
        }

        public static void SetNight(float lampFactor, bool force = false)
        {
            foreach (var m in _glassMats) m.SetFloat("_EmissionBoost", lampFactor * 1.35f);
            foreach (var m in _lampMats) m.SetFloat("_EmissionBoost", 0.2f + lampFactor * 6.0f);
        }

        // ---------- Рантайм-материалы для персонажей, машин и эффектов ----------
        public static Material Flat(Color c, float smoothness = 0.2f, float metallic = 0f, Color? emission = null, float emissionBoost = 0f, bool cullOff = false, bool noShadow = false)
        {
            string key = string.Format("flat|{0}|{1:F2}|{2:F2}|{3}|{4:F2}|{5}", ColorKey(c), smoothness, metallic, emission.HasValue ? ColorKey(emission.Value) : "-", emissionBoost, cullOff);
            Material m;
            if (_cache.TryGetValue(key, out m)) return m;
            m = new Material(_lit);
            m.name = "RT_" + ColorKey(c);
            m.SetColor("_Color", c);
            m.SetFloat("_Glossiness", smoothness);
            m.SetFloat("_Metallic", metallic);
            if (emission.HasValue)
            {
                m.SetColor("_EmissionColor", emission.Value);
                m.SetFloat("_EmissionBoost", emissionBoost);
            }
            else
            {
                m.SetFloat("_EmissionBoost", 0f);
            }
            m.SetFloat("_Triplanar", 0f);
            m.SetFloat("_VertexColor", 0f);
            m.SetInt("_Cull", cullOff ? 0 : 2);
            m.enableInstancing = true;
            _cache[key] = m;
            return m;
        }

        public static Material VertexColor(float smoothness = 0.22f)
        {
            string key = "vcol|" + smoothness.ToString("F2");
            Material m;
            if (_cache.TryGetValue(key, out m)) return m;
            m = new Material(_lit);
            m.name = "CharacterVertexColor";
            m.SetColor("_Color", Color.white);
            m.SetFloat("_Glossiness", smoothness);
            m.SetFloat("_Metallic", 0f);
            m.SetFloat("_EmissionBoost", 0f);
            m.SetFloat("_Triplanar", 0f);
            m.SetFloat("_VertexColor", 1f);
            m.SetInt("_Cull", 0);
            _cache[key] = m;
            return m;
        }

        public static Material Unlit(Color c)
        {
            string key = "unlit|" + ColorKey(c);
            Material m;
            if (_cache.TryGetValue(key, out m)) return m;
            m = new Material(_unlit);
            m.name = "Unlit_" + ColorKey(c);
            m.SetColor("_Color", c);
            m.SetFloat("_VertexColor", 0f);
            _cache[key] = m;
            return m;
        }

        public static Material WaterRuntime()
        {
            Material m;
            if (_cache.TryGetValue("water_rt", out m)) return m;
            m = new Material(_water);
            m.name = "WaterRT";
            m.SetColor("_Color", new Color(0.06f, 0.30f, 0.42f, 0.82f));
            m.SetFloat("_Glossiness", 0.92f);
            _cache["water_rt"] = m;
            return m;
        }

        private static string ColorKey(Color c)
        {
            return ((int)(c.r * 255)).ToString("X2") + ((int)(c.g * 255)).ToString("X2") + ((int)(c.b * 255)).ToString("X2") + ((int)(c.a * 255)).ToString("X2");
        }
    }
}
