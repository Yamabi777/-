extends SceneTree
## Headless: разгон до ~100 км/ч и резкий поворот, проверка крена и отсутствия переворота.
## Запуск: --headless --path <root> --script res://tools/test_roll.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("ROLL start")
	var root3 := Node3D.new()
	root.add_child(root3)
	var gb := StaticBody3D.new()
	gb.collision_layer = 1
	var gcs := CollisionShape3D.new()
	var gb_shape := BoxShape3D.new()
	gb_shape.size = Vector3(4000.0, 1.0, 4000.0)
	gcs.shape = gb_shape
	gcs.position = Vector3(0.0, -0.5, 0.0)
	gb.add_child(gcs)
	root3.add_child(gb)
	var v := Vehicle.new()
	var spot := {"x": 0.0, "z": 0.0, "yaw": 0.0, "model": "sedan", "color": 1, "name": "Roll test", "accessible": true}
	v.setup(spot, 0, 1, false)
	root3.add_child(v)
	var dummy := Player.new()
	root3.add_child(dummy)
	dummy.set_physics_process(false)
	v.set_driver(dummy)
	for i in 20:
		await physics_frame
	# разгон до целевой скорости
	Input.action_press("move_forward")
	var target_kmh := 100.0
	var reached := false
	for i in 600:
		await physics_frame
		if v.get_speed_kmh() >= target_kmh and not reached:
			reached = true
			print("ROLL reached=", snappedf(v.get_speed_kmh(), 0.1), " kmh at t=", i + 1, " contacts=", _contacts(v))
	for i in 300:
		await physics_frame
		if v.get_speed_kmh() >= target_kmh and not reached:
			reached = true
			print("ROLL reached=", snappedf(v.get_speed_kmh(), 0.1), " kmh at t=", 600 + i + 1, " contacts=", _contacts(v))
	print("ROLL top kmh=", snappedf(v.get_speed_kmh(), 0.1), " y=", snappedf(v.global_position.y, 0.01), " contacts=", _contacts(v))
	# резкий поворот влево на скорости
	Input.action_press("move_left")
	for i in 300:
		await physics_frame
		if i % 30 == 29:
			var right := v.global_transform.basis.x
			var roll := asin(clampf(right.y, -1.0, 1.0))
			var flipped := right.y < -0.6 or (v.global_transform.basis.y.y < 0.0)
			print("ROLL t=", 900 + i + 1, " kmh=", snappedf(v.get_speed_kmh(), 0.1), " roll=", snappedf(rad_to_deg(roll), 0.1), " flipped=", flipped, " contacts=", _contacts(v))
	Input.action_release("move_left")
	Input.action_release("move_forward")
	var right_last := v.global_transform.basis.x
	var flip := right_last.y < -0.6 or (v.global_transform.basis.y.y < 0.0)
	print("ROLL final roll=", snappedf(rad_to_deg(asin(clampf(right_last.y, -1.0, 1.0))), 0.1), " flipped=", flip, " y=", snappedf(v.global_position.y, 0.01))
	print("ROLL done fails=", (1 if flip else 0))
	quit()


func _contacts(v: Vehicle) -> String:
	var s := ""
	for w in v.wheels:
		s += "1" if w.is_in_contact() else "0"
	return s