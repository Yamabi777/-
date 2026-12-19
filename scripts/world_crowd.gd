class_name WorldCrowd
extends Node3D
## 300 лёгких фоновых NPC: без физики, скелетов и AnimationTree — только MultiMesh и массивы координат.

const TARGET_COUNT := 300
const VARIANTS := [
	{"kind": "man", "height": 1.76, "build": 1.04, "shirt": Color(0.16, 0.23, 0.36), "pants": Color(0.13, 0.14, 0.16), "hair": Color(0.20, 0.14, 0.10), "hat": "hair"},
	{"kind": "man", "height": 1.72, "build": 1.00, "shirt": Color(0.30, 0.36, 0.22), "pants": Color(0.20, 0.18, 0.15), "hair": Color(0.14, 0.11, 0.08), "hat": "cap", "hat_col": Color(0.15, 0.16, 0.20)},
	{"kind": "woman", "height": 1.64, "build": 0.88, "shirt": Color(0.56, 0.17, 0.16), "pants": Color(0.16, 0.14, 0.16), "hair": Color(0.34, 0.22, 0.12), "hat": "hair", "long_hair": true, "bag": true},
	{"kind": "woman", "height": 1.66, "build": 0.90, "shirt": Color(0.72, 0.65, 0.52), "pants": Color(0.22, 0.22, 0.26), "hair": Color(0.28, 0.19, 0.11), "hat": "hair", "long_hair": true},
	{"kind": "elder", "height": 1.58, "build": 0.95, "shirt": Color(0.42, 0.36, 0.32), "pants": Color(0.22, 0.20, 0.20), "hair": Color(0.72, 0.71, 0.68), "hat": "scarf", "hat_col": Color(0.75, 0.80, 0.84), "skirt": true},
	{"kind": "child", "height": 1.35, "build": 0.86, "shirt": Color(0.20, 0.42, 0.62), "pants": Color(0.14, 0.15, 0.20), "hair": Color(0.30, 0.20, 0.10), "hat": "cap", "hat_col": Color(0.70, 0.18, 0.14), "backpack": true},
	{"kind": "man", "height": 1.78, "build": 1.00, "shirt": Color(0.10, 0.11, 0.14), "pants": Color(0.08, 0.09, 0.11), "hair": Color(0.14, 0.11, 0.09), "hat": "cap", "hat_col": Color(0.10, 0.11, 0.13)},
	{"kind": "woman", "height": 1.62, "build": 0.86, "shirt": Color(0.24, 0.45, 0.34), "pants": Color(0.12, 0.13, 0.16), "hair": Color(0.55, 0.42, 0.24), "hat": "hair", "long_hair": true, "bag": true},
]

var total_count: int = 0
var _agents: Array = []
var _multimeshes: Array = []
var _mmis: Array = []
var _acc: float = 0.0
var _rng: RandomNumberGenerator


func setup(world: WorldBuilder, count: int = TARGET_COUNT, seed_val: int = 777) -> void:
	name = "WorldCrowd"
	_rng = RandomNumberGenerator.new()
	_rng.seed = seed_val
	var candidates: Array = _build_candidates(world)
	if candidates.is_empty():
		return
	var central: Array = []
	for c in candidates:
		var cd: Dictionary = c
		if bool(cd["central"]):
			central.append(cd)
	if central.is_empty():
		central = candidates
	var variant_count := VARIANTS.size()
	var buckets: Array = []
	for v in variant_count:
		buckets.append([])
	for i in count:
		var pool: Array = candidates
		if _rng.randf() < 0.68:
			pool = central
		var cand: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
		var var_i := i % variant_count
		var pts: PackedVector3Array = cand["pts"]
		if _rng.randf() < 0.5:
			var rev := PackedVector3Array()
			for k in range(pts.size() - 1, -1, -1):
				rev.append(pts[k])
			pts = rev
		var lens := PackedFloat32Array()
		var total := 0.0
		for k in range(pts.size() - 1):
			var seg := Vector2(pts[k + 1].x - pts[k].x, pts[k + 1].z - pts[k].z).length()
			total += seg
			lens.append(total)
		if total < 4.0:
			continue
		var ag := {
			"pts": pts, "lens": lens, "total": total, "variant": var_i,
			"inst": buckets[var_i].size(),
			"s": _rng.randf_range(0.0, total),
			"dir": 1 if _rng.randf() < 0.5 else -1,
			"speed": _rng.randf_range(0.92, 1.55),
			"phase": _rng.randf_range(0.0, TAU),
		}
		buckets[var_i].append(ag)
		_agents.append(ag)
	total_count = _agents.size()
	for v in variant_count:
		var arr: Array = buckets[v]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _variant_mesh(v)
		mm.instance_count = arr.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "CrowdVariant_%d" % v
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 330.0
		mmi.visibility_range_end_margin = 30.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mmi)
		_mmis.append(mmi)
		_multimeshes.append(mm)
	_update_transforms(0.0)


