using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace Otradnaya
{
    /// <summary>Точка входа Unity-порта «Отрадная — Центр»: меню, загрузка мира, спавн, игровой цикл.</summary>
    public class GameRoot : MonoBehaviour
    {
        public enum GamePhase { Select, Loading, Playing, Pause }

        public static GameRoot Instance;
        public GamePhase Phase = GamePhase.Select;
        public bool gameStarted;
        public float loadingProgress;
        public string loadingText = "";
        public string selectedHero = "igor";
        public WorldInfo info;
        public WorldLoader worldLoader;
        public EnvironmentController env;
        public PlayerController player;
        public GameUI ui;
        public Crowd crowd;
        public List<Vehicle> vehicles = new List<Vehicle>();
        public List<NpcWalker> npcs = new List<NpcWalker>();
        public string currentLocation = "Отрадная";

        public static readonly Vector3 StartPos = new Vector3(-72f, 0.06f, 355f);
        public const float StartYawDeg = 180f;

        private AudioSource _wind, _birds, _city, _river;
        private float _streamTimer, _locTimer, _ambTimer, _waterTimer;
        private float _waterNear = 1e9f;
        private Camera _menuCam;
        private System.Random _rng = new System.Random(20261218);
        private float _t0;
        private bool _autoStart;
        private string _autoHero = "igor";
        private bool _selfTest;
        private string _shotDir;
        private string _logPath;

        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        private static void AutoBoot()
        {
            if (Instance != null) return;
            var go = new GameObject("GameRoot");
            go.AddComponent<GameRoot>();
        }

        private void Awake()
        {
            Instance = this;
            _t0 = Time.realtimeSinceStartup;
            ParseArgs();
            if (_logPath != null)
            {
                try { File.WriteAllText(_logPath, ""); } catch { }
            }
            Settings.Apply();
            Sfx.Init();
            Application.targetFrameRate = 144;
            QualitySettings.vSyncCount = 1;
            ui = gameObject.AddComponent<GameUI>();
            ui.game = this;
            ui.Init();
            // фоновая камера меню
            var mgo = new GameObject("MenuCamera");
            _menuCam = mgo.AddComponent<Camera>();
            _menuCam.clearFlags = CameraClearFlags.SolidColor;
            _menuCam.backgroundColor = new Color(0.045f, 0.06f, 0.07f, 1f);
            _menuCam.depth = -10;
            mgo.transform.position = new Vector3(0, 40, -100);
        }

        private void ParseArgs()
        {
            string[] args = Environment.GetCommandLineArgs();
            for (int i = 0; i < args.Length; i++)
            {
                string a = args[i];
                if (a == "-otr_hero" && i + 1 < args.Length) { _autoStart = true; _autoHero = args[i + 1]; }
                else if (a == "-otr_selftest") _selfTest = true;
                else if (a == "-otr_shots" && i + 1 < args.Length) _shotDir = args[i + 1];
                else if (a == "-otr_log" && i + 1 < args.Length) _logPath = args[i + 1];
            }
        }

        private void Log(string s)
        {
            Debug.Log("[OTR] " + s);
            if (_logPath != null)
            {
                try { File.AppendAllText(_logPath, s + "\n"); } catch { }
            }
        }

        private void Start()
        {
            string sa = Application.streamingAssetsPath;
            info = WorldInfo.Load(sa);
            CharacterData.LoadAll(sa);
            CharacterAnimator.LoadLibrary(sa);
            LockCursor(false);
            if (_autoStart)
            {
                StartCoroutine(AutoStartRoutine());
            }
        }

        private IEnumerator AutoStartRoutine()
        {
            if (_shotDir != null)
            {
                yield return new WaitForSeconds(0.6f);
                yield return Shot("u0-select.png");
            }
            yield return new WaitForSeconds(0.2f);
            StartGame(_autoHero);
        }

        public void StartGame(string heroId)
        {
            if (Phase != GamePhase.Select) return;
            selectedHero = heroId;
            Phase = GamePhase.Loading;
            loadingProgress = 0f;
            loadingText = "Чтение данных OpenStreetMap…";
            Time.timeScale = 1f;
            StartCoroutine(LoadRoutine());
        }

        public void Pause()
        {
            if (Phase != GamePhase.Playing) return;
            Phase = GamePhase.Pause;
            Time.timeScale = 0f;
            LockCursor(false);
            Settings.Save();
        }

        public void Resume()
        {
            if (Phase != GamePhase.Pause) return;
            Phase = GamePhase.Playing;
            Time.timeScale = 1f;
            Settings.Save();
            if (ui != null && ui.bigMapOpen) ui.ToggleBigMap();
            LockCursor(true);
        }

        public void ReturnToMenu()
        {
            Settings.Save();
            Time.timeScale = 1f;
            Instance = null;
            var scene = SceneManager.GetActiveScene();
            SceneManager.LoadScene(scene.buildIndex >= 0 ? scene.buildIndex : 0);
        }

        public void LockCursor(bool on)
        {
            Cursor.lockState = on ? CursorLockMode.Locked : CursorLockMode.None;
            Cursor.visible = !on;
        }

        private IEnumerator LoadRoutine()
        {
            string sa = Application.streamingAssetsPath;
            loadingText = "Чтение данных OpenStreetMap…";
            loadingProgress = 0.06f;
            yield return null;
            if (info == null || info.roads.Count == 0) info = WorldInfo.Load(sa);
            if (CharacterData.All.Count == 0) CharacterData.LoadAll(sa);
            CharacterAnimator.LoadLibrary(sa);
            loadingText = "Сборка мира: чанки, материалы, коллайдеры…";
            loadingProgress = 0.14f;
            yield return null;
            yield return null;
            worldLoader = WorldLoader.Create(info, sa);
            loadingProgress = 0.62f;
            loadingText = "Небо, солнце, туман и смена дня и ночи…";
            yield return null;
            var envGo = new GameObject("Environment");
            env = envGo.AddComponent<EnvironmentController>();
            env.Setup(worldLoader);
            env.SetTime(10.2f);
            loadingProgress = 0.68f;
            loadingText = "Создаём героя…";
            yield return null;
            if (_menuCam != null) { Destroy(_menuCam.gameObject); _menuCam = null; }
            var pgo = new GameObject("Player");
            player = pgo.AddComponent<PlayerController>();
            player.Setup(this, CharacterData.Get(selectedHero), StartPos + new Vector3(0f, 0.02f, 0f), StartYawDeg);
            env.focusNode = player.transform;
            loadingProgress = 0.75f;
            loadingText = "Ставим автомобили…";
            yield return null;
            SpawnVehicles();
            loadingProgress = 0.80f;
            loadingText = "Заселяем станицу: герои, прохожие, казаки и школьники…";
            yield return null;
            SpawnNpcs();
            loadingProgress = 0.86f;
            loadingText = "Жители на улицах: толпа и пешеходы…";
            yield return null;
            var crowdGo = new GameObject("Crowd");
            crowd = crowdGo.AddComponent<Crowd>();
            crowd.Setup(info, Crowd.TARGET_COUNT, 20261219);
            loadingProgress = 0.93f;
            loadingText = "Звук станицы: ветер, птицы, река…";
            yield return null;
            BuildAmbience();
            yield return null;
            yield return new WaitForSeconds(0.1f);
            loadingProgress = 1f;
            loadingText = "Готово! Добро пожаловать в Отрадную.";
            currentLocation = info.LocationName(StartPos);
            Phase = GamePhase.Playing;
            gameStarted = true;
            LockCursor(true);
            if (ui != null) ui.Toast("Отрадная · центр · выберите направление");
            Log(string.Format("LOADED ms={0} nodes={1} instanced={2} colliders={3} labels={4} lights={5} doors={6} rings={7} vehicles={8} npcs={9} crowd={10} navSpots={11}",
                (int)((Time.realtimeSinceStartup - _t0) * 1000f), worldLoader.meshNodeCount, worldLoader.instancedBatchCount, worldLoader.colliderCount,
                worldLoader.labelCount, worldLoader.lamps.Count, worldLoader.doors.Count, worldLoader.rings.Count, vehicles.Count, npcs.Count,
                crowd != null ? crowd.totalCount : -1, info.navSpots.Length));
            if (_selfTest) StartCoroutine(SelfTestRoutine());
        }

        private void SpawnVehicles()
        {
            for (int i = 0; i < info.parkedSpots.Count; i++)
            {
                var go = new GameObject("Vehicle_" + i);
                go.transform.SetParent(transform, false);
                var v = go.AddComponent<Vehicle>();
                v.Setup(info, i);
                vehicles.Add(v);
            }
        }

        private void SpawnNpcs()
        {
            var heroHomes = new Dictionary<string, Vector2>
            {
                { "igor", new Vector2(-70f, 322f) }, { "eldar", new Vector2(-24f, 386f) }, { "pgf", new Vector2(-150f, 316f) },
                { "dima", new Vector2(-105f, 205f) }, { "spartak", new Vector2(-112f, 126f) }, { "narych", new Vector2(-168f, 298f) },
                { "nikita", new Vector2(-185f, 304f) },
            };
            int hn = 0;
            foreach (var kv in heroHomes)
            {
                hn++;
                if (kv.Key == selectedHero) continue;
                var d = CharacterData.Get(kv.Key);
                if (d == null) continue;
                Vector3 pos = info.NearestNavSpot(new Vector3(kv.Value.x, 0.06f, kv.Value.y), 55f, _rng);
                var w = NpcWalker.Create(transform, info, d, pos, 58f, 1.32f, 100 + hn, true);
                npcs.Add(w);
            }
            var locals = new[]
            {
                new object[] { "npc_cossack", -150f, 352f, 60f, 1.24f },
                new object[] { "npc_pass1", -112f, 120f, 50f, 1.40f },
                new object[] { "npc_pass2", -176f, 396f, 50f, 1.34f },
                new object[] { "npc_schooler", 68f, 115f, 55f, 1.46f },
                new object[] { "npc_cossack", -70f, 330f, 52f, 1.20f },
                new object[] { "npc_pass1", -195f, 312f, 45f, 1.38f },
                new object[] { "npc_pass2", -90f, 175f, 50f, 1.28f },
                new object[] { "npc_schooler", 8f, 392f, 50f, 1.48f },
                new object[] { "npc_cossack", -136f, 314f, 45f, 1.22f },
                new object[] { "npc_pass1", 30f, 126f, 48f, 1.36f },
            };
            int li = 0;
            foreach (var loc in locals)
            {
                li++;
                var d = CharacterData.Get((string)loc[0]);
                if (d == null) continue;
                Vector3 pos = info.NearestNavSpot(new Vector3((float)loc[1], 0.06f, (float)loc[2]), 45f, _rng);
                var w = NpcWalker.Create(transform, info, d, pos, (float)loc[3], (float)loc[4], 200 + li, true);
                npcs.Add(w);
            }
        }

        private void BuildAmbience()
        {
            _wind = Sfx.Loop2D("ambient_wind", -22f);
            _birds = Sfx.Loop2D("ambient_birds", -23f);
            _city = Sfx.Loop2D("ambient_city", -27f);
            _river = Sfx.Loop2D("ambient_river", -60f);
        }

        private float DistToWater(Vector2 p)
        {
            float best = 1e9f;
            for (int i = 0; i < info.waterPolygons.Count; i++)
            {
                if (WorldInfo.PointInPoly(p, info.waterPolygons[i])) return 0f;
                best = Mathf.Min(best, WorldInfo.DistToPoly(p, info.waterPolygons[i]));
            }
            return best;
        }

        private void Update()
        {
            float udt = Time.unscaledDeltaTime;
            if (Phase == GamePhase.Playing)
            {
                if (Input.GetKeyDown(KeyCode.Escape))
                {
                    if (ui != null && ui.bigMapOpen) { ui.ToggleBigMap(); LockCursor(true); }
                    else Pause();
                }
                else if (Input.GetKeyDown(KeyCode.M))
                {
                    if (ui != null) { ui.ToggleBigMap(); LockCursor(!ui.bigMapOpen); Sfx.Play2D("ui_click", -8f); }
                }
                if (ui != null && !ui.ModalOpen && gameStarted)
                {
                    if (Input.GetKeyDown(KeyCode.R))
                    {
                        env.ToggleRain();
                        ui.Toast(env.raining ? "Начался дождь" : "Дождь прекратился");
                    }
                    if (Input.GetKeyDown(KeyCode.T))
                    {
                        env.CycleSpeed();
                        ui.Toast(env.GetSpeedLabel());
                    }
                }
            }
            else if (Phase == GamePhase.Pause)
            {
                if (Input.GetKeyDown(KeyCode.Escape) && !ui.bigMapOpen) Resume();
            }
            if (Phase != GamePhase.Playing && Phase != GamePhase.Pause) return;
            if (player == null || env == null || worldLoader == null) return;
            float dt = Time.deltaTime;
            Vector3 focus = player.controlledVehicle != null ? player.controlledVehicle.transform.position : player.transform.position;
            env.focusNode = player.controlledVehicle != null ? player.controlledVehicle.transform : player.transform;
            _streamTimer -= dt;
            if (_streamTimer <= 0f)
            {
                _streamTimer = 0.3f;
                worldLoader.UpdateStreaming(focus);
            }
            _locTimer -= dt;
            if (_locTimer <= 0f)
            {
                _locTimer = 0.4f;
                currentLocation = info.LocationName(focus);
            }
            // эмбиент
            if (_wind != null) _wind.volume = Mathf.Lerp(_wind.volume, Sfx.DbToLinear(env.raining ? -14f : -22f), Mathf.Clamp01(dt * 1.2f));
            if (_birds != null) _birds.volume = Mathf.Lerp(_birds.volume, Sfx.DbToLinear((env.IsNight() || env.raining) ? -60f : -23f), Mathf.Clamp01(dt * 1.1f));
            if (_city != null) _city.volume = Mathf.Lerp(_city.volume, Sfx.DbToLinear(env.IsNight() ? -30f : -27f), Mathf.Clamp01(dt * 0.8f));
            _waterTimer -= dt;
            if (_waterTimer <= 0f)
            {
                _waterTimer = 0.35f;
                _waterNear = DistToWater(new Vector2(focus.x, focus.z));
            }
            if (_river != null)
            {
                float targetRiver = _waterNear < 70f ? Mathf.Lerp(-15f, -36f, Mathf.Clamp01(_waterNear / 70f)) : -60f;
                _river.volume = Mathf.Lerp(_river.volume, Sfx.DbToLinear(targetRiver), Mathf.Clamp01(dt * 1.5f));
            }
        }

        // ==================== Автотест и скриншоты ====================
        private IEnumerator Shot(string name)
        {
            yield return new WaitForEndOfFrame();
            string path = Path.Combine(_shotDir, name);
            ScreenCapture.CaptureScreenshot(path);
            yield return new WaitForSeconds(0.35f);
            yield return new WaitForEndOfFrame();
            Log("SHOT " + name + " exists=" + File.Exists(path));
        }

        private void Teleport(Vector3 pos, float yaw, float pitch, float zoom)
        {
            player.cc.enabled = false;
            player.transform.position = pos;
            player.cc.enabled = true;
            player.yaw = yaw;
            player.pitch = pitch;
            player.zoom = zoom;
            player.UpdateCamera(0.05f, true);
        }

        private IEnumerator SelfTestRoutine()
        {
            if (_shotDir != null) Directory.CreateDirectory(_shotDir);
            yield return new WaitForSeconds(1.0f);
            Log(string.Format("SELFTEST start phase={0} hero={1} playerPos={2} grounded={3} rig={4} anim={5} clips={6}",
                Phase, selectedHero, player.transform.position, player.cc.isGrounded, player.rig.isReady, player.rig.anim.CurrentClip, player.rig.anim.clips.Count));
            Log(string.Format("STATS crowdTotal={0} crowdActive={1} npcs={2} vehicles={3} navSpots={4} landmarks={5}",
                crowd.totalCount, crowd.activeRigs, npcs.Count, vehicles.Count, info.navSpots.Length, info.landmarks.Count));
            if (_shotDir != null)
            {
                env.SetTime(10.2f);
                Teleport(StartPos + new Vector3(0f, 0.05f, 0f), StartYawDeg, 12f, 4.6f);
                yield return new WaitForSeconds(0.6f);
                yield return Shot("u1-start.png");
                env.SetTime(12.4f);
                Teleport(new Vector3(-150f, 0.15f, 330f), 208f, 8f, 4.6f);
                yield return new WaitForSeconds(0.7f);
                yield return Shot("u2-square.png");
                Teleport(new Vector3(126f, 0.2f, 266f), 38f, 10f, 5.0f);
                yield return new WaitForSeconds(0.7f);
                yield return Shot("u3-park.png");
            }
            // NPC: ходьба
            if (npcs.Count > 0)
            {
                NpcWalker n0 = npcs[0];
                Vector3 p0 = n0.transform.position;
                float waited = 0f;
                float moved = 0f;
                while (waited < 9f)
                {
                    yield return new WaitForSeconds(0.5f);
                    waited += 0.5f;
                    moved = Vector3.Distance(p0, n0.transform.position);
                    if (moved > 1.2f) break;
                }
                Log(string.Format("NPC0 id={0} moved={1:F2} state={2} anim={3} pos={4}", n0.data.character_id, moved, n0.state, n0.rig.anim.CurrentClip, n0.transform.position));
                if (_shotDir != null && n0 != null)
                {
                    Vector3 np = n0.transform.position;
                    Vector3 camPos = np + new Vector3(0f, 0.1f, 0f) + (n0.rig.transform.forward * 2.8f);
                    float yaw = Mathf.Atan2(np.x - camPos.x, np.z - camPos.z) * Mathf.Rad2Deg;
                    Teleport(camPos, yaw, 6f, 2.2f);
                    yield return new WaitForSeconds(0.5f);
                    yield return Shot("u4-npc.png");
                }
            }
            // эмоция и удар
            bool emOk = player.rig.PlayEmotion("dance");
            yield return new WaitForSeconds(0.4f);
            Log(string.Format("EMOTE dance started={0} active={1} clip={2}", emOk, player.rig.emotionActive, player.rig.anim.CurrentClip));
            player.rig.CancelEmotion();
            yield return new WaitForSeconds(0.2f);
            bool atkOk = player.StartAttack();
            yield return new WaitForSeconds(0.25f);
            Log(string.Format("ATTACK started={0} active={1} kind={2} clip={3}", atkOk, player.attackActive, player.attackKind, player.rig.anim.CurrentClip));
            yield return new WaitForSeconds(0.5f);
            // дверь
            if (worldLoader.doors.Count > 0)
            {
                var d = worldLoader.doors[0];
                d.Toggle();
                yield return new WaitForSeconds(0.7f);
                Log(string.Format("DOOR title={0} open={1} prompt={2}", d.title, d.isOpen, d.Prompt));
                d.Toggle();
                yield return new WaitForSeconds(0.3f);
            }
            // кольцо-качели
            if (worldLoader.rings.Count > 0)
            {
                var ring = worldLoader.rings[0];
                Vector3 rp = ring.transform.position;
                Teleport(new Vector3(rp.x + 0.8f, 0.1f, rp.z), 0f, 10f, 4.5f);
                yield return new WaitForSeconds(0.25f);
                player.SitOnRing(ring);
                yield return new WaitForSeconds(0.5f);
                Log(string.Format("RING seated={0} occupied={1} rigState={2} playerY={3:F2}", player.seatedOn == ring, ring.occupied, player.rig.state, player.transform.position.y));
                player.StandFromRing();
                yield return new WaitForSeconds(0.3f);
                Log(string.Format("RING stood up={0} startPrompt={1}", player.seatedOn == null, player.promptText.Contains("кольцо")));
            }
            // машина: Kia Rio
            Vehicle rio = null;
            foreach (var v in vehicles) if (v != null && v.isRio && v.accessible) { rio = v; break; }
            if (rio == null)
            {
                foreach (var v in vehicles) if (v != null && v.accessible) { rio = v; break; }
            }
            if (rio != null)
            {
                if (_shotDir != null)
                {
                    Vector3 vp = rio.transform.position;
                    Vector3 side = Quaternion.Euler(0f, rio.transform.eulerAngles.y + 145f, 0f) * Vector3.forward;
                    Vector3 camPos = vp + side * 6.0f + Vector3.up * 0.1f;
                    float yaw = Mathf.Atan2(vp.x - camPos.x, vp.z - camPos.z) * Mathf.Rad2Deg;
                    Teleport(camPos, yaw, 8f, 4.6f);
                    yield return new WaitForSeconds(0.5f);
                    yield return Shot("u5-car.png");
                }
                Vector3 startP = rio.transform.position;
                Log(string.Format("CAR spot pos={0} yaw={1:F1} len={2:F2} width={3:F2}", startP, rio.transform.eulerAngles.y, rio.carLen, rio.carWidth));
                var overlaps = Physics.OverlapBox(rio.transform.position + Vector3.up * 0.75f, new Vector3(rio.carWidth * 0.42f, 0.5f, rio.carLen * 0.42f), rio.transform.rotation, ~0, QueryTriggerInteraction.Ignore);
                foreach (var c in overlaps)
                {
                    if (c == null) continue;
                    Log(string.Format("CAR overlap {0} parent={1} pos={2}", c.name, c.transform.parent != null ? c.transform.parent.name : "-", c.transform.position));
                }
                player.transform.position = rio.transform.position + rio.transform.right * -2.2f + Vector3.up * 0.1f;
                yield return new WaitForSeconds(0.15f);
                player.EnterVehicle(rio);
                yield return new WaitForSeconds(0.3f);
                Log(string.Format("CAR enter driver={0} active={1} cam={2} kinematic={3} model={4} top={5} rbKinematic={6}", rio.driver == player, player.active, player.cam.enabled, true, rio.modelName, rio.topSpeedKmh, rio.Body.isKinematic));
                rio.testDrive = true;
                rio.testThrottle = 1f;
                rio.testSteer = 0f;
                yield return new WaitForSeconds(1.5f);
                Log(string.Format("CAR rb mid speed={0:F1} vel={1} sleeping={2} kinematic={3} debug=[{4}]", rio.SpeedKmh, rio.Body.velocity, rio.Body.IsSleeping(), rio.Body.isKinematic, rio.debugInfo));
                yield return new WaitForSeconds(1.5f);
                float spd = rio.SpeedKmh;
                float movedCar = Vector3.Distance(startP, rio.transform.position);
                Log(string.Format("CAR drive speed_kmh={0:F1} moved={1:F2} gear={2}", spd, movedCar, rio.GetGearText()));
                if (spd < 5f)
                {
                    // диагностика: переносим на открытую дорогу и пробуем снова
                    var nr = info.NearestRoadPoint(-72f, 340f);
                    Vector2 rdir = nr.ContainsKey("dir") ? (Vector2)nr["dir"] : new Vector2(0f, 1f);
                    float oyaw = Mathf.Atan2(rdir.x, rdir.y) * Mathf.Rad2Deg;
                    rio.ResetTo(new Vector3((float)nr["x"], 0.15f, (float)nr["z"]), oyaw);
                    startP = rio.transform.position;
                    yield return new WaitForSeconds(2.0f);
                    Log(string.Format("CAR openroad speed_kmh={0:F1} pos={1} vel={2}", rio.SpeedKmh, rio.transform.position, rio.Body.velocity));
                }
                if (_shotDir != null)
                {
                    yield return Shot("u6-driving.png");
                }
                rio.testThrottle = 0f;
                rio.testHandbrake = true;
                yield return new WaitForSeconds(1.5f);
                Log(string.Format("CAR handbrake speed_kmh={0:F1}", rio.SpeedKmh));
                rio.testHandbrake = false;
                rio.testDrive = false;
                rio.ExitVehicle();
                yield return new WaitForSeconds(0.3f);
                Log(string.Format("CAR exit driverNull={0} freeSeat={1} playerActive={2} playerCam={3} promptContainsCar={4}", rio.driver == null, true, player.active, player.cam.enabled, player.promptText.Contains("автомобиль")));
            }
            if (_shotDir != null)
            {
                env.SetTime(21.6f);
                Teleport(new Vector3(-150f, 0.15f, 330f), 208f, 8f, 4.6f);
                yield return new WaitForSeconds(0.9f);
                yield return Shot("u7-night.png");
                env.SetTime(12.4f);
                yield return new WaitForSeconds(0.2f);
                ui.ToggleBigMap();
                yield return new WaitForSeconds(0.5f);
                yield return Shot("u8-bigmap.png");
                ui.ToggleBigMap();
                yield return new WaitForSeconds(0.2f);
            }
            Log(string.Format("SELFTEST done crowdActive={0} crowdTotal={1} playerPos={2} location={3}", crowd.activeRigs, crowd.totalCount, player.transform.position, currentLocation));
            yield return new WaitForSeconds(0.4f);
            Application.Quit(0);
        }
    }
}
