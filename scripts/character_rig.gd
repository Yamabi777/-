class_name CharacterRig
extends Node3D
## Визуальный риг персонажа на male_base_mesh.glb: скелет Rigify-типа (56 костей), скиновый меш
## с vertex-color внешностью (CharacterMeshBuilder) и запечённые анимации (Animation Library, CC0 Quaternius).

signal emotion_finished(emotion: String)

const BASE_SCENE := "res://assets/models/characters/male_base_mesh.glb"
const ANIM_LIBRARY := "res://resources/anim/character_anims.res"
const SKEL_PATH := "BaseModel/base/metarig/Skeleton3D"
const STATES := ["idle", "walk", "run", "jump", "fall", "land", "wave", "dance",
	"emote_joy", "emote_sad", "emote_angry", "emote_surprise", "emote_laugh", "emote_bow", "emote_vibe", "sit_idle",
	"punch_jab", "punch_cross", "punch_hook", "hit_react", "hit_head", "ko"]
const ATTACK_LEN := {"punch_jab": 0.50, "punch_cross": 0.61, "punch_hook": 0.54}
const COMBAT_STATES := ["punch_jab", "punch_cross", "punch_hook", "hit_react", "hit_head", "ko"]
const EMOTION_STATE := {
	"joy": "emote_joy", "sad": "emote_sad", "angry": "emote_angry", "surprise": "emote_surprise",
	"laugh": "emote_laugh", "greet": "wave", "dance": "dance", "bow": "emote_bow", "vibe": "emote_vibe",
	"dance_lezginka": "emote_vibe", "dance_gopak": "emote_vibe", "dance_shuffle": "emote_vibe",
	"dance_hiphop": "emote_vibe", "dance_disco": "emote_vibe", "dance_robot": "emote_vibe", "dance_wave": "emote_vibe",
}
const EMOTION_EXPR := {
	"joy": "joy", "sad": "sad", "angry": "angry", "surprise": "surprise",
	"laugh": "laugh", "greet": "greet", "dance": "dance", "bow": "bow", "vibe": "vibe",
	"dance_lezginka": "dance", "dance_gopak": "dance", "dance_shuffle": "dance",
	"dance_hiphop": "dance", "dance_disco": "dance", "dance_robot": "dance", "dance_wave": "dance",
}
const EMOTION_HOLD := {
	"joy": 2.65, "sad": 2.75, "angry": 2.35, "surprise": 1.95,
	"laugh": 2.75, "greet": 3.0, "dance": 4.8, "bow": 2.35, "vibe": 10.2,
	"dance_lezginka": 9999.0, "dance_gopak": 9999.0, "dance_shuffle": 9999.0,
	"dance_hiphop": 9999.0, "dance_disco": 9999.0, "dance_robot": 9999.0, "dance_wave": 9999.0,
}
const EMOTION_ORDER := ["joy", "sad", "angry", "surprise", "laugh", "greet", "dance", "bow", "vibe"]
const DANCE_RING_IDS := ["dance", "vibe", "dance_lezginka", "dance_gopak", "dance_shuffle", "dance_hiphop", "dance_disco", "dance_robot", "dance_wave"]
const XFADE := 0.24
# высота таза в сидячей анимации над ступнями и его смещение назад (доли от scale.y) — компенсация под seat_origin кольца
const SIT_HIPS_H := 0.542
const SIT_BACK := 0.267
const SEAT_REF_H := 0.98

static var _face_tex: Dictionary = {}
static var _bubble_tex: Dictionary = {}

