using System.Collections.Generic;
using UnityEngine;

namespace Otradnaya
{
    /// <summary>Автомобиль: парковка/езда (аркадная физика на Rigidbody), фары, сигнал, камера, звук.</summary>
    public class Vehicle : MonoBehaviour
    {
        public string title = "Лада Гранта";
        public string modelName = "granta";
        public bool accessible = true;
        public bool isRio;
        public float topSpeedKmh = 120f;
        public bool lightsOn;
        public PlayerController driver;
        public int vehicleIndex;
        public float carLen = 4.21f;
        public float carWidth = 1.68f;
        public float wheelRadius = 0.305f;
        public float wheelBase = 2.55f;

        private CarModelBuilder.CarParts _parts;
        private Rigidbody _rb;
        private Transform[] _wheels;
        private Material _headMat;
        private Material _tailMat;
        private Light[] _headLights;
        private AudioSource _engineSrc;
        private AudioSource _tireSrc;
        private float _yaw;
        private float _steerAngle;
        private float _wheelRoll;
        private float _hornCd;
        private float _doorCd;
        private float _speedKmh;
        private int _camMode;
        private Camera _cam;
        public bool testDrive;
        public float testThrottle;
        public float testSteer;
        public bool testHandbrake;
        public string debugInfo = "";
        private int _fixedCalls;

        public float SpeedKmh => _speedKmh;
        public Rigidbody Body => _rb;

        public void Setup(WorldInfo info, int index)
        {
            vehicleIndex = index;
            Dictionary<string, object> spot = info.parkedSpots[index];
            title = Json.S(spot, "name", "Лада Гранта");
            modelName = Json.S(spot, "model", "granta");
            accessible = Json.B(spot, "accessible", false);
            isRio = modelName == "rio";
            topSpeedKmh = isRio ? 200f : (modelName == "van" ? 110f : 125f);
            int colorIdx = Mathf.Clamp(Json.I(spot, "color", 0), 0, CarModelBuilder.Colors.Length - 1);
            if (isRio && colorIdx == 0) colorIdx = 2; // серебристый Kia Rio
            Color col = CarModelBuilder.Colors[colorIdx];
            name = "Vehicle_" + title + "_" + index;

            _rb = gameObject.AddComponent<Rigidbody>();
            _rb.mass = 1120f;
            _rb.drag = 0.02f;
            _rb.angularDrag = 3f;
            _rb.useGravity = true;
            _rb.interpolation = RigidbodyInterpolation.Interpolate;
            _rb.collisionDetectionMode = CollisionDetectionMode.ContinuousDynamic;
            _rb.constraints = RigidbodyConstraints.FreezeRotationX | RigidbodyConstraints.FreezeRotationZ;
            _rb.isKinematic = true;
            var bc = gameObject.AddComponent<BoxCollider>();
            bc.center = new Vector3(0f, 0.70f, 0f);
            bc.size = new Vector3(1.68f, 1.15f, 4.2f);
            // нулевое трение о землю: иначе трение покоя PhysX гасит ручное задание скорости (аркадная физika)
            var carPhys = new PhysicsMaterial("CarPhys");
            carPhys.dynamicFriction = 0f;
            carPhys.staticFriction = 0f;
            carPhys.frictionCombine = PhysicsMaterialCombine.Minimum;
            carPhys.bounciness = 0.05f;
            bc.material = carPhys;

            _parts = CarModelBuilder.Build(transform, modelName, col);
            _wheels = _parts.wheels;
            _headMat = _parts.headMat;
            _tailMat = _parts.tailMat;
            carLen = _parts.length; carWidth = _parts.width; wheelRadius = _parts.wheelRadius; wheelBase = _parts.wheelBase;
            bc.size = new Vector3(carWidth, 1.15f, carLen);
            _rb.centerOfMass = new Vector3(0f, 0.32f, 0f);

            // фары-прожекторы
            _headLights = new Light[2];
            for (int i = 0; i < 2; i++)
            {
                var lgo = new GameObject("HeadSpot_" + i);
                lgo.transform.SetParent(transform, false);
                lgo.transform.localPosition = new Vector3((i == 0 ? -1f : 1f) * carWidth * 0.31f, 0.78f, carLen * 0.5f);
                lgo.transform.localRotation = Quaternion.Euler(4f, 0f, 0f);
                var l = lgo.AddComponent<Light>();
                l.type = LightType.Spot;
                l.range = 32f;
                l.spotAngle = 55f;
                l.intensity = 3.4f;
                l.color = new Color(1f, 0.93f, 0.78f);
                l.shadows = LightShadows.None;
                l.enabled = false;
                _headLights[i] = l;
            }
            // звук
            _engineSrc = Sfx.Loop3D("car_engine_loop", transform, -22f, 3f, 32f);
            _tireSrc = Sfx.Loop3D("tire_loop", transform, -40f, 2f, 20f);

            float x = Json.F(spot, "x");
            float z = Json.F(spot, "z");
            float yaw = Json.F(spot, "yaw", 0f);
            _yaw = yaw * Mathf.Rad2Deg + 180f;
            transform.position = new Vector3(x, 0.05f, z);
            transform.rotation = Quaternion.Euler(0f, _yaw, 0f);
        }

