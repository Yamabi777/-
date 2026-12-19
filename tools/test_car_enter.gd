extends SceneTree
## Проверка посадки в автомобиль через реальное действие enter_vehicle (F).

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._on_start_requested("igor")
	var t0 := Time.get_ticks_msec()
	while not main.game_started and Time.get_ticks_msec() - t0 < 150000:
		await process_frame
	var p = main.player
	print("VEHICLES accessible=", main.accessible_vehicles.size(), " player_vehicles=", p.vehicles.size())
	var v = main.accessible_vehicles[0]
	print("CAR title=", v.title, " pos=", v.global_position)
	var stand: Vector3 = v.global_position + Vector3(1.6, 0.15, 0.4)
	p.global_position = stand
	p.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	print("BEFORE prompt=", p.prompt_text.replace("\n", " | "), " dist=", snappedf(Vector2(p.global_position.x - v.global_position.x, p.global_position.z - v.global_position.z).length(), 0.01))
	Input.action_press("enter_vehicle")
	await physics_frame
	await physics_frame
	Input.action_release("enter_vehicle")
	await physics_frame
	await physics_frame
	print("AFTER controlled=", p.controlled_vehicle != null, " active=", p.active, " driver=", v.driver != null, " cam=", v.cam.current if v.cam != null else false, " player_pos=", p.global_position)
	if p.controlled_vehicle != null:
		Input.action_press("move_forward")
		for i in 60:
			await physics_frame
		Input.action_release("move_forward")
		await physics_frame
		print("DRIVE kmh=", snappedf(v.get_speed_kmh(), 0.1), " moved=", snappedf(v.global_position.distance_to(stand), 0.1))
		Input.action_press("enter_vehicle")
		await physics_frame
		await physics_frame
		Input.action_release("enter_vehicle")
		await physics_frame
		await physics_frame
		print("EXIT in_car=", p.controlled_vehicle != null, " active=", p.active)
	quit()
