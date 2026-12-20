using UnityEngine;

namespace Otradnaya
{
    /// <summary>Метка-табличка в мире, поворачивающаяся к камере (аналог Label3D с billboard).</summary>
    public class WorldLabel : MonoBehaviour
    {
        public bool billboard;
        public bool billboardY;
        public bool noDepth;
        public bool cullBack;
        public Renderer rend;

        private void LateUpdate()
        {
            Camera cam = Camera.main;
            if (cam == null) return;
            if (!billboard)
            {
                // табличка на стене видна только с лицевой стороны (TextMesh рисуется с обеих)
                if (cullBack && rend != null)
                {
                    Vector3 toCam = cam.transform.position - transform.position;
                    bool front = Vector3.Dot(transform.forward, toCam) < 0f;
                    if (rend.enabled != front) rend.enabled = front;
                }
                return;
            }
            // TextMesh читается со стороны -Z: поворот камеры разворачивает лицевую сторону к ней
            if (billboardY)
            {
                float camYaw = cam.transform.eulerAngles.y;
                transform.rotation = Quaternion.Euler(0f, camYaw, 0f);
            }
            else
            {
                transform.rotation = cam.transform.rotation;
            }
        }
    }

    /// <summary>Дверь дома: створка крутится вокруг петли (аналог HouseDoor).</summary>
    public class Door : MonoBehaviour
    {
        public string title = "Дверь";
        public float swingAngle = -1.82f;
        public float duration = 0.55f;
        public bool isOpen;
        public Transform leaf;
        private float _target;
        private float _current;

        public string Prompt => (isOpen ? "[E] Закрыть: " : "[E] Открыть: ") + title;

        public void Toggle()
        {
            isOpen = !isOpen;
            _target = isOpen ? swingAngle : 0f;
            Sfx.Play3D(isOpen ? "door_open" : "door_close", transform.position, isOpen ? -5f : -4f, 1f, 28f);
        }

        public void Update()
        {
            if (leaf == null) return;
            _current = Mathf.MoveTowards(_current, _target, Mathf.Abs(swingAngle) / Mathf.Max(0.05f, duration) * Time.deltaTime);
            var e = leaf.localEulerAngles;
            e.y = _current * Mathf.Rad2Deg;
            leaf.localEulerAngles = e;
        }
    }

    /// <summary>Кольцо-качели: можно сесть (аналог RingSwing).</summary>
    public class RingSwing : MonoBehaviour
    {
        public float hangLen = 2.4f;
        public float facing = 0f;
        public bool occupied;
        public Transform pivot;
        public Transform ring;
        private float _angle;
        private float _vel;
        private float _phase;

        public void Setup(float hang, float face, Transform pivotT, Transform ringT, float phase)
        {
            hangLen = hang;
            facing = face;
            pivot = pivotT;
            ring = ringT;
            _phase = phase;
        }

        public void SwingKick(float amount)
        {
            _vel += amount;
        }

        private void Update()
        {
            if (pivot == null) return;
            float t = Time.time;
            float k = occupied ? 2.1f : 1.25f;
            float drive = occupied ? 0.10f : 0.035f;
            float w = occupied ? 1.15f : 0.80f;
            // как в Godot: ускорение = (-angle * k + sin(t*w + phase) * drive), демпфирование pow(0.5, delta)
            _vel += (-_angle * k + Mathf.Sin(t * w + _phase) * drive) * Time.deltaTime;
            _vel *= Mathf.Pow(0.5f, Time.deltaTime);
            _angle += _vel * Time.deltaTime;
            _angle = Mathf.Clamp(_angle, -0.34f, 0.34f);
            var e = pivot.localEulerAngles;
            e.x = _angle * Mathf.Rad2Deg;
            pivot.localEulerAngles = e;
        }

        public Vector3 SeatOrigin(float hs)
        {
            Vector3 w = transform.TransformPoint(new Vector3(0f, -hangLen - 0.42f + 0.04f, 0f));
            w.y -= 0.98f * hs;
            return w;
        }

        public float SeatYaw()
        {
            return transform.eulerAngles.y + facing * Mathf.Rad2Deg;
        }
    }

    /// <summary>Мерцание пламени Вечного огня.</summary>
    public class FlameFlicker : MonoBehaviour
    {
        public Light targetLight;
        public float baseIntensity = 2.5f;
        private float _seed;

        private void Start()
        {
            _seed = Random.value * 10f;
        }

        private void Update()
        {
            if (targetLight == null) return;
            float n = Mathf.PerlinNoise(Time.time * 7f + _seed, _seed) * 0.6f + Mathf.Sin(Time.time * 23f + _seed) * 0.15f;
            targetLight.intensity = baseIntensity * (0.7f + 0.5f * n);
        }
    }
}