        public void ResetTo(Vector3 pos, float yawDeg)
        {
            _yaw = yawDeg;
            transform.position = pos;
            transform.rotation = Quaternion.Euler(0f, yawDeg, 0f);
            if (_rb != null)
            {
                _rb.position = pos;
                _rb.rotation = Quaternion.Euler(0f, yawDeg, 0f);
                _rb.velocity = Vector3.zero;
                _rb.angularVelocity = Vector3.zero;
                if (!_rb.isKinematic) _rb.WakeUp();
            }
        }

        public void SetDriver(PlayerController p)
        {
            driver = p;
            _cam = p.cam;
            _yaw = transform.eulerAngles.y;
            _rb.isKinematic = false;
            _rb.WakeUp();
            _rb.velocity = Vector3.zero;
            _rb.angularVelocity = Vector3.zero;
            _camMode = 0;
            _doorCd = 0.4f;
            if (_cam != null)
            {
                _cam.enabled = true;
                SnapCamera();
            }
            if (_engineSrc != null) { _engineSrc.volume = Sfx.DbToLinear(-16f); if (!_engineSrc.isPlaying) _engineSrc.Play(); }
            if (p.cam != null) p.cam.fieldOfView = Mathf.Clamp(Settings.Fov, 55f, 90f) + 4f;
            Sfx.Play3D("car_door", transform.position, -4f, 1f, 20f);
            if (GameRoot.Instance != null && GameRoot.Instance.ui != null)
                GameRoot.Instance.ui.Toast("За рулём: " + title + " · F — выйти, C — камера, Space — ручник, H — сигнал, L — фары");
        }

        public void ExitVehicle()
        {
            if (driver == null) return;
            Vector3 right = transform.right;
            Vector3 candidate = transform.position - right * (carWidth * 0.5f + 1.05f) + Vector3.up * 0.3f;
            float gy = 0.08f;
            RaycastHit hit;
            if (Physics.Raycast(candidate + Vector3.up * 4f, Vector3.down, out hit, 12f, ~0, QueryTriggerInteraction.Ignore))
                gy = hit.point.y + 0.08f;
            Vector3 exitPos = new Vector3(candidate.x, gy, candidate.z);
            _rb.velocity = Vector3.zero;
            _rb.angularVelocity = Vector3.zero;
            _rb.isKinematic = true;
            SetLights(false);
            if (_engineSrc != null) _engineSrc.Stop();
            if (_tireSrc != null) _tireSrc.Stop();
            var p = driver;
            driver = null;
            _cam = null;
            p.OnVehicleExit(this, exitPos);
            if (p.cam != null) p.cam.fieldOfView = Mathf.Clamp(Settings.Fov, 55f, 90f);
            Sfx.Play3D("car_door", transform.position, -5f, 0.95f, 20f);
        }

        private void SetLights(bool on)
        {
            lightsOn = on;
            if (_headMat != null) _headMat.SetFloat("_EmissionBoost", on ? 4.5f : 0f);
            if (_tailMat != null) _tailMat.SetFloat("_EmissionBoost", on ? 2.2f : 0f);
            if (_headLights != null)
            {
                foreach (var l in _headLights) if (l != null) l.enabled = on;
            }
        }

