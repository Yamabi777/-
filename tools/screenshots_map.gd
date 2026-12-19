extends SceneTree
## Окно: проверка карты и мини-карты в игре — парк, река Уруп и вода.
## Снимки: 38-minimap-park.png (мини-карта в парке), 39-big-map.png (большая карта), 40-minimap-urup.png (мини-карта у Урупа).
## Запуск: --path ... --script res://tools/screenshots_map.gd

var _main = null


func _init() -> void:
	call_deferred("_run")


func _shot(file_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(file_name + ".png"))
	print("MAPSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _run() -> void:
	print("MAPSHOT start")
	var main = load("res://scenes/main.tscn").instantiate()
	_main = main
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.8).timeout
	main._on_start_requested("igor")
	var t0 := Time.get_ticks_msec()
	while not main.game_started and Time.get_ticks_msec() - t0 < 160000:
		await process_frame
	if not main.game_started:
		print("MAPSHOT failed: game not started")
		quit()
		return
	await create_timer(1.3).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(11.8)
	main.env.speed_idx = 3
	var p: Player = main.player

	# --- парк Японской софоры ---
	p.global_position = Vector3(-40.0, 0.1, 330.0)
	p.velocity = Vector3.ZERO
	p.yaw = 0.0
	p.piv.rotation.y = p.yaw
	p.rig.rotation.y = p.yaw
	await create_timer(1.3).timeout
	print("MAPPARK loc=", main._loc_name, " tag=", main.hud.minimap.area_label,
		" map_tex=", main.hud.minimap.tex.resource_path.get_file(),
		" size=", main.hud.minimap.tex.get_width(), "x", main.hud.minimap.tex.get_height())
	await _shot("38-minimap-park")

	# --- большая карта ---
	main.hud.toggle_big_map()
	await create_timer(0.6).timeout
	print("BIGMAP visible=", main.hud.big_map_overlay.visible,
		" tex=", main.hud.big_map.tex.resource_path.get_file(),
		" size=", main.hud.big_map.tex.get_width(), "x", main.hud.big_map.tex.get_height())
	await _shot("39-big-map")
	main.hud.toggle_big_map()
	await create_timer(0.4).timeout

	# --- берег реки Уруп ---
	p.global_position = Vector3(738.0, 0.1, 300.0)
	p.velocity = Vector3.ZERO
	p.yaw = -PI * 0.5
	p.piv.rotation.y = p.yaw
	p.rig.rotation.y = p.yaw
	await create_timer(1.3).timeout
	print("MAPURUP loc=", main._loc_name, " tag=", main.hud.minimap.area_label, " pos=", p.global_position)
	await _shot("40-minimap-urup")

	# проверка названий мест
	print("MAPPARK names square=", main._location_name(Vector3(-200.0, 0.1, 300.0)),
		" | rings=", main._location_name(Vector3(110.0, 0.1, 300.0)),
		" | river=", main._location_name(Vector3(790.0, 0.1, 300.0)),
		" | bank=", main._location_name(Vector3(738.0, 0.1, 300.0)),
		" | bridge=", main._location_name(Vector3(174.0, 0.1, -925.0)))
	await create_timer(0.3).timeout
	quit()
