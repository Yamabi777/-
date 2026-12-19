class_name InteriorBuilder
extends RefCounted
## Каркас здания с интерьером: оболочка, крыша, окна, двери, отделка и базовые строительные функции.
## Внутренние координаты: u — вдоль фасада, v — вглубь от входной стены, y — вверх.

var world: WorldBuilder
var cfg: Dictionary
var bd: Dictionary
var root: Node3D
var mb: MeshBatch
var body: StaticBody3D
var front: String
var out_l: Vector3
var door_tangent: Vector3
var cbasis: Basis
var w: float
var d: float
var t: float = 0.30
var IW: float
var ID: float
var wall_h: float
var levels: int
var ceiling_h: float = 2.62
var door_total: float = 1.12
var door_h: float = 2.16
var interior_top: float = 2.62
var facade_mat: Material
var trim_mat: Material
var trim_int_mat: Material
var roof_mat: Material
var roof_trim_mat: Material
var roof_kind: String = "gable"
var roof_h: float = 2.2
var floor_mat: Material
var ceiling_mat: Material
var wallpaper_a: Material
var wallpaper_b: Material
var door_color: Color = Color(0.34, 0.23, 0.15)
var sign_text: String = ""
var sign_color: Color = Color(0.10, 0.22, 0.34)
var sign_width: float = 6.0
var sign_y: float = 3.2
var sign_font: int = 96
var lights: Array = []
var labels: Array = []
var doors: Array = []
var furn: Dictionary = {}
var _rng: RandomNumberGenerator


func setup(b_world: WorldBuilder, b_cfg: Dictionary, b_bd: Dictionary) -> void:
	world = b_world
	cfg = b_cfg
	bd = b_bd
	_rng = RandomNumberGenerator.new()
	_rng.seed = int(bd["id"]) * 7919
	w = float(bd["w"])
	d = float(bd["d"])
	front = String(bd["front"])
	out_l = _front_out(front)
	door_tangent = Vector3.UP.cross(out_l).normalized()
	cbasis = _canon_basis(front)
	IW = (w - 2.0 * t) if front in ["nz", "pz"] else (d - 2.0 * t)
	ID = (d - 2.0 * t) if front in ["nz", "pz"] else (w - 2.0 * t)
	levels = int(cfg.get("levels", 1))
	wall_h = float(cfg.get("wall_h", 3.2))
	ceiling_h = 5.28 if levels >= 2 else 2.62
	interior_top = ceiling_h
	door_total = float(cfg.get("door_total", 1.12))
	# материалы
	facade_mat = world.facade_mats.get(cfg.get("facade", "plaster_cream"), world.facade_mats["plaster_cream"])
	trim_mat = world.trim_mats.get(cfg.get("trim", "white"), world.trim_mats["white"])
	trim_int_mat = world.trim_mats["white"]
	roof_mat = world.roof_mats.get(cfg.get("roof_mat", "slate"), world.roof_mats["slate"])
	roof_trim_mat = world.extra_mats["metal_dark"]
	roof_kind = cfg.get("roof_kind", "gable")
	roof_h = float(cfg.get("roof_h", 2.2))
	floor_mat = MatLib.world_material("wood", Color(1.12, 0.92, 0.72), 0.62, 0.86) if cfg.get("floor", "wood") == "wood" else MatLib.world_material("paving", Color(0.88, 0.86, 0.80), 0.85, 0.82)
	ceiling_mat = MatLib.world_material("plaster", Color(0.98, 0.97, 0.93), 0.55, 0.95)
	var wp_tint: Color = cfg.get("wallpaper_tint", Color(0.95, 0.88, 0.76))
	wallpaper_a = MatLib.world_material("wallpaper_a", wp_tint, 0.9, 0.95)
	wallpaper_b = MatLib.world_material("wallpaper_b", wp_tint.darkened(0.08), 0.9, 0.95)
	_furniture_materials()
	sign_text = String(cfg.get("sign", ""))
	if cfg.has("door_color"):
		door_color = cfg["door_color"]
	if cfg.has("sign_color"):
		sign_color = cfg["sign_color"]
	if cfg.has("sign_width"):
		sign_width = float(cfg["sign_width"])
	if cfg.has("sign_y"):
		sign_y = float(cfg["sign_y"])
	if cfg.has("sign_font"):
		sign_font = int(cfg["sign_font"])
	# узел здания в мире
	root = Node3D.new()
	root.name = "Enterable_%s_%d" % [cfg.get("role", "house"), int(bd["id"])]
	root.position = Vector3(float(bd["cx"]), 0.0, float(bd["cz"]))
	root.rotation.y = float(bd["rot_y"])
	world.get_chunk_at(float(bd["cx"]), float(bd["cz"])).add_child(root)
	mb = MeshBatch.new()
	body = StaticBody3D.new()
	body.name = "Structure"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)


func _furniture_materials() -> void:
	furn = {
		"wood_light": MatLib.world_material("wood", Color(1.35, 1.12, 0.85), 1.1, 0.86),
		"wood_mid": MatLib.world_material("wood", Color(1.08, 0.85, 0.62), 1.0, 0.86),
		"wood_dark": MatLib.world_material("wood", Color(0.80, 0.62, 0.46), 0.9, 0.86),
		"white": MatLib.flat_material(Color(0.90, 0.89, 0.86), 0.62),
		"plastic": MatLib.flat_material(Color(0.12, 0.13, 0.14), 0.5),
		"metal": MatLib.flat_material(Color(0.62, 0.64, 0.66), 0.30, 0.82),
		"steel_dark": MatLib.flat_material(Color(0.22, 0.23, 0.25), 0.42, 0.7),
		"fabric_blue": MatLib.local_material("plaster", Color(0.24, 0.36, 0.50), 2.2, 1.0),
		"fabric_green": MatLib.local_material("plaster", Color(0.28, 0.44, 0.34), 2.2, 1.0),
		"fabric_red": MatLib.local_material("plaster", Color(0.56, 0.24, 0.22), 2.2, 1.0),
		"fabric_beige": MatLib.local_material("plaster", Color(0.78, 0.69, 0.55), 2.2, 1.0),
		"fabric_gray": MatLib.local_material("plaster", Color(0.42, 0.44, 0.46), 2.2, 1.0),
		"bed_sheet": MatLib.local_material("plaster", Color(0.90, 0.88, 0.82), 2.5, 0.98),
		"rug_red": MatLib.local_material("wallpaper_b", Color(0.62, 0.24, 0.22), 2.2, 1.0),
		"rug_blue": MatLib.local_material("wallpaper_a", Color(0.28, 0.38, 0.52), 2.2, 1.0),
		"plant": MatLib.flat_material(Color(0.22, 0.42, 0.20), 0.85),
		"pot": MatLib.flat_material(Color(0.52, 0.28, 0.18), 0.75),
		"screen": MatLib.flat_material(Color(0.03, 0.05, 0.07), 0.2, 0.1, Color(0.15, 0.32, 0.5), 0.4),
		"paper": MatLib.flat_material(Color(0.92, 0.90, 0.82), 0.9),
		"black": MatLib.flat_material(Color(0.05, 0.05, 0.055), 0.6),
		"lamp": MatLib.lamp_lens_material(),
	}
	var accents := [Color(0.82, 0.22, 0.18), Color(0.86, 0.62, 0.16), Color(0.28, 0.56, 0.24), Color(0.26, 0.42, 0.68), Color(0.72, 0.42, 0.16), Color(0.82, 0.80, 0.72)]
	for i in accents.size():
		furn["goods_%d" % i] = MatLib.flat_material(accents[i], 0.7)


