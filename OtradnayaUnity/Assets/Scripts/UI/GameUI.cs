using UnityEngine;

namespace Otradnaya
{
    /// <summary>Интерфейс: выбор героя, загрузка, HUD, миникарта, большая карта, пауза и настройки (IMGUI).</summary>
    public class GameUI : MonoBehaviour
    {
        public GameRoot game;
        public MapRenderer map = new MapRenderer();
        public bool bigMapOpen = false;

        private Texture2D _panelTex, _panelDarkTex, _btnTex, _btnHoverTex, _btnActiveTex, _goldTex, _greenTex, _redTex, _barBgTex;
        private GUIStyle _label, _labelSmall, _labelMed, _labelBig, _labelTitle, _labelGold, _labelShadow, _btn, _btnGold, _btnSmall, _btnBig, _sliderLabel;
        private float _mapTimer;
        private float _fpsAcc;
        private int _fpsFrames;
        private float _fps;
        private string _toast = "";
        private float _toastT = 0f;
        private float _uiScale = 1f;
        private bool _stylesReady;
        private float _selectScroll = 0f;

        public bool ModalOpen => bigMapOpen || game == null || game.Phase != GameRoot.GamePhase.Playing || (game.player == null) || _settingsOpen;

        private bool _settingsOpen;
        private bool _pauseSettings;

        public void Init()
        {
            map.Init();
            _panelTex = MakeTex(new Color(0.055f, 0.075f, 0.085f, 0.82f));
            _panelDarkTex = MakeTex(new Color(0.045f, 0.06f, 0.07f, 0.94f));
            _btnTex = MakeTex(new Color(0.13f, 0.17f, 0.20f, 0.95f));
            _btnHoverTex = MakeTex(new Color(0.19f, 0.25f, 0.29f, 0.98f));
            _btnActiveTex = MakeTex(new Color(0.26f, 0.32f, 0.36f, 1f));
            _goldTex = MakeTex(new Color(0.91f, 0.74f, 0.36f, 1f));
            _greenTex = MakeTex(new Color(0.35f, 0.66f, 0.42f, 1f));
            _redTex = MakeTex(new Color(0.72f, 0.28f, 0.24f, 1f));
            _barBgTex = MakeTex(new Color(0.12f, 0.15f, 0.18f, 1f));
            _stylesReady = false;
        }

        private static Texture2D MakeTex(Color c)
        {
            var t = new Texture2D(1, 1, TextureFormat.RGBA32, false);
            t.SetPixel(0, 0, c);
            t.Apply();
            return t;
        }

        private void EnsureStyles()
        {
            if (_stylesReady) return;
            _stylesReady = true;
            var font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            _label = new GUIStyle();
            _label.font = font; _label.fontSize = 22; _label.normal.textColor = new Color(0.93f, 0.91f, 0.85f); _label.wordWrap = false;
            _labelSmall = new GUIStyle(_label); _labelSmall.fontSize = 16; _labelSmall.normal.textColor = new Color(0.78f, 0.80f, 0.80f); _labelSmall.wordWrap = true;
            _labelMed = new GUIStyle(_label); _labelMed.fontSize = 26; _labelMed.wordWrap = true;
            _labelBig = new GUIStyle(_label); _labelBig.fontSize = 44; _labelBig.fontStyle = FontStyle.Bold; _labelBig.alignment = TextAnchor.MiddleCenter;
            _labelTitle = new GUIStyle(_label); _labelTitle.fontSize = 68; _labelTitle.fontStyle = FontStyle.Bold; _labelTitle.alignment = TextAnchor.MiddleCenter; _labelTitle.normal.textColor = new Color(1.0f, 0.86f, 0.5f);
            _labelGold = new GUIStyle(_label); _labelGold.fontSize = 20; _labelGold.fontStyle = FontStyle.Bold; _labelGold.normal.textColor = new Color(0.96f, 0.78f, 0.4f);
            _labelShadow = new GUIStyle(_label); _labelShadow.fontSize = 26; _labelShadow.alignment = TextAnchor.MiddleCenter; _labelShadow.wordWrap = true;
            _labelShadow.normal.textColor = new Color(1f, 0.96f, 0.84f);
            _sliderLabel = new GUIStyle(_label); _sliderLabel.fontSize = 20;

            _btn = MakeBtnStyle(_btnTex, _btnHoverTex, _btnActiveTex, 22, new Color(0.93f, 0.91f, 0.85f));
            _btnGold = MakeBtnStyle(_goldTex, MakeTex(new Color(1f, 0.86f, 0.55f, 1f)), MakeTex(new Color(0.8f, 0.62f, 0.28f, 1f)), 26, new Color(0.07f, 0.08f, 0.09f));
            _btnSmall = MakeBtnStyle(_btnTex, _btnHoverTex, _btnActiveTex, 18, new Color(0.9f, 0.9f, 0.86f));
            _btnBig = MakeBtnStyle(_goldTex, MakeTex(new Color(1f, 0.86f, 0.55f, 1f)), MakeTex(new Color(0.8f, 0.62f, 0.28f, 1f)), 30, new Color(0.07f, 0.08f, 0.09f));
            _btnBig.fontStyle = FontStyle.Bold;
        }

