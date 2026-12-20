using UnityEngine;
using UnityEngine.Rendering;

namespace Otradnaya
{
    /// <summary>Небо, солнце/луна, туман, смена дня и ночи, дождь и фонари (порт EnvironmentController).</summary>
    public class EnvironmentController : MonoBehaviour
    {
        public static readonly float[] SPEEDS = { 1f, 4f, 16f, 0f };
        public const float DAY_MINUTES = 9f;

        public WorldLoader world;
        public float timeOfDay = 10.2f;
        public int speedIdx = 0;
        public bool raining = false;
        public Transform focusNode;

        public Light sun;
        public Light moon;
        public Material skyMat;
        private ParticleSystem _rain;
        private AudioSource _rainSound;
        private float _day = 1f;
        private float _night = 0f;
        private float _lampFactor = 0f;
        private float _lastLamp = -1f;
        private float _elev = 0.5f;
        private float _envAcc = 0f;
        private float _lastRainVol = -12f;

        public void Setup(WorldLoader w)
        {
            world = w;
            name = "Environment";
            var skyShader = Resources.Load<Shader>("Shaders/OtradnayaSky");
            skyMat = new Material(skyShader);
            skyMat.name = "OtradnayaSky";
            RenderSettings.skybox = skyMat;
            RenderSettings.ambientMode = AmbientMode.Flat;
            RenderSettings.ambientLight = new Color(0.55f, 0.62f, 0.68f);
            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.Exponential;
            RenderSettings.fogDensity = 0.0018f;
            RenderSettings.fogColor = new Color(0.72f, 0.82f, 0.90f);
            QualitySettings.shadowDistance = 230f;
            QualitySettings.pixelLightCount = 24;
            QualitySettings.shadows = ShadowQuality.All;

            var sunGo = new GameObject("Sun");
            sunGo.transform.SetParent(transform, false);
            sun = sunGo.AddComponent<Light>();
            sun.type = LightType.Directional;
            sun.shadows = LightShadows.Soft;
            sun.shadowStrength = 0.82f;
            sun.shadowBias = 0.04f;
            sun.shadowNormalBias = 0.6f;
            sun.intensity = 1.3f;
            RenderSettings.sun = sun;

            var moonGo = new GameObject("Moon");
            moonGo.transform.SetParent(transform, false);
            moon = moonGo.AddComponent<Light>();
            moon.type = LightType.Directional;
            moon.color = new Color(0.55f, 0.66f, 0.95f);
            moon.intensity = 0f;
            moon.shadows = LightShadows.None;
            moonGo.transform.rotation = Quaternion.LookRotation(new Vector3(-110f, -260f, 90f).normalized, Vector3.up);

            BuildRain();
            ApplyTime(true);
        }

        private void BuildRain()
        {
            var go = new GameObject("Rain");
            go.transform.SetParent(transform, false);
            _rain = go.AddComponent<ParticleSystem>();
            var main = _rain.main;
            main.loop = true;
            main.startLifetime = 0.9f;
            main.startSpeed = new ParticleSystem.MinMaxCurve(25f, 34f);
            main.startSize = new ParticleSystem.MinMaxCurve(0.03f, 0.05f);
            main.startColor = new Color(0.78f, 0.86f, 0.95f, 0.42f);
            main.gravityModifier = 0.15f;
            main.maxParticles = 1600;
            main.simulationSpace = ParticleSystemSimulationSpace.World;
            main.startRotation3D = true;
            main.startRotationX = 0f;
            main.startRotationY = 0f;
            main.startRotationZ = 0f;
            var em = _rain.emission;
            em.enabled = false;
            em.rateOverTime = 1500f;
            var shape = _rain.shape;
            shape.shapeType = ParticleSystemShapeType.Box;
            shape.scale = new Vector3(52f, 2f, 52f);
            shape.position = new Vector3(0f, 11f, 0f);
            shape.rotation = new Vector3(90f - 7f, 0f, 0f);
            var pr = go.GetComponent<ParticleSystemRenderer>();
            pr.sharedMaterial = MatLib.Unlit(new Color(0.78f, 0.86f, 0.95f, 0.42f));
            pr.renderMode = ParticleSystemRenderMode.Stretch;
            pr.lengthScale = 8f;
            pr.velocityScale = 0.06f;
            pr.shadowCastingMode = ShadowCastingMode.Off;
            _rainSound = Sfx.Loop2D("rain_loop", -12f, false);
        }

        public void ToggleRain()
        {
            raining = !raining;
            var em = _rain.emission;
            em.enabled = raining;
            if (raining && !_rain.isPlaying) _rain.Play();
            if (!raining) _rain.Clear();
            if (_rainSound != null)
            {
                if (raining) { if (!_rainSound.isPlaying) _rainSound.Play(); }
                else _rainSound.Stop();
            }
            ApplyTime(true);
        }

        public void CycleSpeed()
        {
            speedIdx = (speedIdx + 1) % SPEEDS.Length;
        }

        public string GetSpeedLabel()
        {
            float s = SPEEDS[speedIdx];
            if (s <= 0f) return "время: пауза";
            if (s >= 15f) return "время: ×16";
            if (s >= 3f) return "время: ×4";
            return "время: ×1";
        }

        public string GetClockText()
        {
            int total = ((int)Mathf.Floor(timeOfDay * 60f)) % 1440;
            if (total < 0) total += 1440;
            return (total / 60).ToString("00") + ":" + (total % 60).ToString("00");
        }

        public bool IsNight()
        {
            return _night > 0.55f || _lampFactor > 0.5f;
        }

