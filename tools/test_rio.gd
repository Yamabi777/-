extends SceneTree
## Headless: Kia Rio — разгон до 200 км/ч, устойчивость, торможение.
## Запуск: --headless --path <root> --script res://tools/test_rio.gd

var _fails: int = 0


func _check(title: String, ok: bool, info: String = "") -> void:
	print(("RIO OK " if ok else "RIO FAIL ") + title + (" " + info if info != "" else ""))
	if not ok:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _contacts(v: Vehicle) -> String:
	var s := ""
	for w in v.wheels:
		s += "1" if w.is_in_contact() else "0"
	return s


func _run() -> void:
	print("RIO start")
	var root3 := Node3D.new()
	root.add_child(root3)
	var gb := StaticBody3D.new()
	gb.collision_layer = 1
	var gcs := CollisionShape3D.new()
	var gb_shape := BoxShape3D.new()
	gb_shape.size = Vector3(6000.0, 1.0, 6000.0)
	gcs.shape = gb_shape
	gcs.position = Vector3(0.0, -0.5, 0.0)
	gb.add_child(gcs)
	root3.add_child(gb)
	var v := Vehicle.new()
	var spot := {"x": 0.0, "z": 0.0, "yaw": 0.0, "model": "rio", "color": 0, "name": "Kia Rio у парка", "accessible": true}
	v.setup(spot, 0, 0, false)
	root3.add_child(v)
	_check("rio model built", v.using_rio and v.model_name == "rio", "using_rio=" + str(v.using_rio) + " wheels=" + str(v.model_wheels.size()))
	_check("rio params", absf(v.top_speed_kmh - 200.0) < 0.1, "top=" + str(v.top_speed_kmh) + " power=" + str(v.engine_power))
	var dummy := Player.new()
	root3.add_child(dummy)
	dummy.set_physics_process(false)
	v.set_driver(dummy)
	for i in 30:
		await physics_frame
	print("RIO rest pos=", v.global_position, " deg=", v.global_rotation_degrees, " contacts=", _contacts(v))
	Input.action_press("move_forward")
	var reached := false
	var reached_ms := 0
	var top := 0.0
	var t0 := Time.get_ticks_msec()
	for i in 1400:
		await physics_frame
		var kmh := v.get_speed_kmh()
		if kmh > top:
			top = kmh
		if kmh >= 195.0 and not reached:
			reached = true
			reached_ms = Time.get_ticks_msec() - t0
			print("RIO reached 195 at frame=", i, " kmh=", snappedf(kmh, 0.1), " t_ms=", reached_ms)
		if i % 120 == 119:
			print("RIO t=", i + 1, " kmh=", snappedf(kmh, 0.1), " y=", snappedf(v.global_position.y, 0.01), " contacts=", _contacts(v), " roll_deg=", snappedf(rad_to_deg(asin(clampf(v.global_transform.basis.x.y, -1.0, 1.0))), 0.1))
	Input.action_release("move_forward")
	_check("rio reached 195+ km/h", reached and top >= 195.0, "top=" + str(snappedf(top, 0.1)) + " km/h t=" + str(reached_ms) + " ms")
	# торможение
	var kmh_before := v.get_speed_kmh()
	Input.action_press("move_back")
	var stop_frames := 0
	for i in 600:
		await physics_frame
		if v.get_speed_kmh() < 4.0:
			stop_frames = i + 1
			break
	Input.action_release("move_back")
	_check("rio brakes", stop_frames > 0 and stop_frames < 400, "from=" + str(snappedf(kmh_before, 0.1)) + " km/h stop_frames=" + str(stop_frames) + " (~" + str(snappedf(stop_frames / 60.0, 0.01)) + " s)")
	var y_after := v.global_position.y
	_check("rio stayed upright", absf(rad_to_deg(asin(clampf(v.global_transform.basis.x.y, -1.0, 1.0)))) < 25.0 and v.global_transform.basis.y.y > 0.8, "y=" + str(snappedf(y_after, 0.01)))
	print("RIO done fails=", _fails)
	quit(1 if _fails > 0 else 0)