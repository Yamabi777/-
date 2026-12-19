extends SceneTree
## Окно: Kia Rio в студии (49–51) и баннеры/билборды в Отрадной (52–53).
## Запуск: --path ... --script res://tools/screenshots_deliver.gd

var _main = null
var _cam: Camera3D


func _init() -> void:
	call_deferred("_run")


func _shot(file_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(file_name + ".png"))
	print("DELSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _studio_shot(file_name: String, pos: Vector3, target: Vector3, fov: float = 42.0) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(pos, target, Vector3.UP)
	_cam.current = true
	await create_timer(0.35).timeout
	await _shot(file_name)


func _run() -> void:
	print("DELSHOT start")
	# ---------- 1. Студия: Kia Rio ----------
	var studio := Node3D.new()
	root.add_child(studio)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.70)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.74, 0.80)
	e.ambient_light_energy = 0.9
	env.environment = e
	studio.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-42.0, 35.0, 0.0)
	dl.light_energy = 1.35
	dl.shadow_enabled = true
	studio.add_child(dl)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60.0, 60.0)
	floor_mi.mesh = pm
	floor_mi.material_override = MatLib.flat_material(Color(0.30, 0.31, 0.32), 0.85)
	studio.add_child(floor_mi)
	var rio := Vehicle.new()
	var spot := {"x": 0.0, "z": 0.0, "yaw": 0.0, "model": "rio", "color": 0, "name": "Kia Rio", "accessible": false}
	rio.setup(spot, 0, 0, true)
	studio.add_child(rio)
	rio.global_position = Vector3(0.0, 0.02, 0.0)
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 1200.0
	studio.add_child(_cam)
	await create_timer(0.4).timeout
	await _studio_shot("49-rio-front", Vector3(-2.7, 1.35, -4.5), Vector3(0.0, 0.72, 0.0))
	await _studio_shot("50-rio-rear", Vector3(2.9, 1.45, 4.7), Vector3(0.0, 0.72, 0.0))
	await _studio_shot("51-rio-side", Vector3(-5.6, 1.05, 0.25), Vector3(0.0, 0.70, 0.0))
	studio.queue_free()
	await process_frame

	# ---------- 2. Баннеры в Отрадной ----------
	var main = load("res://scenes/main.tscn").instantiate()
	_main = main
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.8).timeout
	main._on_start_requested("igor")
	var t0 := Time.get_ticks_msec()
	while not main.game_started and Time.get_ticks_msec() - t0 < 170000:
		await process_frame
	if not main.game_started:
		print("DELSHOT failed: game not started")
		quit()
		return
	await create_timer(1.4).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(12.2)
	main.hud.visible = false
	_cam = Camera3D.new()
	_cam.name = "DelCamera"
	_cam.near = 0.08
	_cam.far = 2200.0
	root.add_child(_cam)
	main.set_process(false)
	main.world.update_streaming(main.player.global_position, true)
	var boards: Array = main.world.landmarks.get("billboards", [])
	print("DELSHOT billboards=", boards.size(), " count=", main.world.landmarks.get("billboard_count", -1))
	var shown_heroes := 0
	var shown_fab := 0
	for b in boards:
		var kind := String(b.get("kind", ""))
		if kind == "heroes" and shown_heroes >= 1:
			continue
		if kind == "fabrika" and shown_fab >= 1:
			continue
		var x := float(b["x"])
		var z := float(b["z"])
		var yaw := float(b["yaw"])
		var cy := float(b["cy"])
		var b2 := Basis(Vector3.UP, yaw)
		var fwd := b2 * Vector3(0.0, 0.0, 1.0)
		var pos := Vector3(x, cy, z) + fwd * 9.5 + Vector3(0.0, 0.6, 0.0)
		main.world.update_streaming(pos, false)
		_cam.fov = 55.0
		_cam.look_at_from_position(pos, Vector3(x, cy - 0.1, z), Vector3.UP)
		_cam.current = true
		await create_timer(1.1).timeout
		if kind == "heroes":
			await _shot("52-banner-heroes")
			shown_heroes += 1
		else:
			await _shot("53-billboard-fabrika")
			shown_fab += 1
		if shown_heroes >= 1 and shown_fab >= 1:
			break
	quit()