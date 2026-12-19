class_name EmoteOverlay
extends Node
## Процедурная эмоция «Тренд» (по видео ~10 с): руки крестом на груди и марш с высокими коленями,
#  поворот вокруг оси, затем широкая стойка с разведёнными руками, руки к плечам, «звезда» с наклонами,
#  руки вниз и финальное сведение рук перед собой.
## Работает поверх AnimationTree: выполняется после него (добавлен последним ребёнком visual)
## и каждый кадр заново выставляет позы костей от rest-позы.

const DURATION := 10.2
const X := Vector3.RIGHT   # ось X скелета: наклон вправо/влево (вперёд = +X)
const Y := Vector3.UP      # ось Y: поворот влево
const Z := Vector3.BACK    # ось Z: наклон вперёд/назад и подъём конечностей вперёд

var skeleton: Skeleton3D
var active: bool = false
var t: float = 0.0
var _idx: Dictionary = {}
var _rest_q: Dictionary = {}
var _rest_b: Dictionary = {}
var _rest_g: Dictionary = {}
var _rest_pos: Dictionary = {}


func setup(sk: Skeleton3D) -> void:
	skeleton = sk
	if sk == null:
		return
	for nm in ["spine", "spine.004", "spine.005", "upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R",
			"hand.L", "hand.R", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R"]:
		var i := sk.find_bone(nm)
		if i >= 0:
			_idx[nm] = i
			var rest := sk.get_bone_rest(i)
			_rest_b[nm] = rest.basis
			_rest_q[nm] = rest.basis.get_rotation_quaternion()
			_rest_g[nm] = sk.get_bone_global_rest(i).basis
			_rest_pos[nm] = rest.origin


func start() -> void:
	active = true
	t = 0.0


func stop() -> void:
	active = false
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


func _set_bone(nm: String, rots: Array) -> void:
	if not _idx.has(nm):
		return
	# оси заданы в rest-пространстве скелета (X — вперёд, Y — вверх, Z — вправо),
	# поэтому переводим их в локальное пространство кости через её глобальный rest-базис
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


func _process(delta: float) -> void:
	if not active or skeleton == null:
		return
	t += delta
	_apply(t)


func _apply(time: float) -> void:
	skeleton.reset_bone_poses()
	var w := clampf(time / 0.3, 0.0, 1.0) * clampf((DURATION - time) / 0.4, 0.0, 1.0)
	# --- фазы ---
	var march := _kf(time, [[0.0, 0.0], [0.28, 1.0], [4.9, 1.0], [5.3, 0.0]])
	var wide := _kf(time, [[5.0, 0.0], [5.5, 1.0], [8.75, 1.0], [9.35, 0.0]])
	var spin := _kf(time, [[3.3, 0.0], [4.6, 360.0]])
	# веса поз рук
	var w_cross := _kf(time, [[0.0, 0.0], [0.25, 1.0], [4.95, 1.0], [5.35, 0.0]])
	var w_open := _kf(time, [[5.1, 0.0], [5.5, 1.0], [6.2, 1.0], [6.55, 0.0]])
	var w_up := _kf(time, [[6.3, 0.0], [6.65, 1.0], [7.15, 1.0], [7.5, 0.0]])
	var w_star := _kf(time, [[7.3, 0.0], [7.65, 1.0], [8.55, 1.0], [8.95, 0.0]])
	var w_down := _kf(time, [[8.75, 0.0], [9.05, 1.0], [9.3, 1.0], [9.6, 0.0]])
	var w_tog := _kf(time, [[9.4, 0.0], [9.75, 1.0], [10.05, 1.0], [10.2, 0.0]])
	# --- марш ---
	var ph := time * TAU / 0.62
	var sl := maxf(0.0, sin(ph)) * march
	var sr := maxf(0.0, -sin(ph)) * march
	# --- параметры рук ---
	var ab := -16.0 * w_cross + 68.0 * w_open + 38.0 * w_up + 92.0 * w_star + 16.0 * w_down + 6.0 * w_tog
	var fw := 18.0 * w_cross + 18.0 * w_open + 26.0 * w_up + 4.0 * w_star + 6.0 * w_down + 26.0 * w_tog
	var bend := 98.0 * w_cross + 18.0 * w_open + 120.0 * w_up + 8.0 * w_star + 28.0 * w_down + 42.0 * w_tog
	var across := 96.0 * w_cross - 10.0 * w_open + 15.0 * w_up + 0.0 * w_star + 0.0 * w_down + 52.0 * w_tog
	var pump := 6.0 * sin(time * TAU / 0.42) * (w_open + w_up) + 5.0 * sin(time * TAU / 0.46) * w_star
	# --- корпус ---
	var lean_side := 9.0 * sin(ph) * march + 14.0 * sin(time * TAU / 0.86) * w_star + 4.0 * sin(time * TAU / 0.5) * w_open
	var lean_fwd := -(4.0 * w_open + 3.0 * w_up + 2.0 * w_star + 22.0 * w_tog)
	var yaw := spin + 8.0 * sin(ph) * march
	var bob := -0.028 * (sl + sr) - 0.055 * w_open - 0.05 * w_up - 0.04 * w_star - 0.02 * w_down - 0.04 * w_tog
	bob += 0.022 * sin(time * TAU / 0.42) * (w_open + w_up) + 0.03 * sin(time * TAU / 0.46) * w_star
	# корпус
	_set_bone("spine", [[Y, yaw * w], [X, lean_side * w], [Z, lean_fwd * w]])
	if _idx.has("spine") and _rest_pos.has("spine"):
		skeleton.set_bone_pose_position(_idx["spine"], (_rest_pos["spine"] as Vector3) + Vector3(0.0, bob * w, 0.0))
	_set_bone("spine.004", [[Y, -yaw * 0.35 * w]])
	_set_bone("spine.005", [[X, (lean_side * 0.4 - 4.0 * sin(time * TAU / 0.6)) * w]])
	# ноги: высокие колени в марше, широкая стойка в танце
	_set_bone("thigh.L", [[Z, 62.0 * sl * w], [X, 12.0 * wide * w]])
	_set_bone("shin.L", [[Z, -(70.0 * sl + 14.0 * wide) * w]])
	_set_bone("thigh.R", [[Z, 62.0 * sr * w], [X, -12.0 * wide * w]])
	_set_bone("shin.R", [[Z, -(70.0 * sr + 14.0 * wide) * w]])
	_set_bone("foot.L", [[Z, -10.0 * sl * w]])
	_set_bone("foot.R", [[Z, -10.0 * sr * w]])
	# руки (лево/право зеркально): подъём в сторону (X), вперёд (Z), сгиб локтя (Z), заведение к центру (X)
	_set_bone("upper_arm.L", [[X, ab * w], [Z, (fw + pump * 0.5) * w]])
	_set_bone("forearm.L", [[Z, bend * w], [X, across * w]])
	_set_bone("upper_arm.R", [[X, -ab * w], [Z, (fw + pump * 0.5) * w]])
	_set_bone("forearm.R", [[Z, bend * w], [X, -across * w]])
	_set_bone("hand.L", [[Z, 6.0 * w_open * w]])
	_set_bone("hand.R", [[Z, 6.0 * w_open * w]])