static func _front_out(front_name: String) -> Vector3:
	match front_name:
		"nz": return Vector3(0, 0, -1)
		"pz": return Vector3(0, 0, 1)
		"nx": return Vector3(-1, 0, 0)
		_: return Vector3(1, 0, 0)


static func _canon_basis(front_name: String) -> Basis:
	match front_name:
		"nz": return Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
		"pz": return Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
		"px": return Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
		_: return Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))


func uv_local(u: float, v: float) -> Vector2:
	var hw := w * 0.5
	var hd := d * 0.5
	match front:
		"nz": return Vector2(u, -hd + t + v)
		"pz": return Vector2(-u, hd - t - v)
		"px": return Vector2(hw - t - v, u)
		_: return Vector2(-hw + t + v, -u)


func uv_y(u: float, v: float, y: float) -> Vector3:
	var p := uv_local(u, v)
	return Vector3(p.x, y, p.y)


## Коробка в канонических координатах (axis-aligned в локальной системе здания).
func cbox(u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, mat: Material, collide: bool = true, visual: bool = true) -> void:
	var a := uv_local(u0, v0)
	var b := uv_local(u1, v1)
	var lx := (a.x + b.x) * 0.5
	var lz := (a.y + b.y) * 0.5
	var sx := absf(b.x - a.x)
	var sz := absf(b.y - a.y)
	if sx < 0.001 or sz < 0.001 or y1 - y0 < 0.001:
		return
	var c := Vector3(lx, (y0 + y1) * 0.5, lz)
	var s := Vector3(sx, y1 - y0, sz)
	if visual:
		mb.add_box(c, s, mat)
	if collide:
		add_col_local(c, s)


