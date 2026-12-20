using System.Collections.Generic;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Звук: клипы из Resources/Audio, пространственные одноразовые и 2D-звуки.</summary>
    public static class Sfx
    {
        private static readonly Dictionary<string, AudioClip> _clips = new Dictionary<string, AudioClip>();
        private static bool _inited;
        private static Transform _root;

        public static void Init()
        {
            if (_inited) return;
            _inited = true;
            var all = Resources.LoadAll<AudioClip>("Audio");
            foreach (var c in all)
            {
                if (c != null) _clips[c.name] = c;
            }
            var go = new GameObject("SfxRoot");
            Object.DontDestroyOnLoad(go);
            _root = go.transform;
        }

        public static AudioClip Clip(string name)
        {
            if (!_inited) Init();
            AudioClip c;
            _clips.TryGetValue(name, out c);
            return c;
        }

        public static AudioSource Play3D(string name, Vector3 pos, float volDb = 0f, float pitch = 1f, float maxDist = 22f, Transform follow = null)
        {
            var clip = Clip(name);
            if (clip == null) return null;
            var go = new GameObject("Sfx_" + name);
            if (_root != null) go.transform.SetParent(_root, false);
            go.transform.position = pos;
            var src = go.AddComponent<AudioSource>();
            src.clip = clip;
            src.spatialBlend = 1f;
            src.minDistance = 1.5f;
            src.maxDistance = maxDist;
            src.rolloffMode = AudioRolloffMode.Linear;
            src.dopplerLevel = 0f;
            src.volume = Mathf.Clamp01(Mathf.Pow(10f, volDb / 20f));
            src.pitch = pitch;
            src.Play();
            if (follow != null)
            {
                go.transform.SetParent(follow, true);
            }
            Object.Destroy(go, clip.length / Mathf.Max(0.1f, Mathf.Abs(pitch)) + 0.15f);
            return src;
        }

        public static void Play2D(string name, float volDb = 0f, float pitch = 1f)
        {
            var clip = Clip(name);
            if (clip == null) return;
            var go = new GameObject("Sfx2D_" + name);
            if (_root != null) go.transform.SetParent(_root, false);
            var src = go.AddComponent<AudioSource>();
            src.clip = clip;
            src.spatialBlend = 0f;
            src.volume = Mathf.Clamp01(Mathf.Pow(10f, volDb / 20f));
            src.pitch = pitch;
            src.Play();
            Object.Destroy(go, clip.length / Mathf.Max(0.1f, Mathf.Abs(pitch)) + 0.15f);
        }

        public static AudioSource Loop2D(string name, float volDb, bool play = true)
        {
            var clip = Clip(name);
            var go = new GameObject("Loop_" + name);
            if (_root != null) go.transform.SetParent(_root, false);
            var src = go.AddComponent<AudioSource>();
            src.clip = clip;
            src.loop = true;
            src.spatialBlend = 0f;
            src.volume = Mathf.Clamp01(Mathf.Pow(10f, volDb / 20f));
            src.priority = 32;
            if (play && clip != null) src.Play();
            return src;
        }

        public static AudioSource Loop3D(string name, Transform parent, float volDb, float minDist, float maxDist)
        {
            var clip = Clip(name);
            var go = new GameObject("Loop3D_" + name);
            go.transform.SetParent(parent, false);
            var src = go.AddComponent<AudioSource>();
            src.clip = clip;
            src.loop = true;
            src.spatialBlend = 1f;
            src.minDistance = minDist;
            src.maxDistance = maxDist;
            src.rolloffMode = AudioRolloffMode.Linear;
            src.volume = Mathf.Clamp01(Mathf.Pow(10f, volDb / 20f));
            src.dopplerLevel = 0f;
            if (clip != null) src.Play();
            return src;
        }

        public static float DbToLinear(float db) => Mathf.Pow(10f, db / 20f);
    }
}
