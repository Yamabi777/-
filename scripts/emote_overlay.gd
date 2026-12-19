class_name EmoteOverlay
extends Node
## Процедурные танцы и хореография поверх AnimationTree (56-костный скелет Rigify).
## Поддерживает 8 уникальных танцев, зацикливание, плавный вход/выход и работу по сети.

const X := Vector3.RIGHT   # ось X скелета: наклон вправо/влево (вперёд = +X)
const Y := Vector3.UP      # ось Y: поворот влево
const Z := Vector3.BACK    # ось Z: наклон вперёд/назад и подъём конечностей вперёд

const DANCE_META := {
	"vibe": {
		"title": "Тренд",
		"tag": "ВИРУСНЫЙ",
		"bpm": 118,
		"duration": 10.2,
		"loop": false,
		"accent": Color(1.0, 0.78, 0.28),
		"desc": "Марш с руками крестом, поворот на 360°, широкая стойка и «звезда».",
	},
	"dance_lezginka": {
		"title": "Лезгинка",
		"tag": "КАВКАЗ · КУБАНЬ",
		"bpm": 138,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.98, 0.36, 0.26),
		"desc": "Огненный южный танец: гордая осанка, взмахи крыльев, быстрый шаг и разворот.",
	},
	"dance_gopak": {
		"title": "Присядка",
		"tag": "КАЗАЧИЙ",
		"bpm": 132,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.96, 0.62, 0.22),
		"desc": "Кубанская удаль: глубокий присед, поочерёдные выбросы ног и руки крестом.",
	},
	"dance_shuffle": {
		"title": "Шаффл",
		"tag": "УЛИЧНЫЙ",
		"bpm": 128,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.28, 0.86, 0.96),
		"desc": "Быстрый электро-шаффл с резкой работой стоп и энергичными махами рук.",
	},
	"dance_hiphop": {
		"title": "Хип-хоп кач",
		"tag": "ГРУВ",
		"bpm": 96,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.68, 0.46, 0.98),
		"desc": "Плотный уличный кач: глубокий присед в бит, кивки головой и свайг плечами.",
	},
	"dance_disco": {
		"title": "Диско-рейв",
		"tag": "РЕТРО",
		"bpm": 120,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.96, 0.38, 0.78),
		"desc": "Легендарная диагональ в небо и вниз, кач бёдер и пружинистый шаг.",
	},
	"dance_robot": {
		"title": "Робот",
		"tag": "ЭЛЕКТРО",
		"bpm": 110,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.36, 0.94, 0.62),
		"desc": "Фиксации в духе стоп-моушн: углы 90°, резкие повороты корпуса и головы.",
	},
	"dance_wave": {
		"title": "Волна",
		"tag": "ФРИСТАЙЛ",
		"bpm": 114,
		"duration": 16.0,
		"loop": true,
		"accent": Color(0.38, 0.68, 1.0),
		"desc": "Плавная волна от левой кисти через корпус к правой и эффектный фриз.",
	},
}

const DANCE_ORDER := [
	"dance_lezginka",
	"dance_gopak",
	"vibe",
	"dance_shuffle",
	"dance_hiphop",
	"dance_disco",
	"dance_robot",
	"dance_wave",
]

var skeleton: Skeleton3D
var active: bool = false
var current_mode: String = ""
var t: float = 0.0
var duration: float = 10.2
var _idx: Dictionary = {}
var _rest_q: Dictionary = {}
var _rest_b: Dictionary = {}
var _rest_g: Dictionary = {}
var _rest_pos: Dictionary = {}


static func is_overlay_dance(id: String) -> bool:
	return DANCE_META.has(id)