        public void SetTime(float hours)
        {
            timeOfDay = Mathf.Repeat(hours, 24f);
            ApplyTime(true);
        }

        private void Update()
        {
            float s = SPEEDS[speedIdx];
            if (s > 0f)
            {
                timeOfDay = Mathf.Repeat(timeOfDay + Time.deltaTime * s * 24f / (DAY_MINUTES * 60f), 24f);
                _envAcc += Time.deltaTime;
                if (_envAcc >= 0.08f || s >= 16f)
                {
                    _envAcc = 0f;
                    ApplyTime(false);
                }
            }
            if (raining && _rain != null)
            {
                Vector3 fc = focusNode != null ? focusNode.position : Vector3.zero;
                _rain.transform.position = fc + new Vector3(0f, 0f, 0f);
                // звук дождя: чуть громче при приближении к игроку в машине не нужно — постоянный фон
                if (_rainSound != null && _rainSound.isPlaying)
                {
                    _lastRainVol = Mathf.Lerp(_lastRainVol, -12f, Time.deltaTime * 2f);
                    _rainSound.volume = Sfx.DbToLinear(_lastRainVol);
                }
            }
        }

        public void ApplyTime(bool forceLamps = false)
        {
            float phi = (timeOfDay - 6f) / 12f * Mathf.PI;
            Vector3 dir = new Vector3(Mathf.Cos(phi), Mathf.Sin(phi) * 0.98f, 0.42f + 0.12f * Mathf.Sin(phi)).normalized;
            _elev = dir.y;
            float d = Mathf.SmoothStep(0f, 1f, Mathf.InverseLerp(-0.06f, 0.22f, _elev));
            _day = d;
            _night = 1f - d;
            float dusk = Mathf.Clamp01(1f - Mathf.Abs(_elev) / 0.26f);
            float rainF = raining ? 1f : 0f;

            Color sunCol = Color.Lerp(new Color(1f, 0.96f, 0.90f), new Color(1f, 0.60f, 0.33f), dusk);
            if (_elev > 0.01f)
            {
                sun.enabled = true;
                sun.transform.rotation = Quaternion.LookRotation(-dir, Vector3.up);
                sun.color = sunCol;
                sun.intensity = Mathf.Max(_elev, 0f) * 1.42f * Mathf.Lerp(1f, 0.48f, rainF) + 0.03f;
            }
            else
            {
                sun.enabled = false;
            }
            moon.enabled = _night > 0.05f;
            moon.intensity = _night * 0.28f * Mathf.Lerp(1f, 0.55f, rainF);

            Color top = Color.Lerp(new Color(0.012f, 0.022f, 0.06f), new Color(0.16f, 0.38f, 0.78f), d);
            Color hor = Color.Lerp(new Color(0.035f, 0.05f, 0.10f), new Color(0.72f, 0.83f, 0.93f), d);
            hor = Color.Lerp(hor, new Color(0.98f, 0.55f, 0.34f), dusk * 0.55f * Mathf.Max(d, 0.15f));
            Color gbot = Color.Lerp(new Color(0.035f, 0.045f, 0.04f), new Color(0.20f, 0.24f, 0.18f), d);
            if (raining)
            {
                top = Color.Lerp(top, new Color(0.27f, 0.31f, 0.37f), 0.62f);
                hor = Color.Lerp(hor, new Color(0.50f, 0.53f, 0.56f), 0.55f);
                gbot = Color.Lerp(gbot, new Color(0.24f, 0.26f, 0.24f), 0.5f);
            }
            skyMat.SetColor("_Top", top);
            skyMat.SetColor("_Horizon", hor);
            skyMat.SetColor("_Bottom", gbot);
            skyMat.SetVector("_SunDir", dir);
            skyMat.SetColor("_SunColor", sunCol);
            skyMat.SetFloat("_SunGlow", Mathf.Lerp(0.25f, 1f, d) * Mathf.Lerp(1f, 0.25f, rainF));

            float ambEnergy = Mathf.Lerp(0.44f, 1.0f, d) * Mathf.Lerp(1.0f, 0.80f, rainF);
            Color amb = Color.Lerp(hor, top, 0.28f) * ambEnergy;
            amb.a = 1f;
            RenderSettings.ambientLight = amb;

            Color fogDay = new Color(0.72f, 0.82f, 0.90f);
            Color fogNight = new Color(0.022f, 0.035f, 0.065f);
            Color fog = Color.Lerp(fogNight, fogDay, d);
            fog = Color.Lerp(fog, new Color(0.98f, 0.64f, 0.44f), dusk * 0.32f);
            if (raining) fog = Color.Lerp(fog, new Color(0.48f, 0.51f, 0.54f), 0.5f);
            RenderSettings.fogColor = fog;
            RenderSettings.fogDensity = raining ? 0.0042f : Mathf.Lerp(0.0014f, 0.0018f, d) + dusk * 0.0006f;

            float lampF = Mathf.Clamp01((0.12f - _elev) / 0.14f);
            _lampFactor = lampF;
            if (forceLamps || Mathf.Abs(lampF - _lastLamp) > 0.004f)
            {
                _lastLamp = lampF;
                if (world != null)
                {
                    foreach (var le in world.lamps)
                    {
                        if (le.light == null) continue;
                        le.light.enabled = lampF > 0.01f;
                        le.light.intensity = le.baseEnergy * lampF * 1.7f;
                    }
                }
                MatLib.SetNight(lampF, forceLamps);
            }
        }
    }
}
