class_name RemotePlayer
extends Node3D
## Удалённый игрок: визуал CharacterRig, интерполяция позиции/поворота и синхронизация анимаций по сетевым снимкам.

var peer_id: int = 0
var rig: CharacterRig = null
var hero_id: String = "igor"
var target_pos: Vector3 = Vector3.ZERO
var target_yaw: float = 0.0
var vel: Vector3 = Vector3.ZERO
var on_floor: bool = true
var _inited: bool = false
var _in_vehicle: Node3D = null
var _sit: bool = false


func setup(data: CharacterData, nickname: String, pid: int, hero: String) -> void:
	peer_id = pid
	hero_id = hero
	name = "Remote_%d" % pid
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.setup(data, true)
	if rig.name_label != null and nickname != "":
		rig.name_label.text = nickname
	target_pos = global_position
	target_yaw = rig.rotation.y


func set_in_vehicle(v: Node3D) -> void:
	_in_vehicle = v
	if v != null:
		visible = false
		if rig != null:
			rig.cancel_emotion(false)
			if rig.seated:
				rig.set_seated(false)
			rig._cancel_attack()
	else:
		# ждём первый свежий снимок после выхода, чтобы аватар не мелькал на старом месте
		_inited = false
		visible = false


func is_in_vehicle() -> bool:
	return _in_vehicle != null


func get_in_vehicle() -> Node3D:
	return _in_vehicle


func apply_snapshot(st: Dictionary) -> void:
	if rig == null:
		return
	if bool(int(st.get("in", 0))) or _in_vehicle != null:
		# в машине аватар скрыт (машина и места синхронизируются отдельно)
		return
	var p: Vector3 = st.get("p", global_position)
	var y: float = float(st.get("y", rig.rotation.y))
	var v: Vector3 = st.get("v", Vector3.ZERO)
	var fl: bool = bool(int(st.get("f", 1)))
	target_pos = p
	target_yaw = y
	vel = v
	on_floor = fl
	if not _inited:
		_inited = true
		visible = true
		global_position = target_pos
		rig.rotation.y = target_yaw
	if rig.is_ready_rig:
		_update_rig(st)


func _update_rig(st: Dictionary) -> void:
	var speed := Vector2(vel.x, vel.z).length()
	var atk := String(st.get("a", ""))
	var hit := int(st.get("h", 0)) == 1
	var ko := int(st.get("k", 0)) == 1
	var emo := String(st.get("e", ""))
	var sit := bool(int(st.get("sit", 0)))
	var st_name := String(st.get("s", ""))
	if ko:
		if not rig.ko_active:
			rig.play_ko()
		return
	elif rig.ko_active:
		rig.revive()
	if atk != "":
		if not rig.attack_active or rig.attack_kind != atk:
			rig.play_attack(atk)
		return
	if hit:
		if not rig.hit_active:
			rig.play_hit(st_name == "hit_head")
		return
	if rig.ko_active or rig.hit_active:
		return
	if emo != "":
		if sit:
			if not rig.seated:
				rig.set_seated(true)
			return
		if rig.seated:
			rig.set_seated(false)
		if not rig.emotion_active or rig.current_emotion != emo:
			rig.play_emotion(emo)
		return
	if rig.emotion_active:
		rig.cancel_emotion(false)
	if sit != _sit:
		_sit = sit
		rig.set_seated(sit)
	rig.set_locomotion(speed, on_floor, vel.y)


func _process(delta: float) -> void:
	if rig == null or not _inited or _in_vehicle != null:
		return
	var k := 1.0 - exp(-16.0 * delta)
	global_position = global_position.lerp(target_pos, k)
	rig.rotation.y = lerp_angle(rig.rotation.y, target_yaw, 1.0 - exp(-14.0 * delta))