        private static GUIStyle MakeBtnStyle(Texture2D normal, Texture2D hover, Texture2D active, int fontSize, Color textColor)
        {
            var st = new GUIStyle();
            st.normal.background = normal;
            st.hover.background = hover;
            st.active.background = active;
            st.focused.background = normal;
            st.normal.textColor = textColor;
            st.hover.textColor = textColor;
            st.active.textColor = textColor;
            st.focused.textColor = textColor;
            st.fontSize = fontSize;
            st.alignment = TextAnchor.MiddleCenter;
            st.wordWrap = true;
            st.padding = new RectOffset(10, 10, 6, 6);
            return st;
        }

        public void Toast(string msg)
        {
            _toast = msg;
            _toastT = 3.2f;
        }

        public void ToggleBigMap()
        {
            bigMapOpen = !bigMapOpen;
            if (bigMapOpen && game != null && game.info != null)
            {
                map.RenderBigMap(game.info);
            }
        }

        private void Update()
        {
            _fpsAcc += Time.unscaledDeltaTime;
            _fpsFrames++;
            if (_fpsAcc >= 0.5f)
            {
                _fps = _fpsFrames / _fpsAcc;
                _fpsAcc = 0f;
                _fpsFrames = 0;
            }
            if (_toastT > 0f) _toastT -= Time.unscaledDeltaTime;
            if (game == null || game.info == null) return;
            mapInitIfNeeded();
            _mapTimer -= Time.unscaledDeltaTime;
            if (_mapTimer <= 0f && game.gameStarted && game.player != null)
            {
                _mapTimer = 0.12f;
                Vector3 focus;
                float yaw;
                if (game.player.controlledVehicle != null)
                {
                    focus = game.player.controlledVehicle.transform.position;
                    yaw = game.player.controlledVehicle.transform.eulerAngles.y;
                }
                else
                {
                    focus = game.player.transform.position;
                    yaw = game.player.yaw;
                }
                if (!bigMapOpen) map.RenderMinimap(game.info, focus, yaw);
            }
        }

        private bool _mapInited;
        private void mapInitIfNeeded()
        {
            if (_mapInited) return;
            _mapInited = true;
            if (map.Minimap == null) map.Init();
        }

        private void OnGUI()
        {
            if (game == null) return;
            EnsureStyles();
            _uiScale = Mathf.Max(0.55f, Screen.height / 1080f);
            GUI.matrix = Matrix4x4.Scale(new Vector3(_uiScale, _uiScale, 1f));
            float W = Screen.width / _uiScale;
            float H = 1080f;
            switch (game.Phase)
            {
                case GameRoot.GamePhase.Select:
                    DrawSelect(W, H);
                    break;
                case GameRoot.GamePhase.Loading:
                    DrawLoading(W, H);
                    break;
                case GameRoot.GamePhase.Playing:
                case GameRoot.GamePhase.Pause:
                    DrawHud(W, H);
                    if (bigMapOpen) DrawBigMap(W, H);
                    if (game.Phase == GameRoot.GamePhase.Pause) DrawPause(W, H);
                    break;
            }
        }