var data: CharacterData
var visual: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var playback: AnimationNodeStateMachinePlayback
var face_mat: StandardMaterial3D
var name_label: Label3D
var bubble: Sprite3D
var bubble_tween: Tween
var emote_overlay: EmoteOverlay = null
var dance_ring: MeshInstance3D = null
var dance_ring_mat: StandardMaterial3D = null
var _ring_time: float = 0.0
var _ring_bpm: float = 120.0
var state: String = ""
var emotion_active: bool = false
var current_emotion: String = ""
var emotion_time_left: float = 0.0
var land_timer: float = 0.0
var _bubble_age: float = 0.0
var is_ready_rig: bool = false
var seated: bool = false
var face_expr: String = "neutral"
var attack_active: bool = false
var attack_kind: String = ""
var attack_timer: float = 0.0
var hit_active: bool = false
var hit_timer: float = 0.0
var ko_active: bool = false


func setup(character: CharacterData, show_label: bool = true) -> void:
	data = character
	name = "Rig_" + data.character_id
	visual = Node3D.new()
	visual.name = "CharacterVisual"
	add_child(visual)
	visual.scale = Vector3(data.shoulder_scale, data.height_scale, data.height_scale)
	var holder := Node3D.new()
	holder.name = "BaseModel"
	visual.add_child(holder)
	holder.position = Vector3(0.0, 0.997, 0.0)
	holder.rotation.y = PI * 0.5
	var base_ps: PackedScene = load(BASE_SCENE) as PackedScene
	if base_ps != null:
		var inst := base_ps.instantiate() as Node3D
		inst.name = "base"
		holder.add_child(inst)
		skeleton = inst.find_child("Skeleton3D", true, false) as Skeleton3D
		var base_mi := inst.find_child("mesh", true, false) as MeshInstance3D
		if base_mi != null and skeleton != null:
			CharacterMeshBuilder.build(data, skeleton, base_mi)
	_build_animation()
	_build_emote_overlay()
	_build_overlays(show_label)
	is_ready_rig = true
	_set_face("neutral")


func _build_emote_overlay() -> void:
	# добавляется последним ребёнком visual, поэтому _process наложения выполняется после AnimationTree
	emote_overlay = EmoteOverlay.new()
	emote_overlay.name = "EmoteOverlay"
	visual.add_child(emote_overlay)
	emote_overlay.setup(skeleton)


