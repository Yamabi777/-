extends SceneTree
## Линейка героев и прохожих: docs/screenshots/31-heroes.png, 32-npcs.png.
## Запуск: --path ... --script res://tools/screenshots_characters.gd

const HEROES := ["igor", "eldar", "pgf", "dima", "spartak", "narych", "nikita"]
const NPCS := ["npc_pass1", "npc_pass2", "npc_cossack", "npc_schooler"]

var _stage: Node3D
var _cam: Camera3D


func _init() -> void:
	call_deferred("_run")


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(name + ".png"))
	print("CHARSHOT ", name)


func _build_stage() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.075, 0.10, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.95, 0.86)
	key.light_energy = 1.0
	key.shadow_enabled = true
	_stage.add_child(key)
	key.look_at_from_position(Vector3(2.2, 3.8, -3.4), Vector3(0.0, 1.0, 0.0), Vector3.UP)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.74, 0.82, 1.0)
	fill.light_energy = 0.45
	fill.omni_range = 9.0
	fill.position = Vector3(-2.6, 1.8, -2.6)
	_stage.add_child(fill)
	var floor_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(12.0, 0.1, 6.0)
	floor_mi.mesh = bm
	floor_mi.material_override = MatLib.flat_material(Color(0.13, 0.155, 0.16), 0.85)
	floor_mi.position = Vector3(0.0, -0.05, 0.0)
	_stage.add_child(floor_mi)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_cam.near = 0.08
	_cam.far = 60.0
	_stage.add_child(_cam)
	_cam.look_at_from_position(Vector3(0.0, 1.22, 7.6), Vector3(0.0, 0.98, 0.0), Vector3.UP)
	_cam.current = true


func _spawn_line(ids: Array, spacing: float) -> Array:
	var rigs: Array = []
	for i in ids.size():
		var d: CharacterData = load("res://resources/characters/%s.tres" % str(ids[i]))
		if d == null:
			print("MISSING ", ids[i])
			continue
		var rig := CharacterRig.new()
		_stage.add_child(rig)
		rig.setup(d, false)
		rig.position = Vector3((float(i) - float(ids.size() - 1) * 0.5) * spacing, 0.0, 0.0)
		rig.rotation.y = PI
		rig.set_locomotion(0.0, true, 0.0)
		rigs.append(rig)
	return rigs


func _run() -> void:
	print("CHARACTERS start")
	_build_stage()
	var rigs: Array = _spawn_line(HEROES, 0.98)
	await create_timer(1.2).timeout
	await _shot("31-heroes")
	for r in rigs:
		r.queue_free()
	await process_frame
	rigs = _spawn_line(NPCS, 1.15)
	await create_timer(1.2).timeout
	await _shot("32-npcs")
	print("CHARACTERS done")
	quit()