        private void DrawRect(Rect r, Color c)
        {
            Color old = GUI.color;
            GUI.color = c;
            GUI.DrawTexture(r, Texture2D.whiteTexture);
            GUI.color = old;
        }

        // ==================== Выбор героя ====================
        private void DrawSelect(float W, float H)
        {
            DrawRect(new Rect(0, 0, W, H), new Color(0.045f, 0.06f, 0.07f, 1f));
            // декоративная полоса-градиент сверху
            DrawRect(new Rect(0, 0, W, 6), new Color(0.91f, 0.74f, 0.36f, 1f));
            GUI.Label(new Rect(0, 44, W, 90), "ОТРАДНАЯ — ЦЕНТР", _labelTitle);
            var sub = new GUIStyle(_label); sub.fontSize = 22; sub.alignment = TextAnchor.MiddleCenter; sub.normal.textColor = new Color(0.86f, 0.80f, 0.66f);
            GUI.Label(new Rect(0, 138, W, 32), "станица Отрадная · Краснодарский край · прогулка по реальным улицам", sub);
            var selHint = new GUIStyle(_labelGold);
            selHint.alignment = TextAnchor.MiddleCenter;
            GUI.Label(new Rect(0, 172, W, 26), "Выберите героя", selHint);

            var heroes = new[]
            {
                CharacterData.Get("igor"), CharacterData.Get("eldar"), CharacterData.Get("pgf"), CharacterData.Get("dima"),
                CharacterData.Get("spartak"), CharacterData.Get("narych"), CharacterData.Get("nikita")
            };
            int cols = 4;
            float cardW = 400f, cardH = 210f, gap = 22f;
            float totalW = cols * cardW + (cols - 1) * gap;
            float x0 = (W - totalW) * 0.5f;
            float y0 = 222f;
            for (int i = 0; i < heroes.Length; i++)
            {
                var hd = heroes[i];
                if (hd == null) continue;
                int row = i / cols, col = i % cols;
                if (row == 1 && heroes.Length % cols != 0)
                {
                    // центрируем второй ряд
                }
                float cx = x0 + col * (cardW + gap);
                float cy = y0 + row * (cardH + gap);
                bool sel = game.selectedHero == hd.character_id;
                Color bg = sel ? new Color(0.25f, 0.21f, 0.14f, 0.98f) : new Color(0.09f, 0.11f, 0.13f, 0.96f);
                DrawRect(new Rect(cx, cy, cardW, cardH), bg);
                if (sel) DrawRect(new Rect(cx, cy, cardW, 4), new Color(0.91f, 0.74f, 0.36f, 1f));
                DrawRect(new Rect(cx, cy + cardH - 3, cardW, 3), sel ? new Color(0.91f, 0.74f, 0.36f, 1f) : new Color(0.2f, 0.24f, 0.27f, 1f));
                // цветной образец одежды
                Color tc = hd.top_color;
                DrawRect(new Rect(cx + 20, cy + 20, 72, 72), new Color(Mathf.Clamp01(tc.r + 0.15f), Mathf.Clamp01(tc.g + 0.15f), Mathf.Clamp01(tc.b + 0.15f), 1f));
                var nm = new GUIStyle(_label); nm.fontSize = 30; nm.fontStyle = FontStyle.Bold; nm.normal.textColor = sel ? new Color(1f, 0.86f, 0.5f) : new Color(0.94f, 0.92f, 0.86f);
                GUI.Label(new Rect(cx + 110, cy + 18, cardW - 130, 40), hd.display_name, nm);
                var st = new GUIStyle(_labelSmall); st.fontSize = 18; st.wordWrap = true; st.normal.textColor = new Color(0.80f, 0.80f, 0.76f);
                GUI.Label(new Rect(cx + 110, cy + 60, cardW - 126, 132), hd.subtitle, st);
                if (GUI.Button(new Rect(cx, cy, cardW, cardH), GUIContent.none, GUIStyle.none))
                {
                    game.selectedHero = hd.character_id;
                    Sfx.Play2D("ui_click", -6f);
                }
            }
            // кнопка старта
            float btnW = 460f, btnH = 84f;
            if (GUI.Button(new Rect((W - btnW) * 0.5f, H - 190f, btnW, btnH), "НАЧАТЬ ИГРУ", _btnBig))
            {
                Sfx.Play2D("ui_confirm", -4f);
                game.StartGame(game.selectedHero);
            }
            var hint = new GUIStyle(_labelSmall); hint.alignment = TextAnchor.MiddleCenter; hint.fontSize = 18; hint.wordWrap = false;
            hint.normal.textColor = new Color(0.72f, 0.75f, 0.76f);
            GUI.Label(new Rect(0, H - 96, W, 26), "WASD — ходьба · Shift — бег · Space — прыжок · ЛКМ — удар · E — действие · F — сесть в машину · 1–9 — эмоции", hint);
            GUI.Label(new Rect(0, H - 66, W, 26), "M — карта мира · C — камера в машине · H — сигнал · L — фары · R — дождь · T — скорость времени · Esc — пауза", hint);
            GUI.Label(new Rect(0, H - 34, W, 22), "MultiTool · Unity-порт оригинала на Godot 4.8", new GUIStyle(hint) { fontSize = 15 });
        }

