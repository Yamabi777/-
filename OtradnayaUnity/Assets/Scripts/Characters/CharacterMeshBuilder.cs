using System.Collections.Generic;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Порт CharacterMeshBuilder.gd: vertex-color одежда на базовом GLB-меше + скиновые детали (лицо, волосы, обувь, аксессуары).</summary>
    public static class CharacterMeshBuilder
    {
        private const string HEAD_BONE = "spine.005";
        private const string NECK_BONE = "spine.004";
        private const string CHEST_BONE = "spine.003";
        private const string HIPS_BONE = "spine";

        public class Acc
        {
            public List<Vector3> verts = new List<Vector3>();
            public List<Vector3> norms = new List<Vector3>();
            public List<Color> cols = new List<Color>();
            public List<int> idx = new List<int>();
            public int bone;

            public void Quad(int a, int b, int c, int d)
            {
                idx.Add(a); idx.Add(b); idx.Add(c);
                idx.Add(a); idx.Add(c); idx.Add(d);
            }

            public void Box(Vector3 center, Vector3 size, Color col, Vector3 rot = default(Vector3))
            {
                Quaternion q = Quaternion.Euler(rot.x * Mathf.Rad2Deg, rot.y * Mathf.Rad2Deg, rot.z * Mathf.Rad2Deg);
                Vector3 h = size * 0.5f;
                int[] axes = { 0, 1, 2 };
                foreach (int ai in axes)
                {
                    foreach (float sgn in new[] { 1f, -1f })
                    {
                        Vector3 n = Axis(ai) * sgn;
                        Vector3 u = Axis((ai + 1) % 3);
                        Vector3 v = Axis((ai + 2) % 3);
                        if (Vector3.Dot(Vector3.Cross(u, v), n) < 0f) v = -v;
                        int bas = verts.Count;
                        Vector3 nw = (q * n).normalized;
                        foreach (float cu in new[] { -1f, 1f })
                        {
                            foreach (float cv in new[] { -1f, 1f })
                            {
                                Vector3 p = n * h[ai] + u * (h[(ai + 1) % 3] * cu) + v * (h[(ai + 2) % 3] * cv);
                                verts.Add(center + q * p);
                                norms.Add(nw);
                                cols.Add(col);
                            }
                        }
                        idx.Add(bas); idx.Add(bas + 2); idx.Add(bas + 1);
                        idx.Add(bas + 1); idx.Add(bas + 2); idx.Add(bas + 3);
                    }
                }
            }

            private static Vector3 Axis(int i) => i == 0 ? Vector3.right : (i == 1 ? Vector3.up : Vector3.forward);

            public void Ellipsoid(Vector3 center, Vector3 radii, Color col, Vector3 rot = default(Vector3), int segs = 10, int rings = 5)
            {
                EllipsoidB(center, radii, col, Quaternion.Euler(rot.x * Mathf.Rad2Deg, rot.y * Mathf.Rad2Deg, rot.z * Mathf.Rad2Deg), segs, rings);
            }

            public void EllipsoidB(Vector3 center, Vector3 radii, Color col, Quaternion b, int segs = 10, int rings = 5)
            {
                int bas = verts.Count;
                for (int i = 0; i <= rings; i++)
                {
                    float phi = -Mathf.PI * 0.5f + Mathf.PI * i / rings;
                    float cp = Mathf.Cos(phi), sp = Mathf.Sin(phi);
                    for (int j = 0; j < segs; j++)
                    {
                        float a = Mathf.PI * 2f * j / segs;
                        Vector3 d = new Vector3(cp * Mathf.Cos(a), sp, cp * Mathf.Sin(a));
                        Vector3 p = new Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z);
                        verts.Add(center + b * p);
                        Vector3 n0 = new Vector3(d.x / Mathf.Max(radii.x, 0.0001f), d.y / Mathf.Max(radii.y, 0.0001f), d.z / Mathf.Max(radii.z, 0.0001f)).normalized;
                        norms.Add((b * n0).normalized);
                        cols.Add(col);
                    }
                }
                for (int i = 0; i < rings; i++)
                {
                    for (int j = 0; j < segs; j++)
                    {
                        int j2 = (j + 1) % segs;
                        int a0 = bas + i * segs + j;
                        int b0 = bas + i * segs + j2;
                        int c0 = bas + (i + 1) * segs + j2;
                        int d0 = bas + (i + 1) * segs + j;
                        idx.Add(a0); idx.Add(d0); idx.Add(c0);
                        idx.Add(a0); idx.Add(c0); idx.Add(b0);
                    }
                }
            }

            public void Ring(Vector3 center, float rx, float rz, float thick, float h, Color col, int segs = 12, Vector3 rot = default(Vector3))
            {
                RingB(center, rx, rz, thick, h, col, Quaternion.Euler(rot.x * Mathf.Rad2Deg, rot.y * Mathf.Rad2Deg, rot.z * Mathf.Rad2Deg), segs);
            }

            public void RingB(Vector3 center, float rx, float rz, float thick, float h, Color col, Quaternion b, int segs = 12)
            {
                int bas = verts.Count;
                float irx = Mathf.Max(0.004f, rx - thick);
                float irz = Mathf.Max(0.004f, rz - thick);
                float hh = h * 0.5f;
                for (int j = 0; j < segs; j++)
                {
                    float a = Mathf.PI * 2f * j / segs;
                    float ca = Mathf.Cos(a), sa = Mathf.Sin(a);
                    Vector3 outer = new Vector3(rx * ca, 0f, rz * sa);
                    Vector3 inner = new Vector3(irx * ca, 0f, irz * sa);
                    Vector3 nOut = new Vector3(ca / Mathf.Max(rx, 0.001f), 0f, sa / Mathf.Max(rz, 0.001f)).normalized;
                    Vector3 nIn = -new Vector3(ca / Mathf.Max(irx, 0.001f), 0f, sa / Mathf.Max(irz, 0.001f)).normalized;
                    verts.Add(center + b * (outer + new Vector3(0f, hh, 0f))); norms.Add((b * nOut).normalized); cols.Add(col);
                    verts.Add(center + b * (outer - new Vector3(0f, hh, 0f))); norms.Add((b * nOut).normalized); cols.Add(col);
                    verts.Add(center + b * (inner + new Vector3(0f, hh, 0f))); norms.Add((b * nIn).normalized); cols.Add(col);
                    verts.Add(center + b * (inner - new Vector3(0f, hh, 0f))); norms.Add((b * nIn).normalized); cols.Add(col);
                }
                for (int j = 0; j < segs; j++)
                {
                    int j2 = (j + 1) % segs;
                    int oT = bas + j * 4;
                    int oB = bas + j * 4 + 1;
                    int iT = bas + j * 4 + 2;
                    int iB = bas + j * 4 + 3;
                    int o2T = bas + j2 * 4;
                    int o2B = bas + j2 * 4 + 1;
                    int i2T = bas + j2 * 4 + 2;
                    int i2B = bas + j2 * 4 + 3;
                    Quad(oT, oB, o2B, o2T);
                    Quad(iT, i2T, i2B, iB);
                    Quad(oT, o2T, i2T, iT);
                    Quad(oB, iB, i2B, o2B);
                }
            }
        }

        private static Color Darken(Color c, float f) => new Color(c.r * (1f - f), c.g * (1f - f), c.b * (1f - f), c.a);
        private static Color Lighten(Color c, float f) => new Color(c.r + (1f - c.r) * f, c.g + (1f - c.g) * f, c.b + (1f - c.b) * f, c.a);

        public static Mesh Build(CharacterData data, GlbBase glb, Dictionary<string, int> boneIndexByName, out int outVerts, out int outTris)
        {
            Vector3[] orig = glb.positions;
            Vector3[] verts = (Vector3[])orig.Clone();
            Vector3[] norms = (Vector3[])glb.normals.Clone();
            int vcount = verts.Length;
            int[] bonesIn = new int[vcount * 4];
            float[] weightsIn = new float[vcount * 4];
            for (int i = 0; i < vcount; i++)
            {
                var bw = glb.boneWeights[i];
                bonesIn[i * 4] = bw.boneIndex0; bonesIn[i * 4 + 1] = bw.boneIndex1; bonesIn[i * 4 + 2] = bw.boneIndex2; bonesIn[i * 4 + 3] = bw.boneIndex3;
                weightsIn[i * 4] = bw.weight0; weightsIn[i * 4 + 1] = bw.weight1; weightsIn[i * 4 + 2] = bw.weight2; weightsIn[i * 4 + 3] = bw.weight3;
            }

            Color skin = data.skin_color;
            Color hair = data.hair_color;
            Color top = data.top_color;
            Color bottom = data.bottom_color;
            Color accent = data.accent_color;
            Color shoe = data.shoe_color;
            var accList = new List<string>();
            foreach (var a in data.accessories) accList.Add(a);
            string outfit = data.outfit_style;
            string hairStyle = data.hair_style;
            bool oversize = outfit == "oversize_tee";
            bool shortSleeve = oversize;
            bool barefoot = accList.Contains("barefoot");
            bool shorts = oversize;
            float looseTop = 0.006f;
            switch (outfit)
            {
                case "bomber": looseTop = 0.014f; break;
                case "zip_hoodie": looseTop = 0.014f; break;
                case "hoodie": looseTop = 0.016f; break;
                case "coat": looseTop = 0.022f; break;
                case "oversize_tee": looseTop = 0.022f; break;
                default: looseTop = 0.006f; break;
            }
            if (accList.Contains("oversize")) looseTop = 0.019f;
            float looseBottom = 0.006f;
            if (accList.Contains("jeans_wide")) looseBottom = 0.014f;
            else if (shorts) looseBottom = 0.012f;

            var colors = new Color[vcount];
            for (int vi = 0; vi < vcount; vi++)
            {
                float bestW = -1f;
                int bestB = 0;
                for (int k = 0; k < 4; k++)
                {
                    float w = weightsIn[vi * 4 + k];
                    if (w > bestW) { bestW = w; bestB = bonesIn[vi * 4 + k]; }
                }
                string bn = (bestB >= 0 && bestB < glb.jointNames.Length) ? glb.jointNames[bestB] : "";
                Vector3 p = verts[vi];
                Color col = skin;
                int kind = 0;
                if (bn == HEAD_BONE)
                {
                    bool isFace = p.x > 0.012f && p.y > 0.706f && p.y < 0.888f && Mathf.Abs(p.z) < 0.074f;
                    if (p.y > 0.722f && !isFace) { col = hair; kind = 4; }
                    else if (hairStyle == "hood_up") { col = Darken(skin, 0.26f); }
                    else { col = skin; }
                }
                else if (bn == NECK_BONE)
                {
                    col = skin;
                }
                else if (bn.StartsWith("upper_arm") || bn.StartsWith("forearm") || bn.StartsWith("hand") || bn.StartsWith("f_") || bn.StartsWith("thumb"))
                {
                    if (bn.StartsWith("upper_arm") && !shortSleeve) { col = top; kind = 1; }
                    else if (bn.StartsWith("forearm") && !shortSleeve) { col = top; kind = 1; }
                    else if (bn.StartsWith("upper_arm") && shortSleeve && Mathf.Abs(p.z) <= 0.315f) { col = top; kind = 1; }
                    else { col = skin; }
                }
                else if (bn.StartsWith("thigh") || bn.StartsWith("shin") || bn.StartsWith("foot") || bn.StartsWith("toe") || bn.StartsWith("heel") || bn.StartsWith("pelvis"))
                {
                    if (bn.StartsWith("foot") || bn.StartsWith("toe") || bn.StartsWith("heel"))
                    {
                        if (barefoot) col = skin;
                        else { col = shoe; kind = 3; }
                    }
                    else if (bn.StartsWith("shin"))
                    {
                        if (shorts) col = skin;
                        else { col = bottom; kind = 2; }
                    }
                    else { col = bottom; kind = 2; }
                }
                else
                {
                    if (oversize) { col = top; kind = 1; }
                    else if (p.y >= 0.055f) { col = top; kind = 1; }
                    else { col = bottom; kind = 2; }
                }
                float ao = 1f;
                if (bn == NECK_BONE) ao *= 0.90f;
                else if (bn == HEAD_BONE && p.y < 0.745f && p.x > 0f) ao *= 0.91f;
                else if (bn.StartsWith("thigh") && p.y > -0.06f) ao *= 0.91f;
                else if (bn.StartsWith("shin") && p.y > -0.46f) ao *= 0.94f;
                else if (bn.StartsWith("upper_arm") && Mathf.Abs(p.z) < 0.24f) ao *= 0.92f;
                else if ((bn == "spine" || bn == "spine.001") && p.y >= 0.03f && p.y <= 0.11f) ao *= 0.91f;
                else if (bn.StartsWith("foot") && p.y < -0.94f) ao *= 0.88f;
                colors[vi] = new Color(col.r * ao, col.g * ao, col.b * ao, col.a);
                if (kind == 1) verts[vi] = p + norms[vi] * looseTop;
                else if (kind == 2) verts[vi] = p + norms[vi] * looseBottom;
                else if (kind == 4) verts[vi] = p + norms[vi] * 0.006f;
            }

            // ==================== ДЕТАЛИ ====================
            var accs = new Dictionary<string, Acc>();
            Color white = new Color(0.90f, 0.90f, 0.88f);
            Color black = new Color(0.06f, 0.065f, 0.075f);
            Color hairL = Lighten(hair, 0.16f);
            Color hairD = Darken(hair, 0.22f);
            Color topD = Darken(top, 0.22f);
            Color botL = Lighten(bottom, 0.10f);
            Color botD = Darken(bottom, 0.24f);

            Acc headAcc = GetAcc(accs, boneIndexByName, HEAD_BONE);
            BuildFace(headAcc, skin, hair, data);
            BuildHair(hairStyle, accs, boneIndexByName, data, hair, hairL, hairD, top, topD, accent, white, black);
            BuildShoes(accs, boneIndexByName, data, accList, shoe, white);
            BuildTrims(accs, boneIndexByName, data, accList, orig, top, topD, bottom, botD, accent, white, topD);
            BuildHeroDetails(accs, boneIndexByName, data, accent, white);

            Acc chest = GetAcc(accs, boneIndexByName, CHEST_BONE);
            if (accList.Contains("zip") || outfit == "zip_hoodie" || outfit == "hoodie")
            {
                Color zipCol = accent;
                if (outfit == "hoodie" && !accList.Contains("zip")) zipCol = Lighten(top, 0.14f);
                for (int i = 0; i < 9; i++)
                {
                    float yy = 0.10f + 0.057f * i;
                    float fx = FrontX(orig, yy, 0f, 0.035f, 0.055f);
                    chest.Box(new Vector3(fx + 0.006f, yy, 0f), new Vector3(0.010f, 0.050f, 0.014f), zipCol);
                }
            }
            if (accList.Contains("hoodie_print")) BuildPrint2020(chest, orig, white, white);
            if (accList.Contains("box")) BuildCardboardBox(accs, boneIndexByName);
            if (accList.Contains("tee_logo"))
            {
                float fy = 0.575f;
                chest.Box(new Vector3(FrontX(orig, fy, 0f, 0.04f, 0.04f) + 0.006f, fy, 0f), new Vector3(0.010f, 0.030f, 0.050f), white);
            }
            if (accList.Contains("patches")) BuildPatches(accs, boneIndexByName, chest, orig, white, black);
            if (accList.Contains("hoodie_pocket"))
            {
                float py = 0.235f;
                chest.Box(new Vector3(FrontX(orig, py, 0f, 0.06f, 0.08f) + 0.004f, py, 0f), new Vector3(0.010f, 0.095f, 0.190f), topD);
            }
            if (accList.Contains("hood_pull"))
            {
                chest.Box(new Vector3(-0.108f, 0.660f, 0f), new Vector3(0.085f, 0.095f, 0.200f), topD, new Vector3(0f, 0f, 0.15f));
                chest.Ellipsoid(new Vector3(-0.090f, 0.716f, 0f), new Vector3(0.058f, 0.042f, 0.095f), top, Vector3.zero, 10, 4);
            }
            if (accList.Contains("crossbag"))
            {
                chest.Box(new Vector3(FrontX(orig, 0.42f, 0f, 0.14f, 0.10f) + 0.014f, 0.42f, 0f), new Vector3(0.014f, 0.52f, 0.034f), new Color(0.12f, 0.10f, 0.09f), new Vector3(0.62f, 0f, 0f));
                Acc hips = GetAcc(accs, boneIndexByName, HIPS_BONE);
                hips.Box(new Vector3(-0.035f, 0.03f, 0.165f), new Vector3(0.16f, 0.15f, 0.075f), new Color(0.14f, 0.11f, 0.09f));
            }
            if (accList.Contains("scarf"))
            {
                chest.Ring(new Vector3(0.010f, 0.665f, 0f), 0.095f, 0.088f, 0.045f, 0.070f, accent, 12);
                float sx = FrontX(orig, 0.53f, -0.055f, 0.06f, 0.05f);
                chest.Box(new Vector3(sx + 0.008f, 0.53f, -0.055f), new Vector3(0.014f, 0.19f, 0.060f), Darken(accent, 0.2f));
            }
            if (accList.Contains("backpack"))
            {
                chest.Box(new Vector3(-0.200f, 0.44f, 0f), new Vector3(0.135f, 0.330f, 0.250f), new Color(0.14f, 0.17f, 0.21f));
                chest.Ellipsoid(new Vector3(-0.205f, 0.545f, 0f), new Vector3(0.075f, 0.060f, 0.115f), Darken(accent, 0.15f), Vector3.zero, 10, 4);
                foreach (float sgn in new[] { -1f, 1f })
                {
                    float sz = 0.070f * sgn;
                    for (int i = 0; i < 3; i++)
                    {
                        float yy2 = 0.36f + 0.085f * i;
                        chest.Box(new Vector3(FrontX(orig, yy2, sz, 0.05f, 0.03f) + 0.005f, yy2, sz), new Vector3(0.010f, 0.095f, 0.030f), Darken(accent, 0.25f));
                    }
                }
            }
            if (accList.Contains("camo")) BuildCamo(accs, boneIndexByName, orig, bottom, botD, botL);
            if (accList.Contains("plaid")) BuildPlaid(accs, boneIndexByName, orig, bottom, botL, botD);

            // ==================== СБОРКА МЕША ====================
            var outV = new List<Vector3>(verts);
            var outN = new List<Vector3>(norms);
            var outC = new List<Color>(colors);
            var outB = new List<BoneWeight>(vcount);
            for (int i = 0; i < vcount; i++)
            {
                var bw = new BoneWeight();
                bw.boneIndex0 = bonesIn[i * 4]; bw.boneIndex1 = bonesIn[i * 4 + 1]; bw.boneIndex2 = bonesIn[i * 4 + 2]; bw.boneIndex3 = bonesIn[i * 4 + 3];
                bw.weight0 = weightsIn[i * 4]; bw.weight1 = weightsIn[i * 4 + 1]; bw.weight2 = weightsIn[i * 4 + 2]; bw.weight3 = weightsIn[i * 4 + 3];
                outB.Add(bw);
            }
            var outI = new List<int>(glb.triangles);
            int extraTris = 0;
            foreach (var kv in accs)
            {
                Acc acc = kv.Value;
                int baseV = outV.Count;
                outV.AddRange(acc.verts);
                outN.AddRange(acc.norms);
                outC.AddRange(acc.cols);
                int bi = acc.bone;
                for (int i = 0; i < acc.verts.Count; i++)
                {
                    var bw = new BoneWeight();
                    bw.boneIndex0 = bi; bw.weight0 = 1f;
                    outB.Add(bw);
                }
                for (int k = 0; k + 2 < acc.idx.Count; k += 3)
                {
                    // разворот обхода Acc-геометрии под Unity (в Godot-стиле индексы записаны CCW)
                    outI.Add(baseV + acc.idx[k]);
                    outI.Add(baseV + acc.idx[k + 2]);
                    outI.Add(baseV + acc.idx[k + 1]);
                }
                extraTris += acc.idx.Count / 3;
            }

            var mesh = new Mesh();
            mesh.name = "Char_" + data.character_id;
            mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt16;
            mesh.SetVertices(outV);
            mesh.SetNormals(outN);
            mesh.SetColors(outC);
            mesh.SetTriangles(outI, 0);
            mesh.boneWeights = outB.ToArray();
            mesh.bindposes = glb.bindposes;
            mesh.RecalculateBounds();
            outVerts = outV.Count;
            outTris = outI.Count / 3;
            return mesh;
        }

        private static Acc GetAcc(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, string boneName)
        {
            Acc a;
            if (accs.TryGetValue(boneName, out a)) return a;
            a = new Acc();
            int bi;
            if (boneIndexByName.TryGetValue(boneName, out bi)) a.bone = bi;
            else a.bone = 0;
            accs[boneName] = a;
            return a;
        }

        private static float FrontX(Vector3[] orig, float y, float z, float ty, float tz)
        {
            float best = -1e9f;
            for (int i = 0; i < orig.Length; i++)
            {
                Vector3 v = orig[i];
                if (Mathf.Abs(v.y - y) <= ty && Mathf.Abs(v.z - z) <= tz && v.x > best) best = v.x;
            }
            if (best < -1e8f) return 0.15f;
            return best;
        }

        // ==================== ЛИЦО ====================
        private static void BuildFace(Acc h, Color skin, Color hair, CharacterData data)
        {
            Color eyeWhite = new Color(0.95f, 0.94f, 0.92f);
            Color iris = new Color(0.30f, 0.19f, 0.11f);
            if (Mathf.Max(data.hair_color.r, Mathf.Max(data.hair_color.g, data.hair_color.b)) > 0.34f) iris = new Color(0.33f, 0.43f, 0.52f);
            Color pupil = new Color(0.035f, 0.035f, 0.045f);
            Color lip = Color.Lerp(skin, new Color(0.62f, 0.27f, 0.25f), 0.42f);
            Color lipD = Darken(lip, 0.16f);
            Color skinD = Darken(skin, 0.10f);
            Color skinDD = Darken(skin, 0.22f);
            foreach (float sRaw in new[] { -1f, 1f })
            {
                float s = sRaw;
                float z = 0.034f * s;
                h.Ellipsoid(new Vector3(0.087f, 0.838f, z), new Vector3(0.024f, 0.019f, 0.023f), eyeWhite, Vector3.zero, 10, 5);
                h.Ellipsoid(new Vector3(0.103f, 0.838f, z), new Vector3(0.011f, 0.013f, 0.0125f), iris, Vector3.zero, 8, 4);
                h.Ellipsoid(new Vector3(0.109f, 0.838f, z), new Vector3(0.0055f, 0.0075f, 0.0065f), pupil, Vector3.zero, 6, 3);
                h.Ellipsoid(new Vector3(0.1125f, 0.842f, z + 0.003f * s), new Vector3(0.0028f, 0.0028f, 0.0028f), new Color(1f, 1f, 1f), Vector3.zero, 5, 3);
                h.Box(new Vector3(0.090f, 0.852f, z), new Vector3(0.030f, 0.010f, 0.048f), skinD, new Vector3(0f, 0f, -0.08f));
                h.Box(new Vector3(0.098f, 0.870f, z + 0.004f * s), new Vector3(0.018f, 0.012f, 0.050f), hair, new Vector3(0f, -0.10f * s, 0.10f));
                h.Ellipsoid(new Vector3(0.002f, 0.815f, 0.090f * s), new Vector3(0.032f, 0.044f, 0.017f), skinD, Vector3.zero, 8, 5);
                h.Ellipsoid(new Vector3(0.012f, 0.815f, 0.095f * s), new Vector3(0.014f, 0.024f, 0.010f), skinDD, Vector3.zero, 6, 3);
                h.Ellipsoid(new Vector3(0.101f, 0.795f, 0.014f), new Vector3(0.011f, 0.010f, 0.010f), skinD, Vector3.zero, 6, 3);
                h.Ellipsoid(new Vector3(0.101f, 0.795f, -0.014f), new Vector3(0.011f, 0.010f, 0.010f), skinD, Vector3.zero, 6, 3);
            }
            h.Box(new Vector3(0.095f, 0.822f, 0f), new Vector3(0.024f, 0.062f, 0.028f), skin, new Vector3(0f, 0f, -0.10f));
            h.Ellipsoid(new Vector3(0.111f, 0.797f, 0f), new Vector3(0.016f, 0.015f, 0.021f), skinD, Vector3.zero, 8, 4);
            h.Ellipsoid(new Vector3(0.097f, 0.768f, 0f), new Vector3(0.009f, 0.007f, 0.026f), lip, Vector3.zero, 8, 4);
            h.Ellipsoid(new Vector3(0.097f, 0.757f, 0f), new Vector3(0.010f, 0.009f, 0.022f), lipD, Vector3.zero, 8, 4);
            h.Ellipsoid(new Vector3(0.083f, 0.722f, 0f), new Vector3(0.020f, 0.020f, 0.034f), skin, Vector3.zero, 8, 4);
        }

        // ==================== ВОЛОСЫ И ГОЛОВНЫЕ УБОРЫ ====================
        private static void BuildHair(string style, Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, CharacterData data, Color hair, Color hairL, Color hairD, Color top, Color topD, Color accent, Color white, Color black)
        {
            Acc h = GetAcc(accs, boneIndexByName, HEAD_BONE);
            switch (style)
            {
                case "short_fringe":
                    h.Ellipsoid(new Vector3(0.004f, 0.906f, 0f), new Vector3(0.113f, 0.086f, 0.103f), hair, Vector3.zero, 12, 6);
                    h.Ellipsoid(new Vector3(-0.066f, 0.846f, 0f), new Vector3(0.050f, 0.090f, 0.090f), hairD, Vector3.zero, 10, 4);
                    h.Ellipsoid(new Vector3(0.080f, 0.893f, 0f), new Vector3(0.036f, 0.034f, 0.086f), hair, Vector3.zero, 10, 4);
                    h.Ellipsoid(new Vector3(0.087f, 0.884f, -0.044f), new Vector3(0.030f, 0.028f, 0.042f), hair, new Vector3(0f, 0f, -0.15f), 8, 4);
                    h.Ellipsoid(new Vector3(0.087f, 0.888f, 0.045f), new Vector3(0.028f, 0.024f, 0.036f), hairL, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.010f, 0.858f, 0.086f), new Vector3(0.080f, 0.062f, 0.026f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.010f, 0.858f, -0.086f), new Vector3(0.080f, 0.062f, 0.026f), hair, Vector3.zero, 8, 4);
                    h.Box(new Vector3(0.030f, 0.815f, 0.083f), new Vector3(0.048f, 0.060f, 0.020f), hair);
                    h.Box(new Vector3(0.030f, 0.815f, -0.083f), new Vector3(0.048f, 0.060f, 0.020f), hair);
                    break;
                case "curly":
                    h.Ellipsoid(new Vector3(0f, 0.914f, 0f), new Vector3(0.114f, 0.088f, 0.105f), hair, Vector3.zero, 12, 6);
                    for (int i = 0; i < 16; i++)
                    {
                        float a = Mathf.PI * 2f * i / 16f;
                        float cx = 0.002f + Mathf.Cos(a) * 0.100f;
                        float cz = Mathf.Sin(a) * 0.094f;
                        float cy = 0.900f + 0.026f * Mathf.Sin(i * 2.3f);
                        if (cx > 0.050f && Mathf.Abs(cz) < 0.050f && cy < 0.932f) continue;
                        float rr = 0.034f + 0.008f * (i % 3);
                        h.Ellipsoid(new Vector3(cx, cy, cz), new Vector3(rr, rr, rr), i % 4 != 0 ? hair : hairL, Vector3.zero, 8, 4);
                    }
                    for (int i = 0; i < 10; i++)
                    {
                        float a2 = Mathf.PI * (0.25f + 1.5f * i / 9f);
                        float lx = 0.004f + Mathf.Cos(a2) * 0.094f;
                        float lz = Mathf.Sin(a2) * 0.088f;
                        float ly = 0.846f + 0.020f * Mathf.Sin(i * 1.7f);
                        if (lx > 0.045f && Mathf.Abs(lz) < 0.055f) continue;
                        float rr2 = 0.033f + 0.007f * (i % 2);
                        h.Ellipsoid(new Vector3(lx, ly, lz), new Vector3(rr2, rr2, rr2), i % 3 != 0 ? hair : hairD, Vector3.zero, 8, 4);
                    }
                    break;
                case "shag":
                    h.Ellipsoid(new Vector3(0.002f, 0.914f, 0f), new Vector3(0.122f, 0.090f, 0.110f), hair, Vector3.zero, 12, 6);
                    h.Ellipsoid(new Vector3(-0.058f, 0.836f, 0f), new Vector3(0.062f, 0.105f, 0.100f), hair, Vector3.zero, 10, 5);
                    h.Ellipsoid(new Vector3(0.002f, 0.810f, 0.092f), new Vector3(0.078f, 0.086f, 0.030f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.002f, 0.810f, -0.092f), new Vector3(0.078f, 0.086f, 0.030f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.082f, 0.900f, 0f), new Vector3(0.046f, 0.040f, 0.098f), hair, Vector3.zero, 10, 4);
                    for (int i = 0; i < 6; i++)
                    {
                        float fz = -0.070f + 0.028f * i;
                        float fl = 0.020f + 0.010f * ((i * 3 + 1) % 3);
                        h.Ellipsoid(new Vector3(0.094f, 0.880f - fl * 0.30f, fz), new Vector3(0.030f, 0.026f + fl * 0.25f, 0.026f), i % 2 == 0 ? hair : hairL, new Vector3(0f, 0f, -0.18f), 8, 4);
                    }
                    h.Box(new Vector3(0.020f, 0.738f, 0.088f), new Vector3(0.066f, 0.060f, 0.030f), hairD);
                    h.Box(new Vector3(0.020f, 0.738f, -0.088f), new Vector3(0.066f, 0.060f, 0.030f), hairD);
                    break;
                case "cap_fringe":
                    h.Ellipsoid(new Vector3(0.080f, 0.893f, 0f), new Vector3(0.034f, 0.030f, 0.084f), hair, Vector3.zero, 10, 4);
                    h.Ellipsoid(new Vector3(0.088f, 0.884f, -0.046f), new Vector3(0.028f, 0.026f, 0.040f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.088f, 0.888f, 0.047f), new Vector3(0.026f, 0.022f, 0.034f), hairL, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.010f, 0.846f, 0.086f), new Vector3(0.064f, 0.052f, 0.024f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.010f, 0.846f, -0.086f), new Vector3(0.064f, 0.052f, 0.024f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(-0.062f, 0.846f, 0f), new Vector3(0.048f, 0.075f, 0.082f), hairD, Vector3.zero, 10, 4);
                    Color capCol = accent;
                    h.Ellipsoid(new Vector3(0.004f, 0.945f, 0f), new Vector3(0.112f, 0.066f, 0.101f), capCol, Vector3.zero, 12, 5);
                    h.Box(new Vector3(0.004f, 0.940f, 0f), new Vector3(0.220f, 0.052f, 0.200f), capCol);
                    h.Box(new Vector3(0.134f, 0.922f, 0f), new Vector3(0.115f, 0.016f, 0.158f), capCol, new Vector3(0f, 0f, -0.10f));
                    h.Ellipsoid(new Vector3(0.114f, 0.955f, 0f), new Vector3(0.009f, 0.016f, 0.038f), white, Vector3.zero, 8, 3);
                    h.Ellipsoid(new Vector3(0.115f, 0.955f, 0f), new Vector3(0.009f, 0.008f, 0.020f), capCol, Vector3.zero, 6, 3);
                    break;
                case "long_part":
                    h.Ellipsoid(new Vector3(0.004f, 0.922f, 0f), new Vector3(0.114f, 0.072f, 0.104f), hair, Vector3.zero, 12, 6);
                    h.Ellipsoid(new Vector3(-0.078f, 0.800f, 0f), new Vector3(0.052f, 0.200f, 0.092f), hair, Vector3.zero, 10, 5);
                    h.Box(new Vector3(-0.074f, 0.600f, 0f), new Vector3(0.034f, 0.190f, 0.150f), hairD);
                    h.Ellipsoid(new Vector3(0.010f, 0.760f, 0.094f), new Vector3(0.056f, 0.195f, 0.030f), hair, Vector3.zero, 10, 5);
                    h.Ellipsoid(new Vector3(0.010f, 0.760f, -0.094f), new Vector3(0.056f, 0.195f, 0.030f), hair, Vector3.zero, 10, 5);
                    h.Box(new Vector3(0.058f, 0.690f, 0.090f), new Vector3(0.042f, 0.110f, 0.028f), hair);
                    h.Box(new Vector3(0.058f, 0.690f, -0.090f), new Vector3(0.042f, 0.110f, 0.028f), hair);
                    h.Ellipsoid(new Vector3(0.085f, 0.902f, 0.062f), new Vector3(0.026f, 0.030f, 0.050f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.085f, 0.902f, -0.062f), new Vector3(0.026f, 0.030f, 0.050f), hair, Vector3.zero, 8, 4);
                    h.Box(new Vector3(0.030f, 0.948f, 0f), new Vector3(0.024f, 0.016f, 0.170f), hairL);
                    break;
                case "hood_up":
                    h.Box(new Vector3(-0.098f, 0.855f, 0f), new Vector3(0.078f, 0.275f, 0.220f), top);
                    h.Ellipsoid(new Vector3(0.002f, 0.945f, 0f), new Vector3(0.122f, 0.062f, 0.118f), top, Vector3.zero, 12, 5);
                    h.Box(new Vector3(0.012f, 0.832f, 0.114f), new Vector3(0.192f, 0.255f, 0.042f), top);
                    h.Box(new Vector3(0.012f, 0.832f, -0.114f), new Vector3(0.192f, 0.255f, 0.042f), top);
                    h.Ellipsoid(new Vector3(0.086f, 0.926f, 0f), new Vector3(0.040f, 0.030f, 0.105f), top, Vector3.zero, 10, 4);
                    h.Box(new Vector3(0.002f, 0.695f, 0f), new Vector3(0.205f, 0.090f, 0.215f), topD);
                    h.Ellipsoid(new Vector3(0.084f, 0.900f, 0f), new Vector3(0.020f, 0.020f, 0.070f), hairD, Vector3.zero, 8, 3);
                    break;
                case "shag_long":
                    h.Ellipsoid(new Vector3(0f, 0.918f, 0f), new Vector3(0.128f, 0.098f, 0.114f), hair, Vector3.zero, 12, 6);
                    h.Ellipsoid(new Vector3(0.030f, 0.955f, 0.020f), new Vector3(0.080f, 0.050f, 0.080f), hairL, new Vector3(0f, 0.3f, 0.2f), 10, 4);
                    h.Ellipsoid(new Vector3(-0.030f, 0.960f, -0.020f), new Vector3(0.070f, 0.045f, 0.075f), hair, new Vector3(0.2f, -0.3f, -0.1f), 10, 4);
                    h.Ellipsoid(new Vector3(-0.060f, 0.836f, 0f), new Vector3(0.064f, 0.110f, 0.102f), hair, Vector3.zero, 10, 5);
                    h.Ellipsoid(new Vector3(0.002f, 0.812f, 0.092f), new Vector3(0.080f, 0.090f, 0.030f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.002f, 0.812f, -0.092f), new Vector3(0.080f, 0.090f, 0.030f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.084f, 0.872f, 0f), new Vector3(0.052f, 0.068f, 0.100f), hair, Vector3.zero, 10, 5);
                    for (int i = 0; i < 7; i++)
                    {
                        float fz = -0.075f + 0.025f * i;
                        float fl2 = 0.040f + 0.014f * ((i * 3 + 1) % 3);
                        h.Ellipsoid(new Vector3(0.094f, 0.848f - 0.008f * (i % 2), fz), new Vector3(0.034f, fl2, 0.026f), i % 2 == 0 ? hair : hairL, new Vector3(0f, 0f, -0.12f + 0.10f * (i % 2)), 8, 4);
                    }
                    h.Box(new Vector3(0.020f, 0.736f, 0.088f), new Vector3(0.066f, 0.060f, 0.030f), hairD);
                    h.Box(new Vector3(0.020f, 0.736f, -0.088f), new Vector3(0.066f, 0.060f, 0.030f), hairD);
                    break;
                case "wavy":
                    h.Ellipsoid(new Vector3(0.004f, 0.930f, 0f), new Vector3(0.114f, 0.068f, 0.106f), hair, Vector3.zero, 12, 6);
                    h.Ellipsoid(new Vector3(-0.070f, 0.760f, 0f), new Vector3(0.052f, 0.195f, 0.096f), hair, Vector3.zero, 10, 5);
                    h.Ellipsoid(new Vector3(-0.056f, 0.590f, 0f), new Vector3(0.042f, 0.090f, 0.086f), hairD, Vector3.zero, 10, 4);
                    h.Ellipsoid(new Vector3(0.004f, 0.745f, 0.090f), new Vector3(0.078f, 0.185f, 0.030f), hair, Vector3.zero, 10, 5);
                    h.Ellipsoid(new Vector3(0.004f, 0.745f, -0.090f), new Vector3(0.078f, 0.185f, 0.030f), hair, Vector3.zero, 10, 5);
                    h.Ellipsoid(new Vector3(0.030f, 0.585f, 0.090f), new Vector3(0.042f, 0.070f, 0.026f), hairD, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.030f, 0.585f, -0.090f), new Vector3(0.042f, 0.070f, 0.026f), hairD, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.082f, 0.898f, 0f), new Vector3(0.040f, 0.034f, 0.094f), hair, Vector3.zero, 10, 4);
                    for (int i = 0; i < 5; i++)
                    {
                        float fz2 = -0.064f + 0.032f * i;
                        h.Ellipsoid(new Vector3(0.094f, 0.878f - 0.006f * (i % 2), fz2), new Vector3(0.028f, 0.026f, 0.028f), i % 2 == 0 ? hair : hairL, Vector3.zero, 8, 4);
                    }
                    break;
                case "kubanka":
                    h.Ellipsoid(new Vector3(-0.064f, 0.850f, 0f), new Vector3(0.044f, 0.070f, 0.084f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.004f, 0.845f, 0.086f), new Vector3(0.060f, 0.050f, 0.024f), hair, Vector3.zero, 8, 4);
                    h.Ellipsoid(new Vector3(0.004f, 0.845f, -0.086f), new Vector3(0.060f, 0.050f, 0.024f), hair, Vector3.zero, 8, 4);
                    h.Ring(new Vector3(0f, 0.932f, 0f), 0.122f, 0.108f, 0.030f, 0.080f, new Color(0.09f, 0.08f, 0.075f), 14);
                    h.Ellipsoid(new Vector3(0f, 0.980f, 0f), new Vector3(0.096f, 0.040f, 0.082f), accent, Vector3.zero, 12, 5);
                    h.Ellipsoid(new Vector3(0f, 0.998f, 0f), new Vector3(0.070f, 0.020f, 0.060f), Darken(accent, 0.15f), Vector3.zero, 10, 4);
                    break;
                default:
                    h.Ellipsoid(new Vector3(0.004f, 0.906f, 0f), new Vector3(0.113f, 0.086f, 0.103f), hair, Vector3.zero, 12, 6);
                    break;
            }
            var accList = new List<string>();
            foreach (var a in data.accessories) accList.Add(a);
            if (accList.Contains("beard"))
            {
                Color stubble = Color.Lerp(data.skin_color, hair, 0.55f);
                h.Ellipsoid(new Vector3(0.082f, 0.726f, 0f), new Vector3(0.026f, 0.026f, 0.056f), stubble, Vector3.zero, 10, 4);
                h.Box(new Vector3(0.052f, 0.728f, 0.048f), new Vector3(0.086f, 0.020f, 0.016f), stubble, new Vector3(0f, -0.45f, 0f));
                h.Box(new Vector3(0.052f, 0.728f, -0.048f), new Vector3(0.086f, 0.020f, 0.016f), stubble, new Vector3(0f, 0.45f, 0f));
                h.Box(new Vector3(0.088f, 0.764f, 0f), new Vector3(0.014f, 0.010f, 0.040f), stubble);
            }
            if (accList.Contains("mustache"))
            {
                h.Ellipsoid(new Vector3(0.092f, 0.752f, 0.022f), new Vector3(0.012f, 0.009f, 0.022f), hair, Vector3.zero, 8, 3);
                h.Ellipsoid(new Vector3(0.092f, 0.752f, -0.022f), new Vector3(0.012f, 0.009f, 0.022f), hair, Vector3.zero, 8, 3);
            }
        }

        // ==================== ОБУВЬ ====================
        private static void BuildShoes(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, CharacterData data, List<string> accList, Color shoe, Color white)
        {
            if (accList.Contains("barefoot")) return;
            bool boot = accList.Contains("boots");
            Color soleCol = new Color(0.88f, 0.87f, 0.84f);
            if (boot) soleCol = new Color(0.16f, 0.11f, 0.08f);
            else if (shoe.grayscale > 0.75f) soleCol = new Color(0.80f, 0.80f, 0.78f);
            Color laceCol = shoe.grayscale < 0.55f ? white : Darken(shoe, 0.35f);
            foreach (float sideRaw in new[] { -1f, 1f })
            {
                float sideS = sideRaw;
                string sfx = sideS < 0f ? "L" : "R";
                float zc = sideS < 0f ? -0.0675f : 0.0675f;
                Acc a = GetAcc(accs, boneIndexByName, "foot." + sfx);
                a.Box(new Vector3(0.050f, -0.997f, zc), new Vector3(0.252f, 0.034f, 0.122f), soleCol);
                a.Box(new Vector3(0.050f, -0.982f, zc), new Vector3(0.246f, 0.014f, 0.116f), Darken(soleCol, 0.14f));
                a.Box(new Vector3(-0.006f, -0.946f, zc), new Vector3(0.108f, 0.098f, 0.106f), shoe);
                a.Box(new Vector3(0.062f, -0.955f, zc), new Vector3(0.128f, 0.076f, 0.110f), shoe);
                a.Ellipsoid(new Vector3(0.126f, -0.952f, zc), new Vector3(0.046f, 0.040f, 0.054f), shoe, Vector3.zero, 10, 5);
                a.Box(new Vector3(0.070f, -0.913f, zc), new Vector3(0.052f, 0.022f, 0.050f), Lighten(shoe, 0.10f));
                a.Box(new Vector3(0.064f, -0.902f, zc), new Vector3(0.040f, 0.010f, 0.056f), laceCol);
                a.Box(new Vector3(0.086f, -0.916f, zc), new Vector3(0.040f, 0.010f, 0.056f), laceCol);
                a.RingB(new Vector3(0f, -0.897f, zc), 0.056f, 0.056f, 0.016f, 0.038f, Darken(shoe, 0.10f), Quaternion.identity, 10);
                Color stripeCol = !boot ? laceCol : Darken(shoe, 0.24f);
                a.Box(new Vector3(0.048f, -0.950f, zc + 0.056f * sideS), new Vector3(0.095f, 0.014f, 0.008f), stripeCol, new Vector3(0f, 0f, -0.14f));
                a.Box(new Vector3(-0.058f, -0.912f, zc), new Vector3(0.016f, 0.036f, 0.034f), stripeCol);
                if (boot)
                {
                    Acc sh = GetAcc(accs, boneIndexByName, "shin." + sfx);
                    sh.Box(new Vector3(0f, -0.858f, zc), new Vector3(0.106f, 0.095f, 0.110f), shoe);
                    sh.RingB(new Vector3(0f, -0.812f, zc), 0.059f, 0.059f, 0.016f, 0.034f, Darken(shoe, 0.14f), Quaternion.identity, 10);
                }
            }
        }

        // ==================== ВОРОТНИКИ, МАНЖЕТЫ, ПОЯСА, НИЗЫ ====================
        private static void BuildTrims(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, CharacterData data, List<string> accList, Vector3[] orig, Color top, Color topD, Color bottom, Color botD, Color accent, Color white, Color unused)
        {
            string outfit = data.outfit_style;
            bool oversize = outfit == "oversize_tee";
            Acc chest = GetAcc(accs, boneIndexByName, CHEST_BONE);
            chest.Ring(new Vector3(0.012f, 0.652f, 0f), 0.072f, 0.076f, 0.020f, 0.034f, Darken(top, 0.10f), 12);
            if (!oversize)
            {
                Color cuffCol = (outfit == "bomber" || outfit == "hoodie" || outfit == "zip_hoodie") ? topD : Darken(top, 0.08f);
                foreach (float sideRaw in new[] { -1f, 1f })
                {
                    float s = sideRaw;
                    string sfx = s < 0f ? "L" : "R";
                    Vector3 fore = new Vector3(s < 0f ? -0.009f : -0.008f, 0.309f, s < 0f ? -0.372f : 0.372f);
                    Vector3 hand = new Vector3(0.031f, 0.116f, s < 0f ? -0.509f : 0.509f);
                    Vector3 d = (hand - fore).normalized;
                    Vector3 c = fore + (hand - fore) * 0.86f;
                    Acc fb = GetAcc(accs, boneIndexByName, "forearm." + sfx);
                    fb.RingB(c, 0.048f, 0.048f, 0.017f, 0.050f, cuffCol, Quaternion.FromToRotation(Vector3.up, d), 12);
                }
            }
            else
            {
                foreach (float sideRaw in new[] { -1f, 1f })
                {
                    float s2 = sideRaw;
                    string sfx2 = s2 < 0f ? "L" : "R";
                    Vector3 up = new Vector3(-0.027f, 0.585f, s2 < 0f ? -0.195f : 0.195f);
                    Vector3 fa = new Vector3(s2 < 0f ? -0.009f : -0.008f, 0.309f, s2 < 0f ? -0.372f : 0.372f);
                    Vector3 d2 = (fa - up).normalized;
                    Vector3 c2 = up + (fa - up) * 0.44f;
                    Acc ua = GetAcc(accs, boneIndexByName, "upper_arm." + sfx2);
                    ua.RingB(c2, 0.064f, 0.064f, 0.015f, 0.046f, topD, Quaternion.FromToRotation(Vector3.up, d2), 12);
                }
            }
            Acc hips = GetAcc(accs, boneIndexByName, HIPS_BONE);
            if (oversize)
            {
                hips.Ring(new Vector3(0.010f, -0.008f, 0f), 0.140f, 0.176f, 0.028f, 0.045f, topD, 14);
                foreach (float sideRaw in new[] { -1f, 1f })
                {
                    float s3 = sideRaw;
                    string sfx3 = s3 < 0f ? "L" : "R";
                    Vector3 th = new Vector3(0.018f, -0.018f, s3 < 0f ? -0.098f : 0.098f);
                    Vector3 sh = new Vector3(-0.001f, -0.413f, s3 < 0f ? -0.088f : 0.088f);
                    Vector3 d3 = (sh - th).normalized;
                    Vector3 c3 = th + (sh - th) * 0.93f;
                    Acc ta = GetAcc(accs, boneIndexByName, "thigh." + sfx3);
                    ta.RingB(c3, 0.084f, 0.084f, 0.018f, 0.050f, botD, Quaternion.FromToRotation(Vector3.up, d3), 12);
                }
            }
            else if (outfit == "bomber" || outfit == "hoodie" || outfit == "zip_hoodie")
            {
                float hemY = outfit == "bomber" ? 0.062f : 0.045f;
                hips.Ring(new Vector3(0.010f, hemY, 0f), 0.136f, 0.172f, 0.026f, 0.048f, topD, 14);
            }
            else
            {
                hips.Ring(new Vector3(0.010f, 0.062f, 0f), 0.126f, 0.164f, 0.022f, 0.036f, new Color(0.12f, 0.085f, 0.065f), 14);
                hips.Box(new Vector3(0.136f, 0.062f, 0f), new Vector3(0.014f, 0.040f, 0.050f), new Color(0.72f, 0.74f, 0.76f));
            }
            if (accList.Contains("undershirt"))
            {
                Color underCol = new Color(0.80f, 0.72f, 0.60f);
                chest.Ring(new Vector3(0.012f, 0.670f, 0f), 0.064f, 0.068f, 0.016f, 0.028f, underCol, 12);
                hips.Ring(new Vector3(0.010f, 0.004f, 0f), 0.130f, 0.166f, 0.022f, 0.042f, underCol, 14);
            }
            if (outfit == "hoodie" || outfit == "zip_hoodie")
            {
                Color strCol = outfit == "zip_hoodie" ? accent : Lighten(top, 0.38f);
                if (strCol.grayscale > 0.7f && outfit == "hoodie") strCol = new Color(0.82f, 0.82f, 0.80f);
                foreach (float sgn in new[] { -1f, 1f })
                {
                    float zz = 0.032f * sgn;
                    float fx = FrontX(orig, 0.60f, zz, 0.04f, 0.035f) + 0.008f;
                    chest.Box(new Vector3(fx, 0.600f, zz), new Vector3(0.008f, 0.070f, 0.008f), strCol);
                    chest.Ellipsoid(new Vector3(fx, 0.562f, zz), new Vector3(0.007f, 0.010f, 0.007f), strCol, Vector3.zero, 6, 3);
                }
            }
        }

        // ==================== ДЕТАЛИ ОДЕЖДЫ ====================
        private static void BuildPrint2020(Acc chest, Vector3[] orig, Color white, Color red)
        {
            float y0 = 0.515f;
            float fx = FrontX(orig, y0, 0f, 0.05f, 0.09f) + 0.010f;
            float[] zs = { -0.057f, -0.019f, 0.019f, 0.057f };
            for (int di = 0; di < 4; di++)
            {
                float zc = zs[di];
                bool two = di % 2 == 0;
                float w = 0.026f;
                float hgt = 0.050f;
                float t = 0.007f;
                if (two)
                {
                    chest.Box(new Vector3(fx, y0 + hgt * 0.5f, zc), new Vector3(0.010f, t, w), white);
                    chest.Box(new Vector3(fx, y0 + hgt * 0.5f, zc + w * 0.5f), new Vector3(0.010f, hgt * 0.5f, t), white);
                    chest.Box(new Vector3(fx, y0, zc), new Vector3(0.010f, t, w), white);
                    chest.Box(new Vector3(fx, y0 - hgt * 0.5f, zc - w * 0.5f), new Vector3(0.010f, hgt * 0.5f, t), white);
                    chest.Box(new Vector3(fx, y0 - hgt * 0.5f, zc), new Vector3(0.010f, t, w), white);
                }
                else
                {
                    chest.Box(new Vector3(fx, y0 + hgt * 0.5f, zc), new Vector3(0.010f, t, w), white);
                    chest.Box(new Vector3(fx, y0 - hgt * 0.5f, zc), new Vector3(0.010f, t, w), white);
                    chest.Box(new Vector3(fx, y0, zc - w * 0.5f), new Vector3(0.010f, hgt, t), white);
                    chest.Box(new Vector3(fx, y0, zc + w * 0.5f), new Vector3(0.010f, hgt, t), white);
                }
            }
            chest.Box(new Vector3(fx, y0 - 0.085f, 0f), new Vector3(0.010f, 0.038f, 0.046f), red);
            chest.Box(new Vector3(fx + 0.001f, y0 - 0.085f, 0f), new Vector3(0.010f, 0.018f, 0.022f), white);
        }

        private static void BuildHeroDetails(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, CharacterData data, Color accent, Color white)
        {
            if (data.character_id == "igor" || data.character_id == "dima")
            {
                Vector3 fore = new Vector3(-0.009f, 0.309f, -0.372f);
                Vector3 hand = new Vector3(0.031f, 0.116f, -0.509f);
                Vector3 d = (hand - fore).normalized;
                Vector3 c = fore + (hand - fore) * 0.90f;
                Acc fb = GetAcc(accs, boneIndexByName, "forearm.L");
                fb.RingB(c, 0.046f, 0.046f, 0.013f, 0.022f, new Color(0.10f, 0.10f, 0.11f), Quaternion.FromToRotation(Vector3.up, d), 10);
                fb.Box(c + new Vector3(0.028f, 0.004f, -0.026f), new Vector3(0.014f, 0.028f, 0.028f), new Color(0.76f, 0.78f, 0.80f));
                fb.Box(c + new Vector3(0.032f, 0.004f, -0.026f), new Vector3(0.008f, 0.020f, 0.020f), new Color(0.12f, 0.18f, 0.24f));
            }
            else if (data.character_id == "spartak")
            {
                Vector3 foreS = new Vector3(-0.008f, 0.309f, 0.372f);
                Vector3 handS = new Vector3(0.031f, 0.116f, 0.509f);
                Vector3 ds = (handS - foreS).normalized;
                Vector3 cs = foreS + (handS - foreS) * 0.88f;
                Acc fbs = GetAcc(accs, boneIndexByName, "forearm.R");
                fbs.RingB(cs, 0.044f, 0.044f, 0.012f, 0.018f, Color.Lerp(accent, white, 0.2f), Quaternion.FromToRotation(Vector3.up, ds), 10);
            }
        }

        private static void BuildCardboardBox(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName)
        {
            Acc hand = GetAcc(accs, boneIndexByName, "hand.R");
            Color card = new Color(0.62f, 0.47f, 0.30f);
            Color cardD = new Color(0.50f, 0.37f, 0.23f);
            Color tape = new Color(0.80f, 0.70f, 0.52f);
            Vector3 c = new Vector3(0.035f, -0.010f, 0.555f);
            hand.Box(c, new Vector3(0.200f, 0.180f, 0.240f), card);
            hand.Box(new Vector3(c.x, c.y + 0.094f, c.z), new Vector3(0.206f, 0.012f, 0.246f), cardD);
            hand.Box(new Vector3(c.x, c.y + 0.100f, c.z), new Vector3(0.086f, 0.006f, 0.250f), tape);
            hand.Box(new Vector3(c.x, c.y + 0.100f, c.z), new Vector3(0.204f, 0.006f, 0.060f), tape);
            hand.Box(new Vector3(c.x, c.y - 0.010f, c.z + 0.122f), new Vector3(0.086f, 0.190f, 0.006f), tape);
            hand.Box(new Vector3(c.x + 0.102f, c.y + 0.020f, c.z), new Vector3(0.008f, 0.070f, 0.090f), new Color(0.86f, 0.85f, 0.82f));
        }

        private static void BuildPatches(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, Acc chest, Vector3[] orig, Color white, Color black)
        {
            float y = 0.520f;
            float fz = -0.055f;
            float fx = FrontX(orig, y, fz, 0.06f, 0.045f) + 0.008f;
            chest.Box(new Vector3(fx, y + 0.017f, fz), new Vector3(0.010f, 0.016f, 0.060f), white);
            chest.Box(new Vector3(fx, y, fz), new Vector3(0.010f, 0.016f, 0.060f), new Color(0.12f, 0.25f, 0.62f));
            chest.Box(new Vector3(fx, y - 0.017f, fz), new Vector3(0.010f, 0.016f, 0.060f), new Color(0.72f, 0.10f, 0.10f));
            float ez = 0.058f;
            float ex = FrontX(orig, y, ez, 0.06f, 0.045f) + 0.008f;
            chest.Box(new Vector3(ex, y, ez), new Vector3(0.010f, 0.040f, 0.040f), white, new Vector3(0.78f, 0f, 0f));
            chest.Box(new Vector3(ex + 0.002f, y, ez), new Vector3(0.010f, 0.026f, 0.026f), black);
            Acc arm = GetAcc(accs, boneIndexByName, "upper_arm.L");
            arm.Box(new Vector3(0f, 0.495f, -0.252f), new Vector3(0.050f, 0.058f, 0.014f), new Color(0.72f, 0.10f, 0.10f), new Vector3(0f, 0f, 0.35f));
            arm.Box(new Vector3(0f, 0.495f, -0.258f), new Vector3(0.032f, 0.036f, 0.012f), white, new Vector3(0f, 0f, 0.35f));
        }

        private static void BuildCamo(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, Vector3[] orig, Color bottom, Color dark, Color light)
        {
            float[,] spots =
            {
                { 0.0f, 0.010f, 0.55f, 0.060f, 0.050f, 0f },
                { -0.14f, -0.030f, -0.45f, 0.055f, 0.046f, 1f },
                { -0.28f, 0.014f, 0.30f, 0.058f, 0.048f, 0f },
                { -0.38f, -0.012f, -0.25f, 0.050f, 0.042f, 1f },
            };
            foreach (float sideRaw in new[] { -1f, 1f })
            {
                float sideS = sideRaw;
                string side = sideS < 0f ? "thigh.L" : "thigh.R";
                Acc a = GetAcc(accs, boneIndexByName, side);
                float zcBase = 0.098f * sideS;
                for (int si = 0; si < 4; si++)
                {
                    float yy = spots[si, 0];
                    float zo = spots[si, 1];
                    float rz = spots[si, 2];
                    float sy = spots[si, 3];
                    float sz = spots[si, 4];
                    bool useLight = spots[si, 5] > 0.5f;
                    float zc = zcBase + zo;
                    float fx = FrontX(orig, yy, zc, 0.055f, 0.05f) + 0.003f;
                    a.Box(new Vector3(fx + 0.004f, yy, zc), new Vector3(0.010f, sy, sz), useLight ? light : dark, new Vector3(0f, 0.15f * sideS, rz));
                }
            }
        }

        private static void BuildPlaid(Dictionary<string, Acc> accs, Dictionary<string, int> boneIndexByName, Vector3[] orig, Color bottom, Color light, Color dark)
        {
            foreach (float sideRaw in new[] { -1f, 1f })
            {
                float sideS = sideRaw;
                string side = sideS < 0f ? "thigh.L" : "thigh.R";
                Acc a = GetAcc(accs, boneIndexByName, side);
                float zcBase = 0.098f * sideS;
                foreach (float zo in new[] { -0.035f, 0.035f })
                {
                    float zc = zcBase + zo;
                    foreach (float yi in new[] { -0.08f, -0.20f, -0.32f })
                    {
                        float fx = FrontX(orig, yi, zc, 0.05f, 0.035f) + 0.004f;
                        a.Box(new Vector3(fx + 0.004f, yi, zc), new Vector3(0.010f, 0.125f, 0.011f), dark);
                    }
                }
                foreach (float yy2 in new[] { -0.14f, -0.26f, -0.38f })
                {
                    float fx2 = FrontX(orig, yy2, zcBase, 0.035f, 0.065f) + 0.004f;
                    a.Box(new Vector3(fx2 + 0.004f, yy2, zcBase), new Vector3(0.010f, 0.011f, 0.115f), light);
                }
                a.Box(new Vector3(0f, -0.20f, zcBase - 0.086f * sideS), new Vector3(0.130f, 0.011f, 0.012f), dark);
            }
        }
    }
}
