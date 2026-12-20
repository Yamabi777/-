using System.Collections.Generic;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Герой под управлением игрока: ходьба/бег/прыжок, орбитальная камера, эмоции, удары, двери, кольца, посадка в авто.</summary>
    public class PlayerController : MonoBehaviour
    {
        public const float WALK_SPEED = 3.1f;
        public const float RUN_SPEED = 6.6f;
        public const float ACCEL = 20f;
        public const float AIR_ACCEL = 4f;
        public const float FRICTION = 24f;
        public const float GRAVITY = 24f;
        public const float JUMP_VELOCITY = 7.1f;
        public const float MOUSE_SENS = 0.15f;
        public const float ATTACK_GAIN = 0.3f;
        public const float ATTACK_REACH = 1.95f;
        public const float ATTACK_ARC_DEG = 72f;
        public const float ATTACK_SNAP_RANGE = 2.5f;
        public const float COMBO_WINDOW = 0.75f;
        public const float ATTACK_HIT_FRAC = 0.42f;
        private static readonly string[] ComboKinds = { "punch_jab", "punch_cross", "punch_hook" };
        private static readonly float[] ComboDamage = { 14f, 18f, 26f };

        public GameRoot game;
        public WorldInfo info;
        public CharacterData data;
        public CharacterRig rig;
        public CharacterController cc;
        public Camera cam;

        public float yaw = 0f;
        public float pitch = 14f;
        public float zoom = 4.4f;
        public bool active = true;
        public Vector3 spawnPos = new Vector3(-72f, 0.06f, 355f);
        public float spawnYaw = 0f;

        public Vehicle controlledVehicle;
        public RingSwing seatedOn;
        private float _standCd;
        public string promptText = "";
        public Door nearDoor;
        public Vehicle nearVehicle;
        public RingSwing nearRing;
        public NpcWalker nearAttackTarget;
        private float _promptTimer;
        private float _stepAccum;
        private Vector3 _hv;
        private float _vy;
        private bool _wasOnFloor = true;
        private float _airTime;
        private float _fallSpeed;
        private float _camDist = 4.4f;
        private bool _manualCam;
        public Vector3 ManualCamPos;
        public Quaternion ManualCamRot;
        public bool UseManualCam;

        public bool attackActive;
        public string attackKind = "";
        public float attackTimer;
        public float attackTotal;
        private int _comboIndex;
        private float _comboReset;
        private bool _hitDone;
        private bool _queued;

        public void Setup(GameRoot g, CharacterData d, Vector3 spawn, float yawDeg)
        {
            game = g;
            info = g.info;
            data = d;
            name = "Player";
            spawnPos = spawn;
            spawnYaw = yawDeg;
            yaw = yawDeg;
            cc = gameObject.AddComponent<CharacterController>();
            cc.radius = 0.32f;
            cc.height = 1.72f;
            cc.center = new Vector3(0f, 0.86f, 0f);
            cc.slopeLimit = 50f;
            cc.stepOffset = 0.35f;
            cc.skinWidth = 0.04f;

            rig = CharacterRig.Create(transform, d, false);
            rig.transform.localPosition = Vector3.zero;
            rig.transform.localRotation = Quaternion.identity;

            var camGo = new GameObject("PlayerCamera");
            camGo.tag = "MainCamera";
            cam = camGo.AddComponent<Camera>();
            cam.fieldOfView = Mathf.Clamp(Settings.Fov, 55f, 90f);
            cam.nearClipPlane = 0.08f;
            cam.farClipPlane = 1500f;
            cam.allowHDR = true;
            cam.depth = 0;
            camGo.AddComponent<AudioListener>();
            cam.transform.position = spawn + new Vector3(0f, 2f, -4.5f);

            transform.position = spawn + new Vector3(0f, 0.05f, 0f);
            UpdateCamera(1f, true);
        }

        public void SetSpawn(Vector3 pos, float yawDeg)
        {
            spawnPos = pos;
            spawnYaw = yawDeg;
            transform.position = pos;
            yaw = yawDeg;
            _hv = Vector3.zero;
            _vy = 0f;
            cc.enabled = false;
            transform.position = pos + new Vector3(0f, 0.05f, 0f);
            cc.enabled = true;
        }

        public void SetActive(bool on)
        {
            active = on;
            if (rig != null) rig.gameObject.SetActive(on);
            if (cc != null) cc.enabled = on;
            if (on)
            {
                _hv = Vector3.zero;
                _vy = 0f;
            }
            else
            {
                CancelAttack();
            }
        }

        public void SetInputEnabled(bool on)
        {
            _manualCam = on;
        }

        private void Update()
        {
            if (game == null || !game.gameStarted) return;
            if (!active || controlledVehicle != null) return;
            bool modal = game.ui != null && game.ui.ModalOpen;
            if (modal) return;
            if (seatedOn != null)
            {
                UpdateSeated(Time.deltaTime);
                return;
            }
            HandleLook();
            HandleEmoteKeys();
            HandleAttackAndInteract(Time.deltaTime);
            UpdateCombat(Time.deltaTime);
        }

        private void HandleLook()
        {
            if (Cursor.lockState != CursorLockMode.Locked) return;
            float sens = MOUSE_SENS * Mathf.Clamp(Settings.MouseSens, 0.2f, 2.5f);
            float inv = Settings.InvertY ? -1f : 1f;
            yaw += Input.GetAxisRaw("Mouse X") * sens;
            pitch -= Input.GetAxisRaw("Mouse Y") * sens * inv;
            pitch = Mathf.Clamp(pitch, -32f, 62f);
            float wheel = Input.GetAxisRaw("Mouse ScrollWheel");
            if (Mathf.Abs(wheel) > 0.01f)
            {
                zoom = Mathf.Clamp(zoom - wheel * 2.2f, 2.0f, 7.5f);
            }
        }

        private void HandleEmoteKeys()
        {
            if (rig == null || rig.koActive) return;
            for (int i = 0; i < CharacterRig.EmotionOrder.Length; i++)
            {
                KeyCode k = KeyCode.Alpha1 + i;
                if (Input.GetKeyDown(k))
                {
                    rig.PlayEmotion(CharacterRig.EmotionOrder[i]);
                }
            }
        }

        private void HandleAttackAndInteract(float dt)
        {
            if (game.ui != null && game.ui.ModalOpen) return;
            if (Input.GetMouseButtonDown(0) && Cursor.lockState == CursorLockMode.Locked)
            {
                StartAttack();
            }
        }

        private void FixedUpdate()
        {
            if (game == null || !game.gameStarted) return;
            if (!active || controlledVehicle != null) return;
            if (seatedOn != null) return;
            float dt = Time.fixedDeltaTime;
            Vector2 inp = Vector2.zero;
            if (!(game.ui != null && game.ui.ModalOpen))
            {
                float x = (Input.GetKey(KeyCode.D) || Input.GetKey(KeyCode.RightArrow) ? 1f : 0f) - (Input.GetKey(KeyCode.A) || Input.GetKey(KeyCode.LeftArrow) ? 1f : 0f);
                float y = (Input.GetKey(KeyCode.W) || Input.GetKey(KeyCode.UpArrow) ? 1f : 0f) - (Input.GetKey(KeyCode.S) || Input.GetKey(KeyCode.DownArrow) ? 1f : 0f);
                inp = new Vector2(x, y);
            }
            bool moving = inp.magnitude > 0.15f;
            if (rig.emotionActive && moving && cc.isGrounded) rig.CancelEmotion();

            Quaternion camYaw = Quaternion.Euler(0f, yaw, 0f);
            Vector3 wish = camYaw * new Vector3(inp.x, 0f, inp.y);
            if (wish.sqrMagnitude > 1f) wish.Normalize();
            bool running = Input.GetKey(KeyCode.LeftShift) && inp.magnitude > 0.5f && !attackActive;
            float targetSpeed = running ? RUN_SPEED : WALK_SPEED;
            if (attackActive) wish *= ATTACK_GAIN;
            float accel = cc.isGrounded ? ACCEL : AIR_ACCEL;
            Vector3 hv = new Vector3(_hv.x, 0f, _hv.z);
            if (wish.sqrMagnitude > 0.0025f)
            {
                Vector3 target = wish * targetSpeed;
                hv = Vector3.MoveTowards(hv, target, accel * dt);
                if (!attackActive && wish.sqrMagnitude > 0.01f)
                {
                    float targetYaw = Mathf.Atan2(wish.x, wish.z) * Mathf.Rad2Deg;
                    float curYaw = rig.transform.eulerAngles.y;
                    float ny = Mathf.MoveTowardsAngle(curYaw, targetYaw, 13f * 57.2958f * dt);
                    rig.transform.rotation = Quaternion.Euler(0f, ny, 0f);
                }
            }
            else
            {
                float fr = cc.isGrounded ? FRICTION : AIR_ACCEL * 0.4f;
                hv = Vector3.MoveTowards(hv, Vector3.zero, fr * dt);
            }
            bool grounded = cc.isGrounded;
            if (!grounded)
            {
                _vy -= GRAVITY * dt;
                _airTime += dt;
                _fallSpeed = _vy;
            }
            else if (Input.GetKeyDown(KeyCode.Space) && grounded)
            {
                CancelAttack();
                _vy = JUMP_VELOCITY;
                rig.OnJump();
                _airTime = 0f;
                grounded = false;
            }
            if (grounded && _vy < 0f) _vy = -1f;
            _hv = new Vector3(hv.x, 0f, hv.z);
            cc.Move(new Vector3(_hv.x, _vy, _hv.z) * dt);
            if (transform.position.y < -8f)
            {
                cc.enabled = false;
                transform.position = spawnPos + new Vector3(0f, 0.5f, 0f);
                cc.enabled = true;
                _vy = 0f;
                _hv = Vector3.zero;
            }
            bool onFloor = cc.isGrounded;
            if (onFloor && !_wasOnFloor && _airTime > 0.12f && _fallSpeed < -2f)
            {
                rig.OnLand();
                PlayStep(1.15f, -3f);
            }
            _wasOnFloor = onFloor;
            if (onFloor) _airTime = 0f;
            float planeSpeed = new Vector2(_hv.x, _hv.z).magnitude;
            rig.SetLocomotion(planeSpeed, onFloor, _vy);
            if (onFloor && planeSpeed > 0.6f)
            {
                _stepAccum += planeSpeed * dt;
                float stride = running ? 1.95f : 1.45f;
                if (_stepAccum >= stride)
                {
                    _stepAccum = 0f;
                    PlayStep(1f + (running ? 0.12f : 0f), running ? -6f : -9f);
                }
            }
            UpdateInteract(dt);
        }

        private void PlayStep(float pitchMul, float volDb)
        {
            string surf = info != null ? info.SurfaceAt(transform.position) : "grass";
            string sname = "step_" + surf + "_" + Random.Range(0, 4);
            if (Sfx.Clip(sname) == null) sname = "step_grass_" + Random.Range(0, 4);
            Sfx.Play3D(sname, transform.position + Vector3.up * 0.1f, volDb, pitchMul * Random.Range(0.92f, 1.08f), 22f);
        }

        private void UpdateInteract(float dt)
        {
            _promptTimer -= dt;
            if (_promptTimer <= 0f)
            {
                _promptTimer = 0.10f;
                nearDoor = null; nearVehicle = null; nearRing = null; nearAttackTarget = null;
                Vector3 origin = transform.position;
                float bestD = 2.35f;
                if (game.worldLoader != null)
                {
                    foreach (var d in game.worldLoader.doors)
                    {
                        Vector3 p = d.transform.position + Vector3.up * 1.0f;
                        float dist = Vector2.Distance(new Vector2(p.x, p.z), new Vector2(origin.x, origin.z)) + Mathf.Abs(p.y - (origin.y + 1.0f)) * 0.35f;
                        if (dist < bestD) { bestD = dist; nearDoor = d; }
                    }
                    float bestR = 2.2f;
                    foreach (var r in game.worldLoader.rings)
                    {
                        if (r.occupied) continue;
                        Vector3 rp = r.transform.position;
                        float distR = Vector2.Distance(new Vector2(rp.x, rp.z), new Vector2(origin.x, origin.z));
                        if (distR < bestR) { bestR = distR; nearRing = r; }
                    }
                }
                float bestV = 3.4f;
                foreach (var v in game.vehicles)
                {
                    if (v == null || !v.accessible || v.driver != null) continue;
                    Vector3 vp = v.transform.position;
                    float dist = Vector2.Distance(new Vector2(vp.x, vp.z), new Vector2(origin.x, origin.z));
                    if (dist < bestV) { bestV = dist; nearVehicle = v; }
                }
                var parts = new List<string>();
                if (nearDoor != null) parts.Add(nearDoor.Prompt);
                if (nearRing != null) parts.Add("[E] Сесть в кольцо-качели");
                if (nearVehicle != null) parts.Add("[F] Сесть в автомобиль: " + nearVehicle.title);
                nearAttackTarget = NearestAttackTarget(ATTACK_REACH + 0.35f, rig.transform.eulerAngles.y, 80f);
                if (nearAttackTarget != null) parts.Add("[ЛКМ] Удар кулаком");
                promptText = string.Join("\n", parts);
            }
            if (game.ui != null && game.ui.ModalOpen) return;
            if (nearDoor != null && Input.GetKeyDown(KeyCode.E))
            {
                nearDoor.Toggle();
            }
            else if (nearRing != null && Input.GetKeyDown(KeyCode.E))
            {
                SitOnRing(nearRing);
            }
            if (nearVehicle != null && Input.GetKeyDown(KeyCode.F))
            {
                EnterVehicle(nearVehicle);
            }
        }

        // ==================== Кольца-качели ====================
        public void SitOnRing(RingSwing ring)
        {
            if (controlledVehicle != null || ring == null || seatedOn != null) return;
            seatedOn = ring;
            CancelAttack();
            rig.CancelEmotion();
            rig.SetSeated(true);
            cc.enabled = false;
            _hv = Vector3.zero;
            _vy = 0f;
            _standCd = 0.35f;
            ring.occupied = true;
            ring.SwingKick(0.34f);
            yaw = ring.SeatYaw();
            rig.transform.rotation = Quaternion.Euler(0f, yaw, 0f);
            transform.position = ring.SeatOrigin(rig.HeightScale);
            promptText = "[E] Встать с кольца-качелей";
        }

        private void UpdateSeated(float dt)
        {
            if (seatedOn == null) return;
            _standCd -= dt;
            transform.position = seatedOn.SeatOrigin(rig.HeightScale);
            rig.transform.rotation = Quaternion.Euler(0f, seatedOn.SeatYaw(), 0f);
            promptText = "[E] Встать с кольца-качелей";
            if (_standCd > 0f) return;
            if (game.ui != null && game.ui.ModalOpen) return;
            bool wantUp = Input.GetKeyDown(KeyCode.E) || Input.GetKeyDown(KeyCode.Space);
            float x = (Input.GetKey(KeyCode.D) ? 1f : 0f) - (Input.GetKey(KeyCode.A) ? 1f : 0f);
            float y = (Input.GetKey(KeyCode.W) ? 1f : 0f) - (Input.GetKey(KeyCode.S) ? 1f : 0f);
            if (!wantUp && new Vector2(x, y).magnitude > 0.6f) wantUp = true;
            if (wantUp) StandFromRing();
        }

        public void StandFromRing()
        {
            if (seatedOn == null) return;
            RingSwing rs = seatedOn;
            seatedOn = null;
            rs.occupied = false;
            cc.enabled = true;
            rig.SetSeated(false);
            Vector3 fwd = rs.transform.forward;
            Vector3 basePos = rs.transform.position;
            transform.position = new Vector3(basePos.x + fwd.x * 1.15f, 0.08f, basePos.z + fwd.z * 1.15f);
            _hv = Vector3.zero;
            _vy = 0f;
            promptText = "";
        }

        // ==================== Транспорт ====================
        public void EnterVehicle(Vehicle v)
        {
            if (controlledVehicle != null || v == null) return;
            if (seatedOn != null) StandFromRing();
            CancelAttack();
            rig.CancelEmotion(false);
            controlledVehicle = v;
            SetActive(false);
            v.SetDriver(this);
        }

        public void OnVehicleExit(Vehicle v, Vector3 exitPos)
        {
            controlledVehicle = null;
            cc.enabled = false;
            transform.position = exitPos;
            cc.enabled = true;
            _hv = Vector3.zero;
            _vy = 0f;
            yaw = v.transform.eulerAngles.y;
            SetActive(true);
            if (cam != null) cam.enabled = true;
            _promptTimer = 0f;
        }

        // ==================== Бой ====================
        public bool StartAttack()
        {
            if (!active || controlledVehicle != null || seatedOn != null || rig == null) return false;
            if (attackActive && attackTimer > 0.16f) { _queued = true; return false; }
            if (_comboReset <= 0f) _comboIndex = 0;
            int idx = _comboIndex % ComboKinds.Length;
            string kind = ComboKinds[idx];
            if (!rig.PlayAttack(kind)) return false;
            _comboIndex = (idx + 1) % ComboKinds.Length;
            attackActive = true;
            attackKind = kind;
            attackTotal = CharacterRig.AttackLen[kind];
            attackTimer = attackTotal;
            _comboReset = attackTotal + COMBO_WINDOW;
            _hitDone = false;
            _queued = false;
            float faceYaw = yaw;
            var tgt = NearestAttackTarget(ATTACK_SNAP_RANGE, yaw, 150f);
            if (tgt != null)
            {
                Vector3 tp = tgt.transform.position;
                faceYaw = Mathf.Atan2(tp.x - transform.position.x, tp.z - transform.position.z) * Mathf.Rad2Deg;
            }
            rig.transform.rotation = Quaternion.Euler(0f, faceYaw, 0f);
            return true;
        }

        public void CancelAttack()
        {
            attackActive = false;
            attackKind = "";
            attackTimer = 0f;
            _hitDone = false;
            _queued = false;
        }

        private void UpdateCombat(float dt)
        {
            if (_comboReset > 0f)
            {
                _comboReset -= dt;
                if (_comboReset <= 0f) _comboIndex = 0;
            }
            if (!attackActive) return;
            attackTimer -= dt;
            float elapsed = attackTotal - attackTimer;
            if (!_hitDone && elapsed >= attackTotal * ATTACK_HIT_FRAC)
            {
                _hitDone = true;
                DoHit();
            }
            if (attackTimer <= 0f)
            {
                attackActive = false;
                attackKind = "";
                if (_queued && !rig.koActive)
                {
                    _queued = false;
                    StartAttack();
                }
            }
        }

        private NpcWalker NearestAttackTarget(float maxRange, float facingYaw, float arcDeg)
        {
            NpcWalker best = null;
            float bestD = maxRange;
            Vector3 origin = transform.position;
            Vector3 fdir = Quaternion.Euler(0f, facingYaw, 0f) * Vector3.forward;
            if (game.npcs == null) return null;
            foreach (var n in game.npcs)
            {
                if (n == null || n.koActive) continue;
                Vector3 tp = n.transform.position;
                Vector3 to = new Vector3(tp.x - origin.x, 0f, tp.z - origin.z);
                float d = to.magnitude;
                if (d > maxRange || Mathf.Abs(tp.y - origin.y) > 1.8f) continue;
                if (d > 0.75f && Vector3.Angle(fdir, to / d) > arcDeg) continue;
                if (d < bestD) { bestD = d; best = n; }
            }
            return best;
        }

        private void DoHit()
        {
            string kind = attackKind;
            float facing = rig.transform.eulerAngles.y;
            float arc = kind == "punch_hook" ? 92f : ATTACK_ARC_DEG;
            float reach = ATTACK_REACH + (kind == "punch_hook" ? 0.15f : 0f);
            var tgt = NearestAttackTarget(reach, facing, arc);
            if (tgt == null)
            {
                Sfx.Play3D("punch_whoosh", transform.position + Vector3.up * 1.25f, -9f, Random.Range(0.92f, 1.12f), 16f);
                return;
            }
            Vector3 tp = tgt.transform.position;
            Vector3 dir = new Vector3(tp.x - transform.position.x, 0f, tp.z - transform.position.z);
            if (dir.magnitude < 0.05f) dir = Quaternion.Euler(0f, facing, 0f) * Vector3.forward;
            dir.Normalize();
            float dmg = ComboDamage[System.Array.IndexOf(ComboKinds, kind)];
            if (dmg <= 0f) dmg = 15f;
            bool landed = tgt.TakeHit(dmg, dir, kind, transform.position);
            if (landed)
            {
                float p = Random.Range(0.93f, 1.08f) * (kind == "punch_hook" ? 0.95f : 1f);
                Sfx.Play3D("punch_hit", transform.position + Vector3.up * 1.3f, -1.5f, p, 26f);
            }
        }

        // ==================== Камера ====================
        private void LateUpdate()
        {
            if (game == null || !game.gameStarted) return;
            if (cam == null) return;
            if (!active || controlledVehicle != null) return;
            if (UseManualCam)
            {
                cam.transform.position = ManualCamPos;
                cam.transform.rotation = ManualCamRot;
                return;
            }
            UpdateCamera(Time.deltaTime, false);
        }

        public void UpdateCamera(float dt, bool instant)
        {
            if (cam == null) return;
            Vector3 pivot = transform.position + new Vector3(0f, 1.48f, 0f);
            Quaternion rot = Quaternion.Euler(pitch, yaw, 0f);
            Vector3 back = -(rot * Vector3.forward);
            float want = zoom;
            RaycastHit[] hits = Physics.SphereCastAll(pivot, 0.22f, back, want, ~0, QueryTriggerInteraction.Ignore);
            float allowed = want;
            foreach (var h in hits)
            {
                if (h.collider == null) continue;
                if (h.collider == cc) continue;
                if (h.collider.transform.IsChildOf(transform)) continue;
                if (h.distance < allowed) allowed = h.distance;
            }
            allowed = Mathf.Max(0.5f, allowed - 0.05f);
            _camDist = instant ? allowed : Mathf.Lerp(_camDist, allowed, Mathf.Clamp01(dt * 14f));
            Vector3 camPos = pivot + back * _camDist;
            cam.transform.position = camPos;
            cam.transform.rotation = rot;
            bool showRig = _camDist > 1.05f;
            if (rig != null && rig.gameObject.activeSelf && rig.smr != null)
            {
                if (rig.smr.enabled != showRig) rig.smr.enabled = showRig;
                if (rig.nameLabel != null)
                {
                    var nr = rig.nameLabel.GetComponent<Renderer>();
                    if (nr != null && nr.enabled != showRig) nr.enabled = showRig;
                }
            }
        }
    }
}