        // ==================== Загрузка ====================
        private void DrawLoading(float W, float H)
        {
            DrawRect(new Rect(0, 0, W, H), new Color(0.045f, 0.06f, 0.07f, 1f));
            DrawRect(new Rect(0, 0, W, 6), new Color(0.91f, 0.74f, 0.36f, 1f));
            GUI.Label(new Rect(0, H * 0.5f - 150, W, 80), "ОТРАДНАЯ — ЦЕНТР", _labelTitle);
            var sub = new GUIStyle(_label); sub.fontSize = 20; sub.alignment = TextAnchor.MiddleCenter; sub.normal.textColor = new Color(0.91f, 0.74f, 0.36f);
            GUI.Label(new Rect(0, H * 0.5f - 78, W, 30), "ЗАГРУЗКА СТАНИЦЫ · КРАСНОДАРСКИЙ КРАЙ", sub);
            float bw = 720f, bh = 14f;
            float bx = (W - bw) * 0.5f, by = H * 0.5f - 10f;
            DrawRect(new Rect(bx, by, bw, bh), new Color(0.12f, 0.15f, 0.18f, 1f));
            DrawRect(new Rect(bx, by, bw * Mathf.Clamp01(game.loadingProgress), bh), new Color(0.91f, 0.74f, 0.36f, 1f));
            var lb = new GUIStyle(_label); lb.fontSize = 20; lb.alignment = TextAnchor.MiddleCenter; lb.normal.textColor = new Color(0.78f, 0.80f, 0.80f);
            GUI.Label(new Rect(0, by + 28, W, 30), game.loadingText, lb);
        }