func add_col_local(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	body.add_child(cs)


func ccol(u0: float, u1: float, v0: float, v1: float, y0: float, y1: float) -> void:
	cbox(u0, u1, v0, v1, y0, y1, null, true, false)


func add_label(text: String, u: float, v: float, y: float, dir_u: float, dir_v: float, font_size: int = 64, pixel: float = 0.0030, color: Color = Color(0.96, 0.92, 0.82), width: float = 0.0) -> void:
	var pos := uv_y(u, v, y)
	var d_local := (cbasis * Vector3(dir_u, 0.0, dir_v)).normalized()
	labels.append({"text": text, "pos": pos + d_local * 0.02, "rot_y": atan2(d_local.x, d_local.z),
		"font_size": font_size, "pixel": pixel, "color": color, "width": width, "outline": 8})


func add_ceiling_lamp(u: float, v: float, energy: float = 1.25, rng: float = 6.5, color: Color = Color(1.0, 0.82, 0.62), y_ceiling: float = 2.62) -> void:
	# светильник на потолке + источник света
	var p := uv_local(u, v)
	mb.add_box(Vector3(p.x, y_ceiling - 0.025, p.y), Vector3(0.46, 0.06, 0.46), furn["lamp"])
	mb.add_box(Vector3(p.x, y_ceiling - 0.06, p.y), Vector3(0.56, 0.03, 0.56), furn["white"])
	lights.append({"pos": Vector3(p.x, y_ceiling - 0.24, p.y), "energy": energy, "range": rng, "color": color})


func _wall_point(side: String, along: float, y: float, inner: bool) -> Vector3:
	var hw := w * 0.5
	var hd := d * 0.5
	match side:
		"nz": return Vector3(along, y, (-hd + t) if inner else -hd)
		"pz": return Vector3(along, y, (hd - t) if inner else hd)
		"nx": return Vector3((-hw + t) if inner else -hw, y, along)
		_: return Vector3((hw - t) if inner else hw, y, along)


func _side_out(side: String) -> Vector3:
	match side:
		"nz": return Vector3(0, 0, -1)
		"pz": return Vector3(0, 0, 1)
		"nx": return Vector3(-1, 0, 0)
		_: return Vector3(1, 0, 0)


func _build_shell() -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	# ---- несущие стены ----
	if front in ["nz", "pz"]:
		var z0 := -hd if front == "nz" else hd - t
		var zc := z0 + t * 0.5
		# входная стена с проёмом
		var gap := door_total * 0.5 + 0.03
		mb.add_box(Vector3((-hw + (-gap)) * 0.5, wall_h * 0.5, zc), Vector3((-gap) - (-hw), wall_h, t), facade_mat)
		_add_col_local_center(Vector3((-hw + (-gap)) * 0.5, wall_h * 0.5, zc), Vector3(gap + hw, wall_h, t))
		mb.add_box(Vector3((hw + gap) * 0.5, wall_h * 0.5, zc), Vector3(hw - gap, wall_h, t), facade_mat)
		_add_col_local_center(Vector3((hw + gap) * 0.5, wall_h * 0.5, zc), Vector3(hw - gap, wall_h, t))
		mb.add_box(Vector3(0, (door_h + wall_h) * 0.5, zc), Vector3(gap * 2.0, wall_h - door_h, t), facade_mat)
		_add_col_local_center(Vector3(0, (door_h + wall_h) * 0.5, zc), Vector3(gap * 2.0, wall_h - door_h, t))
		# противоположная стена
		var zo := hd - t if front == "nz" else -hd
		mb.add_box(Vector3(0, wall_h * 0.5, zo + t * 0.5), Vector3(w, wall_h, t), facade_mat)
		_add_col_local_center(Vector3(0, wall_h * 0.5, zo + t * 0.5), Vector3(w, wall_h, t))
		# боковые стены
		for sx in [-1.0, 1.0]:
			var xc: float = sx * (hw - t * 0.5)
			mb.add_box(Vector3(xc, wall_h * 0.5, 0), Vector3(t, wall_h, d - 2.0 * t), facade_mat)
			_add_col_local_center(Vector3(xc, wall_h * 0.5, 0), Vector3(t, wall_h, d - 2.0 * t))
	else:
		var x0 := (hw - t) if front == "px" else -hw
		var xc := x0 + t * 0.5
		var gap := door_total * 0.5 + 0.03
		mb.add_box(Vector3(xc, wall_h * 0.5, (-hd + (-gap)) * 0.5), Vector3(t, wall_h, gap + hd), facade_mat)
		_add_col_local_center(Vector3(xc, wall_h * 0.5, (-hd + (-gap)) * 0.5), Vector3(t, wall_h, gap + hd))
		mb.add_box(Vector3(xc, wall_h * 0.5, (hd + gap) * 0.5), Vector3(t, wall_h, hd - gap), facade_mat)
		_add_col_local_center(Vector3(xc, wall_h * 0.5, (hd + gap) * 0.5), Vector3(t, wall_h, hd - gap))
		mb.add_box(Vector3(xc, (door_h + wall_h) * 0.5, 0), Vector3(t, wall_h - door_h, gap * 2.0), facade_mat)
		_add_col_local_center(Vector3(xc, (door_h + wall_h) * 0.5, 0), Vector3(t, wall_h - door_h, gap * 2.0))
		var xo := -hw if front == "px" else hw - t
		mb.add_box(Vector3(xo + t * 0.5, wall_h * 0.5, 0), Vector3(t, wall_h, d), facade_mat)
		_add_col_local_center(Vector3(xo + t * 0.5, wall_h * 0.5, 0), Vector3(t, wall_h, d))
		for sz in [-1.0, 1.0]:
			var zc: float = sz * (hd - t * 0.5)
			mb.add_box(Vector3(0, wall_h * 0.5, zc), Vector3(w - 2.0 * t, wall_h, t), facade_mat)
			_add_col_local_center(Vector3(0, wall_h * 0.5, zc), Vector3(w - 2.0 * t, wall_h, t))
	# угловые пилястры и цоколь снаружи
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mb.add_box(Vector3(sx * (hw - 0.10), wall_h * 0.5 + 0.08, sz * (hd - 0.10)), Vector3(0.26, wall_h - 0.16, 0.26), trim_mat)
	# ---- внутренние облицовки стен ----
	var wp := wallpaper_a
	cbox(-IW * 0.5, IW * 0.5, ID - 0.022, ID, 0.02, interior_top, wp, false)
	cbox(-IW * 0.5, -IW * 0.5 + 0.022, 0.0, ID, 0.02, interior_top, wp, false)
	cbox(IW * 0.5 - 0.022, IW * 0.5, 0.0, ID, 0.02, interior_top, wp, false)
	var gapc := door_total * 0.5 + 0.03
	cbox(-IW * 0.5, -gapc, 0.0, 0.022, 0.02, interior_top, wp, false)
	cbox(gapc, IW * 0.5, 0.0, 0.022, 0.02, interior_top, wp, false)
	cbox(-gapc, gapc, 0.0, 0.022, door_h, interior_top, wp, false)
	# плинтус внутри
	var baseboard: Material = furn["white"]
	cbox(-IW * 0.5 + 0.02, IW * 0.5 - 0.02, ID - 0.05, ID - 0.02, 0.02, 0.13, baseboard, false)
	cbox(-IW * 0.5 + 0.02, -IW * 0.5 + 0.05, 0.02, ID - 0.02, 0.02, 0.13, baseboard, false)
	cbox(IW * 0.5 - 0.05, IW * 0.5 - 0.02, 0.02, ID - 0.02, 0.02, 0.13, baseboard, false)
	# ---- пол и потолок ----
	cbox(-IW * 0.5, IW * 0.5, 0.0, ID, 0.004, 0.028, floor_mat, false)
	if levels <= 1:
		cbox(-IW * 0.5, IW * 0.5, 0.0, ID, ceiling_h, ceiling_h + 0.12, ceiling_mat, true)
	else:
		cbox(-IW * 0.5, IW * 0.5, 0.0, ID, 5.30, 5.42, ceiling_mat, true)


func _add_col_local_center(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	body.add_child(cs)


func _build_windows() -> void:
	var glass: Material = MatLib.glass_material()
	var door_gap := door_total * 0.5
	var sides := ["nz", "pz", "nx", "px"]
	for side in sides:
		var along_len := w if side in ["nz", "pz"] else d
		var is_front: bool = side == front
		# параметры окон
		var win_w := 1.08
		var win_h := 1.32
		var win_y := 1.60
		var spacing := 2.95
		var margin := 1.05
		if cfg.get("role", "house") == "store":
			win_w = 2.5 if is_front else 1.25
			win_h = 1.92 if is_front else 1.25
			win_y = 1.42 if is_front else 1.72
			spacing = 3.5 if is_front else 3.2
			margin = 1.2
		elif cfg.get("role", "house") in ["pharmacy", "admin", "post", "bank", "museum"]:
			win_w = 1.35 if not is_front else 1.25
			win_h = 1.55
			win_y = 1.68
			spacing = 3.6 if along_len > 30.0 else 3.1
			margin = 1.2
		elif cfg.get("role", "house") == "hospital":
			win_w = 1.55
			win_h = 1.62
			win_y = 1.68
			spacing = 4.6 if along_len > 60.0 else 3.4
			margin = 1.5
		elif cfg.get("role", "house") in ["cinema", "rdk"]:
			win_w = 1.8 if is_front else 1.4
			win_h = 2.0
			win_y = 1.95
			spacing = 5.4 if not is_front else 4.2
			margin = 2.0
		elif cfg.get("role", "house") == "school":
			win_w = 1.45
			win_h = 1.55
			win_y = 1.65
			spacing = 3.2
			margin = 1.1
		elif cfg.get("role", "house") == "cafe":
			win_w = 1.65 if is_front else 1.2
			win_h = 1.5
			win_y = 1.62
			spacing = 2.7
			margin = 1.0
		if along_len < 3.4:
			continue
		var usable := along_len - 2.0 * margin
		var n := 1
		if usable >= spacing:
			n = int(usable / spacing) + 1
		var rows := 1
		if levels >= 2:
			rows = 2
		for row in rows:
			var wy := win_y + (2.95 if row == 1 else 0.0)
			if wy + win_h * 0.5 + 0.06 > (interior_top if row == 1 else ceiling_h):
				continue
			for k in n:
				var along := 0.0
				if n > 1:
					along = -usable * 0.5 + usable * float(k) / float(n - 1)
				if is_front and row == 0 and absf(along) < door_gap + win_w * 0.5 + 0.45:
					continue
				if side in ["nz", "pz"] and along_len == w and is_front:
					# локальная координата along совпадает с осью X
					pass
				var out_dir := _side_out(side)
				var op := _wall_point(side, along, wy, false)
				WorldChurch._window_static(mb, op, out_dir, win_w, win_h, trim_mat, glass, false, true)
				var ip := _wall_point(side, along, wy, true)
				WorldChurch._window_static(mb, ip, -out_dir, win_w, win_h, trim_int_mat, glass, false, true)


func build_roof_local() -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	if roof_kind == "flat":
		mb.add_box(Vector3(0, wall_h + 0.14, 0), Vector3(w + 0.44, 0.28, d + 0.44), roof_mat)
		for sz in [-1.0, 1.0]:
			mb.add_box(Vector3(0, wall_h + 0.42, sz * (hd + 0.10)), Vector3(w + 0.48, 0.42, 0.24), world.extra_mats["concrete_dark"])
		for sx in [-1.0, 1.0]:
			mb.add_box(Vector3(sx * (hw + 0.10), wall_h + 0.42, 0), Vector3(0.24, 0.42, d + 0.48), world.extra_mats["concrete_dark"])
		# вентиляционные будки
		mb.add_box(Vector3(-w * 0.22, wall_h + 0.78, d * 0.14), Vector3(1.0, 0.95, 0.9), world.extra_mats["metal_gray"])
		mb.add_box(Vector3(-w * 0.22, wall_h + 1.30, d * 0.14), Vector3(1.2, 0.10, 1.1), world.extra_mats["metal_dark"])
		mb.add_box(Vector3(w * 0.18, wall_h + 0.66, -d * 0.12), Vector3(0.8, 0.75, 0.8), world.extra_mats["metal_gray"])
		return
	var ov := 0.40
	var hwx := hw + ov
	var hdz := hd + ov
	var eave := wall_h
	var ridge := wall_h + roof_h
	if roof_kind == "hip":
		var rx := maxf(0.0, (w - d) * 0.40)
		WorldBuildings._add_roof_quad(mb, Vector3(-hwx, eave, -hdz), Vector3(hwx, eave, -hdz), Vector3(rx, ridge, 0), Vector3(-rx, ridge, 0), roof_mat)
		WorldBuildings._add_roof_quad(mb, Vector3(-hwx, eave, hdz), Vector3(hwx, eave, hdz), Vector3(rx, ridge, 0), Vector3(-rx, ridge, 0), roof_mat)
		if rx > 0.1:
			WorldBuildings._add_roof_quad(mb, Vector3(hwx, eave, -hdz), Vector3(hwx, eave, hdz), Vector3(rx, ridge, 0), Vector3(rx, ridge, 0), roof_mat)
			WorldBuildings._add_roof_quad(mb, Vector3(-hwx, eave, hdz), Vector3(-hwx, eave, -hdz), Vector3(-rx, ridge, 0), Vector3(-rx, ridge, 0), roof_mat)
			mb.add_beam(Vector3(-rx, ridge + 0.04, 0), Vector3(rx, ridge + 0.04, 0), 0.24, 0.12, roof_trim_mat)
		else:
			WorldBuildings._add_roof_tri(mb, Vector3(hwx, eave, -hdz), Vector3(hwx, eave, hdz), Vector3(0, ridge, 0), roof_mat)
			WorldBuildings._add_roof_tri(mb, Vector3(-hwx, eave, hdz), Vector3(-hwx, eave, -hdz), Vector3(0, ridge, 0), roof_mat)
	else:
		WorldBuildings._add_roof_quad(mb, Vector3(-hwx, eave, -hdz), Vector3(hwx, eave, -hdz), Vector3(hwx, ridge, 0), Vector3(-hwx, ridge, 0), roof_mat)
		WorldBuildings._add_roof_quad(mb, Vector3(-hwx, eave, hdz), Vector3(hwx, eave, hdz), Vector3(hwx, ridge, 0), Vector3(-hwx, ridge, 0), roof_mat)
		for sx in [-1.0, 1.0]:
			mb.add_triangle(Vector3(sx * hw, wall_h, -hd), Vector3(sx * hw, wall_h, hd), Vector3(sx * hw, ridge, 0), facade_mat, Vector3(sx, 0, 0))
		mb.add_beam(Vector3(-hwx - 0.05, ridge + 0.04, 0), Vector3(hwx + 0.05, ridge + 0.04, 0), 0.24, 0.12, roof_trim_mat)
		# слуховое окно на скате, обращённом к улице
		var fz := -1.0 if front == "nz" else 1.0
		if front in ["nz", "pz"]:
			var z_mid := fz * hdz * 0.45
			var y_mid := eave + (ridge - eave) * 0.55
			mb.add_box(Vector3(0, y_mid, z_mid), Vector3(1.25, 1.05, 0.35), trim_mat)
			mb.add_box(Vector3(0, y_mid, z_mid + fz * 0.19), Vector3(0.82, 0.68, 0.06), MatLib.glass_material())
			mb.add_box(Vector3(0, y_mid + 0.62, z_mid), Vector3(1.5, 0.12, 0.55), roof_trim_mat)
	for sz in [-1.0, 1.0]:
		mb.add_beam(Vector3(-hwx, eave - 0.05, sz * hdz), Vector3(hwx, eave - 0.05, sz * hdz), 0.14, 0.22, roof_trim_mat)
	# труба
	var cx := w * 0.23 * (1.0 if int(bd["id"]) % 2 == 0 else -1.0)
	var cz := d * 0.12
	var brick: Material = world.facade_mats["brick_light"]
	mb.add_box(Vector3(cx, ridge + 0.15, cz), Vector3(0.58, 1.75, 0.58), brick)
	mb.add_box(Vector3(cx, ridge + 1.08, cz), Vector3(0.70, 0.14, 0.70), world.extra_mats["concrete_dark"])


func build_exterior_sign() -> void:
	if sign_text == "":
		return
	var b_front := Basis(door_tangent, Vector3.UP, out_l)
	var is_plate: bool = cfg.get("role", "house") == "house"
	var bw: float
	var bh: float
	if is_plate:
		bw = 0.78
		bh = 0.38
		sign_y = 2.28
		sign_font = 64
	else:
		var side_len := w if front in ["nz", "pz"] else d
		bw = clampf(float(sign_text.length()) * 0.52 + 0.8, 3.2, minf(sign_width, side_len - 1.2))
		bh = 0.92
		# доска на фасаде, чуть выше двери
		sign_y = minf(sign_y, wall_h - 0.85)
		if sign_y < 2.55:
			sign_y = 2.75
	var wall_dist := (d * 0.5) if front in ["nz", "pz"] else (w * 0.5)
	# смещение от центра стены к внешней грани + выступ
	var center_local := out_l * (wall_dist + 0.105) + Vector3(0, sign_y, 0)
	# для домов табличку ставим сбоку от двери
	if is_plate:
		var side_shift := door_tangent * (door_total * 0.5 + 0.62)
		center_local += side_shift
	var border_col := MatLib.flat_material(sign_color.lightened(0.48) if not is_plate else Color(0.82, 0.82, 0.78), 0.55)
	var has_portico: bool = bool(cfg.get("portico", false))
	if not has_portico:
		mb.add_box_basis(center_local - out_l * 0.03, Vector3(bw + 0.16, bh + 0.14, 0.08), b_front, border_col)
		mb.add_box_basis(center_local, Vector3(bw, bh, 0.11), b_front, MatLib.flat_material(sign_color, 0.55))
		var lp := center_local + out_l * 0.075
		labels.append({"text": sign_text, "pos": lp, "rot_y": atan2(out_l.x, out_l.z),
			"font_size": sign_font, "pixel": clampf(bw / maxf(1.0, float(sign_text.length())) * 0.14, 0.0025, 0.0056) if not is_plate else 0.0024,
			"color": Color(0.99, 0.95, 0.84) if not is_plate else Color(0.10, 0.12, 0.16), "width": 0.0, "outline": 0 if is_plate else 10})
	# Синий фасадный пояс (как в Street View на Первомайской, 12 и 22)
	if bool(cfg.get("blue_band", false)):
		var bb_mat: Material = MatLib.flat_material(Color(0.12, 0.36, 0.72), 0.52)
		var by := minf(3.35, wall_h * 0.52)
		mb.add_box(Vector3(0, by, -d * 0.5 - 0.08), Vector3(w + 0.24, 0.34, 0.22), bb_mat)
		mb.add_box(Vector3(0, by, d * 0.5 + 0.08), Vector3(w + 0.24, 0.34, 0.22), bb_mat)
		mb.add_box(Vector3(-w * 0.5 - 0.08, by, 0), Vector3(0.22, 0.34, d + 0.24), bb_mat)
		mb.add_box(Vector3(w * 0.5 + 0.08, by, 0), Vector3(0.22, 0.34, d + 0.24), bb_mat)
	# Медицинский/аптечный крест на фасаде
	if cfg.has("cross_color"):
		var cc: Color = cfg["cross_color"]
		var cr_mat: Material = MatLib.flat_material(cc, 0.35, 0.0, cc * 0.55, 0.45)
		var cr_pos := out_l * (wall_dist + 0.22) + door_tangent * (bw * 0.5 + 0.95) + Vector3(0, minf(wall_h - 0.72, sign_y + 0.02), 0)
		mb.add_box_basis(cr_pos - out_l * 0.05, Vector3(0.92, 0.92, 0.08), b_front, trim_mat)
		mb.add_box_basis(cr_pos + out_l * 0.02, Vector3(0.24, 0.68, 0.12), b_front, cr_mat)
		mb.add_box_basis(cr_pos + out_l * 0.02, Vector3(0.68, 0.24, 0.12), b_front, cr_mat)
	# Колонный портик у входа (РДК, кинотеатр, больница, музей)
	if has_portico:
		var port_d := 2.4
		var port_w := clampf(door_total + 6.4, 7.2, minf(11.2, (w if front in ["nz", "pz"] else d) - 2.0))
		var port_h := minf(wall_h - 0.35, 4.4)
		var p_base := out_l * (wall_dist + port_d * 0.5)
		mb.add_box_basis(p_base + Vector3(0, port_h, 0), Vector3(port_w + 0.6, 0.38, port_d + 0.5), b_front, trim_mat)
		mb.add_box_basis(p_base + Vector3(0, port_h + 0.26, 0), Vector3(port_w + 0.8, 0.16, port_d + 0.7), b_front, roof_trim_mat)
		for ci in [-1.0, -0.48, 0.48, 1.0]:
			var cp := out_l * (wall_dist + port_d - 0.22) + door_tangent * (float(ci) * (port_w * 0.44))
			mb.add_prism(Vector2(cp.x, cp.z), Vector2(0.22, 0.22), 0.10, port_h - 0.10, 10, trim_mat, 0.92, 0.0, true, false)
			mb.add_box_basis(cp + Vector3(0, 0.09, 0), Vector3(0.56, 0.18, 0.56), b_front, world.extra_mats["concrete"])
			mb.add_box_basis(cp + Vector3(0, port_h - 0.12, 0), Vector3(0.56, 0.18, 0.56), b_front, trim_mat)
		# ступени/крыльцо под портиком
		mb.add_box_basis(p_base + Vector3(0, 0.06, 0), Vector3(port_w + 0.6, 0.12, port_d + 0.3), b_front, world.extra_mats["concrete"])
		# дублируем вывеску на козырьке портика, чтобы её не закрывали колонны
		var p_sign := out_l * (wall_dist + port_d + 0.28) + Vector3(0, port_h + 0.10, 0)
		mb.add_box_basis(p_sign, Vector3(minf(bw + 0.2, port_w - 0.4), bh, 0.12), b_front, MatLib.flat_material(sign_color, 0.52))
		labels.append({"text": sign_text, "pos": p_sign + out_l * 0.09, "rot_y": atan2(out_l.x, out_l.z),
			"font_size": sign_font, "pixel": clampf(minf(bw, port_w - 0.8) / maxf(1.0, float(sign_text.length())) * 0.14, 0.0028, 0.0056),
			"color": Color(0.99, 0.95, 0.84), "width": 0.0, "outline": 10})


func build_doors() -> void:
	var wall_dist := (d * 0.5) if front in ["nz", "pz"] else (w * 0.5)
	var b_front := Basis(door_tangent, Vector3.UP, out_l)
	var base := out_l * (wall_dist + 0.065)
	var leaf_h := 2.04
	if door_total > 1.5:
		var leaf := door_total * 0.5 - 0.015
		# левая створка
		var d1 := HouseDoor.new()
		root.add_child(d1)
		var h1 := base + door_tangent * (-door_total * 0.5 + 0.005) + Vector3(0, 0.0, 0)
		d1.setup(leaf, leaf_h, sign_text if sign_text != "" else "Дверь", door_color, -1.72, Transform3D(b_front, h1))
		doors.append(d1)
		# правая створка (зеркальная)
		var d2 := HouseDoor.new()
		root.add_child(d2)
		var h2 := base + door_tangent * (door_total * 0.5 - 0.005)
		var b2 := b_front * Basis(Vector3.UP, PI)
		d2.setup(leaf, leaf_h, sign_text if sign_text != "" else "Дверь", door_color, 1.72, Transform3D(b2, h2))
		doors.append(d2)
	else:
		var dd := HouseDoor.new()
		root.add_child(dd)
		var h := base + door_tangent * (-door_total * 0.5 + 0.01)
		dd.setup(door_total - 0.02, leaf_h, sign_text if sign_text != "" else "Дверь", door_color, -1.82, Transform3D(b_front, h))
		doors.append(dd)
	# наличник снаружи вокруг проёма
	for sx in [-1.0, 1.0]:
		mb.add_box_basis(out_l * (wall_dist + 0.035) + door_tangent * sx * (door_total * 0.5 + 0.085) + Vector3(0, door_h * 0.5, 0),
			Vector3(0.18, door_h + 0.16, 0.13), b_front, trim_mat)
	mb.add_box_basis(out_l * (wall_dist + 0.035) + Vector3(0, door_h + 0.085, 0), Vector3(door_total + 0.36, 0.19, 0.13), b_front, trim_mat)
	# порожек снаружи
	mb.add_box_basis(out_l * (wall_dist + 0.55) + Vector3(0, 0.07, 0), Vector3(door_total + 0.7, 0.14, 1.0), Basis.IDENTITY, world.extra_mats["concrete"])


func finish() -> void:
	mb.commit(root, "InteriorMesh", true)
	for ld in labels:
		var lbl := Label3D.new()
		lbl.text = ld["text"]
		lbl.font_size = int(ld["font_size"])
		lbl.pixel_size = float(ld["pixel"])
		lbl.outline_size = int(ld.get("outline", 8))
		lbl.modulate = ld["color"]
		lbl.outline_modulate = Color(0.04, 0.05, 0.06, 0.9)
		lbl.shaded = false
		lbl.double_sided = true
		lbl.position = ld["pos"]
		lbl.rotation.y = float(ld["rot_y"])
		if float(ld.get("width", 0.0)) > 0.0:
			lbl.width = float(ld["width"])
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(lbl)
	for linfo in lights:
		var l := OmniLight3D.new()
		l.position = linfo["pos"]
		l.light_color = linfo["color"]
		l.light_energy = float(linfo["energy"]) * 2.4
		l.omni_range = float(linfo["range"]) * 1.15
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.light_specular = 0.25
		root.add_child(l)
	world.enterable_nodes[int(bd["id"])] = root


# ==================== Мебель и детали интерьера ====================

func f_table(u: float, v: float, wu: float, wv: float, height: float = 0.76, top_mat: Material = null, legs: bool = true) -> void:
	if top_mat == null:
		top_mat = furn["wood_mid"]
	cbox(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, height - 0.07, height, top_mat, false)
	if legs:
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var lu: float = u + su * (wu * 0.5 - 0.08)
				var lv: float = v + sv * (wv * 0.5 - 0.08)
				cbox(lu - 0.035, lu + 0.035, lv - 0.035, lv + 0.035, 0.02, height - 0.07, furn["wood_dark"], false)
	ccol(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.0, height - 0.04)


func f_chair(u: float, v: float, face_u: float, face_v: float, seat_h: float = 0.46, mat: Material = null) -> void:
	if mat == null:
		mat = furn["wood_mid"]
	cbox(u - 0.22, u + 0.22, v - 0.22, v + 0.22, seat_h - 0.055, seat_h, mat, false)
	var bu := u - face_u * 0.20
	var bv := v - face_v * 0.20
	var hu := 0.22 if absf(face_v) > 0.5 else 0.055
	var hv := 0.055 if absf(face_v) > 0.5 else 0.22
	cbox(bu - hu, bu + hu, bv - hv, bv + hv, seat_h, seat_h + 0.48, mat, false)
	for su in [-1.0, 1.0]:
		for sv in [-1.0, 1.0]:
			var lu: float = u + su * 0.18
			var lv: float = v + sv * 0.18
			cbox(lu - 0.028, lu + 0.028, lv - 0.028, lv + 0.028, 0.02, seat_h - 0.05, furn["wood_dark"], false)
	ccol(u - 0.22, u + 0.22, v - 0.22, v + 0.22, 0.0, seat_h + 0.42)


func f_sofa(u: float, v: float, wu: float, wv: float = 0.90, back_at_min_v: bool = true, mat: Material = null) -> void:
	if mat == null:
		mat = furn["fabric_blue"]
	var cush_mat: Material = MatLib.flat_material(mat.albedo_color.lightened(0.12), 0.92)
	cbox(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.10, 0.44, mat, true)
	var bz0 := (v - wv * 0.5) if back_at_min_v else (v + wv * 0.5 - 0.22)
	cbox(u - wu * 0.5, u + wu * 0.5, bz0, bz0 + 0.22, 0.44, 1.00, mat, true)
	for su in [-1.0, 1.0]:
		var au: float = u + su * (wu * 0.5 - 0.11)
		cbox(au - 0.12, au + 0.12, v - wv * 0.5, v + wv * 0.5, 0.44, 0.68, mat, false)
	var cushions := maxi(2, int(wu / 0.65))
	for i in cushions:
		var cu := u - wu * 0.5 + 0.24 + (wu - 0.48) * (float(i) + 0.5) / float(cushions)
		cbox(cu - (wu - 0.5) / float(cushions) * 0.44, cu + (wu - 0.5) / float(cushions) * 0.44, v - wv * 0.5 + 0.12, v + wv * 0.5 - 0.04, 0.44, 0.55, cush_mat, false)
	for su in [-1.0, 1.0]:
		for sv in [-1.0, 1.0]:
			cbox(u + su * (wu * 0.5 - 0.08) - 0.04, u + su * (wu * 0.5 - 0.08) + 0.04, v + sv * (wv * 0.5 - 0.08) - 0.04, v + sv * (wv * 0.5 - 0.08) + 0.04, 0.02, 0.10, furn["wood_dark"], false)


func f_bed(u: float, v: float, wu: float, wv: float, head: String = "v-", blanket: Material = null) -> void:
	if blanket == null:
		blanket = furn["fabric_green"]
	# каркас и матрас
	cbox(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.08, 0.34, furn["wood_mid"], false)
	cbox(u - wu * 0.5 + 0.04, u + wu * 0.5 - 0.04, v - wv * 0.5 + 0.04, v + wv * 0.5 - 0.04, 0.34, 0.56, furn["bed_sheet"], true)
	# одеяло (2/3 кровати со стороны ног)
	var head_v_min := head == "v-"
	var head_u_min := head == "u-"
	if head in ["v-", "v+"]:
		var bv0 := v - wv * 0.5 + (wv * 0.36 if head_v_min else 0.03)
		var bv1 := v + wv * 0.5 - (0.03 if head_v_min else wv * 0.36)
		cbox(u - wu * 0.5 + 0.03, u + wu * 0.5 - 0.03, bv0, bv1, 0.56, 0.65, blanket, false)
		# подушка у изголовья
		var pv := v - wv * 0.5 + 0.26 if head_v_min else v + wv * 0.5 - 0.26
		cbox(u - wu * 0.32, u + wu * 0.32, pv - 0.19, pv + 0.19, 0.56, 0.70, furn["bed_sheet"], false)
		# спинка
		var hb := (v - wv * 0.5 - 0.04) if head_v_min else (v + wv * 0.5 + 0.04)
		cbox(u - wu * 0.5 - 0.04, u + wu * 0.5 + 0.04, hb - 0.05, hb + 0.05, 0.08, 1.08, furn["wood_mid"], false)
	else:
		var bu0 := u - wu * 0.5 + (wu * 0.36 if head_u_min else 0.03)
		var bu1 := u + wu * 0.5 - (0.03 if head_u_min else wu * 0.36)
		cbox(bu0, bu1, v - wv * 0.5 + 0.03, v + wv * 0.5 - 0.03, 0.56, 0.65, blanket, false)
		var pu := u - wu * 0.5 + 0.26 if head_u_min else u + wu * 0.5 - 0.26
		cbox(pu - 0.19, pu + 0.19, v - wv * 0.30, v + wv * 0.30, 0.56, 0.70, furn["bed_sheet"], false)
		var hb2 := (u - wu * 0.5 - 0.04) if head_u_min else (u + wu * 0.5 + 0.04)
		cbox(hb2 - 0.05, hb2 + 0.05, v - wv * 0.5 - 0.04, v + wv * 0.5 + 0.04, 0.08, 1.08, furn["wood_mid"], false)


func f_wardrobe(u: float, v: float, wu: float, wv: float, height: float = 2.05, mat: Material = null, face_v: float = 1.0) -> void:
	if mat == null:
		mat = furn["wood_mid"]
	cbox(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.02, height, mat, true)
	# дверцы: вертикальные полосы и ручки на лицевой стороне
	var front_v := v + (wv * 0.5 + 0.012) * signf(face_v)
	var n := maxi(2, int(round(wu / 0.55)))
	for i in n + 1:
		var du := u - wu * 0.5 + wu * float(i) / float(n)
		cbox(du - 0.014, du + 0.014, front_v - 0.015, front_v + 0.015, 0.08, height - 0.06, furn["wood_dark"], false)
	for i in n:
		var du2 := u - wu * 0.5 + wu * (float(i) + 0.82) / float(n)
		cbox(du2 - 0.018, du2 + 0.018, front_v - 0.035, front_v + 0.035, 0.92, 1.22, furn["metal"], false)


func f_shelf(u: float, v: float, wu: float, wv: float, height: float = 1.85, mat: Material = null, goods: bool = true, n_shelves: int = 4) -> void:
	if mat == null:
		mat = furn["wood_mid"]
	# боковины, задник, полки
	cbox(u - wu * 0.5, u - wu * 0.5 + 0.045, v - wv * 0.5, v + wv * 0.5, 0.02, height, mat, false)
	cbox(u + wu * 0.5 - 0.045, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.02, height, mat, false)
	# тонкая центральная перегородка, чтобы стеллаж был двусторонним
	cbox(u - wu * 0.5 + 0.045, u + wu * 0.5 - 0.045, v - 0.012, v + 0.012, 0.06, height - 0.04, furn["wood_dark"], false)
	for i in n_shelves + 1:
		var sy := 0.08 + (height - 0.14) * float(i) / float(n_shelves)
		cbox(u - wu * 0.5 + 0.03, u + wu * 0.5 - 0.03, v - wv * 0.5 + 0.02, v + wv * 0.5, sy - 0.025, sy + 0.025, mat, false)
		if goods and i < n_shelves:
			var n_items := maxi(2, int(wu / 0.20))
			for k in n_items:
				if _rng.randf() < 0.18:
					continue
				var iu := u - wu * 0.5 + 0.12 + (wu - 0.24) * (float(k) + 0.5) / float(n_items)
				var gkey := "goods_%d" % _rng.randi_range(0, 5)
				var gh := _rng.randf_range(0.13, 0.24)
				var gw := _rng.randf_range(0.07, 0.14)
				if gkey == "goods_0" or gkey == "goods_2":
					# бутылки/банки — восьмигранники
					mb.add_prism(Vector2(uv_local(iu, v).x, uv_local(iu, v).y), Vector2(gw * 0.55, gw * 0.55), sy + 0.026, sy + 0.026 + gh, 8, furn[gkey], 0.85, 0.0, true, false)
				else:
					cbox(iu - gw * 0.5, iu + gw * 0.5, v - wv * 0.18, v + wv * 0.18, sy + 0.026, sy + 0.026 + gh, furn[gkey], false)
	ccol(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.0, height)


func f_fridge(u: float, v: float, wu: float = 0.66, wv: float = 0.66, height: float = 1.86) -> void:
	cbox(u - wu * 0.5, u + wu * 0.5, v - wv * 0.5, v + wv * 0.5, 0.02, height, furn["white"], true)
	cbox(u - wu * 0.5 + 0.02, u + wu * 0.5 - 0.02, v + wv * 0.5, v + wv * 0.5 + 0.02, 0.80, 0.815, furn["steel_dark"], false)
	cbox(u - wu * 0.5 + 0.04, u + wu * 0.5 - 0.04, v + wv * 0.5 + 0.01, v + wv * 0.5 + 0.04, 0.92, 1.38, furn["metal"], false)
	cbox(u - wu * 0.5 + 0.04, u + wu * 0.5 - 0.04, v + wv * 0.5 + 0.01, v + wv * 0.5 + 0.04, 0.20, 0.70, furn["metal"], false)


func f_kitchen_run(u0: float, u1: float, v0: float, v1: float, sink_at: float = -999.0, stove_at: float = -999.0) -> void:
	# тумбы, столешница, фартук
	cbox(u0, u1, v0, v1, 0.04, 0.86, furn["wood_light"], true)
	cbox(u0 - 0.03, u1 + 0.03, v0 - 0.03, v1 + 0.02, 0.86, 0.92, furn["steel_dark"], false)
	var n := maxi(2, int((u1 - u0) / 0.55))
	for i in n + 1:
		var du := u0 + (u1 - u0) * float(i) / float(n)
		cbox(du - 0.012, du + 0.012, v1 - 0.015, v1 + 0.025, 0.08, 0.82, furn["wood_dark"], false)
	for i in n:
		var du2 := u0 + (u1 - u0) * (float(i) + 0.5) / float(n)
		cbox(du2 - 0.08, du2 + 0.08, v1 + 0.02, v1 + 0.045, 0.70, 0.74, furn["metal"], false)
	if sink_at > -900.0:
		cbox(sink_at - 0.28, sink_at + 0.28, v0 + 0.10, v1 - 0.08, 0.90, 0.935, furn["metal"], false)
		cbox(sink_at - 0.22, sink_at + 0.22, v0 + 0.15, v1 - 0.13, 0.905, 0.94, furn["steel_dark"], false)
		# смеситель
		cbox(sink_at - 0.025, sink_at + 0.025, v0 + 0.05, v0 + 0.10, 0.92, 1.18, furn["metal"], false)
		cbox(sink_at - 0.025, sink_at + 0.16, v0 + 0.05, v0 + 0.10, 1.14, 1.19, furn["metal"], false)
	if stove_at > -900.0:
		cbox(stove_at - 0.30, stove_at + 0.30, v0 + 0.02, v1 - 0.02, 0.92, 0.95, furn["black"], false)
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var pu: float = stove_at + su * 0.15
				var pv: float = (v0 + v1) * 0.5 + sv * 0.18
				var lp := uv_local(pu, pv)
				mb.add_prism(Vector2(lp.x, lp.y), Vector2(0.095, 0.095), 0.95, 0.962, 12, furn["metal"], 1.0, 0.0, true, false)
		cbox(stove_at - 0.25, stove_at + 0.25, v1 - 0.012, v1 + 0.02, 0.28, 0.74, furn["screen"], false)
	# фартук на стене
	cbox(u0, u1, v0 - 0.025, v0, 0.94, 1.56, MatLib.world_material("paving", Color(0.86, 0.88, 0.86), 1.4, 0.65), false)


func f_tv(u: float, v: float, wu: float = 1.15, h: float = 0.68, on_v_min: bool = true) -> void:
	# ТВ на тумбе
	var stand_y := 0.52
	cbox(u - wu * 0.55, u + wu * 0.55, v - 0.22, v + 0.22, 0.02, stand_y, furn["wood_dark"], true)
	cbox(u - wu * 0.5, u + wu * 0.5, v - 0.045, v + 0.045, stand_y + 0.12, stand_y + 0.12 + h, furn["black"], false)
	cbox(u - wu * 0.46, u + wu * 0.46, v - 0.052, v - 0.038, stand_y + 0.15, stand_y + 0.15 + h - 0.06, furn["screen"], false) if on_v_min else cbox(u - wu * 0.46, u + wu * 0.46, v + 0.038, v + 0.052, stand_y + 0.15, stand_y + 0.15 + h - 0.06, furn["screen"], false)
	cbox(u - 0.14, u + 0.14, v - 0.07, v + 0.07, stand_y, stand_y + 0.13, furn["black"], false)


func f_carpet(u0: float, u1: float, v0: float, v1: float, mat: Material = null) -> void:
	if mat == null:
		mat = furn["rug_red"]
	cbox(u0, u1, v0, v1, 0.028, 0.036, mat, false)


func f_plant(u: float, v: float, height: float = 0.65) -> void:
	var p := uv_local(u, v)
	mb.add_prism(Vector2(p.x, p.y), Vector2(0.16, 0.16), 0.03, 0.30, 8, furn["pot"], 0.82, 0.0, true, true)
	mb.add_box(Vector3(p.x, 0.30 + height * 0.45, p.y), Vector3(0.09, height, 0.09), furn["plant"])
	mb.add_box(Vector3(p.x, 0.30 + height * 0.55, p.y), Vector3(0.42, height * 0.42, 0.055), furn["plant"], 0.5, 0.0, 0.3)
	mb.add_box(Vector3(p.x, 0.30 + height * 0.68, p.y), Vector3(0.055, height * 0.45, 0.42), furn["plant"], 0.4, 0.3, 0.0)
	ccol(u - 0.16, u + 0.16, v - 0.16, v + 0.16, 0.0, 0.5)


func f_picture(u: float, v: float, face_u: float, face_v: float, wu: float, h: float, img_mat: Material, y: float = 1.65) -> void:
	# картина на стене: тонкая рамка + полотно, выступает из стены на 3 см
	var depth_u := 0.035 if absf(face_v) > 0.5 else wu
	var depth_v := wu if absf(face_v) > 0.5 else 0.035
	var cu := u + face_u * 0.035
	var cv := v + face_v * 0.035
	cbox(cu - (wu * 0.5 if absf(face_v) > 0.5 else 0.018), cu + (wu * 0.5 if absf(face_v) > 0.5 else 0.018),
		cv - (0.018 if absf(face_v) > 0.5 else wu * 0.5), cv + (0.018 if absf(face_v) > 0.5 else wu * 0.5), y - h * 0.5 - 0.04, y + h * 0.5 + 0.04, furn["wood_dark"], false)
	cbox(cu + face_u * 0.02 - (wu * 0.42 if absf(face_v) > 0.5 else 0.018), cu + face_u * 0.02 + (wu * 0.42 if absf(face_v) > 0.5 else 0.018),
		cv + face_v * 0.02 - (0.018 if absf(face_v) > 0.5 else wu * 0.42), cv + face_v * 0.02 + (0.018 if absf(face_v) > 0.5 else wu * 0.42), y - h * 0.5, y + h * 0.5, img_mat, false)


func add_floor2_with_hole(hu0: float, hu1: float, hv0: float, hv1: float, y_top: float = 2.70) -> void:
	var yb := y_top - 0.12
	var pieces := [
		[-IW * 0.5, hu0, 0.0, ID],
		[hu1, IW * 0.5, 0.0, ID],
		[hu0, hu1, 0.0, hv0],
		[hu0, hu1, hv1, ID],
	]
	for p in pieces:
		if p[1] - p[0] < 0.05 or p[3] - p[2] < 0.05:
			continue
		cbox(p[0], p[1], p[2], p[3], yb, y_top, ceiling_mat, true)
		cbox(p[0] + 0.01, p[1] - 0.01, p[2] + 0.01, p[3] - 0.01, y_top, y_top + 0.007, floor_mat, false)


func add_stairs(u0: float, u1: float, v0: float, v1: float, y_top: float = 2.70, steps: int = 14) -> void:
	var run := v1 - v0
	var rise := y_top
	var step_mat: Material = furn["wood_mid"]
	for i in steps:
		var va := v0 + run * float(i) / float(steps)
		var vb := v0 + run * float(i + 1) / float(steps)
		var sy := rise * float(i + 1) / float(steps)
		cbox(u0, u1, va, vb, 0.02, sy, furn["wood_dark"], false)
		cbox(u0 + 0.015, u1 - 0.015, va - 0.02, vb, sy - 0.04, sy + 0.012, step_mat, false)
	# наклонный пандус-коллизия по верху ступеней
	var width := u1 - u0
	var angle := atan2(rise, run)
	var slope_len := sqrt(run * run + rise * rise)
	var canon_basis := Basis(Vector3.RIGHT, -angle)
	var local_basis := cbasis * canon_basis
	var center_uv := uv_y((u0 + u1) * 0.5, (v0 + v1) * 0.5, rise * 0.5 - 0.08 * cos(angle))
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(width, 0.16, slope_len + 0.10)
	cs.shape = bx
	cs.transform = Transform3D(local_basis, center_uv)
	body.add_child(cs)
	# перила вдоль левого края лестницы и по краю проёма второго этажа
	var rail: Material = furn["wood_dark"]
	cbox(u0 - 0.07, u0, v0, v1, 2.70, 3.58, ceiling_mat, true)
	cbox(u0 - 0.12, u0 + 0.05, v0, v1, 3.52, 3.64, rail, false)
	for k in 5:
		var vv := v0 + run * float(k) / 4.0
		cbox(u0 - 0.05, u0 + 0.02, vv - 0.02, vv + 0.02, 2.70, 3.6, rail, false)
	# небольшое ограждение справа от проёма
	cbox(u1, u1 + 0.06, v0, v1, 2.70, 3.50, ceiling_mat, true)
	cbox(u1 - 0.04, u1 + 0.10, v0, v1, 3.44, 3.56, rail, false)
	# поручень вдоль подъёма слева
	mb.add_beam(uv_y(u0 + 0.02, v0, 0.95), uv_y(u0 + 0.02, v1, 0.95 + rise), 0.055, 0.065, rail)
	for k in 5:
		var tt := float(k) / 4.0
		var p0 := uv_y(u0 + 0.04, v0 + run * tt, rise * tt + 0.02)
		var p1 := uv_y(u0 + 0.04, v0 + run * tt, rise * tt + 0.95)
		mb.add_beam(p0, p1, 0.04, 0.04, furn["metal"])
