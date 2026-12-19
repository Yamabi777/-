extends SceneTree
## Окно: экран выбора героя с сетевым блоком (Radmin VPN) и лобби хоста.
## Снимок: 41-net-lobby.png. Запуск: --path ... --script res://tools/screenshots_net.gd

func _init() -> void:
	call_deferred("_run")


func _shot(file_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(file_name + ".png"))
	print("NETSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(1.2).timeout
	await _shot("_net_select_idle")
	main._on_net_host_requested("igor")
	await create_timer(1.0).timeout
	print("NETSHOT mode=", main.net.mode, " buttons host=", main.select_ui.net_host_btn.disabled, " join=", main.select_ui.net_join_btn.disabled,
		" leave_visible=", main.select_ui.net_leave_btn.visible, " start_text=", main.select_ui.start_btn.text,
		" status=", main.select_ui.net_status_lbl.text, " lobby=", main.select_ui.net_lobby_lbl.text.replace("\n", " | "))
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.remove_absolute(dir.path_join("_net_select_idle.png"))
	await _shot("41-net-lobby")
	main.net.leave()
	await create_timer(0.3).timeout
	quit()