        private void Update()
        {
            if (driver == null)
            {
                // припаркованная машина: лёгкий холостой ход материалов не нужен
                return;
            }
            _doorCd -= Time.deltaTime;
            _hornCd -= Time.deltaTime;
            if (_doorCd <= 0f && Input.GetKeyDown(KeyCode.F)) { ExitVehicle(); return; }
            if (Input.GetKeyDown(KeyCode.L)) SetLights(!lightsOn);
            if (Input.GetKeyDown(KeyCode.H) && _hornCd <= 0f)
            {
                _hornCd = 0.6f;
                Sfx.Play3D("car_horn", transform.position + Vector3.up, -2f, 1f, 45f);
            }
            if (Input.GetKeyDown(KeyCode.C)) _camMode = 1 - _camMode;

            float sp = _speedKmh;
            if (_engineSrc != null)
            {
                float k = Mathf.Clamp01(Mathf.Abs(sp) / Mathf.Max(40f, topSpeedKmh));
                _engineSrc.pitch = 0.75f + 0.85f * k;
                _engineSrc.volume = Sfx.DbToLinear(-18f + 9f * k) * 0.7f;
            }
            if (_tireSrc != null)
            {
                float k = Mathf.Clamp01((Mathf.Abs(sp) - 5f) / 60f);
                _tireSrc.volume = Sfx.DbToLinear(-34f + 14f * k);
                _tireSrc.pitch = 0.8f + 0.6f * k;
            }
        }

        private void FixedUpdate()
        {
            if (driver == null)
            {
                _speedKmh = 0f;
                return;
            }
            float dt = Time.fixedDeltaTime;
            _rb.WakeUp();
            bool modal = GameRoot.Instance != null && GameRoot.Instance.ui != null && GameRoot.Instance.ui.ModalOpen;
            float throttle = 0f, steerIn = 0f;
            bool handbrake = false;
            if (!modal)
            {
                throttle = (Input.GetKey(KeyCode.W) || Input.GetKey(KeyCode.UpArrow) ? 1f : 0f) - (Input.GetKey(KeyCode.S) || Input.GetKey(KeyCode.DownArrow) ? 1f : 0f);
                steerIn = (Input.GetKey(KeyCode.D) || Input.GetKey(KeyCode.RightArrow) ? 1f : 0f) - (Input.GetKey(KeyCode.A) || Input.GetKey(KeyCode.LeftArrow) ? 1f : 0f);
                handbrake = Input.GetKey(KeyCode.Space);
            }
            if (testDrive)
            {
                throttle = testThrottle;
                steerIn = testSteer;
                handbrake = testHandbrake;
            }
            Vector3 vel = _rb.velocity;
            Vector3 fwd = transform.forward;
            Vector3 right = transform.right;
            float fwdSpeed = Vector3.Dot(vel, fwd);
            float maxFwd = topSpeedKmh / 3.6f;
            float maxRev = 5.5f;
            float accelMax = isRio ? 5.4f : 3.8f;
            float brakeDecel = isRio ? 15f : 12f;

            float steerTarget = steerIn * 0.52f / (1f + Mathf.Abs(fwdSpeed) * 0.045f);
            _steerAngle = Mathf.MoveTowards(_steerAngle, steerTarget, 3.2f * dt);

            float a = 0f;
            if (throttle > 0.1f)
            {
                if (fwdSpeed < -0.5f) a = brakeDecel;
                else a = accelMax * (1f - 0.72f * Mathf.Clamp01(fwdSpeed / maxFwd));
            }
            else if (throttle < -0.1f)
            {
                if (fwdSpeed > 0.5f) a = -brakeDecel;
                else if (fwdSpeed > -maxRev) a = -accelMax * 0.55f;
            }
            if (handbrake)
            {
                if (Mathf.Abs(fwdSpeed) > 0.25f) a -= Mathf.Sign(fwdSpeed) * brakeDecel * 0.9f;
                else fwdSpeed = 0f;
            }
            if (Mathf.Abs(throttle) < 0.1f && !handbrake)
            {
                // сопротивление качению и аэродинамика
                float drag = 0.9f + Mathf.Abs(fwdSpeed) * 0.28f;
                if (Mathf.Abs(fwdSpeed) > 0.05f) a -= Mathf.Sign(fwdSpeed) * drag;
                else fwdSpeed = 0f;
            }
            fwdSpeed += a * dt;
            fwdSpeed = Mathf.Clamp(fwdSpeed, -maxRev, maxFwd);
            if (Mathf.Abs(throttle) < 0.1f && Mathf.Abs(fwdSpeed) < 0.12f) fwdSpeed = 0f;

            // поворот (велосипедная модель)
            float yawRateDeg = Mathf.Sign(fwdSpeed) * steerIn * Mathf.Abs(fwdSpeed) * Mathf.Tan(Mathf.Abs(_steerAngle) > 0.001f ? _steerAngle : 0f) / Mathf.Max(1.8f, wheelBase) * Mathf.Rad2Deg;
            _yaw += yawRateDeg * dt;
            _rb.MoveRotation(Quaternion.Euler(0f, _yaw, 0f));

            // боковое сцепление
            Vector3 latVel = right * Vector3.Dot(vel, right);
            float grip = handbrake ? 1.8f : 8.5f;
            latVel = Vector3.Lerp(latVel, Vector3.zero, Mathf.Clamp01(grip * dt));
            Vector3 newVel = transform.forward * fwdSpeed + latVel;
            newVel.y = vel.y;
            _rb.velocity = newVel;

            _speedKmh = newVel.magnitude * 3.6f;
            _fixedCalls++;
            if (testDrive)
                debugInfo = string.Format("calls={0} thr={1} fwdSpeed={2:F2} a={3:F2} dt={4:F3} velBefore={5} newVel={6} rbVelAfterSet={7} dtScale={8:F2}",
                    _fixedCalls, throttle, fwdSpeed, a, dt, vel, newVel, _rb.velocity, Time.timeScale);
            // визуал колёс
            _wheelRoll += fwdSpeed * dt / Mathf.Max(0.1f, wheelRadius) * Mathf.Rad2Deg;
            if (_wheels != null)
            {
                for (int i = 0; i < _wheels.Length; i++)
                {
                    if (_wheels[i] == null) continue;
                    float steerDeg = i < 2 ? _steerAngle * Mathf.Rad2Deg : 0f;
                    _wheels[i].localRotation = Quaternion.Euler(_wheelRoll, steerDeg, 0f);
                }
            }
        }

