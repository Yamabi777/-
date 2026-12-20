using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Минимальный загрузчик GLB (skinned mesh + скелет) для male_base_mesh.glb.</summary>
    public class GlbBase
    {
        public class Node
        {
            public string name = "";
            public int parent = -1;
            public List<int> children = new List<int>();
            public Vector3 t = Vector3.zero;
            public Quaternion r = Quaternion.identity;
            public Vector3 s = Vector3.one;
            public int mesh = -1;
            public int skin = -1;
        }

        public Node[] nodes;
        public int[] sceneRoots;
        public Vector3[] positions;
        public Vector3[] normals;
        public Vector2[] uvs;
        public BoneWeight[] boneWeights;
        public int[] triangles;
        public string[] jointNames;
        public int[] jointNodeIdx;
        public Matrix4x4[] bindposes;

        private static readonly Dictionary<string, GlbBase> _cache = new Dictionary<string, GlbBase>();

        public static GlbBase Load(string path)
        {
            GlbBase gb;
            if (_cache.TryGetValue(path, out gb)) return gb;
            gb = new GlbBase();
            gb.Parse(path);
            _cache[path] = gb;
            return gb;
        }

        private void Parse(string path)
        {
            byte[] data = File.ReadAllBytes(path);
            int jsonLen = BitConverter.ToInt32(data, 12);
            string jsonText = Encoding.UTF8.GetString(data, 20, jsonLen);
            int binOffset = 20 + jsonLen + 8;
            int binLen = BitConverter.ToInt32(data, 20 + jsonLen);
            var doc = Json.Obj(Json.Parse(jsonText));
            var jnodes = Json.L(doc, "nodes");
            nodes = new Node[jnodes.Count];
            for (int i = 0; i < jnodes.Count; i++)
            {
                var jn = Json.Obj(jnodes[i]);
                var n = new Node();
                n.name = Json.S(jn, "name", "node" + i);
                n.t = Json.V3(jn, "translation", Vector3.zero);
                n.r = JUtil.Q4(jn.ContainsKey("rotation") ? jn["rotation"] : null, Quaternion.identity);
                n.s = Json.V3(jn, "scale", Vector3.one);
                n.mesh = Json.I(jn, "mesh", -1);
                n.skin = Json.I(jn, "skin", -1);
                foreach (var c in Json.L(jn, "children"))
                {
                    int ci = (int)Json.Num(c, -1);
                    if (ci >= 0)
                    {
                        n.children.Add(ci);
                        nodes[ci].parent = i;
                    }
                }
                nodes[i] = n;
            }
            var scene = Json.Obj(Json.L(doc, "scenes")[Json.I(doc, "scene", 0)]);
            var roots = Json.L(scene, "nodes");
            sceneRoots = new int[roots.Count];
            for (int i = 0; i < roots.Count; i++) sceneRoots[i] = (int)Json.Num(roots[i], 0);

            var accesses = Json.L(doc, "accessors");
            var views = Json.L(doc, "bufferViews");

            // меш
            var meshObj = Json.Obj(Json.L(doc, "meshes")[0]);
            var prim = Json.Obj(Json.L(meshObj, "primitives")[0]);
            var attrs = Json.O(prim, "attributes");
            positions = ReadVec3(data, binOffset, accesses, views, Json.I(attrs, "POSITION"));
            normals = ReadVec3(data, binOffset, accesses, views, Json.I(attrs, "NORMAL"));
            int vcount = positions.Length;
            uvs = new Vector2[vcount];
            if (attrs.ContainsKey("TEXCOORD_0"))
            {
                var arr = ReadFloats(data, binOffset, accesses, views, Json.I(attrs, "TEXCOORD_0"), 2);
                for (int i = 0; i < vcount; i++) uvs[i] = new Vector2(arr[i * 2], arr[i * 2 + 1]);
            }
            boneWeights = new BoneWeight[vcount];
            int jointsAcc = Json.I(attrs, "JOINTS_0");
            int weightsAcc = Json.I(attrs, "WEIGHTS_0");
            var jData = ReadRaw(data, binOffset, accesses, views, jointsAcc, out int jComp, out int jStride);
            var wData = ReadRaw(data, binOffset, accesses, views, weightsAcc, out int wComp, out int wStride);
            for (int i = 0; i < vcount; i++)
            {
                var bw = new BoneWeight();
                bw.boneIndex0 = ReadComponent(jData, jComp, jStride, i, 0);
                bw.boneIndex1 = ReadComponent(jData, jComp, jStride, i, 1);
                bw.boneIndex2 = ReadComponent(jData, jComp, jStride, i, 2);
                bw.boneIndex3 = ReadComponent(jData, jComp, jStride, i, 3);
                bw.weight0 = ReadFloat(wData, wComp, wStride, i, 0);
                bw.weight1 = ReadFloat(wData, wComp, wStride, i, 1);
                bw.weight2 = ReadFloat(wData, wComp, wStride, i, 2);
                bw.weight3 = ReadFloat(wData, wComp, wStride, i, 3);
                boneWeights[i] = bw;
            }
            var idx = ReadIndices(data, binOffset, accesses, views, Json.I(prim, "indices"));
            triangles = new int[idx.Length];
            for (int k = 0; k + 2 < idx.Length; k += 3)
            {
                // glTF CCW -> Unity CW
                triangles[k] = idx[k];
                triangles[k + 1] = idx[k + 2];
                triangles[k + 2] = idx[k + 1];
            }

            // скин
            var skin = Json.Obj(Json.L(doc, "skins")[0]);
            var joints = Json.L(skin, "joints");
            jointNames = new string[joints.Count];
            jointNodeIdx = new int[joints.Count];
            for (int i = 0; i < joints.Count; i++)
            {
                jointNodeIdx[i] = (int)Json.Num(joints[i], 0);
                jointNames[i] = nodes[jointNodeIdx[i]].name;
            }
            var ibm = ReadFloats(data, binOffset, accesses, views, Json.I(skin, "inverseBindMatrices"), 16);
            bindposes = new Matrix4x4[joints.Count];
            for (int i = 0; i < joints.Count; i++)
            {
                int o = i * 16;
                var m = Matrix4x4.identity;
                // glTF: column-major
                m.m00 = ibm[o + 0]; m.m10 = ibm[o + 1]; m.m20 = ibm[o + 2]; m.m30 = ibm[o + 3];
                m.m01 = ibm[o + 4]; m.m11 = ibm[o + 5]; m.m21 = ibm[o + 6]; m.m31 = ibm[o + 7];
                m.m02 = ibm[o + 8]; m.m12 = ibm[o + 9]; m.m22 = ibm[o + 10]; m.m32 = ibm[o + 11];
                m.m03 = ibm[o + 12]; m.m13 = ibm[o + 13]; m.m23 = ibm[o + 14]; m.m33 = ibm[o + 15];
                bindposes[i] = m;
            }
        }

        public class RigInstance
        {
            public Transform metarig;
            public Dictionary<string, Transform> bones = new Dictionary<string, Transform>();
            public Transform[] boneOrder;   // в порядке skin.joints
            public Transform meshNode;
        }

        /// <summary>Создаёт иерархию костей (узлы GLB) под parent; возвращает корень metarig.</summary>
        public RigInstance InstantiateSkeleton(Transform parent)
        {
            var inst = new RigInstance();
            var created = new Transform[nodes.Length];
            // проход 1: создаём все узлы (индексы в GLB не топологически упорядочены)
            for (int i = 0; i < nodes.Length; i++)
            {
                var go = new GameObject(nodes[i].name);
                created[i] = go.transform;
                if (nodes[i].mesh >= 0) inst.meshNode = go.transform;
            }
            // проход 2: выставляем иерархию и локальные TRS
            for (int i = 0; i < nodes.Length; i++)
            {
                Transform p = parent;
                if (nodes[i].parent >= 0 && created[nodes[i].parent] != null) p = created[nodes[i].parent];
                created[i].SetParent(p, false);
                created[i].localPosition = nodes[i].t;
                created[i].localRotation = nodes[i].r;
                created[i].localScale = nodes[i].s;
            }
            for (int r = 0; r < sceneRoots.Length; r++)
            {
                if (inst.metarig == null) inst.metarig = created[sceneRoots[r]];
            }
            inst.boneOrder = new Transform[jointNodeIdx.Length];
            for (int i = 0; i < jointNodeIdx.Length; i++)
            {
                var t = created[jointNodeIdx[i]];
                inst.boneOrder[i] = t;
                inst.bones[ jointNames[i] ] = t;
            }
            return inst;
        }

        // ---- чтение accessor'ов ----
        private static byte[] ReadRaw(byte[] data, int binOffset, List<object> accesses, List<object> views, int accIdx, out int compType, out int byteStride)
        {
            var acc = Json.Obj(accesses[accIdx]);
            var bv = Json.Obj(views[Json.I(acc, "bufferView")]);
            int accOffset = Json.I(acc, "byteOffset", 0);
            int bvOffset = Json.I(bv, "byteOffset", 0);
            int count = Json.I(acc, "count");
            compType = Json.I(acc, "componentType");
            int comps = TypeComponents(Json.S(acc, "type"));
            int compSize = CompSize(compType);
            byteStride = Json.I(bv, "byteStride", comps * compSize);
            int start = binOffset + bvOffset + accOffset;
            int total = (count - 1) * byteStride + comps * compSize;
            var res = new byte[total];
            Buffer.BlockCopy(data, start, res, 0, total);
            return res;
        }

        private static int TypeComponents(string t)
        {
            switch (t)
            {
                case "SCALAR": return 1;
                case "VEC2": return 2;
                case "VEC3": return 3;
                case "VEC4": return 4;
                case "MAT4": return 16;
                default: return 1;
            }
        }

        private static int CompSize(int compType)
        {
            switch (compType)
            {
                case 5120: case 5121: return 1;
                case 5122: case 5123: return 2;
                case 5125: case 5126: return 4;
                default: return 4;
            }
        }

        private static int ReadComponent(byte[] raw, int compType, int stride, int element, int comp)
        {
            int size = CompSize(compType);
            int off = element * stride + comp * size;
            switch (compType)
            {
                case 5121: return raw[off];
                case 5123: return BitConverter.ToUInt16(raw, off);
                case 5125: return (int)BitConverter.ToUInt32(raw, off);
                case 5120: return (sbyte)raw[off];
                case 5122: return BitConverter.ToInt16(raw, off);
                default: return (int)BitConverter.ToSingle(raw, off);
            }
        }

        private static float ReadFloat(byte[] raw, int compType, int stride, int element, int comp)
        {
            int size = CompSize(compType);
            int off = element * stride + comp * size;
            if (compType == 5126) return BitConverter.ToSingle(raw, off);
            return ReadComponent(raw, compType, stride, element, comp);
        }

        private static float[] ReadFloats(byte[] data, int binOffset, List<object> accesses, List<object> views, int accIdx, int comps)
        {
            var raw = ReadRaw(data, binOffset, accesses, views, accIdx, out int compType, out int stride);
            int count = Json.I(Json.Obj(accesses[accIdx]), "count");
            var res = new float[count * comps];
            for (int i = 0; i < count; i++)
                for (int c = 0; c < comps; c++)
                    res[i * comps + c] = ReadFloat(raw, compType, stride, i, c);
            return res;
        }

        private static Vector3[] ReadVec3(byte[] data, int binOffset, List<object> accesses, List<object> views, int accIdx)
        {
            var f = ReadFloats(data, binOffset, accesses, views, accIdx, 3);
            var res = new Vector3[f.Length / 3];
            for (int i = 0; i < res.Length; i++) res[i] = new Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]);
            return res;
        }

        private static int[] ReadIndices(byte[] data, int binOffset, List<object> accesses, List<object> views, int accIdx)
        {
            var raw = ReadRaw(data, binOffset, accesses, views, accIdx, out int compType, out int stride);
            int count = Json.I(Json.Obj(accesses[accIdx]), "count");
            var res = new int[count];
            for (int i = 0; i < count; i++) res[i] = ReadComponent(raw, compType, stride, i, 0);
            return res;
        }
    }
}