func _process(delta: float) -> void:
	if _agents.is_empty():
		return
	_acc += delta
	if _acc < 0.0334:
		return
	_update_transforms(_acc)
	_acc = 0.0


func _update_transforms(delta: float) -> void:
	for ag in _agents:
		var a: Dictionary = ag
		var total: float = a["total"]
		var s: float = float(a["s"]) + float(a["dir"]) * float(a["speed"]) * delta
		if s >= total:
			s = total - (s - total)
			a["dir"] = -1
		elif s <= 0.0:
			s = -s
			a["dir"] = 1
		a["s"] = s
		var pts: PackedVector3Array = a["pts"]
		var lens: PackedFloat32Array = a["lens"]
		var seg_i := 0
		while seg_i < lens.size() - 1 and s > lens[seg_i]:
			seg_i += 1
		var prev_s := 0.0 if seg_i == 0 else lens[seg_i - 1]
		var seg_len := maxf(0.001, lens[seg_i] - prev_s)
		var t := clampf((s - prev_s) / seg_len, 0.0, 1.0)
		var p0 := pts[seg_i]
		var p1 := pts[seg_i + 1]
		var pos := p0.lerp(p1, t)
		var fwd := (p1 - p0) * float(a["dir"])
		if fwd.length_squared() < 0.0001:
			fwd = Vector3(0, 0, 1)
		fwd = fwd.normalized()
		var yaw := atan2(-fwd.x, -fwd.z)
		var phase: float = a["phase"]
		var step := sin(phase + s * 1.85)
		pos.y = 0.02 + absf(step) * 0.028
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.045 * step)
		var mm: MultiMesh = _multimeshes[int(a["variant"])]
		mm.set_instance_transform(int(a["inst"]), Transform3D(basis, pos))


func _build_candidates(world: WorldBuilder) -> Array:
	var out: Array = []
	for r in world.data["roads"]:
		var rtype: String = String(r["type"])
		if rtype in ["steps"]:
			continue
		var pts2: Array = r["pts"]
		if pts2.size() < 2:
			continue
		var w := float(r["width"])
		var off_amt := clampf(w * 0.5 - 0.65, 0.0, 2.0)
		var i0 := 0
		while i0 < pts2.size() - 1:
			var chain: Array = []
			chain.append(Vector2(float(pts2[i0][0]), float(pts2[i0][1])))
			var total := 0.0
			var j := i0 + 1
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			var off := off_amt * side + _rng.randf_range(-0.12, 0.12)
			while j < pts2.size() and chain.size() < 5:
				var a1 := Vector2(float(pts2[j - 1][0]), float(pts2[j - 1][1]))
				var a2 := Vector2(float(pts2[j][0]), float(pts2[j][1]))
				var seg := a1.distance_to(a2)
				if seg < 0.2:
					j += 1
					continue
				if total + seg > 62.0 and chain.size() >= 2:
					break
				total += seg
				chain.append(a2)
				j += 1
			if chain.size() >= 2 and total >= 9.0:
				var packed := PackedVector3Array()
				var ok := true
				for k in chain.size():
					var p: Vector2 = chain[k]
					var tn := Vector2(1, 0)
					if k == 0:
						tn = (chain[1] as Vector2) - (chain[0] as Vector2)
					elif k == chain.size() - 1:
						tn = (chain[k] as Vector2) - (chain[k - 1] as Vector2)
					else:
						tn = (chain[k + 1] as Vector2) - (chain[k - 1] as Vector2)
					if tn.length() < 0.001:
						tn = Vector2(1, 0)
					tn = tn.normalized()
					var nrm := Vector2(-tn.y, tn.x)
					var wp := p + nrm * off
					if wp.x < float(world.bounds["min_x"]) + 15.0 or wp.x > float(world.bounds["max_x"]) - 15.0 or wp.y < float(world.bounds["min_z"]) + 15.0 or wp.y > float(world.bounds["max_z"]) - 15.0:
						ok = false
						break
					packed.append(Vector3(wp.x, 0.02, wp.y))
				if ok:
					var mid: Vector2 = chain[chain.size() / 2]
					var d_center := mid.distance_to(Vector2(-110.0, 325.0))
					var d_sq := mid.distance_to(Vector2(-185.0, 308.0))
					out.append({"pts": packed, "central": d_center < 280.0 or d_sq < 150.0})
			i0 = j if j > i0 + 1 else i0 + 1
	return out