func _anim_node(clip: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = clip
	return n


func _build_animation() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	visual.add_child(anim_player)
	anim_player.root_node = NodePath("..")
	var lib: AnimationLibrary = load(ANIM_LIBRARY) as AnimationLibrary
	if lib != null:
		anim_player.add_animation_library("", lib)
	anim_tree = AnimationTree.new()
	anim_tree.name = "AnimationTree"
	visual.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	var sm := AnimationNodeStateMachine.new()
	var walk_blend := AnimationNodeBlendSpace1D.new()
	walk_blend.min_space = 0.0
	walk_blend.max_space = 1.0
	walk_blend.add_blend_point(_anim_node("idle"), 0.0, 0, "idle_bp")
	walk_blend.add_blend_point(_anim_node("walk"), 0.38, 1, "walk_bp")
	walk_blend.add_blend_point(_anim_node("run"), 1.0, 2, "run_bp")
	var nodes: Dictionary = {
		"idle": _anim_node("idle"), "walk": walk_blend, "run": _anim_node("run"),
		"jump": _anim_node("jump"), "fall": _anim_node("fall"), "land": _anim_node("land"),
		"wave": _anim_node("wave"), "dance": _anim_node("dance"),
		"emote_joy": _anim_node("emote_joy"), "emote_sad": _anim_node("emote_sad"),
		"emote_angry": _anim_node("emote_angry"), "emote_surprise": _anim_node("emote_surprise"),
		"emote_laugh": _anim_node("emote_laugh"), "emote_bow": _anim_node("emote_bow"), "emote_vibe": _anim_node("idle"),
		"sit_idle": _anim_node("sit_idle"),
		"punch_jab": _anim_node("punch_jab"), "punch_cross": _anim_node("punch_cross"), "punch_hook": _anim_node("punch_hook"),
		"hit_react": _anim_node("hit_react"), "hit_head": _anim_node("hit_head"), "ko": _anim_node("ko"),
	}
	var positions: Dictionary = {
		"idle": Vector2(420, 80), "walk": Vector2(420, 190), "run": Vector2(420, 300),
		"jump": Vector2(670, 60), "fall": Vector2(670, 150), "land": Vector2(670, 240),
		"wave": Vector2(180, 80), "dance": Vector2(180, 190),
		"emote_joy": Vector2(670, 340), "emote_sad": Vector2(670, 430), "emote_angry": Vector2(670, 520),
		"emote_surprise": Vector2(180, 340), "emote_laugh": Vector2(180, 430), "emote_bow": Vector2(180, 520),
		"emote_vibe": Vector2(420, 430),
		"sit_idle": Vector2(900, 80),
		"punch_jab": Vector2(900, 190), "punch_cross": Vector2(900, 300), "punch_hook": Vector2(900, 410),
		"hit_react": Vector2(900, 520), "hit_head": Vector2(900, 630), "ko": Vector2(1120, 80),
	}
	for st in STATES:
		sm.add_node(st, nodes[st], positions[st])
	sm.add_transition("Start", "idle", AnimationNodeStateMachineTransition.new())
	for a in STATES:
		for b in STATES:
			if a == b:
				continue
			var tr := AnimationNodeStateMachineTransition.new()
			tr.xfade_time = 0.08 if b in COMBAT_STATES else XFADE
			tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
			tr.advance_condition = ""
			sm.add_transition(a, b, tr)
	anim_tree.tree_root = sm
	anim_tree.active = true
	playback = anim_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if playback != null:
		playback.start("idle")
		state = "idle"


func _build_overlays(show_label: bool) -> void:
	var top := 1.95
	var label_y := top * data.height_scale + 0.14
	name_label = Label3D.new()
	name_label.name = "NameLabel"
	name_label.text = data.display_name
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 64
	name_label.pixel_size = 0.0030
	name_label.outline_size = 18
	name_label.modulate = Color(1.0, 0.96, 0.86, 1.0)
	name_label.outline_modulate = Color(0.045, 0.055, 0.07, 0.96)
	name_label.no_depth_test = false
	name_label.shaded = false
	name_label.double_sided = true
	name_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	name_label.position = Vector3(0.0, label_y, 0.0)
	name_label.visible = show_label
	add_child(name_label)
	bubble = Sprite3D.new()
	bubble.name = "EmotionBubble"
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.pixel_size = 0.0025
	bubble.no_depth_test = true
	bubble.shaded = false
	bubble.double_sided = true
	bubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	bubble.position = Vector3(0.0, label_y + 0.34, 0.0)
	bubble.visible = false
	add_child(bubble)
	# Светящееся кольцо под ногами во время танца (скрыто в обычном режиме — 0 нагрузки)
	dance_ring = MeshInstance3D.new()
	dance_ring.name = "DanceRing"
	var tor := TorusMesh.new()
	tor.inner_radius = 0.56
	tor.outer_radius = 0.65
	tor.rings = 32
	tor.ring_segments = 6
	dance_ring.mesh = tor
	dance_ring_mat = StandardMaterial3D.new()
	dance_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dance_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dance_ring_mat.albedo_color = Color(1.0, 0.80, 0.30, 0.72)
	dance_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dance_ring.material_override = dance_ring_mat
	dance_ring.position = Vector3(0.0, 0.04, 0.0)
	dance_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dance_ring.visible = false
	add_child(dance_ring)


func _set_face(expr: String) -> void:
	# мимика лица заменена на анимацию тела + пузырь эмоции (лицо базового меша без текстуры)
	face_expr = expr


func _show_bubble(emotion: String) -> void:
	var tex_id := emotion
	if tex_id.begins_with("dance_"):
		tex_id = "dance"
	if not _bubble_tex.has(tex_id):
		var path := "res://assets/textures/emotions/bubble_%s.png" % tex_id
		if ResourceLoader.exists(path):
			_bubble_tex[tex_id] = load(path)
		else:
			_bubble_tex[tex_id] = load("res://assets/textures/emotions/bubble_dance.png")
	bubble.texture = _bubble_tex[tex_id]
	bubble.visible = true
	bubble.modulate = Color(1, 1, 1, 1)
	_bubble_age = 0.0
	if bubble_tween != null and bubble_tween.is_valid():
		bubble_tween.kill()
	bubble.scale = Vector3(0.15, 0.15, 0.15)
	bubble_tween = create_tween()
	bubble_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bubble_tween.tween_property(bubble, "scale", Vector3.ONE, 0.28)


func _hide_bubble() -> void:
	if bubble_tween != null and bubble_tween.is_valid():
		bubble_tween.kill()
	if bubble != null:
		bubble.visible = false


func _travel(target: String) -> void:
	if target == state:
		return
	if playback == null and anim_tree != null:
		playback = anim_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if playback != null:
		playback.travel(target)
	state = target


func play_attack(kind: String) -> bool:
	if not is_ready_rig or seated or ko_active or not ATTACK_LEN.has(kind):
		return false
	if emotion_active:
		cancel_emotion(false)
	hit_active = false
	hit_timer = 0.0
	attack_kind = kind
	attack_active = true
	attack_timer = float(ATTACK_LEN[kind])
	land_timer = 0.0
	state = ""
	_travel(kind)
	return true


func play_hit(head: bool = false) -> void:
	if not is_ready_rig or ko_active:
		return
	if emotion_active:
		cancel_emotion(false)
	_cancel_attack()
	hit_active = true
	hit_timer = 0.43 if head else 0.33
	state = ""
	_travel("hit_head" if head else "hit_react")


func play_ko() -> void:
	if not is_ready_rig:
		return
	if emotion_active:
		cancel_emotion(false)
	_cancel_attack()
	hit_active = false
	hit_timer = 0.0
	ko_active = true
	seated = false
	state = ""
	_travel("ko")


func revive() -> void:
	if not is_ready_rig:
		return
	ko_active = false
	hit_active = false
	hit_timer = 0.0
	_cancel_attack()
	state = ""
	_travel("idle")


func _cancel_attack() -> void:
	attack_active = false
	attack_timer = 0.0
	attack_kind = ""


func set_seated(on: bool) -> void:
	if not is_ready_rig:
		return
	seated = on
	if on:
		_cancel_attack()
		hit_active = false
		hit_timer = 0.0
		cancel_emotion(false)
		emotion_time_left = 0.0
		land_timer = 0.0
		# приподнимаем модель над точкой сидения: сидячая анимация опускает таз на 0.54 м и отводит его назад
		var hs := visual.scale.y
		visual.position = Vector3(0.0, (SEAT_REF_H - SIT_HIPS_H) * hs, -SIT_BACK * hs)
		state = ""
		_travel("sit_idle")
	else:
		visual.position = Vector3.ZERO
		state = ""
		_travel("idle")


func set_locomotion(speed: float, on_floor: bool, vy: float) -> void:
	if not is_ready_rig or emotion_active or seated:
		return
	if attack_active or hit_active or ko_active:
		return
	if not on_floor:
		set_air_state(vy < 0.0)
		return
	if land_timer > 0.0:
		return
	if speed < 0.22:
		_travel("idle")
	elif speed < 3.55:
		var b := clampf(speed / 4.8, 0.02, 0.82)
		anim_tree.set("parameters/walk/blend_position", b)
		_travel("walk")
	else:
		_travel("run")


func set_air_state(is_falling: bool) -> void:
	if not is_ready_rig or emotion_active:
		return
	land_timer = 0.0
	_travel("fall" if is_falling else "jump")


func on_jump() -> void:
	if not is_ready_rig:
		return
	cancel_emotion(false)
	land_timer = 0.0
	_travel("jump")


func on_land() -> void:
	if not is_ready_rig:
		return
	cancel_emotion(false)
	land_timer = 0.30
	_travel("land")


func play_emotion(emotion: String) -> bool:
	if not is_ready_rig or not EMOTION_HOLD.has(emotion) or seated or attack_active or hit_active or ko_active:
		return false
	emotion_active = true
	current_emotion = emotion
	emotion_time_left = EMOTION_HOLD[emotion]
	land_timer = 0.0
	_travel(EMOTION_STATE[emotion])
	_set_face(EMOTION_EXPR[emotion])
	_show_bubble(emotion)
	if emote_overlay != null:
		if EmoteOverlay.is_overlay_dance(emotion):
			emote_overlay.start(emotion)
		else:
			emote_overlay.stop()
	if dance_ring != null:
		var is_dance := emotion in DANCE_RING_IDS
		dance_ring.visible = is_dance
		_ring_time = 0.0
		if is_dance and dance_ring_mat != null:
			var col := Color(1.0, 0.80, 0.30, 0.72)
			_ring_bpm = 122.0
			if EmoteOverlay.DANCE_META.has(emotion):
				var dm: Dictionary = EmoteOverlay.DANCE_META[emotion]
				var ac: Color = dm.get("accent", col)
				col = Color(ac.r, ac.g, ac.b, 0.78)
				_ring_bpm = float(dm.get("bpm", 120.0))
			dance_ring_mat.albedo_color = col
	return true


func cancel_emotion(go_idle: bool = true) -> void:
	if not emotion_active:
		return
	emotion_active = false
	current_emotion = ""
	emotion_time_left = 0.0
	_set_face("neutral")
	_hide_bubble()
	if emote_overlay != null:
		emote_overlay.stop()
	if dance_ring != null:
		dance_ring.visible = false
	if go_idle:
		state = ""
		_travel("idle")


func _finish_emotion() -> void:
	var finished := current_emotion
	emotion_active = false
	current_emotion = ""
	emotion_time_left = 0.0
	_set_face("neutral")
	_hide_bubble()
	if emote_overlay != null:
		emote_overlay.stop()
	if dance_ring != null:
		dance_ring.visible = false
	land_timer = 0.0
	state = ""
	_travel("idle")
	emotion_finished.emit(finished)


func _process(delta: float) -> void:
	if not is_ready_rig:
		return
	if bubble != null and bubble.visible:
		_bubble_age += delta
	if land_timer > 0.0:
		land_timer = maxf(0.0, land_timer - delta)
		if land_timer <= 0.0 and not emotion_active:
			state = ""
	if attack_active:
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_active = false
			attack_kind = ""
			state = ""
			if not emotion_active and not ko_active and not hit_active and not seated:
				_travel("idle")
	if hit_active:
		hit_timer -= delta
		if hit_timer <= 0.0:
			hit_active = false
			state = ""
			if not attack_active and not ko_active and not seated:
				_travel("idle")
	if emotion_active:
		emotion_time_left -= delta
		if dance_ring != null and dance_ring.visible:
			_ring_time += delta
			var pulse := 1.0 + 0.08 * sin(_ring_time * (_ring_bpm / 60.0) * TAU)
			dance_ring.scale = Vector3(pulse, 1.0, pulse)
		if emotion_time_left <= 0.0:
			_finish_emotion()


func get_bone_rotation_deg(bone: String) -> Vector3:
	if skeleton == null:
		return Vector3.ZERO
	var idx := skeleton.find_bone(bone)
	if idx < 0:
		return Vector3.ZERO
	var q := skeleton.get_bone_pose_rotation(idx)
	var e := q.get_euler() * 180.0 / PI
	return Vector3(snappedf(e.x, 0.1), snappedf(e.y, 0.1), snappedf(e.z, 0.1))


func has_active_animation() -> bool:
	return anim_player != null and anim_tree != null and anim_tree.active


func play_preview_emotion(emotion: String) -> void:
	play_emotion(emotion)
