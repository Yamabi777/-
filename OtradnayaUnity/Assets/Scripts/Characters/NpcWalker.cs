using UnityEngine;

namespace Otradnaya
{
    /// <summary>Горожанин-прохожий или герой-горожанин: ходит по точкам навигации, эмоции, удары и KO (порт npc_walker.gd).</summary>
    public class NpcWalker : MonoBehaviour
    {
        public const float KO_TIME = 9f;

        public WorldInfo info;
        public CharacterData data;
        public CharacterRig rig;
        public string id = "";
        public Vector3 home;
        public float radius = 40f;
        public float walkSpeed = 1.35f;
        public System.Random rng;
        public string state = "idle";
        public float idleTimer = 0.5f;
        public string[] emotePool = { "greet", "joy", "laugh", "dance", "bow", "surprise" };
        public bool canEmote = true;
        public float maxHp = 100f;
        public float hp = 100f;
        public bool koActive;
        public int hitsTaken;
        private float _koTimer;
        private float _flinchTimer;
        private Vector3 _knockVel;
        private Vector3 _target;
        private float _retargetCd;
        private float _stuckTimer;
        private Vector3 _lastPos;
        private float _animSpeed;
        private float _groundY = 0.05f;
        private float _yaw;

        public static NpcWalker Create(Transform parent, WorldInfo info, CharacterData data, Vector3 homePos, float walkRadius, float speed, int seedVal, bool showLabel = true)
        {
            var go = new GameObject("Walker_" + data.character_id);
            go.transform.SetParent(parent, false);
            var w = go.AddComponent<NpcWalker>();
            w.Setup(info, data, homePos, walkRadius, speed, seedVal, showLabel);
            return w;
        }

        public void Setup(WorldInfo infoRef, CharacterData d, Vector3 homePos, float walkRadius, float speed, int seedVal, bool showLabel = true)
        {
            info = infoRef;
            data = d;
            id = d.character_id;
            name = "Walker_" + id;
            hp = maxHp;
            home = homePos;
            radius = walkRadius;
            walkSpeed = speed;
            rng = new System.Random(seedVal * 7919 + 13);
            _groundY = 0.05f;
            rig = CharacterRig.Create(transform, d, showLabel);
            _yaw = (float)(rng.NextDouble() * 360.0 - 180.0);
            rig.transform.rotation = Quaternion.Euler(0f, _yaw, 0f);
            transform.position = new Vector3(homePos.x, _groundY, homePos.z);
            idleTimer = 0.3f + (float)rng.NextDouble() * 1.8f;
            state = "idle";
            _lastPos = transform.position;
        }

        public void PlayEmotion(string emotion)
        {
            if (rig != null && !koActive && _flinchTimer <= 0f)
                rig.PlayEmotion(emotion);
        }

        public bool TakeHit(float amount, Vector3 dir, string kind = "punch_jab", Vector3 from = default(Vector3))
        {
            if (koActive || rig == null) return false;
            hp = Mathf.Max(0f, hp - amount);
            hitsTaken++;
            bool head = kind == "punch_cross" || kind == "punch_hook";
            float push = kind == "punch_cross" ? 1.7f : (kind == "punch_hook" ? 2.4f : 1.3f);
            Vector3 kv = new Vector3(dir.x, 0f, dir.z);
            _knockVel = kv.sqrMagnitude > 0.0001f ? kv.normalized * push : Vector3.zero;
            if (from != Vector3.zero)
            {
                Vector3 toP = new Vector3(from.x - transform.position.x, 0f, from.z - transform.position.z);
                if (toP.magnitude > 0.1f)
                {
                    _yaw = Mathf.Atan2(toP.x, toP.z) * Mathf.Rad2Deg;
                    rig.transform.rotation = Quaternion.Euler(0f, _yaw, 0f);
                }
            }
            if (hp <= 0f)
            {
                koActive = true;
                _koTimer = KO_TIME;
                _flinchTimer = 0f;
                state = "ko";
                rig.PlayKo();
                _knockVel *= 1.4f;
                return true;
            }
            _flinchTimer = head ? 0.43f : 0.33f;
            rig.PlayHit(head);
            return true;
        }

        private void Revive()
        {
            koActive = false;
            _koTimer = 0f;
            hp = maxHp;
            _knockVel = Vector3.zero;
            rig.Revive();
            state = "idle";
            idleTimer = 1f + (float)rng.NextDouble() * 1f;
        }

        private Vector3 SnapGround(Vector3 p)
        {
            p.y = _groundY;
            return p;
        }

        private void PickTarget()
        {
            if (info == null || info.navSpots.Length == 0) return;
            Vector3 p = info.NearestNavSpot(home, radius, rng);
            for (int k = 0; k < 8; k++)
            {
                float d = Vector2.Distance(new Vector2(p.x, p.z), new Vector2(transform.position.x, transform.position.z));
                if (d > 9f) break;
                p = info.NearestNavSpot(home, radius, rng);
            }
            _target = p;
            state = "walk";
            _retargetCd = 14f;
            _stuckTimer = 0f;
        }