        // ==================== HUD ====================
        private void DrawHud(float W, float H)
        {
            if (game.player == null || game.env == null) return;
            var p = game.player;
            Vector3 focusPos = p.transform.position;
            float yaw = p.yaw;
            string prompt = p.promptText;
            Vehicle cv = p.controlledVehicle;
            if (cv != null)
            {
                focusPos = cv.transform.position;
                yaw = cv.transform.eulerAngles.y;
                prompt = "[F] Выйти · C — камера · Space — ручник · H — сигнал · L — фары";
            }
            // ---- левый верх: локация/время ----
            DrawRect(new Rect(22, 18, 430, 102), new Color(0.045f, 0.06f, 0.07f, 0.72f));
            DrawRect(new Rect(22, 18, 4, 102), new Color(0.91f, 0.74f, 0.36f, 1f));
            GUI.Label(new Rect(38, 22, 410, 34), game.currentLocation, _labelMed);
            string clock = game.env.GetClockText();
            string state = game.env.raining ? " · дождь" : "";
            var st = new GUIStyle(_labelSmall); st.fontSize = 19; st.normal.textColor = new Color(0.86f, 0.84f, 0.78f);
            GUI.Label(new Rect(38, 60, 410, 26), "Время " + clock + " (" + game.env.GetSpeedLabel() + ")" + state + (game.env.IsNight() ? " · ночь" : " · день"), st);
            GUI.Label(new Rect(38, 88, 410, 24), "FPS " + Mathf.RoundToInt(_fps) + " · объектов: " + game.worldLoader.meshNodeCount + " · NPC: " + game.npcs.Count + " · толпа: " + (game.crowd != null ? game.crowd.totalCount : 0), new GUIStyle(st) { fontSize = 15, normal = { textColor = new Color(0.62f, 0.66f, 0.68f) } });

            // ---- правый верх: миникарта ----
            float ms = 256f;
            float mx = W - ms - 26f, my = 20f;
            DrawRect(new Rect(mx - 6, my - 6, ms + 12, ms + 12), new Color(0.045f, 0.06f, 0.07f, 0.85f));
            if (map.Minimap != null) GUI.DrawTexture(new Rect(mx, my, ms, ms), map.Minimap, ScaleMode.StretchToFill);
            var ml = new GUIStyle(_labelSmall); ml.fontSize = 17; ml.alignment = TextAnchor.MiddleCenter; ml.wordWrap = false;
            GUI.Label(new Rect(mx - 10, my + ms + 8, ms + 20, 24), game.currentLocation + " · M — карта мира", new GUIStyle(ml) { normal = { textColor = new Color(0.9f, 0.88f, 0.8f) } });
            // золотая рамка
            DrawRect(new Rect(mx - 6, my - 6, ms + 12, 2), new Color(0.91f, 0.74f, 0.36f, 0.9f));
            DrawRect(new Rect(mx - 6, my + ms + 4, ms + 12, 2), new Color(0.91f, 0.74f, 0.36f, 0.9f));

            // ---- тост ----
            if (_toastT > 0f && _toast != "")
            {
                float tw = 760f;
                DrawRect(new Rect((W - tw) * 0.5f, 26, tw, 46), new Color(0.06f, 0.08f, 0.09f, 0.86f));
                DrawRect(new Rect((W - tw) * 0.5f, 26, tw, 3), new Color(0.91f, 0.74f, 0.36f, 1f));
                var ts = new GUIStyle(_label); ts.alignment = TextAnchor.MiddleCenter; ts.fontSize = 22;
                ts.normal.textColor = new Color(1f, 0.93f, 0.78f);
                GUI.Label(new Rect((W - tw) * 0.5f, 32, tw, 34), _toast, ts);
            }

            // ---- подсказка действия снизу ----
            if (!bigMapOpen && !string.IsNullOrEmpty(prompt))
            {
                var ps = new GUIStyle(_labelShadow); ps.fontSize = 26;
                Vector2 sz = ps.CalcSize(new GUIContent(prompt));
                float pw = Mathf.Min(W - 80f, Mathf.Max(320f, sz.x + 44f));
                float ph = Mathf.Max(54f, sz.y + 22f);
                float px = (W - pw) * 0.5f, py = H - 164f;
                DrawRect(new Rect(px, py, pw, ph), new Color(0.045f, 0.06f, 0.07f, 0.72f));
                DrawRect(new Rect(px, py, pw, 2), new Color(0.91f, 0.74f, 0.36f, 0.9f));
                GUI.Label(new Rect(px + 14, py + 10, pw - 28, ph - 16), prompt, ps);
            }

            // ---- спидометр ----
            if (cv != null)
            {
                float sw = 300f, sh = 130f;
                float sx = W - sw - 26f, sy = H - sh - 30f;
                DrawRect(new Rect(sx, sy, sw, sh), new Color(0.045f, 0.06f, 0.07f, 0.82f));
                DrawRect(new Rect(sx, sy, 4, sh), new Color(0.91f, 0.74f, 0.36f, 1f));
                GUI.Label(new Rect(sx + 18, sy + 6, sw - 30, 66), Mathf.RoundToInt(cv.SpeedKmh) + " км/ч", new GUIStyle(_labelBig) { alignment = TextAnchor.MiddleLeft, fontSize = 46, normal = { textColor = new Color(1f, 0.93f, 0.74f) } });
                GUI.Label(new Rect(sx + 18, sy + 74, sw - 30, 28), "передача " + cv.GetGearText() + " · максимум " + Mathf.RoundToInt(cv.topSpeedKmh) + " км/ч", new GUIStyle(st) { fontSize = 18 });
                GUI.Label(new Rect(sx + 18, sy + 100, sw - 30, 26), cv.lightsOn ? "фары: вкл" : "фары: выкл", new GUIStyle(st) { fontSize = 17, normal = { textColor = cv.lightsOn ? new Color(1f, 0.86f, 0.5f) : new Color(0.6f, 0.63f, 0.66f) } });
            }

            // ---- подсказки управления ----
            var hst = new GUIStyle(_labelSmall); hst.fontSize = 15; hst.wordWrap = false;
            hst.normal.textColor = new Color(0.72f, 0.74f, 0.72f, 0.85f);
            string controls = cv == null
                ? "WASD — ходьба · Shift — бег · Space — прыжок · ЛКМ — удар · E — дверь/кольцо · F — машина\n1–9 — эмоции · T — время · R — дождь · M — карта · Esc — пауза"
                : "W/S — газ/тормоз · A/D — руль · Space — ручник · F — выйти · C — камера · H — сигнал · L — фары · M — карта · Esc — пауза";
            GUI.Label(new Rect(26, H - 62, 900, 50), controls, hst);
        }

