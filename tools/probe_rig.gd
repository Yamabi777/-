extends SceneTree
## Headless-проба: список костей скелета персонажа, rest-позы и глобальные оси ключевых костей.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rig := CharacterRig.new()
	root.add_child(rig)
	await process_frame
	await process_frame
	var data: CharacterData = load("res://resources/characters/igor.tres")
	rig.setup(data, false)
	await process_frame
	var sk := rig.skeleton
	print("RIGPROBE bones=", sk.get_bone_count())
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		var rest := sk.get_bone_rest(i)
		if nm in ["spine", "spine.001", "spine.002", "spine.003", "spine.004", "spine.005", "shoulder.L", "shoulder.R", "upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R", "hand.L", "hand.R", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R", "toe.L", "toe.R", "pelvis", "heel.02.L", "heel.02.R"]:
			var par := sk.get_bone_parent(i)
			var pnm := sk.get_bone_name(par) if par >= 0 else "-"
			var e := rest.basis.get_euler() * 180.0 / PI
			var gp := sk.get_bone_global_rest(i)
			var ge := gp.basis.get_euler() * 180.0 / PI
			print("RIGPROBE bone=", nm, " parent=", pnm, " rest_pos=", rest.origin.snapped(Vector3(0.01, 0.01, 0.01)), " rest_euler=", e.snapped(Vector3(0.1, 0.1, 0.1)), " global_pos=", gp.origin.snapped(Vector3(0.01, 0.01, 0.01)), " global_euler=", ge.snapped(Vector3(0.1, 0.1, 0.1)))
	# список всех костей кратко
	var names: Array = []
	for i in sk.get_bone_count():
		names.append(sk.get_bone_name(i))
	print("RIGPROBE all=", names)
	# посмотреть один трек из волны: что за кости и значения
	var anim_player := rig.anim_player
	if anim_player != null:
		var anim := anim_player.get_animation("wave")
		if anim != null:
			print("RIGPROBE wave tracks=", anim.get_track_count(), " len=", anim.length)
			for ti in anim.get_track_count():
				var p := anim.track_get_path(ti)
				var kt := anim.track_get_key_count(ti)
				if kt > 0 and String(p).contains("upper_arm"):
					print("RIGPROBE wave track ", p, " type=", anim.track_get_type(ti), " k0=", anim.track_get_key_value(ti, 0), " k_mid=", anim.track_get_key_value(ti, kt / 2))
	quit()
