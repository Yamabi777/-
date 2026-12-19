extends SceneTree
func _init(): call_deferred("_run")
func _shot(name: String):
    await process_frame
    await RenderingServer.frame_post_draw
    var img: Image = root.get_texture().get_image()
    img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name + ".png"))
    print("CARSHOT ", name)
func _run():
    var w = WorldBuilder.new()
    root.add_child(w)
    w._ensure_loaded()
    var ec = EnvironmentController.new()
    root.add_child(ec)
    ec.setup(w)
    ec.set_time(15.0)
    ec.speed_idx = 3
    var g = MeshInstance3D.new()
    var pm = PlaneMesh.new(); pm.size = Vector2(80, 80)
    g.mesh = pm
    g.material_override = MatLib.world_material("asphalt", Color(0.55, 0.55, 0.58), 0.35, 1.0)
    root.add_child(g)
    var v = Vehicle.new()
    v.setup({"x": 0.0, "z": 0.0, "yaw": 0.0, "model": "granta", "color": 0, "name": "Лада Гранта", "accessible": true}, 0, 0, false)
    root.add_child(v)
    var dummy = Player.new(); root.add_child(dummy); dummy.set_physics_process(false)
    await physics_frame
    await create_timer(0.8).timeout
    print("REST origin=", v.global_position)
    var cam = Camera3D.new(); cam.fov = 42.0; cam.near = 0.05; cam.far = 200.0
    root.add_child(cam)
    var shots = [
        ["_car_front34", Vector3(-4.6, 1.75, -5.2), Vector3(0.0, 0.72, -0.15)],
        ["_car_rear34", Vector3(4.4, 1.65, 5.0), Vector3(0.0, 0.75, 0.1)],
        ["_car_side", Vector3(-6.6, 1.25, 0.0), Vector3(0.0, 0.72, 0.0)],
        ["_car_front", Vector3(0.0, 1.15, -6.0), Vector3(0.0, 0.72, 0.0)],
        ["_car_rear", Vector3(0.0, 1.25, 6.2), Vector3(0.0, 0.76, 0.0)],
    ]
    for sh in shots:
        cam.look_at_from_position(sh[1], sh[2], Vector3.UP)
        cam.current = true
        await create_timer(0.25).timeout
        await _shot(sh[0])
    # ночь с фарами
    ec.set_time(22.0)
    v._set_lights(true)
    cam.look_at_from_position(Vector3(-3.8, 1.6, -5.6), Vector3(0.0, 0.72, -0.3), Vector3.UP)
    await create_timer(0.3).timeout
    await _shot("_car_night")
    # салон
    v._set_lights(false)
    ec.set_time(14.0)
    var vc: Camera3D = v.cam
    v.driver = dummy
    v.cam_mode = 2
    v.set_process(false)
    cam.current = false
    vc.global_transform = Transform3D(v.global_transform.basis, v.global_transform * Vector3(0.0, 1.16, -0.95)).looking_at(v.global_transform * Vector3(0.0, 0.95, -12.0), Vector3.UP)
    vc.current = true
    await create_timer(0.3).timeout
    await _shot("_car_cockpit")
    print("CAR LOOK done")
    quit()
