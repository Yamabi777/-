using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Минимальный JSON-парсер (объект -> Dictionary&lt;string,object&gt;, массив -> List&lt;object&gt;, числа -> double).</summary>
    public static class Json
    {
        public static object Parse(string s)
        {
            int i = 0;
            return ParseValue(s, ref i);
        }

        private static void SkipWs(string s, ref int i)
        {
            while (i < s.Length && char.IsWhiteSpace(s[i])) i++;
        }

        private static object ParseValue(string s, ref int i)
        {
            SkipWs(s, ref i);
            if (i >= s.Length) return null;
            char c = s[i];
            if (c == '{')
            {
                i++;
                var d = new Dictionary<string, object>();
                SkipWs(s, ref i);
                if (i < s.Length && s[i] == '}') { i++; return d; }
                while (i < s.Length)
                {
                    SkipWs(s, ref i);
                    string key = ParseString(s, ref i);
                    SkipWs(s, ref i);
                    if (i < s.Length && s[i] == ':') i++;
                    d[key] = ParseValue(s, ref i);
                    SkipWs(s, ref i);
                    if (i < s.Length && s[i] == ',') { i++; continue; }
                    if (i < s.Length && s[i] == '}') { i++; break; }
                    break;
                }
                return d;
            }
            if (c == '[')
            {
                i++;
                var a = new List<object>();
                SkipWs(s, ref i);
                if (i < s.Length && s[i] == ']') { i++; return a; }
                while (i < s.Length)
                {
                    a.Add(ParseValue(s, ref i));
                    SkipWs(s, ref i);
                    if (i < s.Length && s[i] == ',') { i++; continue; }
                    if (i < s.Length && s[i] == ']') { i++; break; }
                    break;
                }
                return a;
            }
            if (c == '"') return ParseString(s, ref i);
            if (c == 't' && i + 3 < s.Length && s.Substring(i, 4) == "true") { i += 4; return true; }
            if (c == 'f' && i + 4 < s.Length && s.Substring(i, 5) == "false") { i += 5; return false; }
            if (c == 'n' && i + 3 < s.Length && s.Substring(i, 4) == "null") { i += 4; return null; }
            int start = i;
            while (i < s.Length && (char.IsDigit(s[i]) || s[i] == '-' || s[i] == '+' || s[i] == '.' || s[i] == 'e' || s[i] == 'E')) i++;
            if (i == start) { i++; return null; }
            double dv;
            double.TryParse(s.Substring(start, i - start), NumberStyles.Float, CultureInfo.InvariantCulture, out dv);
            return dv;
        }

        private static string ParseString(string s, ref int i)
        {
            var sb = new StringBuilder();
            if (i < s.Length && s[i] == '"') i++;
            while (i < s.Length)
            {
                char c = s[i++];
                if (c == '"') break;
                if (c == '\\' && i < s.Length)
                {
                    char e = s[i++];
                    switch (e)
                    {
                        case 'n': sb.Append('\n'); break;
                        case 't': sb.Append('\t'); break;
                        case 'r': sb.Append('\r'); break;
                        case 'b': sb.Append('\b'); break;
                        case 'f': sb.Append('\f'); break;
                        case 'u':
                            if (i + 4 <= s.Length)
                            {
                                int code;
                                if (int.TryParse(s.Substring(i, 4), NumberStyles.HexNumber, CultureInfo.InvariantCulture, out code))
                                {
                                    sb.Append((char)code);
                                }
                                i += 4;
                            }
                            break;
                        default: sb.Append(e); break;
                    }
                }
                else
                {
                    sb.Append(c);
                }
            }
            return sb.ToString();
        }

        // ---- helpers ----
        public static Dictionary<string, object> Obj(object o) => o as Dictionary<string, object> ?? new Dictionary<string, object>();
        public static List<object> Arr(object o) => o as List<object> ?? new List<object>();

        public static float Num(object o, float def = 0f)
        {
            if (o is double d) return (float)d;
            if (o is float f) return f;
            if (o is int n) return n;
            if (o is long l) return l;
            return def;
        }

        public static float F(Dictionary<string, object> d, string k, float def = 0f)
        {
            object v;
            if (d != null && d.TryGetValue(k, out v)) return Num(v, def);
            return def;
        }

        public static int I(Dictionary<string, object> d, string k, int def = 0)
        {
            object v;
            if (d != null && d.TryGetValue(k, out v)) return (int)Num(v, def);
            return def;
        }

        public static bool B(Dictionary<string, object> d, string k, bool def = false)
        {
            object v;
            if (d != null && d.TryGetValue(k, out v) && v is bool b) return b;
            return def;
        }

        public static string S(Dictionary<string, object> d, string k, string def = "")
        {
            object v;
            if (d != null && d.TryGetValue(k, out v) && v is string s) return s;
            return def;
        }

        public static List<object> L(Dictionary<string, object> d, string k)
        {
            object v;
            if (d != null && d.TryGetValue(k, out v)) return Arr(v);
            return new List<object>();
        }

        public static Dictionary<string, object> O(Dictionary<string, object> d, string k)
        {
            object v;
            if (d != null && d.TryGetValue(k, out v)) return Obj(v);
            return new Dictionary<string, object>();
        }

        public static Vector3 V3(object o, Vector3 def = default(Vector3))
        {
            var a = o as List<object>;
            if (a != null && a.Count >= 3) return new Vector3(Num(a[0]), Num(a[1]), Num(a[2]));
            return def;
        }

        public static Vector3 V3(Dictionary<string, object> d, string k, Vector3 def = default(Vector3))
        {
            object v;
            if (d != null && d.TryGetValue(k, out v)) return V3(v, def);
            return def;
        }

        public static Vector2 V2(object o, Vector2 def = default(Vector2))
        {
            var a = o as List<object>;
            if (a != null && a.Count >= 2) return new Vector2(Num(a[0]), Num(a[1]));
            return def;
        }

        public static Color Col(object o, Color def = default(Color))
        {
            var a = o as List<object>;
            if (a != null && a.Count >= 3)
            {
                float alpha = a.Count >= 4 ? Num(a[3]) : 1f;
                return new Color(Num(a[0]), Num(a[1]), Num(a[2]), alpha);
            }
            return def;
        }

        public static Color Col(Dictionary<string, object> d, string k, Color def = default(Color))
        {
            object v;
            if (d != null && d.TryGetValue(k, out v)) return Col(v, def);
            return def;
        }

        public static Quaternion EulerFromDegGodot(GodotEuler e)
        {
            return Quaternion.Euler(e.X, e.Y, e.Z);
        }
    }

    public struct GodotEuler
    {
        public float X, Y, Z;
        public GodotEuler(float x, float y, float z) { X = x; Y = y; Z = z; }
    }

    public static class JUtil
    {
        public static Quaternion Q4(object o, Quaternion def = default(Quaternion))
        {
            var a = o as List<object>;
            if (a != null && a.Count >= 4) return new Quaternion(Json.Num(a[0]), Json.Num(a[1]), Json.Num(a[2]), Json.Num(a[3]));
            return def;
        }

        public static Quaternion EulerRadians(object eulerList)
        {
            var a = eulerList as List<object>;
            if (a != null && a.Count >= 3)
            {
                return Quaternion.Euler(Json.Num(a[0]) * Mathf.Rad2Deg, Json.Num(a[1]) * Mathf.Rad2Deg, Json.Num(a[2]) * Mathf.Rad2Deg);
            }
            return Quaternion.identity;
        }
    }
}
