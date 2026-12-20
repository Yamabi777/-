using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Описание внешности персонажа (аналог CharacterData.tres).</summary>
    public class CharacterData
    {
        public string character_id = "igor";
        public string display_name = "Игорь";
        public string subtitle = "";
        public float height_scale = 0.91f;
        public float shoulder_scale = 1.0f;
        public Color skin_color = new Color(0.84f, 0.63f, 0.52f);
        public Color hair_color = new Color(0.29f, 0.20f, 0.13f);
        public Color top_color = new Color(0.16f, 0.23f, 0.36f);
        public Color bottom_color = new Color(0.20f, 0.25f, 0.31f);
        public Color accent_color = new Color(0.3f, 0.3f, 0.3f);
        public Color shoe_color = new Color(0.14f, 0.14f, 0.16f);
        public string hair_style = "short_fringe";
        public string outfit_style = "longsleeve";
        public string[] accessories = new string[0];
        public bool is_hero;

        public static readonly List<CharacterData> All = new List<CharacterData>();
        public static readonly Dictionary<string, CharacterData> ById = new Dictionary<string, CharacterData>();
        public static readonly List<string> HeroOrder = new List<string> { "igor", "eldar", "pgf", "dima", "spartak", "narych", "nikita" };

        public bool HasAcc(string a)
        {
            for (int i = 0; i < accessories.Length; i++) if (accessories[i] == a) return true;
            return false;
        }

        public static void LoadAll(string streamingAssets)
        {
            if (All.Count > 0) return;
            string path = Path.Combine(streamingAssets, "characters", "characters.json");
            var doc = Json.Obj(Json.Parse(File.ReadAllText(path)));
            foreach (var o in Json.L(doc, "characters"))
            {
                var d = Json.Obj(o);
                var c = new CharacterData();
                c.character_id = Json.S(d, "character_id");
                c.display_name = Json.S(d, "display_name");
                c.subtitle = Json.S(d, "subtitle");
                c.height_scale = Json.F(d, "height_scale", 0.91f);
                c.shoulder_scale = Json.F(d, "shoulder_scale", 1f);
                c.skin_color = Json.Col(d, "skin_color", c.skin_color);
                c.hair_color = Json.Col(d, "hair_color", c.hair_color);
                c.top_color = Json.Col(d, "top_color", c.top_color);
                c.bottom_color = Json.Col(d, "bottom_color", c.bottom_color);
                c.accent_color = Json.Col(d, "accent_color", c.accent_color);
                c.shoe_color = Json.Col(d, "shoe_color", c.shoe_color);
                c.hair_style = Json.S(d, "hair_style", "short_fringe");
                c.outfit_style = Json.S(d, "outfit_style", "longsleeve");
                var acc = Json.L(d, "accessories");
                c.accessories = new string[acc.Count];
                for (int i = 0; i < acc.Count; i++) c.accessories[i] = acc[i] as string ?? "";
                c.is_hero = Json.B(d, "is_hero");
                All.Add(c);
                ById[c.character_id] = c;
            }
        }

        public static CharacterData Get(string id)
        {
            CharacterData c;
            if (ById.TryGetValue(id, out c)) return c;
            return All.Count > 0 ? All[0] : new CharacterData();
        }

        // ==================== Генерация разнообразных горожан ====================
        private static readonly Color[] Skins =
        {
            new Color(0.86f, 0.67f, 0.55f), new Color(0.82f, 0.61f, 0.49f), new Color(0.78f, 0.56f, 0.42f),
            new Color(0.90f, 0.74f, 0.62f), new Color(0.72f, 0.52f, 0.38f), new Color(0.84f, 0.65f, 0.50f),
        };
        private static readonly Color[] Hairs =
        {
            new Color(0.13f, 0.10f, 0.08f), new Color(0.23f, 0.17f, 0.13f), new Color(0.31f, 0.21f, 0.14f),
            new Color(0.42f, 0.29f, 0.17f), new Color(0.55f, 0.42f, 0.25f), new Color(0.30f, 0.20f, 0.12f),
            new Color(0.16f, 0.13f, 0.11f), new Color(0.50f, 0.30f, 0.16f),
        };
        private static readonly Color[] Tops =
        {
            new Color(0.16f, 0.23f, 0.36f), new Color(0.10f, 0.11f, 0.14f), new Color(0.26f, 0.27f, 0.30f),
            new Color(0.30f, 0.36f, 0.22f), new Color(0.42f, 0.36f, 0.32f), new Color(0.52f, 0.16f, 0.16f),
            new Color(0.36f, 0.14f, 0.20f), new Color(0.16f, 0.38f, 0.40f), new Color(0.25f, 0.42f, 0.62f),
            new Color(0.72f, 0.65f, 0.52f), new Color(0.80f, 0.78f, 0.74f), new Color(0.24f, 0.45f, 0.34f),
            new Color(0.62f, 0.45f, 0.18f), new Color(0.35f, 0.24f, 0.16f), new Color(0.66f, 0.28f, 0.16f),
            new Color(0.20f, 0.42f, 0.62f), new Color(0.24f, 0.22f, 0.26f), new Color(0.56f, 0.17f, 0.16f),
        };
        private static readonly Color[] Bottoms =
        {
            new Color(0.13f, 0.16f, 0.22f), new Color(0.10f, 0.10f, 0.12f), new Color(0.24f, 0.26f, 0.30f),
            new Color(0.20f, 0.22f, 0.30f), new Color(0.36f, 0.33f, 0.26f), new Color(0.18f, 0.16f, 0.14f),
            new Color(0.28f, 0.30f, 0.34f), new Color(0.22f, 0.20f, 0.20f),
        };
        private static readonly Color[] Shoes =
        {
            new Color(0.07f, 0.065f, 0.06f), new Color(0.16f, 0.13f, 0.11f), new Color(0.20f, 0.16f, 0.14f),
            new Color(0.80f, 0.79f, 0.76f), new Color(0.30f, 0.26f, 0.24f), new Color(0.14f, 0.14f, 0.16f),
        };
        private static readonly Color[] Accents =
        {
            new Color(0.18f, 0.23f, 0.28f), new Color(0.60f, 0.29f, 0.29f), new Color(0.75f, 0.80f, 0.84f),
            new Color(0.10f, 0.11f, 0.13f), new Color(0.70f, 0.18f, 0.14f), new Color(0.45f, 0.38f, 0.24f),
            new Color(0.20f, 0.42f, 0.62f), new Color(0.30f, 0.52f, 0.40f),
        };

        private static T Pick<T>(T[] arr, System.Random rng) => arr[rng.Next(arr.Length)];

        /// <summary>Генерирует случайного горожанина (мужчина/женщина/пожилой/ребёнок/подросток).</summary>
        public static CharacterData MakeRandomVariant(System.Random rng, string id)
        {
            var c = new CharacterData();
            c.character_id = id;
            c.is_hero = false;
            float r = (float)rng.NextDouble();
            string kind = r < 0.40f ? "man" : r < 0.68f ? "woman" : r < 0.80f ? "elder" : r < 0.90f ? "teen" : "child";
            c.skin_color = Pick(Skins, rng);
            c.top_color = Pick(Tops, rng);
            c.bottom_color = Pick(Bottoms, rng);
            c.shoe_color = Pick(Shoes, rng);
            c.accent_color = Pick(Accents, rng);
            c.hair_color = Pick(Hairs, rng);
            var acc = new List<string>();
            switch (kind)
            {
                case "man":
                    c.height_scale = 0.90f + (float)rng.NextDouble() * 0.06f;
                    c.shoulder_scale = 0.98f + (float)rng.NextDouble() * 0.07f;
                    {
                        int o = rng.Next(5);
                        c.outfit_style = o == 0 ? "longsleeve" : o == 1 ? "bomber" : o == 2 ? "zip_hoodie" : o == 3 ? "coat" : "hoodie";
                        int hs = rng.Next(6);
                        c.hair_style = hs == 0 ? "short_fringe" : hs == 1 ? "curly" : hs == 2 ? "shag" : hs == 3 ? "short_fringe" : hs == 4 ? "cap_fringe" : "short_fringe";
                        if (c.hair_style == "cap_fringe") { c.accent_color = rng.Next(2) == 0 ? new Color(0.10f, 0.11f, 0.14f) : new Color(0.42f, 0.14f, 0.14f); }
                    }
                    if (rng.NextDouble() < 0.28) acc.Add("beard");
                    if (rng.NextDouble() < 0.18) acc.Add("mustache");
                    if (rng.NextDouble() < 0.22) acc.Add("crossbag");
                    if (c.outfit_style == "zip_hoodie" && rng.NextDouble() < 0.6) acc.Add("zip");
                    if (c.outfit_style == "coat") acc.Add("scarf");
                    if (rng.NextDouble() < 0.18) acc.Add(camouflageOrPlaid(rng));
                    if (rng.NextDouble() < 0.22) acc.Add("jeans_wide");
                    if (rng.NextDouble() < 0.18) acc.Add("boots");
                    break;
                case "woman":
                    c.height_scale = 0.83f + (float)rng.NextDouble() * 0.055f;
                    c.shoulder_scale = 0.88f + (float)rng.NextDouble() * 0.06f;
                    c.skin_color = c.skin_color * 0.5f + new Color(0.92f, 0.74f, 0.62f) * 0.5f;
                    c.accent_color = Pick(new[] { new Color(0.72f, 0.24f, 0.26f), new Color(0.75f, 0.80f, 0.84f), new Color(0.86f, 0.72f, 0.42f), new Color(0.24f, 0.42f, 0.52f), new Color(0.32f, 0.48f, 0.34f), new Color(0.60f, 0.25f, 0.42f) }, rng);
                    c.top_color = Pick(new[] { new Color(0.56f, 0.17f, 0.16f), new Color(0.72f, 0.65f, 0.52f), new Color(0.24f, 0.45f, 0.34f), new Color(0.20f, 0.42f, 0.62f), new Color(0.70f, 0.58f, 0.66f), new Color(0.86f, 0.82f, 0.76f), new Color(0.34f, 0.30f, 0.48f), new Color(0.64f, 0.36f, 0.28f), new Color(0.90f, 0.84f, 0.60f) }, rng);
                    c.bottom_color = Pick(new[] { new Color(0.13f, 0.16f, 0.22f), new Color(0.16f, 0.14f, 0.16f), new Color(0.22f, 0.22f, 0.26f), new Color(0.24f, 0.28f, 0.36f), new Color(0.14f, 0.15f, 0.17f) }, rng);
                    {
                        int o = rng.Next(4);
                        c.outfit_style = o == 0 ? "coat" : o == 1 ? "longsleeve" : o == 2 ? "zip_hoodie" : "oversize_tee";
                        int hs = rng.Next(5);
                        c.hair_style = hs <= 1 ? "long_part" : hs == 2 ? "wavy" : hs == 3 ? "curly" : "long_part";
                        if (kind == "woman") c.hair_color = Pick(new[] { new Color(0.13f, 0.10f, 0.08f), new Color(0.31f, 0.21f, 0.14f), new Color(0.55f, 0.42f, 0.25f), new Color(0.42f, 0.29f, 0.17f), new Color(0.50f, 0.30f, 0.16f), new Color(0.20f, 0.15f, 0.12f) }, rng);
                    }
                    if (rng.NextDouble() < 0.35) acc.Add("scarf");
                    if (rng.NextDouble() < 0.45) acc.Add("crossbag");
                    if (c.outfit_style == "zip_hoodie" && rng.NextDouble() < 0.5) acc.Add("zip");
                    if (rng.NextDouble() < 0.4) acc.Add("jeans_wide");
                    if (rng.NextDouble() < 0.25) acc.Add("plaid");
                    break;
                case "elder":
                    c.height_scale = 0.78f + (float)rng.NextDouble() * 0.05f;
                    c.shoulder_scale = 0.94f + (float)rng.NextDouble() * 0.05f;
                    c.hair_color = Pick(new[] { new Color(0.70f, 0.70f, 0.68f), new Color(0.60f, 0.60f, 0.58f), new Color(0.78f, 0.77f, 0.74f), new Color(0.52f, 0.50f, 0.48f) }, rng);
                    c.top_color = Pick(new[] { new Color(0.42f, 0.36f, 0.32f), new Color(0.32f, 0.36f, 0.34f), new Color(0.48f, 0.42f, 0.36f), new Color(0.30f, 0.34f, 0.42f), new Color(0.40f, 0.30f, 0.28f) }, rng);
                    c.bottom_color = Pick(new[] { new Color(0.22f, 0.20f, 0.20f), new Color(0.18f, 0.18f, 0.20f), new Color(0.26f, 0.24f, 0.22f) }, rng);
                    if (rng.Next(2) == 0) { c.outfit_style = "coat"; c.hair_style = rng.Next(2) == 0 ? "short_fringe" : "curly"; acc.Add("beard"); }
                    else { c.outfit_style = "longsleeve"; c.hair_style = "long_part"; c.hair_color = new Color(0.66f, 0.64f, 0.60f); c.accent_color = new Color(0.75f, 0.80f, 0.84f); }
                    acc.Add("scarf");
                    if (rng.NextDouble() < 0.4) acc.Add("mustache");
                    if (rng.NextDouble() < 0.3) acc.Add("crossbag");
                    if (rng.NextDouble() < 0.35) acc.Add("jeans_wide");
                    break;
                case "teen":
                    c.height_scale = 0.82f + (float)rng.NextDouble() * 0.045f;
                    c.shoulder_scale = 0.90f + (float)rng.NextDouble() * 0.08f;
                    c.top_color = Pick(new[] { new Color(0.20f, 0.42f, 0.62f), new Color(0.10f, 0.11f, 0.14f), new Color(0.52f, 0.16f, 0.16f), new Color(0.30f, 0.36f, 0.22f), new Color(0.82f, 0.80f, 0.74f), new Color(0.26f, 0.26f, 0.30f) }, rng);
                    c.outfit_style = rng.Next(3) == 0 ? "oversize_tee" : rng.Next(2) == 0 ? "hoodie" : "zip_hoodie";
                    c.hair_style = rng.Next(3) == 0 ? "shag" : rng.Next(2) == 0 ? "shag_long" : "short_fringe";
                    acc.Add("hood_pull");
                    if (rng.NextDouble() < 0.5) acc.Add("backpack");
                    if (rng.NextDouble() < 0.3) acc.Add("oversize");
                    break;
                default: // child
                    c.height_scale = 0.60f + (float)rng.NextDouble() * 0.10f;
                    c.shoulder_scale = 0.90f + (float)rng.NextDouble() * 0.06f;
                    c.top_color = Pick(new[] { new Color(0.20f, 0.42f, 0.62f), new Color(0.70f, 0.18f, 0.14f), new Color(0.24f, 0.45f, 0.34f), new Color(0.86f, 0.60f, 0.20f), new Color(0.56f, 0.28f, 0.58f), new Color(0.30f, 0.36f, 0.22f) }, rng);
                    c.outfit_style = rng.Next(3) == 0 ? "oversize_tee" : rng.Next(2) == 0 ? "hoodie" : "longsleeve";
                    c.hair_style = rng.Next(2) == 0 ? "short_fringe" : "shag";
                    if (rng.NextDouble() < 0.75) acc.Add("backpack");
                    if (c.outfit_style == "hoodie") acc.Add("hood_pull");
                    break;
            }
            c.accessories = acc.ToArray();
            return c;
        }

        private static string camouflageOrPlaid(System.Random rng)
        {
            return rng.Next(2) == 0 ? "camo" : "plaid";
        }
    }
}