        private void ComputeCamera(out Vector3 desired, out Quaternion rot)
        {
            Vector3 fwd = transform.forward;
            Vector3 target = transform.position;
            float dist = _camMode == 0 ? 6.6f : 4.4f;
            float height = _camMode == 0 ? 2.9f : 2.0f;
            desired = target - fwd * dist + Vector3.up * height;
            // препятствия за машиной
            RaycastHit hit;
            Vector3 lookFrom = target + Vector3.up * 1.3f;
            Vector3 dir = desired - lookFrom;
            float dl = dir.magnitude;
            if (dl > 0.1f && Physics.SphereCast(lookFrom, 0.28f, dir / dl, out hit, dl, ~0, QueryTriggerInteraction.Ignore))
            {
                if (hit.collider != null && hit.collider.gameObject != gameObject && !hit.collider.transform.IsChildOf(transform))
                {
                    desired = lookFrom + dir / dl * Mathf.Max(1.2f, hit.distance - 0.1f);
                }
            }
            Vector3 look = target + Vector3.up * 1.15f;
            rot = Quaternion.LookRotation(look - desired, Vector3.up);
        }

        private void SnapCamera()
        {
            Vector3 desired;
            Quaternion rot;
            ComputeCamera(out desired, out rot);
            _cam.transform.position = desired;
            _cam.transform.rotation = rot;
        }

        private void LateUpdate()
        {
            if (driver == null || _cam == null) return;
            Vector3 desired;
            Quaternion rot;
            ComputeCamera(out desired, out rot);
            float k = 1f - Mathf.Exp(-Time.deltaTime * 7f);
            _cam.transform.position = Vector3.Lerp(_cam.transform.position, desired, k);
            _cam.transform.rotation = Quaternion.Slerp(_cam.transform.rotation, rot, k);
        }

        public string GetGearText()
        {
            Vector3 fwd = transform.forward;
            float fwdSpeed = Vector3.Dot(_rb != null ? _rb.velocity : Vector3.zero, fwd);
            if (_speedKmh < 0.8f) return "N";
            return fwdSpeed < 0f ? "R" : "D";
        }
    }
}
