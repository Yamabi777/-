extends SceneTree
## Окно: проверка процедурной эмоции «Тренд» (из видео) — ключевые позы.
## Снимки: docs/screenshots/_emote_*.png (сводка собирается отдельно).
## Запуск: --path ... --script res://tools/screenshots_emote.gd

var _rig: CharacterRig


func _init() -> void:
	call_deferred("_run")


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(name + ".png"))
	print("EMOTESHOT ", name)


func _run() -> void:
	print("EMOTESHOT start")
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.19, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.68, 0.74)
	e.ambient_light_energy = 0.8
	env.environment = e
	world.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-42.0, 150.0, 0.0)
	dl.light_energy = 1.25
	world.add_child(dl)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12.0, 12.0)
	floor_mi.mesh = pm
	floor_mi.material_override = MatLib.flat_material(Color(0.22, 0.24, 0.25), 0.85)
	world.add_child(floor_mi)
	_rig = CharacterRig.new()
	world.add_child(_rig)
	var data: CharacterData = load("res://resources/characters/igor.tres")
	_rig.setup(data, false)
	_rig.position = Vector3(0.0, 0.0, 0.0)
	var cam := Camera3D.new()
	cam.fov = 46.0
	cam.near = 0.08
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0.35, 1.25, -3.4), Vector3(0.0, 0.95, 0.0), Vector3.UP)
	cam.current = true
	await create_timer(0.5).timeout
	var ok := _rig.play_emotion("vibe")
	print("EMOTESHOT play=", ok, " hold=", CharacterRig.EMOTION_HOLD.get("vibe"))
	var t0 := Time.get_ticks_msec()
	var marks := [[0.9, "01_march_a"], [1.4, "02_march_b"], [2.2, "03_march_c"], [4.0, "04_spin"], [5.75, "05_open"], [6.9, "06_hands_up"], [8.1, "07_star_a"], [8.6, "08_star_b"], [9.15, "09_down"], [9.9, "10_finish"]]
	for m in marks:
		var target_ms := int(float(m[0]) * 1000.0)
		while Time.get_ticks_msec() - t0 < target_ms:
			await process_frame
		await _shot("_emote_" + String(m[1]))
	await create_timer(0.8).timeout
	print("EMOTESHOT after hold active=", _rig.emotion_active, " state=", _rig.state)
	quit()