        private void Update()
        {
            if (info == null || rig == null) return;
            float dt = Time.deltaTime;
            if (dt <= 0f) return;
            if (koActive)
            {
                _koTimer -= dt;
                _knockVel = Vector3.MoveTowards(_knockVel, Vector3.zero, 11f * dt);
                transform.position += new Vector3(_knockVel.x, 0f, _knockVel.z) * dt;
                transform.position = SnapGround(transform.position);
                rig.SetLocomotion(0f, true, 0f);
                if (_koTimer <= 0f) Revive();
                return;
            }
            if (_flinchTimer > 0f || _knockVel.sqrMagnitude > 0.0225f)
            {
                _flinchTimer = Mathf.Max(0f, _flinchTimer - dt);
                _knockVel = Vector3.MoveTowards(_knockVel, Vector3.zero, 16f * dt);
                transform.position += new Vector3(_knockVel.x, 0f, _knockVel.z) * dt;
                transform.position = SnapGround(transform.position);
                rig.SetLocomotion(0f, true, 0f);
                if (_flinchTimer <= 0f && _knockVel.sqrMagnitude <= 0.0225f)
                {
                    _knockVel = Vector3.zero;
                    state = "idle";
                    idleTimer = 1f + (float)rng.NextDouble() * 1.2f;
                }
                return;
            }
            _retargetCd -= dt;
            if (state == "idle")
            {
                rig.SetLocomotion(0f, true, 0f);
                idleTimer -= dt;
                if (idleTimer <= 0f && !rig.emotionActive)
                {
                    PickTarget();
                }
                return;
            }
            if (rig.emotionActive) rig.CancelEmotion();
            if (_retargetCd <= 0f)
            {
                state = "idle";
                idleTimer = 1.6f + (float)rng.NextDouble() * 3.2f;
                if (canEmote && rng.NextDouble() < 0.45)
                {
                    string em = emotePool[rng.Next(emotePool.Length)];
                    rig.PlayEmotion(em);
                }
                return;
            }
            Vector3 pos = transform.position;
            Vector3 d = _target - pos;
            d.y = 0f;
            float dist = d.magnitude;
            if (dist < 0.7f)
            {
                state = "idle";
                idleTimer = 1.6f + (float)rng.NextDouble() * 3.2f;
                if (canEmote && rng.NextDouble() < 0.45)
                {
                    rig.PlayEmotion(emotePool[rng.Next(emotePool.Length)]);
                }
                return;
            }
            Vector3 dir = d / dist;
            // обход препятствий по рейкасту
            RaycastHit hit;
            Vector3 probeFrom = pos + Vector3.up * 0.9f;
            if (Physics.SphereCast(probeFrom, 0.32f, dir, out hit, 1.15f, ~0, QueryTriggerInteraction.Ignore))
            {
                if (hit.collider != null && hit.collider.gameObject.layer == 0)
                {
                    bool steered = false;
                    float[] angles = { 50f, -50f, 85f, -85f, 120f, -120f };
                    foreach (float ang in angles)
                    {
                        Vector3 alt = Quaternion.Euler(0f, ang, 0f) * dir;
                        if (!Physics.SphereCast(probeFrom, 0.32f, alt, out hit, 1.15f, ~0, QueryTriggerInteraction.Ignore))
                        {
                            dir = alt;
                            steered = true;
                            break;
                        }
                    }
                    if (!steered)
                    {
                        state = "idle";
                        idleTimer = 0.5f;
                        return;
                    }
                }
            }
            float spd = walkSpeed * (0.85f + 0.25f * Mathf.Clamp01(dist / 8f));
            Vector3 newPos = pos + dir * spd * dt;
            newPos.y = _groundY;
            transform.position = newPos;
            float targetYaw = Mathf.Atan2(dir.x, dir.z) * Mathf.Rad2Deg;
            _yaw = Mathf.MoveTowardsAngle(_yaw, targetYaw, 7f * 57.2958f * dt);
            rig.transform.rotation = Quaternion.Euler(0f, _yaw, 0f);
            _animSpeed = spd;
            rig.SetLocomotion(spd, true, 0f);
            _stuckTimer += dt;
            if (_stuckTimer >= 1.5f)
            {
                float moved = Vector2.Distance(new Vector2(transform.position.x, transform.position.z), new Vector2(_lastPos.x, _lastPos.z));
                _lastPos = transform.position;
                _stuckTimer = 0f;
                if (moved < 0.45f && state == "walk")
                {
                    state = "idle";
                    idleTimer = 0.8f;
                }
            }
        }
    }
}
