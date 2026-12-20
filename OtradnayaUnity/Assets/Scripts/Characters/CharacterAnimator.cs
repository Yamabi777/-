using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Проигрыватель анимаций скелета персонажа из character_anims.json (экспорт запечённых клипов Godot).</summary>
    public class CharacterAnimator : MonoBehaviour
    {
        public class Track
        {
            public Transform bone;
            public bool isRot;
            public float[] times;
            public Quaternion[] rots;
            public Vector3[] pos;
        }

        public class Clip
        {
            public string name;
            public float length;
            public bool loop;
            public Track[] tracks;
        }

        private static Dictionary<string, object> _rawClips;
        private static bool _loaded;

        public Dictionary<string, Clip> clips = new Dictionary<string, Clip>();
        public Transform[] bones;
        public string[] boneNames;
        private Quaternion[] _restRot;
        private Vector3[] _restPos;

        private Clip _clip;
        private float _time;
        private float _speed = 1f;
        private bool _finished;
        private float _fadeT;
        private float _fadeDur;
        private Quaternion[] _snapRot;
        private Vector3[] _snapPos;
        private bool _fading;
        private readonly Dictionary<string, int> _boneIndex = new Dictionary<string, int>();
        public string CurrentClip => _clip != null ? _clip.name : "";
        public bool Finished => _finished;
        public float CurrentTime => _time;
        public float ClipLength => _clip != null ? _clip.length : 0f;

        public static void LoadLibrary(string streamingAssets)
        {
            if (_loaded) return;
            _loaded = true;
            string path = Path.Combine(streamingAssets, "anim", "character_anims.json");
            var doc = Json.Obj(Json.Parse(File.ReadAllText(path)));
            _rawClips = Json.O(doc, "clips");
        }

        public void Init(GlbBase.RigInstance rig)
        {
            bones = rig.boneOrder;
            boneNames = new string[bones.Length];
            int n = bones.Length;
            _restRot = new Quaternion[n];
            _restPos = new Vector3[n];
            for (int i = 0; i < n; i++)
            {
                _restRot[i] = bones[i].localRotation;
                _restPos[i] = bones[i].localPosition;
                boneNames[i] = bones[i].name;
                _boneIndex[boneNames[i]] = i;
            }
            _snapRot = new Quaternion[n];
            _snapPos = new Vector3[n];
            foreach (var kv in _rawClips)
            {
                var rd = Json.Obj(kv.Value);
                var clip = new Clip();
                clip.name = kv.Key;
                clip.length = Json.F(rd, "length", 1f);
                clip.loop = Json.B(rd, "loop");
                var trs = Json.L(rd, "tracks");
                var list = new List<Track>();
                foreach (var tro in trs)
                {
                    var td = Json.Obj(tro);
                    string boneName = Json.S(td, "bone");
                    Transform bone;
                    if (!rig.bones.TryGetValue(boneName, out bone)) continue;
                    var tr = new Track();
                    tr.bone = bone;
                    tr.isRot = Json.S(td, "type", "rot") == "rot";
                    var timesL = Json.L(td, "times");
                    var valsL = Json.L(td, "vals");
                    int kc = timesL.Count;
                    tr.times = new float[kc];
                    for (int i = 0; i < kc; i++) tr.times[i] = Json.Num(timesL[i]);
                    if (tr.isRot)
                    {
                        tr.rots = new Quaternion[kc];
                        for (int i = 0; i < kc; i++)
                        {
                            var v = valsL[i] as List<object>;
                            if (v != null && v.Count >= 4)
                                tr.rots[i] = new Quaternion(Json.Num(v[0]), Json.Num(v[1]), Json.Num(v[2]), Json.Num(v[3]));
                            else
                                tr.rots[i] = Quaternion.identity;
                        }
                    }
                    else
                    {
                        tr.pos = new Vector3[kc];
                        for (int i = 0; i < kc; i++)
                        {
                            var v = valsL[i] as List<object>;
                            if (v != null && v.Count >= 3)
                                tr.pos[i] = new Vector3(Json.Num(v[0]), Json.Num(v[1]), Json.Num(v[2]));
                        }
                    }
                    list.Add(tr);
                }
                clip.tracks = list.ToArray();
                clips[clip.name] = clip;
            }
        }

        public bool HasClip(string name)
        {
            return clips.ContainsKey(name);
        }

        public void Play(string clipName, float fade = 0.2f, float speed = 1f, bool loop = true, bool restart = false)
        {
            Clip clip;
            if (!clips.TryGetValue(clipName, out clip)) return;
            if (!restart && _clip == clip && loop && !_finished && Mathf.Abs(_speed - speed) < 0.001f) return;
            // снимок текущей позы для кроссфейда
            if (fade > 0.001f && _clip != null)
            {
                for (int i = 0; i < bones.Length; i++)
                {
                    _snapRot[i] = bones[i].localRotation;
                    _snapPos[i] = bones[i].localPosition;
                }
                _fading = true;
                _fadeT = 0f;
                _fadeDur = fade;
            }
            else
            {
                _fading = false;
            }
            _clip = clip;
            _time = 0f;
            _speed = speed;
            _finished = false;
            ApplyPose(0f);
        }

        private void LateUpdate()
        {
            if (_clip == null) return;
            float dt = Time.deltaTime * _speed;
            _time += dt;
            if (_clip.loop)
            {
                if (_time >= _clip.length) _time = Mathf.Repeat(_time, _clip.length);
            }
            else if (_time >= _clip.length)
            {
                _time = _clip.length;
                _finished = true;
            }
            if (_fading)
            {
                _fadeT += Time.deltaTime;
                if (_fadeT >= _fadeDur) _fading = false;
            }
            ApplyPose(_fading ? Mathf.Clamp01(_fadeT / _fadeDur) : 1f);
        }

        private void ApplyPose(float blend)
        {
            if (_clip == null) return;
            foreach (var tr in _clip.tracks)
            {
                float t = _time;
                int kc = tr.times.Length;
                if (kc == 0) continue;
                float tt = tr.times[0];
                Quaternion q = tr.isRot ? tr.rots[0] : Quaternion.identity;
                Vector3 p = !tr.isRot ? tr.pos[0] : Vector3.zero;
                if (t >= tr.times[kc - 1])
                {
                    if (tr.isRot) q = tr.rots[kc - 1]; else p = tr.pos[kc - 1];
                }
                else
                {
                    int i = 0;
                    while (i < kc - 2 && t > tr.times[i + 1]) i++;
                    float t0 = tr.times[i], t1 = tr.times[i + 1];
                    float a = t1 > t0 ? Mathf.Clamp01((t - t0) / (t1 - t0)) : 0f;
                    if (tr.isRot) q = Quaternion.Slerp(tr.rots[i], tr.rots[i + 1], a);
                    else p = Vector3.Lerp(tr.pos[i], tr.pos[i + 1], a);
                }
                if (tr.isRot)
                {
                    if (_fading)
                    {
                        int bi;
                        if (_boneIndex.TryGetValue(tr.bone.name, out bi))
                            q = Quaternion.Slerp(_snapRot[bi], q, blend);
                    }
                    tr.bone.localRotation = q;
                }
                else
                {
                    if (_fading)
                    {
                        int bi;
                        if (_boneIndex.TryGetValue(tr.bone.name, out bi))
                            p = Vector3.Lerp(_snapPos[bi], p, blend);
                    }
                    tr.bone.localPosition = p;
                }
            }
        }

        /// <summary>Возвращает кость скелета в rest-позу.</summary>
        public void ResetRest()
        {
            if (bones == null) return;
            for (int i = 0; i < bones.Length; i++)
            {
                bones[i].localRotation = _restRot[i];
                bones[i].localPosition = _restPos[i];
            }
        }
    }
}
