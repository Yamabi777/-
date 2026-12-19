extends SceneTree
## Офлайн-ретаргет анимаций из Animation Library (Quaternius, CC0) на скелет male_base_mesh.glb.
## Запуск: --headless --path . --script res://tools/bake_character_anims.gd
## Результат: res://resources/anim/character_anims.res (AnimationLibrary с треками под BaseModel/base/metarig/Skeleton3D).

const SRC_SCENE := "res://assets/models/characters/anim_library_standard.glb"
const BASE_SCENE := "res://assets/models/characters/male_base_mesh.glb"
const OUT_PATH := "res://resources/anim/character_anims.res"
const SKEL_PATH := "BaseModel/base/metarig/Skeleton3D"
const FPS := 30.0

const CLIPS := {
	"idle": ["Idle", true],
	"walk": ["Walk", true],
	"run": ["Jog_Fwd", true],
	"jump": ["Jump_Start", false],
	"fall": ["Jump", true],
	"land": ["Jump_Land", false],
	"wave": ["Interact", false],
	"dance": ["Dance", true],
	"emote_joy": ["Dance", true],
	"emote_sad": ["Crouch_Idle", true],
	"emote_angry": ["Punch_Cross", false],
	"emote_surprise": ["Hit_Head", false],
	"emote_laugh": ["Idle_Talking", true],
	"emote_bow": ["PickUp_Table", false],
	"sit_idle": ["Sitting_Idle", true],
	"sit_enter": ["Sitting_Enter", false],
	"sit_exit": ["Sitting_Exit", false],
	"driving": ["Driving", true],
	# бой на кулаках: удары ускорены, чтобы комбо было быстрым и хлёстким
	"punch_jab": ["Punch_Jab", false, 1.75],
	"punch_cross": ["Punch_Cross", false, 1.65],
	"punch_hook": ["Punch_Enter", false, 1.60],
	"hit_react": ["Hit_Chest", false, 1.0],
	"hit_head": ["Hit_Head", false, 1.0],
	"ko": ["Death01", false, 1.0],
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var anim_scene: Node3D = (load(SRC_SCENE) as PackedScene).instantiate()
	root.add_child(anim_scene)
	var ap: AnimationPlayer = anim_scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var ask: Skeleton3D = anim_scene.find_child("Skeleton3D", true, false) as Skeleton3D
	var base_scene: Node3D = (load(BASE_SCENE) as PackedScene).instantiate()
	root.add_child(base_scene)
	var tsk: Skeleton3D = base_scene.find_child("Skeleton3D", true, false) as Skeleton3D
	print("bake: anim bones=", ask.get_bone_count(), " base bones=", tsk.get_bone_count(), " clips=", ap.get_animation_list().size())

	# соответствие костей: DEF-hips -> spine, DEF-neck -> spine.004, DEF-head -> spine.005, остальные DEF-xxx -> xxx
	var special := {"DEF-hips": "spine", "DEF-neck": "spine.004", "DEF-head": "spine.005"}
	var t_to_a := {}  # target bone idx -> anim bone idx
	for ai in ask.get_bone_count():
		var an := ask.get_bone_name(ai)
		if not an.begins_with("DEF-"):
			continue
		var tn: String = special.get(an, an.substr(4))
		var ti := tsk.find_bone(tn)
		if ti < 0:
			print("WARN: нет цели для ", an, " -> ", tn)
			continue
		t_to_a[ti] = ai
	var missing: Array = []
	for ai in ask.get_bone_count():
		var an2 := ask.get_bone_name(ai)
		if an2.begins_with("DEF-"):
			var tn2: String = special.get(an2, an2.substr(4))
			if tsk.find_bone(tn2) < 0:
				missing.append(an2)
	print("mapped=", t_to_a.size(), " missing=", missing)

	# порядок костей цели: родители раньше детей
	var tcount := tsk.get_bone_count()
	var depths: Array = []
	for i in tcount:
		var d := 0
		var p := tsk.get_bone_parent(i)
		while p >= 0:
			d += 1
			p = tsk.get_bone_parent(p)
		depths.append(d)
	var order: Array = []
	for i in tcount:
		order.append(i)
	order.sort_custom(func(a, b): return int(depths[a]) < int(depths[b]))
	var tparent: Array = []
	var trest_g: Array = []
	var trest_b: Array = []
	for i in tcount:
		tparent.append(tsk.get_bone_parent(i))
		var gr := tsk.get_bone_global_rest(i)
		trest_g.append(gr)
		trest_b.append(gr.basis.orthonormalized())
	var a_rest_inv: Array = []
	for i in ask.get_bone_count():
		a_rest_inv.append(ask.get_bone_global_rest(i).basis.orthonormalized().inverse())
	var hips_ai := ask.find_bone("DEF-hips")
	var hips_a_rest: Vector3 = ask.get_bone_global_rest(hips_ai).origin
	var spine_ti := tsk.find_bone("spine")
	var spine_rest: Vector3 = trest_g[spine_ti].origin

	# M переводит оси пространства Animation Library (+X влево, +Y вверх, +Z вперёд) в оси base mesh
	# (+X вперёд, +Y вверх, +Z вправо): X→-Z, Y→Y, Z→+X
	var M := Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0))
	var Minv := M.inverse()

	var lib := AnimationLibrary.new()
	for clip_name in CLIPS.keys():
		var src_name: String = CLIPS[clip_name][0]
		var is_loop: bool = CLIPS[clip_name][1]
		var src_a: Animation = ap.get_animation(src_name)
		if src_a == null:
			print("MISSING clip ", src_name)
			continue
		var dur: float = src_a.length
		var speed: float = float(CLIPS[clip_name][2]) if CLIPS[clip_name].size() > 2 else 1.0
		var dur_eff: float = dur / speed
		var steps: int = maxi(1, int(ceil(dur_eff * FPS)))
		var anim := Animation.new()
		anim.length = dur_eff
		anim.loop_mode = Animation.LOOP_LINEAR if is_loop else Animation.LOOP_NONE
		anim.step = 1.0 / FPS
		var bone_tracks := {}
		for ti in t_to_a.keys():
			var tt := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tt, NodePath("%s:%s" % [SKEL_PATH, tsk.get_bone_name(int(ti))]))
			anim.track_set_interpolation_type(tt, Animation.INTERPOLATION_LINEAR)
			bone_tracks[ti] = tt
		var spine_track := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(spine_track, NodePath("%s:%s" % [SKEL_PATH, "spine"]))
		anim.track_set_interpolation_type(spine_track, Animation.INTERPOLATION_LINEAR)

		ap.speed_scale = 0.0
		ap.play(src_name)
		var prev_q := {}
		for step in steps + 1:
			var t: float = minf(dur_eff, float(step) / FPS)
			ap.seek(minf(dur, t * speed), true)
			var hips_pose: Vector3 = ask.get_bone_global_pose(hips_ai).origin
			var glob_basis := {}
			for ti0 in order:
				var ti: int = int(ti0)
				var rest_r: Basis = trest_b[ti]
				var rg: Basis
				if t_to_a.has(ti):
					var ai: int = int(t_to_a[ti])
					var wa: Basis = ask.get_bone_global_pose(ai).basis.orthonormalized()
					# абсолютная ориентация кости из анимации, переведённая в оси base mesh:
					# T-поза ретаргета соответствует T-позе анимации, независимо от A-позы rest у base mesh
					rg = (M * wa).orthonormalized()
				else:
					rg = rest_r
				glob_basis[ti] = rg
				var pi: int = int(tparent[ti])
				var prg: Basis = glob_basis[pi] if pi >= 0 else Basis.IDENTITY
				var lb: Basis = prg.inverse() * rg
				var q: Quaternion = lb.orthonormalized().get_rotation_quaternion()
				if prev_q.has(ti) and q.dot(prev_q[ti]) < 0.0:
					q = -q
				prev_q[ti] = q
				if bone_tracks.has(ti):
					anim.rotation_track_insert_key(int(bone_tracks[ti]), t, q)
			var spine_pos: Vector3 = spine_rest + M * (hips_pose - hips_a_rest)
			anim.position_track_insert_key(spine_track, t, spine_pos)
		ap.stop()
		lib.add_animation(clip_name, anim)
		print("baked ", clip_name, " <- ", src_name, " len=", snappedf(dur_eff, 0.01), " speed=", snappedf(speed, 0.01), " keys=", steps + 1, " loop=", is_loop)

	var dir := ProjectSettings.globalize_path("res://resources/anim")
	DirAccess.make_dir_recursive_absolute(dir)
	var err := ResourceSaver.save(lib, OUT_PATH)
	print("SAVE ", OUT_PATH, " err=", err, " clips=", lib.get_animation_list().size())
	quit()
