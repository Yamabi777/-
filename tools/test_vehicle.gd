extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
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
	var spot := {"x": 0.0, "z": 0.0, "yaw": 0.0, "model": "sedan", "color": 0, "name": "Test car", "accessible": true}
	v.setup(spot, 0, 0, false)
	root3.add_child(v)
	var dummy := Player.new()
	root3.add_child(dummy)
	dummy.set_physics_process(false)
	v.set_driver(dummy)
	for i in 30:
		await physics_frame
	print("IDLE rest pos=", v.global_position, " rot=", v.global_rotation, " contacts=", _contacts(v))
	Input.action_press("move_forward")
	for i in 300:
		await physics_frame
		if i % 30 == 29:
			print("t=", i + 1, " str=", Input.get_action_strength("move_forward"), " eng=", snappedf(v.engine_force, 1.0), " brk=", snappedf(v.brake, 0.1), " kmh=", snappedf(v.get_speed_kmh(), 0.1), " y=", snappedf(v.global_position.y, 0.01), " z=", snappedf(v.global_position.z, 0.1), " contacts=", _contacts(v))
	Input.action_release("move_forward")
	Input.action_press("move_back")
	for i in 180:
		await physics_frame
		if i % 30 == 29:
			print("BRAKE t=", i + 1, " kmh=", snappedf(v.get_speed_kmh(), 0.1), " eng=", snappedf(v.engine_force, 1.0), " brk=", snappedf(v.brake, 0.1), " z=", snappedf(v.global_position.z, 0.1))
	Input.action_release("move_back")
	Input.action_press("jump")
	for i in 90:
		await physics_frame
	print("HANDBRAKE kmh=", snappedf(v.get_speed_kmh(), 0.1))
	Input.action_release("jump")
	# СЂСѓР»СЊ
	# фары
	Input.action_press("lights")
	for li in 3:
		await physics_frame
	Input.action_release("lights")
	await physics_frame
	print("LIGHTS on=", v.lights_on, " spot_visible=", v.headspots.size() > 0 and v.headspots[0].visible, " head_emission=", snappedf(v.head_mat.emission_energy_multiplier, 0.1))
	Input.action_press("lights")
	for li in 3:
		await physics_frame
	Input.action_release("lights")
	await physics_frame
	print("LIGHTS off=", not v.lights_on, " spot_visible=", v.headspots.size() > 0 and v.headspots[0].visible)
	Input.action_press("move_forward")
	Input.action_press("move_left")
	for i in 120:
		await physics_frame
	Input.action_release("move_left")
	Input.action_release("move_forward")
	print("TURN pos=", v.global_position, " rot_y=", snappedf(v.global_rotation.y, 0.01), " kmh=", snappedf(v.get_speed_kmh(), 0.1))
	quit()


func _contacts(v: Vehicle) -> String:
	var s := ""
	for w in v.wheels:
		s += "1" if w.is_in_contact() else "0"
	return s