        // ==================== Пауза и настройки ====================
        private void DrawPause(float W, float H)
        {
            DrawRect(new Rect(0, 0, W, H), new Color(0.02f, 0.03f, 0.04f, 0.72f));
            float pw = 640f, ph = 720f;
            float px = (W - pw) * 0.5f, py = (H - ph) * 0.5f;
            DrawRect(new Rect(px, py, pw, ph), new Color(0.06f, 0.08f, 0.095f, 0.97f));
            DrawRect(new Rect(px, py, pw, 4), new Color(0.91f, 0.74f, 0.36f, 1f));
            GUI.Label(new Rect(px, py + 18, pw, 64), "ПАУЗА", _labelBig);
            float y = py + 104f;
            if (GUI.Button(new Rect(px + 110, y, pw - 220, 62), "ПРОДОЛЖИТЬ", _btnGold))
            {
                game.Resume();
            }
            y += 78f;
            GUI.Label(new Rect(px + 60, y, 520, 28), "Настройки", _labelGold);
            y += 36f;
            // FOV
            GUI.Label(new Rect(px + 60, y, 300, 26), "Угол обзора: " + Mathf.RoundToInt(Settings.Fov) + "°", _sliderLabel);
            Settings.Fov = GUI.HorizontalSlider(new Rect(px + 60, y + 30, pw - 120, 20), Settings.Fov, 55f, 90f);
            GUI.Label(new Rect(px + 60, y + 18, 40, 20), "55", _labelSmall);
            GUI.Label(new Rect(px + pw - 104, y + 18, 44, 20), "90", _labelSmall);
            y += 72f;
            // Sens
            GUI.Label(new Rect(px + 60, y, 460, 26), "Чувствительность мыши: " + Settings.MouseSens.ToString("F2"), _sliderLabel);
            Settings.MouseSens = GUI.HorizontalSlider(new Rect(px + 60, y + 30, pw - 120, 20), Settings.MouseSens, 0.3f, 2.5f);
            y += 72f;
            // Volume
            GUI.Label(new Rect(px + 60, y, 460, 26), "Громкость: " + Mathf.RoundToInt(Settings.Volume * 100f) + "%", _sliderLabel);
            Settings.Volume = GUI.HorizontalSlider(new Rect(px + 60, y + 30, pw - 120, 20), Settings.Volume, 0f, 1f);
            AudioListener.volume = Mathf.Clamp01(Settings.Volume);
            y += 72f;
            bool inv = GUI.Toggle(new Rect(px + 60, y, 320, 28), Settings.InvertY, " Инвертировать ось Y", _sliderLabel);
            if (inv != Settings.InvertY) Settings.InvertY = inv;
            y += 50f;
            if (GUI.Button(new Rect(px + 60, y, 250, 52), "В МЕНЮ", _btn)) game.ReturnToMenu();
            if (GUI.Button(new Rect(px + pw - 310, y, 250, 52), "ВЫЙТИ ИЗ ИГРЫ", _btn))
            {
                Settings.Save();
                Application.Quit();
            }
            var hint = new GUIStyle(_labelSmall); hint.fontSize = 16; hint.alignment = TextAnchor.MiddleCenter; hint.wordWrap = false;
            GUI.Label(new Rect(px, py + ph - 70, pw, 24), "Отрадная — Центр · Unity " + Application.unityVersion, hint);
            GUI.Label(new Rect(px, py + ph - 44, pw, 24), "Настройки сохраняются автоматически", hint);
        }