func setup(sk: Skeleton3D) -> void:
	skeleton = sk
	if sk == null:
		return
	for nm in ["spine", "spine.001", "spine.003", "spine.004", "spine.005",
			"upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R",
			"hand.L", "hand.R", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R"]:
		var i := sk.find_bone(nm)
		if i >= 0:
			_idx[nm] = i
			var rest := sk.get_bone_rest(i)
			_rest_b[nm] = rest.basis
			_rest_q[nm] = rest.basis.get_rotation_quaternion()
			_rest_g[nm] = sk.get_bone_global_rest(i).basis
			_rest_pos[nm] = rest.origin


func start(mode: String = "vibe") -> void:
	if not DANCE_META.has(mode):
		mode = "vibe"
	current_mode = mode
	duration = float(DANCE_META[mode]["duration"])
	active = true
	t = 0.0


func stop() -> void:
	active = false
	current_mode = ""
	t = 0.0


func _kf(time: float, keys: Array) -> float:
	if keys.is_empty():
		return 0.0
	if time <= float(keys[0][0]):
		return float(keys[0][1])
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		var t0 := float(a[0])
		var t1 := float(b[0])
		if time <= t1:
			var k := clampf((time - t0) / maxf(t1 - t0, 0.0001), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(float(a[1]), float(b[1]), k)
	return float(keys[keys.size() - 1][1])


func _snap(v: float, steps: float) -> float:
	return roundf(v * steps) / maxf(steps, 1.0)


func _set_bone(nm: String, rots: Array) -> void:
	if not _idx.has(nm):
		return
	var gb: Basis = _rest_g[nm]
	var gb_inv := gb.inverse()
	var ql := Quaternion.IDENTITY
	for r in rots:
		var axis: Vector3 = r[0]
		var deg: float = float(r[1])
		if absf(deg) < 0.001:
			continue
		var al: Vector3 = gb_inv * axis
		if al.length_squared() < 1e-8:
			continue
		ql = Quaternion(al.normalized(), deg_to_rad(deg)) * ql
	skeleton.set_bone_pose_rotation(_idx[nm], _rest_q[nm] * ql)


func _set_hips_offset(off: Vector3) -> void:
	if _idx.has("spine") and _rest_pos.has("spine"):
		skeleton.set_bone_pose_position(_idx["spine"], (_rest_pos["spine"] as Vector3) + off)


func _process(delta: float) -> void:
	if not active or skeleton == null:
		return
	t += delta
	skeleton.reset_bone_poses()
	var w := clampf(t / 0.24, 0.0, 1.0)
	if not bool(DANCE_META.get(current_mode, {}).get("loop", false)):
		w *= clampf((duration - t) / 0.35, 0.0, 1.0)
	match current_mode:
		"dance_lezginka":
			_apply_lezginka(t, w)
		"dance_gopak":
			_apply_gopak(t, w)
		"dance_shuffle":
			_apply_shuffle(t, w)
		"dance_hiphop":
			_apply_hiphop(t, w)
		"dance_disco":
			_apply_disco(t, w)
		"dance_robot":
			_apply_robot(t, w)
		"dance_wave":
			_apply_wave(t, w)
		_:
			_apply_vibe(t, w)


# ==================== 1. ТРЕНД (vibe) ====================

func _apply_vibe(time: float, w: float) -> void:
	var march := _kf(time, [[0.0, 0.0], [0.28, 1.0], [4.9, 1.0], [5.3, 0.0]])
	var wide := _kf(time, [[5.0, 0.0], [5.5, 1.0], [8.75, 1.0], [9.35, 0.0]])
	var spin := _kf(time, [[3.3, 0.0], [4.6, 360.0]])
	var w_cross := _kf(time, [[0.0, 0.0], [0.25, 1.0], [4.95, 1.0], [5.35, 0.0]])
	var w_open := _kf(time, [[5.1, 0.0], [5.5, 1.0], [6.2, 1.0], [6.55, 0.0]])
	var w_up := _kf(time, [[6.3, 0.0], [6.65, 1.0], [7.15, 1.0], [7.5, 0.0]])
	var w_star := _kf(time, [[7.3, 0.0], [7.65, 1.0], [8.55, 1.0], [8.95, 0.0]])
	var w_down := _kf(time, [[8.75, 0.0], [9.05, 1.0], [9.3, 1.0], [9.6, 0.0]])
	var w_tog := _kf(time, [[9.4, 0.0], [9.75, 1.0], [10.05, 1.0], [10.2, 0.0]])
	var ph := time * TAU / 0.62
	var sl := maxf(0.0, sin(ph)) * march
	var sr := maxf(0.0, -sin(ph)) * march
	var ab := -16.0 * w_cross + 68.0 * w_open + 38.0 * w_up + 92.0 * w_star + 16.0 * w_down + 6.0 * w_tog
	var fw := 18.0 * w_cross + 18.0 * w_open + 26.0 * w_up + 4.0 * w_star + 6.0 * w_down + 26.0 * w_tog
	var bend := 98.0 * w_cross + 18.0 * w_open + 120.0 * w_up + 8.0 * w_star + 28.0 * w_down + 42.0 * w_tog
	var across := 96.0 * w_cross - 10.0 * w_open + 15.0 * w_up + 52.0 * w_tog
	var pump := 6.0 * sin(time * TAU / 0.42) * (w_open + w_up) + 5.0 * sin(time * TAU / 0.46) * w_star
	var lean_side := 9.0 * sin(ph) * march + 14.0 * sin(time * TAU / 0.86) * w_star + 4.0 * sin(time * TAU / 0.5) * w_open
	var lean_fwd := -(4.0 * w_open + 3.0 * w_up + 2.0 * w_star + 22.0 * w_tog)
	var yaw := spin + 8.0 * sin(ph) * march
	var bob := -0.028 * (sl + sr) - 0.055 * w_open - 0.05 * w_up - 0.04 * w_star - 0.02 * w_down - 0.04 * w_tog
	bob += 0.022 * sin(time * TAU / 0.42) * (w_open + w_up) + 0.03 * sin(time * TAU / 0.46) * w_star
	_set_bone("spine", [[Y, yaw * w], [X, lean_side * w], [Z, lean_fwd * w]])
	_set_hips_offset(Vector3(0.0, bob * w, 0.0))
	_set_bone("spine.004", [[Y, -yaw * 0.35 * w]])
	_set_bone("spine.005", [[X, (lean_side * 0.4 - 4.0 * sin(time * TAU / 0.6)) * w], [Z, -5.0 * sin(ph * 2.0) * w]])
	_set_bone("thigh.L", [[Z, 62.0 * sl * w], [X, 12.0 * wide * w]])
	_set_bone("shin.L", [[Z, -(70.0 * sl + 14.0 * wide) * w]])
	_set_bone("thigh.R", [[Z, 62.0 * sr * w], [X, -12.0 * wide * w]])
	_set_bone("shin.R", [[Z, -(70.0 * sr + 14.0 * wide) * w]])
	_set_bone("foot.L", [[Z, -10.0 * sl * w]])
	_set_bone("foot.R", [[Z, -10.0 * sr * w]])
	_set_bone("upper_arm.L", [[X, ab * w], [Z, (fw + pump * 0.5) * w]])
	_set_bone("forearm.L", [[Z, bend * w], [X, across * w]])
	_set_bone("upper_arm.R", [[X, -ab * w], [Z, (fw + pump * 0.5) * w]])
	_set_bone("forearm.R", [[Z, bend * w], [X, -across * w]])
	_set_bone("hand.L", [[Z, 6.0 * w_open * w]])
	_set_bone("hand.R", [[Z, 6.0 * w_open * w]])


# ==================== 2. ЛЕЗГИНКА (Кавказ / Кубань) ====================

func _apply_lezginka(time: float, w: float) -> void:
	var beat := 138.0 / 60.0
	var ph := time * beat * PI # полтакта
	var cycle := fmod(time, 6.4)
	var spin := _kf(cycle, [[0.0, 0.0], [4.6, 0.0], [5.5, 360.0], [6.4, 360.0]])
	var switch_pose := 0.5 + 0.5 * sin(time * beat * PI * 0.25)
	var step_l := maxf(0.0, sin(ph))
	var step_r := maxf(0.0, -sin(ph))
	var bounce := -absf(sin(ph)) * 0.042 - 0.025
	var arm_sweep := sin(ph * 0.5)

	# Гордая осанка и быстрый шаг
	var chest_yaw := 14.0 * sin(ph * 0.5)
	_set_bone("spine", [[Y, (spin + chest_yaw) * w], [X, 7.0 * sin(ph * 0.5) * w], [Z, 6.0 * w]])
	_set_hips_offset(Vector3(0.0, bounce * w, sin(ph * 0.5) * 0.06 * w))
	_set_bone("spine.003", [[Z, 7.0 * w], [Y, -chest_yaw * 0.4 * w]])
	_set_bone("spine.004", [[Y, -chest_yaw * 0.5 * w]])
	_set_bone("spine.005", [[Z, 4.0 * w], [X, -4.0 * sin(ph * 0.5) * w]])

	# Быстрые пружинистые шаги
	_set_bone("thigh.L", [[Z, (34.0 * step_l + 6.0) * w], [X, 8.0 * w]])
	_set_bone("shin.L", [[Z, -(46.0 * step_l + 12.0) * w]])
	_set_bone("foot.L", [[Z, 12.0 * step_l * w]])
	_set_bone("thigh.R", [[Z, (34.0 * step_r + 6.0) * w], [X, -8.0 * w]])
	_set_bone("shin.R", [[Z, -(46.0 * step_r + 12.0) * w]])
	_set_bone("foot.R", [[Z, 12.0 * step_r * w]])

	# Знаменитые руки-крылья + поочерёдное прикрытие лица/груди
	var l_ab := lerpf(94.0 + 10.0 * sin(ph), 52.0, switch_pose)
	var l_fw := lerpf(10.0, 58.0, switch_pose)
	var l_bend := lerpf(14.0, 108.0, switch_pose)
	var l_acc := lerpf(-8.0, 74.0, switch_pose)

	var r_ab := lerpf(52.0, 94.0 - 10.0 * sin(ph), switch_pose)
	var r_fw := lerpf(58.0, 10.0, switch_pose)
	var r_bend := lerpf(108.0, 14.0, switch_pose)
	var r_acc := lerpf(74.0, -8.0, switch_pose)

	_set_bone("upper_arm.L", [[X, (l_ab + 6.0 * arm_sweep) * w], [Z, l_fw * w]])
	_set_bone("forearm.L", [[Z, l_bend * w], [X, l_acc * w]])
	_set_bone("hand.L", [[X, 18.0 * sin(ph * 1.0) * w], [Z, -10.0 * w]])

	_set_bone("upper_arm.R", [[X, -(r_ab - 6.0 * arm_sweep) * w], [Z, r_fw * w]])
	_set_bone("forearm.R", [[Z, r_bend * w], [X, -r_acc * w]])
	_set_bone("hand.R", [[X, -18.0 * sin(ph * 1.0) * w], [Z, -10.0 * w]])


# ==================== 3. КАЗАЧЬЯ ПРИСЯДКА (Гопак) ====================

func _apply_gopak(time: float, w: float) -> void:
	var beat := 132.0 / 60.0
	var ph := time * beat * PI
	var kl := maxf(0.0, sin(ph))
	var kr := maxf(0.0, -sin(ph))
	var hop := absf(sin(ph))
	var crouch := -0.34 + 0.085 * hop

	_set_bone("spine", [[Y, 12.0 * sin(ph) * w], [X, 8.0 * sin(ph) * w], [Z, -14.0 * w]])
	_set_hips_offset(Vector3(0.0, crouch * w, 0.0))
	_set_bone("spine.003", [[Z, 10.0 * w]])
	_set_bone("spine.005", [[Z, 12.0 * w], [X, -5.0 * sin(ph) * w]])

	# Поочерёдный выброс прямой ноги вперёд из приседа
	var l_thigh := lerpf(82.0, 96.0, kl)
	var l_shin := lerpf(-112.0, -14.0, kl)
	var r_thigh := lerpf(82.0, 96.0, kr)
	var r_shin := lerpf(-112.0, -14.0, kr)

	_set_bone("thigh.L", [[Z, l_thigh * w], [X, 14.0 * w]])
	_set_bone("shin.L", [[Z, l_shin * w]])
	_set_bone("foot.L", [[Z, (22.0 * kl - 10.0) * w]])

	_set_bone("thigh.R", [[Z, r_thigh * w], [X, -14.0 * w]])
	_set_bone("shin.R", [[Z, r_shin * w]])
	_set_bone("foot.R", [[Z, (22.0 * kr - 10.0) * w]])

	# Руки гордо скрещены на груди, слегка пружинят в такт
	var arm_bob := 6.0 * sin(ph * 2.0)
	_set_bone("upper_arm.L", [[X, (-10.0 + arm_bob * 0.4) * w], [Z, 26.0 * w]])
	_set_bone("forearm.L", [[Z, 102.0 * w], [X, 94.0 * w]])
	_set_bone("upper_arm.R", [[X, (10.0 - arm_bob * 0.4) * w], [Z, 24.0 * w]])
	_set_bone("forearm.R", [[Z, 104.0 * w], [X, -94.0 * w]])


# ==================== 4. ШАФФЛ (Уличный бит) ====================

func _apply_shuffle(time: float, w: float) -> void:
	var beat := 128.0 / 60.0
	var ph := time * beat * PI
	var s := sin(ph)
	var sl := maxf(0.0, s)
	var sr := maxf(0.0, -s)
	var bounce := -0.055 * (1.0 - absf(s)) - 0.02

	_set_bone("spine", [[Y, 18.0 * sin(ph * 0.5) * w], [X, 10.0 * s * w], [Z, -8.0 * w]])
	_set_hips_offset(Vector3(0.0, bounce * w, 0.085 * s * w))
	_set_bone("spine.004", [[Y, -10.0 * sin(ph * 0.5) * w]])
	_set_bone("spine.005", [[Z, -6.0 * absf(s) * w], [X, -6.0 * s * w]])

	# Быстрое скольжение и подъём колена
	_set_bone("thigh.L", [[Z, (58.0 * sl - 22.0 * sr) * w], [X, (12.0 * s + 6.0) * w]])
	_set_bone("shin.L", [[Z, -(78.0 * sl + 12.0 * sr) * w]])
	_set_bone("foot.L", [[Z, (20.0 * sr - 12.0 * sl) * w]])

	_set_bone("thigh.R", [[Z, (58.0 * sr - 22.0 * sl) * w], [X, (12.0 * s - 6.0) * w]])
	_set_bone("shin.R", [[Z, -(78.0 * sr + 12.0 * sl) * w]])
	_set_bone("foot.R", [[Z, (20.0 * sl - 12.0 * sr) * w]])

	# Противоход руками с резким сгибом локтей
	_set_bone("upper_arm.L", [[X, (22.0 + 14.0 * sr) * w], [Z, (42.0 * sr - 30.0 * sl) * w]])
	_set_bone("forearm.L", [[Z, (78.0 + 20.0 * sr) * w], [X, 14.0 * w]])
	_set_bone("upper_arm.R", [[X, -(22.0 + 14.0 * sl) * w], [Z, (42.0 * sl - 30.0 * sr) * w]])
	_set_bone("forearm.R", [[Z, (78.0 + 20.0 * sl) * w], [X, -14.0 * w]])


# ==================== 5. ХИП-ХОП КАЧ ====================

func _apply_hiphop(time: float, w: float) -> void:
	var beat := 96.0 / 60.0
	var ph := time * beat * PI
	var dip := 0.5 - 0.5 * cos(ph * 2.0) # вниз точно на каждый бит
	var sway := sin(ph * 0.5)
	var bob := -0.095 * dip - 0.02

	_set_bone("spine", [[Y, 20.0 * sway * w], [X, 11.0 * sway * w], [Z, (-10.0 - 8.0 * dip) * w]])
	_set_hips_offset(Vector3(0.0, bob * w, 0.06 * sway * w))
	_set_bone("spine.003", [[Z, -6.0 * dip * w], [X, -5.0 * sway * w]])
	_set_bone("spine.005", [[Z, (-14.0 * dip + 5.0) * w], [Y, -12.0 * sway * w]])

	_set_bone("thigh.L", [[Z, (28.0 * dip + 10.0) * w], [X, 10.0 * w]])
	_set_bone("shin.L", [[Z, -(52.0 * dip + 14.0) * w]])
	_set_bone("thigh.R", [[Z, (28.0 * dip + 10.0) * w], [X, -10.0 * w]])
	_set_bone("shin.R", [[Z, -(52.0 * dip + 14.0) * w]])

	# Свободный кач руками и поочерёдный памп
	var pump_l := maxf(0.0, sin(ph))
	var pump_r := maxf(0.0, -sin(ph))
	_set_bone("upper_arm.L", [[X, (26.0 + 18.0 * pump_l) * w], [Z, (34.0 + 28.0 * pump_l) * w]])
	_set_bone("forearm.L", [[Z, (72.0 + 24.0 * dip) * w], [X, (36.0 - 20.0 * pump_l) * w]])
	_set_bone("upper_arm.R", [[X, -(26.0 + 18.0 * pump_r) * w], [Z, (34.0 + 28.0 * pump_r) * w]])
	_set_bone("forearm.R", [[Z, (72.0 + 24.0 * dip) * w], [X, -(36.0 - 20.0 * pump_r) * w]])


# ==================== 6. ДИСКО-РЕЙВ ====================

func _apply_disco(time: float, w: float) -> void:
	var beat := 120.0 / 60.0
	var ph := time * beat * PI
	var point_up := 0.5 + 0.5 * sin(ph * 0.5)
	var bob := -0.055 * (0.5 - 0.5 * cos(ph * 2.0))
	var hip := sin(ph)

	_set_bone("spine", [[Y, (22.0 * hip) * w], [X, 13.0 * hip * w], [Z, 3.0 * w]])
	_set_hips_offset(Vector3(0.0, bob * w, 0.08 * hip * w))
	_set_bone("spine.003", [[Y, -14.0 * hip * w]])
	_set_bone("spine.005", [[Y, (18.0 * (1.0 if point_up > 0.5 else -1.0)) * w], [Z, 6.0 * w]])

	_set_bone("thigh.L", [[Z, (18.0 * maxf(0.0, hip)) * w], [X, 10.0 * w]])
	_set_bone("shin.L", [[Z, -(28.0 * maxf(0.0, hip) + 8.0) * w]])
	_set_bone("thigh.R", [[Z, (18.0 * maxf(0.0, -hip)) * w], [X, -10.0 * w]])
	_set_bone("shin.R", [[Z, -(28.0 * maxf(0.0, -hip) + 8.0) * w]])

	# Правая рука указывает вверх-вправо и вниз-влево (Saturday Night Fever)
	var r_ab := lerpf(16.0, 148.0, point_up)
	var r_fw := lerpf(-18.0, 26.0, point_up)
	var r_bend := lerpf(24.0, 8.0, point_up)
	var r_acc := lerpf(58.0, 0.0, point_up)
	_set_bone("upper_arm.R", [[X, -r_ab * w], [Z, r_fw * w]])
	_set_bone("forearm.R", [[Z, r_bend * w], [X, -r_acc * w]])

	# Левая рука на бедре / в противоход
	_set_bone("upper_arm.L", [[X, lerpf(32.0, 48.0, 1.0 - point_up) * w], [Z, 12.0 * w]])
	_set_bone("forearm.L", [[Z, 84.0 * w], [X, 34.0 * w]])


# ==================== 7. РОБОТ-ЭЛЕКТРО ====================

func _apply_robot(time: float, w: float) -> void:
	var beat := 110.0 / 60.0
	var st := floorf(time * beat)
	var frac := fmod(time * beat, 1.0)
	var pop := clampf(frac / 0.14, 0.0, 1.0)
	pop = pop * pop * (3.0 - 2.0 * pop)
	var s_prev := fmod(st - 1.0 + 8.0, 8.0)
	var s_curr := fmod(st, 8.0)

	var pose_yaw := [-24.0, 0.0, 24.0, 0.0, -18.0, 18.0, 0.0, 32.0]
	var pose_head := [32.0, -28.0, 0.0, 30.0, -30.0, 18.0, -18.0, 0.0]
	var pose_la := [90.0, 90.0, 20.0, 130.0, 90.0, 40.0, 90.0, 120.0]
	var pose_ra := [20.0, 90.0, 90.0, 40.0, 130.0, 90.0, 90.0, 25.0]
	var pose_lb := [90.0, 90.0, 90.0, 15.0, 90.0, 110.0, 45.0, 90.0]
	var pose_rb := [90.0, 90.0, 90.0, 110.0, 15.0, 90.0, 45.0, 90.0]

	var ip := int(s_prev) % 8
	var ic := int(s_curr) % 8
	var yaw := lerpf(pose_yaw[ip], pose_yaw[ic], pop)
	var hd := lerpf(pose_head[ip], pose_head[ic], pop)
	var la := lerpf(pose_la[ip], pose_la[ic], pop)
	var ra := lerpf(pose_ra[ip], pose_ra[ic], pop)
	var lb := lerpf(pose_lb[ip], pose_lb[ic], pop)
	var rb := lerpf(pose_rb[ip], pose_rb[ic], pop)

	_set_bone("spine", [[Y, yaw * w]])
	_set_hips_offset(Vector3(0.0, -0.025 * (ic % 2) * w, 0.0))
	_set_bone("spine.005", [[Y, hd * w], [X, (8.0 if ic % 3 == 0 else -6.0) * w]])
	_set_bone("thigh.L", [[X, 8.0 * w], [Z, 12.0 * (ic % 2) * w]])
	_set_bone("shin.L", [[Z, -18.0 * (ic % 2) * w]])
	_set_bone("thigh.R", [[X, -8.0 * w], [Z, 12.0 * ((ic + 1) % 2) * w]])
	_set_bone("shin.R", [[Z, -18.0 * ((ic + 1) % 2) * w]])

	_set_bone("upper_arm.L", [[X, la * w], [Z, 20.0 * w]])
	_set_bone("forearm.L", [[Z, lb * w]])
	_set_bone("upper_arm.R", [[X, -ra * w], [Z, 20.0 * w]])
	_set_bone("forearm.R", [[Z, rb * w]])


# ==================== 8. ВОЛНА + ФРИЗ ====================

func _apply_wave(time: float, w: float) -> void:
	var beat := 114.0 / 60.0
	var ph := time * beat * PI * 0.5
	var bob := -0.04 * (0.5 + 0.5 * sin(ph * 2.0))

	# Волна распространяется с фазовым сдвигом от левой кисти к правой
	var w_hl := sin(ph + 0.0)
	var w_fl := sin(ph - 0.65)
	var w_ul := sin(ph - 1.30)
	var w_sp := sin(ph - 1.95)
	var w_ur := sin(ph - 2.60)
	var w_fr := sin(ph - 3.25)
	var w_hr := sin(ph - 3.90)

	_set_bone("spine", [[X, 11.0 * w_sp * w], [Y, 16.0 * sin(ph * 0.5) * w], [Z, 5.0 * cos(ph) * w]])
	_set_hips_offset(Vector3(0.0, bob * w, 0.07 * w_sp * w))
	_set_bone("spine.003", [[X, -8.0 * w_sp * w], [Z, 4.0 * w_sp * w]])
	_set_bone("spine.005", [[X, 8.0 * w_sp * w], [Y, -10.0 * sin(ph * 0.5) * w]])

	_set_bone("thigh.L", [[X, 11.0 * w], [Z, (10.0 + 12.0 * maxf(0.0, w_sp)) * w]])
	_set_bone("shin.L", [[Z, -(18.0 + 16.0 * maxf(0.0, w_sp)) * w]])
	_set_bone("thigh.R", [[X, -11.0 * w], [Z, (10.0 + 12.0 * maxf(0.0, -w_sp)) * w]])
	_set_bone("shin.R", [[Z, -(18.0 + 16.0 * maxf(0.0, -w_sp)) * w]])

	_set_bone("upper_arm.L", [[X, (88.0 + 22.0 * w_ul) * w], [Z, 12.0 * w]])
	_set_bone("forearm.L", [[X, 24.0 * w_fl * w], [Z, (18.0 + 28.0 * maxf(0.0, -w_fl)) * w]])
	_set_bone("hand.L", [[X, 28.0 * w_hl * w]])

	_set_bone("upper_arm.R", [[X, -(88.0 + 22.0 * w_ur) * w], [Z, 12.0 * w]])
	_set_bone("forearm.R", [[X, -24.0 * w_fr * w], [Z, (18.0 + 28.0 * maxf(0.0, -w_fr)) * w]])
	_set_bone("hand.R", [[X, -28.0 * w_hr * w]])
