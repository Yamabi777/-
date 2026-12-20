extends SceneTree
## Экспорт анимаций (character_anims.res) и описаний персонажей для Unity-порта.
## Запуск: Godot --headless --path <godot_root> --script res://tools/export_unity_characters.gd

const OUT := "res://OtradnayaUnity/Assets/StreamingAssets"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/anim"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/characters"))
	var lib: AnimationLibrary = load("res://resources/anim/character_anims.res")
	var clips := {}
	if lib != null:
		for clip_name in lib.get_animation_list():
			var a: Animation = lib.get_animation(String(clip_name))
			var tracks: Array = []
			for ti in a.get_track_count():
				var p := String(a.track_get_path(ti))
				var colon := p.rfind(":")
				if colon < 0:
					continue
				var bone := p.substr(colon + 1)
				var ttype := int(a.track_get_type(ti))
				var n := a.track_get_key_count(ti)
				var times: Array = []
				var vals: Array = []
				for k in n:
					times.append(snappedf(a.track_get_key_time(ti, k), 0.0001))
					var v: Variant = a.track_get_key_value(ti, k)
					if v is Quaternion:
						var q: Quaternion = v
						vals.append([snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001)])
					elif v is Vector3:
						var vv: Vector3 = v
						vals.append([snappedf(vv.x, 0.0001), snappedf(vv.y, 0.0001), snappedf(vv.z, 0.0001)])
				if ttype == Animation.TYPE_ROTATION_3D:
					tracks.append({"bone": bone, "type": "rot", "times": times, "vals": vals})
				elif ttype == Animation.TYPE_POSITION_3D:
					tracks.append({"bone": bone, "type": "pos", "times": times, "vals": vals})
			clips[String(clip_name)] = {"length": a.length, "loop": a.loop_mode != Animation.LOOP_NONE, "tracks": tracks}
			print("clip ", clip_name, " len=", snappedf(a.length, 0.01), " tracks=", tracks.size(), " loop=", a.loop_mode != Animation.LOOP_NONE)
	var f := FileAccess.open(OUT + "/anim/character_anims.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"clips": clips}))
	f.close()
	# персонажи
	var chars: Array = []
	var dir := DirAccess.open("res://resources/characters")
	if dir != null:
		for fn in dir.get_files():
			if not fn.ends_with(".tres"):
				continue
			var d: CharacterData = load("res://resources/characters/" + fn)
			if d == null:
				continue
			var acc: Array = []
			for a in d.accessories:
				acc.append(String(a))
			chars.append({
				"file": fn.get_basename(),
				"character_id": d.character_id, "display_name": d.display_name, "subtitle": d.subtitle,
				"height_scale": d.height_scale, "shoulder_scale": d.shoulder_scale,
				"skin_color": [d.skin_color.r, d.skin_color.g, d.skin_color.b],
				"hair_color": [d.hair_color.r, d.hair_color.g, d.hair_color.b],
				"top_color": [d.top_color.r, d.top_color.g, d.top_color.b],
				"bottom_color": [d.bottom_color.r, d.bottom_color.g, d.bottom_color.b],
				"accent_color": [d.accent_color.r, d.accent_color.g, d.accent_color.b],
				"shoe_color": [d.shoe_color.r, d.shoe_color.g, d.shoe_color.b],
				"hair_style": d.hair_style, "outfit_style": d.outfit_style,
				"accessories": acc, "is_hero": d.is_hero,
			})
	var f2 := FileAccess.open(OUT + "/characters/characters.json", FileAccess.WRITE)
	f2.store_string(JSON.stringify({"characters": chars}))
	f2.close()
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://assets/models/characters/male_base_mesh.glb"), ProjectSettings.globalize_path(OUT + "/characters/male_base_mesh.glb"))
	print("exported clips=", clips.size(), " characters=", chars.size())
	quit()