        // ==================== Большая карта ====================
        private void DrawBigMap(float W, float H)
        {
            DrawRect(new Rect(0, 0, W, H), new Color(0.02f, 0.03f, 0.04f, 0.86f));
            GUI.Label(new Rect(0, 18, W, 56), "КАРТА ОТРАДНОЙ", new GUIStyle(_labelBig) { fontSize = 38, normal = { textColor = new Color(1f, 0.86f, 0.5f) } });
            float size = Mathf.Min(H - 160f, W * 0.7f);
            float mx = (W - size) * 0.5f, my = 84f;
            DrawRect(new Rect(mx - 6, my - 6, size + 12, size + 12), new Color(0.91f, 0.74f, 0.36f, 0.9f));
            if (map.BigMap != null) GUI.DrawTexture(new Rect(mx, my, size, size), map.BigMap, ScaleMode.StretchToFill);
            var info = game.info;
            if (info != null)
            {
                // подписи основных меток
                var ls = new GUIStyle(_label); ls.fontSize = 18; ls.fontStyle = FontStyle.Bold;
                foreach (var m in info.markers)
                {
                    if (m.minSpan > 0f) continue;
                    if (!m.major && m.label != "Фонтан" && m.label != "Мемориал") continue;
                    Vector2 uv = map.BigMapUV(info, m.pos.x, m.pos.y);
                    float px2 = mx + uv.x * size, py2 = my + uv.y * size;
                    Color mc = m.color;
                    DrawRect(new Rect(px2 - 4, py2 - 4, 8, 8), mc);
                    var st = new GUIStyle(ls); st.normal.textColor = new Color(1f, 0.96f, 0.86f);
                    var sh = new GUIStyle(ls); sh.normal.textColor = new Color(0f, 0f, 0f, 0.85f);
                    GUI.Label(new Rect(px2 + 9, py2 - 9, 260, 22), m.label, sh);
                    GUI.Label(new Rect(px2 + 8, py2 - 10, 260, 22), m.label, st);
                }
                // игрок
                Vector3 pp = game.player != null ? game.player.transform.position : Vector3.zero;
                Vector2 puv = map.BigMapUV(info, pp.x, pp.z);
                float ppx = mx + puv.x * size, ppy = my + puv.y * size;
                DrawRect(new Rect(ppx - 7, ppy - 7, 14, 14), new Color(1f, 0.86f, 0.3f, 1f));
                DrawRect(new Rect(ppx - 3, ppy - 3, 6, 6), new Color(0.1f, 0.08f, 0.02f, 1f));
                GUI.Label(new Rect(ppx + 10, ppy - 20, 200, 24), "Вы здесь", new GUIStyle(_labelGold) { fontSize = 18 });
            }
            var hint = new GUIStyle(_labelSmall); hint.alignment = TextAnchor.MiddleCenter; hint.fontSize = 19; hint.wordWrap = false;
            hint.normal.textColor = new Color(0.86f, 0.84f, 0.78f);
            GUI.Label(new Rect(0, H - 46, W, 28), "M или Esc — закрыть карту", hint);
        }
    }
}