func _variant_mesh(v: int) -> ArrayMesh:
	var spec: Dictionary = VARIANTS[v]
	var mb := MeshBatch.new()
	var skin: Material = MatLib.flat_material(Color(0.84, 0.68, 0.56), 0.85)
	var shirt: Material = MatLib.flat_material(spec["shirt"], 0.88)
	var pants: Material = MatLib.flat_material(spec["pants"], 0.9)
	var shoes: Material = MatLib.flat_material(Color(0.07, 0.065, 0.06), 0.85)
	var hair: Material = MatLib.flat_material(spec["hair"], 0.9)
	var hat_col: Color = spec.get("hat_col", Color(0.2, 0.2, 0.2))
	var hatmat: Material = MatLib.flat_material(hat_col, 0.88)
	var h: float = float(spec["height"])
	var k := h / 1.75
	var slim: float = float(spec.get("build", 1.0))
	var kind: String = str(spec["kind"])
	var skirt := bool(spec.get("skirt", false))
	# низ: брюки или юбка
	if skirt:
		mb.add_prism(Vector2(0.0, 0.0), Vector2(0.25 * slim * k, 0.19 * k), 0.06, 0.74 * k, 8, pants, 0.78, 0.0, true, true)
	else:
		for sx in [-1.0, 1.0]:
			mb.add_box(Vector3(float(sx) * 0.105 * k * slim, 0.45 * k, 0.0), Vector3(0.155 * k * slim, 0.84 * k, 0.18 * k), pants)
	for sx in [-1.0, 1.0]:
		mb.add_box(Vector3(float(sx) * 0.105 * k * slim, 0.055 * k, -0.045 * k), Vector3(0.16 * k * slim, 0.095 * k, 0.285 * k), shoes)
	# торс
	mb.add_beveled_box(Vector3(0.0, 1.12 * k, 0.0), Vector3(0.44 * k * slim, 0.62 * k, 0.25 * k), shirt, 0.0, 0.055 * k)
	if kind == "cossack":
		mb.add_box(Vector3(0.0, 0.86 * k, 0.0), Vector3(0.45 * k * slim, 0.055 * k, 0.26 * k), MatLib.flat_material(Color(0.42, 0.32, 0.16), 0.5, 0.5))
		for gx in [-0.10, 0.0, 0.10]:
			mb.add_box(Vector3(float(gx) * k, 1.22 * k, -0.132 * k), Vector3(0.028 * k, 0.13 * k, 0.018 * k), MatLib.flat_material(Color(0.78, 0.76, 0.68), 0.4, 0.6))
	# руки и кисти
	for sx in [-1.0, 1.0]:
		mb.add_beveled_box(Vector3(float(sx) * 0.275 * k * slim, 1.10 * k, 0.0), Vector3(0.12 * k * slim, 0.60 * k, 0.14 * k), shirt, 0.0, 0.04 * k)
		mb.add_box(Vector3(float(sx) * 0.275 * k * slim, 0.79 * k, -0.005 * k), Vector3(0.095 * k * slim, 0.11 * k, 0.10 * k), skin)
	# шея, голова
	mb.add_box(Vector3(0.0, 1.47 * k, 0.0), Vector3(0.13 * k, 0.10 * k, 0.13 * k), skin)
	mb.add_sphere_low(Vector3(0.0, 1.62 * k, 0.0), Vector3(0.23 * k, 0.27 * k, 0.24 * k), 6, 10, skin)
	# причёска или головной убор
	var hw: String = str(spec.get("hat", "hair"))
	if hw == "hair":
		mb.add_sphere_low(Vector3(0.0, 1.67 * k, 0.025 * k), Vector3(0.245 * k, 0.21 * k, 0.255 * k), 6, 10, hair)
		if bool(spec.get("long_hair", false)):
			mb.add_box(Vector3(0.0, 1.44 * k, 0.10 * k), Vector3(0.24 * k, 0.34 * k, 0.12 * k), hair)
	elif hw == "cap":
		mb.add_sphere_low(Vector3(0.0, 1.705 * k, 0.0), Vector3(0.25 * k, 0.13 * k, 0.26 * k), 5, 10, hatmat)
		mb.add_box(Vector3(0.0, 1.685 * k, -0.16 * k), Vector3(0.22 * k, 0.035 * k, 0.14 * k), hatmat)
	elif hw == "scarf":
		mb.add_sphere_low(Vector3(0.0, 1.66 * k, 0.015 * k), Vector3(0.27 * k, 0.27 * k, 0.28 * k), 6, 10, hatmat)
		mb.add_box(Vector3(0.0, 1.44 * k, 0.06 * k), Vector3(0.30 * k, 0.24 * k, 0.19 * k), shirt)
	elif hw == "papakha":
		mb.add_prism(Vector2(0.0, 0.0), Vector2(0.19 * k, 0.19 * k), 1.72 * k, 1.93 * k, 10, hatmat, 0.92, 0.0, true, true)
	if bool(spec.get("backpack", false)):
		mb.add_beveled_box(Vector3(0.0, 1.13 * k, 0.185 * k), Vector3(0.30 * k, 0.38 * k, 0.17 * k), hatmat, 0.0, 0.04 * k)
	if bool(spec.get("bag", false)):
		mb.add_box(Vector3(0.29 * k * slim, 0.86 * k, 0.02 * k), Vector3(0.10 * k, 0.24 * k, 0.30 * k), hatmat)
	return mb.commit_mesh()
