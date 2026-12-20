using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Визуальный риг персонажа (порт CharacterRig): GLB-скелет, меш CharacterMeshBuilder, анимации и состояния.</summary>
    public class CharacterRig : MonoBehaviour
    {
        public static readonly string[] EmotionOrder = { "joy", "sad", "angry", "surprise", "laugh", "greet", "dance", "bow", "vibe" };
        public static readonly Dictionary<string, string> EmotionStateMap = new Dictionary<string, string>
        {
            { "joy", "emote_joy" }, { "sad", "emote_sad" }, { "angry", "emote_angry" }, { "surprise", "emote_surprise" },
            { "laugh", "emote_laugh" }, { "greet", "wave" }, { "dance", "dance" }, { "bow", "emote_bow" }, { "vibe", "dance" },
        };
        public static readonly Dictionary<string, float> EmotionHold = new Dictionary<string, float>
        {
            { "joy", 2.65f }, { "sad", 2.75f }, { "angry", 2.35f }, { "surprise", 1.95f },
            { "laugh", 2.75f }, { "greet", 3.0f }, { "dance", 4.8f }, { "bow", 2.35f }, { "vibe", 4.0f },
        };
        public static readonly Dictionary<string, float> AttackLen = new Dictionary<string, float>
        {
            { "punch_jab", 0.50f }, { "punch_cross", 0.61f }, { "punch_hook", 0.54f },
        };
        private static readonly HashSet<string> LoopEmotes = new HashSet<string> { "joy", "sad", "laugh", "dance", "vibe" };

        public CharacterData data;
        public Transform visual;
        public Transform holder;
        public Transform metarig;
        public GlbBase.RigInstance rigInst;
        public CharacterAnimator anim;
        public SkinnedMeshRenderer smr;
        public TextMesh nameLabel;
        public bool isReady;

        public string state = "idle";
        public bool emotionActive;
        public string currentEmotion = "";
        public float emotionTimeLeft;
        public bool attackActive;
        public string attackKind = "";
        public float attackTimer;
        public bool hitActive;
        public float hitTimer;
        public bool koActive;
        public bool seated;
        public float landTimer;
        private string _locoClip = "";
        private float _locoSpeed = 1f;

        public float HeightScale => data != null ? data.height_scale : 1f;

        public static CharacterRig Create(Transform parent, CharacterData d, bool showLabel = false, string labelText = null)
        {
            var go = new GameObject("Rig_" + d.character_id);
            go.transform.SetParent(parent, false);
            var rig = go.AddComponent<CharacterRig>();
            rig.Build(d, showLabel, labelText);
            return rig;
        }

        public void Build(CharacterData d, bool showLabel = false, string labelText = null)
        {
            data = d;
            visual = new GameObject("CharacterVisual").transform;
            visual.SetParent(transform, false);
            visual.localScale = new Vector3(d.shoulder_scale, d.height_scale, d.height_scale);
            holder = new GameObject("BaseModel").transform;
            holder.SetParent(visual, false);
            holder.localPosition = new Vector3(0f, 0.997f, 0f);
            holder.localRotation = Quaternion.Euler(0f, -90f, 0f);

            string glbPath = Path.Combine(Application.streamingAssetsPath, "characters", "male_base_mesh.glb");
            var glb = GlbBase.Load(glbPath);
            rigInst = glb.InstantiateSkeleton(holder);
            rigInst.metarig.name = "metarig";

            var boneIndexByName = new Dictionary<string, int>();
            for (int i = 0; i < glb.jointNames.Length; i++) boneIndexByName[glb.jointNames[i]] = i;
            int nv, nt;
            Mesh mesh = CharacterMeshBuilder.Build(d, glb, boneIndexByName, out nv, out nt);
            if (rigInst.meshNode != null)
            {
                var meshGo = rigInst.meshNode.gameObject;
                smr = meshGo.AddComponent<SkinnedMeshRenderer>();
                smr.sharedMesh = mesh;
                smr.bones = rigInst.boneOrder;
                smr.rootBone = rigInst.bones["spine"];
                smr.sharedMaterial = MatLib.VertexColor();
                smr.updateWhenOffscreen = false;
                smr.localBounds = new Bounds(mesh.bounds.center, mesh.bounds.size + Vector3.one * 0.4f);
                smr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.On;
                smr.receiveShadows = true;
                smr.quality = SkinQuality.Bone4;
            }
            anim = visual.gameObject.AddComponent<CharacterAnimator>();
            anim.Init(rigInst);
            anim.Play("idle", 0f, 1f, true, true);
            state = "idle";
            _locoClip = "idle";
            if (showLabel)
            {
                BuildNameLabel(labelText ?? d.display_name);
            }
            isReady = true;
        }

        private void BuildNameLabel(string text)
        {
            var go = new GameObject("NameLabel");
            go.transform.SetParent(transform, false);
            float top = 1.95f * data.height_scale + 0.14f;
            go.transform.localPosition = new Vector3(0f, top, 0f);
            var tm = go.AddComponent<TextMesh>();
            var font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            tm.font = font;
            tm.fontSize = 64;
            tm.characterSize = 0.1f;
            tm.anchor = TextAnchor.MiddleCenter;
            tm.alignment = TextAlignment.Center;
            tm.text = text;
            tm.color = new Color(1f, 0.96f, 0.86f, 1f);
            var mr = go.GetComponent<MeshRenderer>();
            mr.sharedMaterial = font.material;
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            mr.receiveShadows = false;
            float targetH = 0.36f;
            float baseH = tm.fontSize * tm.characterSize * 0.1f;
            go.transform.localScale = Vector3.one * (targetH / Mathf.Max(0.05f, baseH));
            var wl = go.AddComponent<WorldLabel>();
            wl.billboard = true;
            nameLabel = tm;
        }

        private void PlayLoco(string clip, float speed, float fade = 0.22f, bool force = false)
        {
            if (!force && _locoClip == clip && Mathf.Abs(_locoSpeed - speed) < 0.02f && !anim.Finished) return;
            _locoClip = clip;
            _locoSpeed = speed;
            anim.Play(clip, fade, speed, true, force);
        }

        public void SetLocomotion(float speed, bool onFloor, float vy)
        {
            if (!isReady) return;
            if (emotionActive || attackActive || hitActive || koActive || seated) return;
            if (!onFloor)
            {
                if (vy < 0f) PlayLoco("fall", 1f, 0.18f);
                else PlayLoco("jump", 1f, 0.10f);
                state = vy < 0f ? "fall" : "jump";
                return;
            }
            if (landTimer > 0f) return;
            if (speed < 0.22f)
            {
                PlayLoco("idle", 1f, 0.22f);
            }
            else if (speed < 3.55f)
            {
                float sp = Mathf.Clamp(speed / 1.55f, 0.55f, 2.2f);
                PlayLoco("walk", sp, 0.2f);
            }
            else
            {
                float sp = Mathf.Clamp(speed / 3.2f, 0.8f, 2.2f);
                PlayLoco("run", sp, 0.18f);
            }
        }

        public void OnJump()
        {
            if (!isReady) return;
            CancelEmotionInternal();
            landTimer = 0f;
            _locoClip = "jump";
            _locoSpeed = 1f;
            anim.Play("jump", 0.08f, 1f, false, true);
            state = "jump";
        }

        public void OnLand()
        {
            if (!isReady) return;
            landTimer = 0.30f;
            _locoClip = "land";
            _locoSpeed = 1f;
            anim.Play("land", 0.08f, 1f, false, true);
            state = "land";
        }

        public bool PlayEmotion(string emotion)
        {
            if (!isReady || !EmotionStateMap.ContainsKey(emotion) || seated || attackActive || hitActive || koActive) return false;
            emotionActive = true;
            currentEmotion = emotion;
            emotionTimeLeft = EmotionHold[emotion];
            landTimer = 0f;
            bool loop = LoopEmotes.Contains(emotion);
            anim.Play(EmotionStateMap[emotion], 0.22f, 1f, loop, true);
            state = EmotionStateMap[emotion];
            return true;
        }

        private void CancelEmotionInternal()
        {
            emotionActive = false;
            currentEmotion = "";
            emotionTimeLeft = 0f;
        }

        public void CancelEmotion(bool goIdle = true)
        {
            if (!emotionActive) return;
            CancelEmotionInternal();
            if (goIdle && !attackActive && !hitActive && !koActive && !seated)
            {
                _locoClip = "idle";
                _locoSpeed = 1f;
                anim.Play("idle", 0.2f, 1f, true, true);
            }
        }

        public bool PlayAttack(string kind)
        {
            if (!isReady || koActive || emotionActive || hitActive) return false;
            if (!anim.HasClip(kind)) return false;
            attackActive = true;
            attackKind = kind;
            attackTimer = AttackLen[kind];
            anim.Play(kind, 0.06f, 1f, false, true);
            state = kind;
            return true;
        }

        public void PlayHit(bool head)
        {
            if (!isReady || koActive) return;
            attackActive = false;
            hitActive = true;
            hitTimer = head ? 0.43f : 0.33f;
            anim.Play(head ? "hit_head" : "hit_react", 0.05f, 1f, false, true);
            state = head ? "hit_head" : "hit_react";
        }

        public void PlayKo()
        {
            if (!isReady) return;
            attackActive = false;
            hitActive = false;
            CancelEmotionInternal();
            koActive = true;
            anim.Play("ko", 0.1f, 1f, false, true);
            state = "ko";
        }

        public void Revive()
        {
            if (!isReady) return;
            koActive = false;
            hitActive = false;
            attackActive = false;
            _locoClip = "idle";
            _locoSpeed = 1f;
            anim.Play("idle", 0.25f, 1f, true, true);
            state = "idle";
        }

        public void SetSeated(bool on)
        {
            if (!isReady) return;
            seated = on;
            if (on)
            {
                CancelEmotionInternal();
                attackActive = false;
                anim.Play("sit_idle", 0.25f, 1f, true, true);
                state = "sit_idle";
            }
            else
            {
                _locoClip = "idle";
                _locoSpeed = 1f;
                anim.Play("idle", 0.2f, 1f, true, true);
                state = "idle";
            }
        }

        public void PlayDriving(bool on)
        {
            if (!isReady) return;
            if (on)
            {
                CancelEmotionInternal();
                attackActive = false;
                anim.Play("driving", 0.25f, 1f, true, true);
                state = "driving";
            }
            else
            {
                _locoClip = "idle";
                _locoSpeed = 1f;
                anim.Play("idle", 0.2f, 1f, true, true);
                state = "idle";
            }
        }

        private void Update()
        {
            if (!isReady) return;
            if (landTimer > 0f)
            {
                landTimer -= Time.deltaTime;
                if (landTimer <= 0f && !emotionActive && !attackActive && !hitActive && !koActive && !seated)
                {
                    _locoClip = "";
                }
            }
            if (attackActive)
            {
                attackTimer -= Time.deltaTime;
                if (attackTimer <= 0f)
                {
                    attackActive = false;
                    attackKind = "";
                    _locoClip = "";
                }
            }
            if (hitActive)
            {
                hitTimer -= Time.deltaTime;
                if (hitTimer <= 0f)
                {
                    hitActive = false;
                    _locoClip = "";
                }
            }
            if (emotionActive)
            {
                emotionTimeLeft -= Time.deltaTime;
                if (emotionTimeLeft <= 0f)
                {
                    bool wasDance = currentEmotion == "dance" || currentEmotion == "vibe";
                    CancelEmotionInternal();
                    if (!koActive && !attackActive && !hitActive && !seated)
                    {
                        _locoClip = "";
                        anim.Play("idle", 0.22f, 1f, true, true);
                        state = "idle";
                    }
                }
            }
        }
    }
}
