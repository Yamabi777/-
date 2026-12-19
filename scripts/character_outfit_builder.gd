class_name CharacterOutfitBuilder
extends RefCounted
## Аксессуары, головные уборы, плащ, элементы костюмов.


static func build(kit: CharacterMeshKit) -> void:
	var acc: PackedStringArray = kit.data.accessories
	for a in acc:
		match a:
			"backpack": _backpack(kit)
			"hoodie_pocket": _hoodie_pocket(kit)
			"cap": _cap(kit)
			"crossbag": _crossbag(kit)
			"headband": _headband(kit)
			"whiskers": _whiskers(kit)
			"pouch": _pouch(kit)
			"helmet": _helmet(kit)
			"cloak": _cloak(kit)
			"bracers": _bracers(kit)
			"greaves": _greaves(kit)
			"papakha": _papakha(kit)
			"beard": _beard(kit)
			"gazyr": _gazyr(kit)
			"kindjal": _kindjal(kit)
			"scarf": _scarf(kit)
			"kubanka": _kubanka(kit)
			"mustache": _mustache(kit)
			"camo": _camo(kit)
			"patches": _patches(kit)
			"tee_logo": _tee_logo(kit)
			"hoodie_print": _hoodie_print(kit)
			"undershirt": _undershirt(kit)
			"hood_up": _hood_up(kit)
			"cap_baseball": _cap_baseball(kit)
			"plaid": _plaid(kit)
			_: pass
	match kit.data.outfit_style:
		"cherkeska": _skirt(kit, "top", 0.26, 0.20, 0.148)
		"coat": _skirt(kit, "top", 0.22, 0.19, 0.135)
		"spartan": _pteruges(kit)
		"ninja": _ninja_extras(kit)
		_: pass


static func _backpack(kit: CharacterMeshKit) -> void:
	kit.box("Chest", "BackpackBody", Vector3(0.29, 0.37, 0.16), "bag", Vector3(0.0, -0.02, 0.195), Vector3.ZERO, 0.050)
	kit.box("Chest", "BackpackFlap", Vector3(0.245, 0.135, 0.175), "bag_accent", Vector3(0.0, 0.105, 0.195), Vector3.ZERO, 0.040)
	kit.box("Chest", "BackpackPocket", Vector3(0.19, 0.14, 0.032), "bag_accent", Vector3(0.0, -0.085, 0.282), Vector3.ZERO, 0.020)
	kit.box("Chest", "BackpackStrapL", Vector3(0.036, 0.29, 0.018), "bag_accent", Vector3(0.105, 0.025, -0.125), Vector3(0.04, 0.0, 0.05), 0.008)
	kit.box("Chest", "BackpackStrapR", Vector3(0.036, 0.29, 0.018), "bag_accent", Vector3(-0.105, 0.025, -0.125), Vector3(0.04, 0.0, -0.05), 0.008)
	kit.box("Chest", "BackpackDangle", Vector3(0.025, 0.08, 0.012), "accent", Vector3(0.09, 0.03, -0.143), Vector3(0, 0, 0.1), 0.005)


static func _hoodie_pocket(kit: CharacterMeshKit) -> void:
	kit.box("Chest", "KangarooPocket", Vector3(0.23, 0.10, 0.028), "top_dark", Vector3(0.0, -0.052, -0.116), Vector3.ZERO, 0.022)
	kit.box("Chest", "PocketLip", Vector3(0.245, 0.020, 0.034), "accent", Vector3(0.0, -0.006, -0.118), Vector3.ZERO, 0.008)


static func _cap(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "CapCrown", "cap_crown",
		[[0.082, 0.094, 0.103, 0.0, 0.010], [0.126, 0.093, 0.101, 0.0, 0.012], [0.170, 0.066, 0.072, 0.0, 0.018], [0.186, 0.028, 0.030, 0.0, 0.020]],
		12, "accent", 0.88, true, true)
	kit.box("Head", "CapVisor", Vector3(0.145, 0.018, 0.105), "accent_dark", Vector3(0.0, 0.104, -0.140), Vector3(-0.14, 0.0, 0.0), 0.008)
	kit.box("Head", "CapButton", Vector3(0.026, 0.018, 0.026), "top_dark", Vector3(0.0, 0.193, 0.020), Vector3.ZERO, 0.008)


static func _crossbag(kit: CharacterMeshKit) -> void:
	kit.box("Chest", "CrossStrapFront", Vector3(0.036, 0.54, 0.016), "leather", Vector3(0.0, 0.015, -0.132), Vector3(0.0, 0.0, -0.68), 0.006)
	kit.box("Chest", "CrossStrapBack", Vector3(0.036, 0.54, 0.016), "leather", Vector3(0.0, 0.015, 0.124), Vector3(0.0, 0.0, -0.68), 0.006)
	kit.box("Hips", "CrossBag", Vector3(0.082, 0.235, 0.205), "bag_accent", Vector3(0.176, -0.035, 0.060), Vector3(0.04, 0.0, -0.10), 0.030)
	kit.box("Hips", "CrossBagFlap", Vector3(0.088, 0.095, 0.212), "leather", Vector3(0.171, 0.058, 0.060), Vector3(0.04, 0.0, -0.10), 0.026)
	kit.box("Hips", "CrossBagBuckle", Vector3(0.034, 0.034, 0.024), "gold", Vector3(0.158, 0.030, 0.060), Vector3(0.04, 0.0, -0.10), 0.008)


static func _headband(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "Headband", "headband_v1",
		[[0.070, 0.0925, 0.103, 0.0, 0.008], [0.083, 0.0935, 0.104, 0.0, 0.008], [0.112, 0.0925, 0.102, 0.0, 0.008]],
		14, "accent", 0.88, true, false)
	kit.box("Head", "HeadbandPlate", Vector3(0.112, 0.050, 0.014), "steel", Vector3(0.0, 0.092, -0.097), Vector3(-0.04, 0.0, 0.0), 0.006)
	var emblem := StandardMaterial3D.new()
	emblem.albedo_texture = load("res://assets/textures/faces/naruto_plate.png")
	emblem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emblem.cull_mode = BaseMaterial3D.CULL_DISABLED
	emblem.roughness = 0.6
	emblem.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if not CharacterMeshKit._mesh_cache.has("plate_emblem_quad"):
		CharacterMeshKit._mesh_cache["plate_emblem_quad"] = ProcMesh.face_quad(0.044, 0.044, null)
	kit.part("Head", "HeadbandEmblem", CharacterMeshKit._mesh_cache["plate_emblem_quad"], emblem, Vector3(0.0, 0.092, -0.1048))
	kit.box("Head", "HeadbandTailL", Vector3(0.040, 0.195, 0.012), "accent", Vector3(0.045, 0.022, 0.118), Vector3(0.22, 0.0, -0.24), 0.006)
	kit.box("Head", "HeadbandTailR", Vector3(0.040, 0.175, 0.012), "accent", Vector3(-0.040, 0.035, 0.120), Vector3(0.28, 0.0, 0.30), 0.006)


static func _whiskers(kit: CharacterMeshKit) -> void:
	for s in [1.0, -1.0]:
		for i in 3:
			var y: float = 0.022 - float(i) * 0.019
			var ang: float = 0.14 * float(s) * (1.0 - 0.35 * float(i))
			kit.box("Head", "Whisker%s%d" % ["L" if s > 0 else "R", i], Vector3(0.032, 0.0055, 0.0045), "hair",
				Vector3(0.061 * s, y, -0.1006), Vector3(0.0, 0.0, ang), 0.0015)


static func _pouch(kit: CharacterMeshKit) -> void:
	kit.box("RightUpperLeg", "ThighPouch", Vector3(0.078, 0.125, 0.068), "accent_dark", Vector3(-0.080, -0.175, -0.012), Vector3(0.0, 0.0, 0.12), 0.022)
	kit.box("RightUpperLeg", "ThighStrap", Vector3(0.180, 0.026, 0.188), "accent", Vector3(0.0, -0.115, 0.0), Vector3.ZERO, 0.010)
	kit.box("RightUpperLeg", "PouchBuckle", Vector3(0.030, 0.030, 0.024), "steel", Vector3(-0.085, -0.155, -0.047), Vector3(0.0, 0.0, 0.12), 0.007)


static func _helmet(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "HelmetDome", "helmet_dome",
		[[0.042, 0.100, 0.110, 0.0, 0.008], [0.095, 0.103, 0.114, 0.0, 0.008], [0.146, 0.089, 0.101, 0.0, 0.012], [0.186, 0.056, 0.066, 0.0, 0.016], [0.205, 0.022, 0.026, 0.0, 0.018]],
		14, "bronze", 0.86, true, true)
	kit.box("Head", "HelmetBrow", Vector3(0.196, 0.036, 0.032), "bronze", Vector3(0.0, 0.092, -0.091), Vector3(-0.04, 0.0, 0.0), 0.012)
	kit.box("Head", "HelmetNose", Vector3(0.025, 0.090, 0.022), "bronze", Vector3(0.0, 0.044, -0.104), Vector3(-0.03, 0.0, 0.0), 0.008)
	kit.box("Head", "HelmetCheekL", Vector3(0.028, 0.118, 0.080), "bronze", Vector3(0.081, -0.004, -0.040), Vector3(0.04, 0.14, 0.05), 0.012)
	kit.box("Head", "HelmetCheekR", Vector3(0.028, 0.118, 0.080), "bronze", Vector3(-0.081, -0.004, -0.040), Vector3(0.04, -0.14, -0.05), 0.012)
	kit.box("Head", "HelmetNeckGuard", Vector3(0.195, 0.105, 0.030), "bronze", Vector3(0.0, -0.006, 0.102), Vector3(-0.28, 0.0, 0.0), 0.012)
	kit.box("Head", "HelmetRidge", Vector3(0.050, 0.036, 0.235), "bronze_dark", Vector3(0.0, 0.204, 0.032), Vector3(-0.06, 0.0, 0.0), 0.014)
	kit.box("Head", "CrestMain", Vector3(0.046, 0.115, 0.275), "accent", Vector3(0.0, 0.250, 0.032), Vector3(-0.06, 0.0, 0.0), 0.030)
	kit.box("Head", "CrestFront", Vector3(0.042, 0.088, 0.090), "accent", Vector3(0.0, 0.228, -0.088), Vector3(0.42, 0.0, 0.0), 0.026)
	kit.box("Head", "CrestBack", Vector3(0.042, 0.105, 0.105), "accent", Vector3(0.0, 0.182, 0.152), Vector3(-0.72, 0.0, 0.0), 0.026)


static func _cloak(kit: CharacterMeshKit) -> void:
	kit.loft("Cloak1", "CloakTop", "cloak_top_v1",
		[[-0.345, 0.262, 0.022, 0.0, 0.020], [-0.17, 0.232, 0.022, 0.0, 0.010], [0.020, 0.200, 0.022, 0.0, 0.0]],
		8, "cloak", 0.55, true, true)
	kit.loft("Cloak2", "CloakMid", "cloak_mid_v1",
		[[-0.345, 0.305, 0.024, 0.0, 0.024], [-0.17, 0.280, 0.024, 0.0, 0.012], [0.025, 0.245, 0.024, 0.0, 0.0]],
		8, "cloak", 0.55, true, true)
	kit.loft("Cloak3", "CloakLow", "cloak_low_v1",
		[[-0.405, 0.355, 0.026, 0.0, 0.026], [-0.20, 0.326, 0.026, 0.0, 0.012], [0.025, 0.295, 0.026, 0.0, 0.0]],
		8, "cloak", 0.55, true, true)
	kit.box("Cloak1", "CloakClasp", Vector3(0.090, 0.050, 0.035), "gold", Vector3(0.0, 0.065, -0.025), Vector3.ZERO, 0.016)
	kit.box("Cloak1", "CloakFoldL", Vector3(0.016, 0.33, 0.018), "cloak_lining", Vector3(0.11, -0.17, 0.030), Vector3.ZERO, 0.005)
	kit.box("Cloak2", "CloakFoldMidL", Vector3(0.016, 0.33, 0.018), "cloak_lining", Vector3(0.13, -0.17, 0.036), Vector3.ZERO, 0.005)
	kit.box("Cloak2", "CloakFoldMidR", Vector3(0.016, 0.33, 0.018), "cloak_lining", Vector3(-0.13, -0.17, 0.036), Vector3.ZERO, 0.005)
	kit.box("Cloak3", "CloakFoldLow", Vector3(0.016, 0.36, 0.018), "cloak_lining", Vector3(0.0, -0.19, 0.038), Vector3.ZERO, 0.005)


static func _bracers(kit: CharacterMeshKit) -> void:
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		kit.loft(side + "LowerArm", "Bracer" + side, "bracer_v1",
			[[0.050, 0.060, 0.064], [-0.02, 0.064, 0.068], [-0.205, 0.052, 0.056], [-0.265, 0.047, 0.051]],
			8, "bronze", 0.9, true, false)
		kit.box(side + "LowerArm", "BracerPlate" + side, Vector3(0.070, 0.170, 0.024), "bronze_dark", Vector3(0.0, -0.11, -0.060), Vector3.ZERO, 0.012)


static func _greaves(kit: CharacterMeshKit) -> void:
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		kit.loft(side + "LowerLeg", "Greave" + side, "greave_v1",
			[[-0.006, 0.070, 0.076], [-0.06, 0.076, 0.082], [-0.22, 0.064, 0.070], [-0.37, 0.050, 0.056], [-0.410, 0.047, 0.052]],
			8, "bronze", 0.9, true, false)
		kit.box(side + "LowerLeg", "KneeGuard" + side, Vector3(0.088, 0.078, 0.030), "bronze", Vector3(0.0, 0.020, -0.060), Vector3(-0.12, 0.0, 0.0), 0.022)


static func _papakha(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "Papakha", "papakha_v1",
		[[0.052, 0.126, 0.133, 0.0, 0.008], [0.105, 0.142, 0.149, 0.0, 0.010], [0.190, 0.151, 0.156, 0.0, 0.014], [0.246, 0.135, 0.139, 0.0, 0.018], [0.274, 0.074, 0.078, 0.0, 0.022]],
		14, "fur", 0.90, true, true)
	kit.loft("Head", "PapakhaBand", "papakha_band",
		[[0.058, 0.128, 0.135, 0.0, 0.008], [0.080, 0.140, 0.147, 0.0, 0.009], [0.102, 0.140, 0.147, 0.0, 0.010]],
		14, "accent", 0.88, true, false)
	kit.box("Head", "PapakhaTopCloth", Vector3(0.085, 0.025, 0.085), "accent_dark", Vector3(0.0, 0.280, 0.022), Vector3(0.0, 0.5, 0.0), 0.012)


static func _beard(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "BeardChin", "beard_chin_v1",
		[[-0.168, 0.034, 0.028, 0.0, -0.040], [-0.120, 0.058, 0.046, 0.0, -0.038], [-0.075, 0.073, 0.056, 0.0, -0.030], [-0.036, 0.080, 0.058, 0.0, -0.022]],
		10, "hair", 0.88, true, true)
	for s in [1.0, -1.0]:
		kit.box("Head", "BeardSide" + ("L" if s > 0 else "R"), Vector3(0.026, 0.100, 0.064), "hair",
			Vector3(0.077 * s, -0.022, -0.028), Vector3(-0.06, 0.15 * s, 0.04 * s), 0.018)
		kit.box("Head", "BeardTip" + ("L" if s > 0 else "R"), Vector3(0.040, 0.082, 0.038), "hair",
			Vector3(0.036 * s, -0.128, -0.058), Vector3(-0.22, 0.0, 0.16 * s), 0.018)
	kit.box("Head", "BeardMustacheL", Vector3(0.048, 0.017, 0.018), "hair", Vector3(0.026, 0.000, -0.1008), Vector3(0.0, -0.10, 0.18), 0.006)
	kit.box("Head", "BeardMustacheR", Vector3(0.048, 0.017, 0.018), "hair", Vector3(-0.026, 0.000, -0.1008), Vector3(0.0, 0.10, -0.18), 0.006)


static func _mustache(kit: CharacterMeshKit) -> void:
	# аккуратные «усы» без тяжёлой бородки
	kit.box("Head", "MustacheL", Vector3(0.040, 0.013, 0.010), "hair", Vector3(0.021, 0.002, -0.0992), Vector3(0.0, -0.12, 0.14), 0.004)
	kit.box("Head", "MustacheR", Vector3(0.040, 0.013, 0.010), "hair", Vector3(-0.021, 0.002, -0.0992), Vector3(0.0, 0.12, -0.14), 0.004)


static func _gazyr(kit: CharacterMeshKit) -> void:
	for i in 10:
		var x := -0.098 + i * 0.0218
		var z := -0.134 + absf(x) * 0.16
		kit.box("Chest", "Gazyr%d" % i, Vector3(0.018, 0.085, 0.022), "accent" if i % 2 == 0 else "accent_dark",
			Vector3(x, 0.088, z), Vector3(0.0, x * 0.6, 0.0), 0.006)
		kit.box("Chest", "GazyrCap%d" % i, Vector3(0.021, 0.018, 0.025), "gold",
			Vector3(x, 0.139, z + 0.002), Vector3.ZERO, 0.005)


static func _kindjal(kit: CharacterMeshKit) -> void:
	kit.box("Hips", "KindjalSheath", Vector3(0.046, 0.34, 0.036), "accent_dark", Vector3(-0.176, -0.102, 0.020), Vector3(0.0, 0.0, 0.08), 0.014)
	kit.box("Hips", "KindjalTip", Vector3(0.050, 0.050, 0.039), "steel", Vector3(-0.190, -0.278, 0.020), Vector3(0.0, 0.0, 0.08), 0.012)
	kit.box("Hips", "KindjalGrip", Vector3(0.036, 0.098, 0.034), "leather", Vector3(-0.164, 0.108, 0.018), Vector3(0.0, 0.0, 0.08), 0.012)
	kit.box("Hips", "KindjalGuard", Vector3(0.078, 0.020, 0.042), "gold", Vector3(-0.168, 0.058, 0.019), Vector3(0.0, 0.0, 0.08), 0.008)
	kit.box("Hips", "KindjalPommel", Vector3(0.040, 0.028, 0.038), "gold", Vector3(-0.160, 0.162, 0.018), Vector3(0.0, 0.0, 0.08), 0.010)


static func _scarf(kit: CharacterMeshKit) -> void:
	kit.loft("Chest", "ScarfWrap", "scarf_wrap",
		[[0.205, 0.118, 0.104, 0.0, 0.004], [0.245, 0.140, 0.124, 0.0, 0.004], [0.285, 0.126, 0.112, 0.0, 0.008], [0.305, 0.108, 0.096, 0.0, 0.010]],
		12, "accent", 0.86, true, false)
	kit.box("Chest", "ScarfTail", Vector3(0.075, 0.27, 0.024), "accent", Vector3(0.062, -0.035, -0.129), Vector3(0.05, 0.0, 0.06), 0.020)
	kit.box("Chest", "ScarfTailTip", Vector3(0.079, 0.040, 0.026), "accent_dark", Vector3(0.070, -0.165, -0.135), Vector3(0.05, 0.0, 0.06), 0.012)


static func _kubanka(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "KubankaFur", "kubanka_fur",
		[[0.074, 0.105, 0.112, 0.0, 0.008], [0.124, 0.123, 0.131, 0.0, 0.010], [0.178, 0.120, 0.127, 0.0, 0.012]],
		14, "fur", 0.90, true, true)
	kit.loft("Head", "KubankaTop", "kubanka_top",
		[[0.170, 0.116, 0.123, 0.0, 0.012], [0.196, 0.094, 0.100, 0.0, 0.014], [0.212, 0.048, 0.052, 0.0, 0.016]],
		14, "accent", 0.88, true, true)


static func _skirt(kit: CharacterMeshKit, mat: String, depth: float, rx: float, rz: float) -> void:
	kit.loft("Hips", "SkirtHem", "skirt_%s_%.2f" % [mat, depth],
		[[-depth, rx, rz], [-depth * 0.52, rx * 0.94, rz * 0.93], [-0.02, rx * 0.86, rz * 0.85], [0.06, rx * 0.80, rz * 0.76]],
		12, mat, 0.82, true, false)


static func _pteruges(kit: CharacterMeshKit) -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var px := cos(a) * 0.196
		var pz := sin(a) * 0.143
		var m := "leather" if i % 2 == 0 else "accent_dark"
		kit.box("Hips", "Pteruges%d" % i, Vector3(0.068, 0.175, 0.020), m, Vector3(px, -0.070, pz), Vector3(0.05 * sin(a), PI * 0.5 - a, 0.0), 0.012)
		kit.box("Hips", "PterugesTip%d" % i, Vector3(0.060, 0.036, 0.022), "bronze_dark", Vector3(px * 1.02, -0.155, pz * 1.02), Vector3(0.05 * sin(a), PI * 0.5 - a, 0.0), 0.008)


# ==================== НОВЫЕ АКСЕССУАРЫ (герои по фото) ====================

static func _camo(kit: CharacterMeshKit) -> void:
	# пятна камуфляжа в тон ткани штанов, заподлицо с поверхностью (Игорь)
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		var up := side + "UpperLeg"
		var lo := side + "LowerLeg"
		kit.box(up, "CamoA" + side, Vector3(0.058, 0.048, 0.006), "camo_dark", Vector3(0.018 * s, -0.075, -0.0895), Vector3(0.0, 0.0, 0.30), 0.002)
		kit.box(up, "CamoB" + side, Vector3(0.052, 0.044, 0.006), "camo_mid", Vector3(-0.024 * s, -0.150, -0.0862), Vector3(0.0, 0.0, -0.35), 0.002)
		kit.box(up, "CamoC" + side, Vector3(0.054, 0.044, 0.006), "camo_dark", Vector3(0.010 * s, -0.250, -0.0786), Vector3(0.0, 0.0, 0.25), 0.002)
		kit.box(up, "CamoD" + side, Vector3(0.006, 0.054, 0.050), "camo_mid", Vector3(0.0845 * s, -0.100, -0.012), Vector3.ZERO, 0.002)
		kit.box(up, "CamoE" + side, Vector3(0.006, 0.050, 0.046), "camo_dark", Vector3(0.0775 * s, -0.220, 0.020), Vector3.ZERO, 0.002)
		kit.box(up, "CamoBack" + side, Vector3(0.056, 0.046, 0.006), "camo_mid", Vector3(-0.014 * s, -0.145, 0.0875), Vector3(0.0, 0.0, 0.30), 0.002)
		kit.box(lo, "CamoF" + side, Vector3(0.048, 0.042, 0.006), "camo_dark", Vector3(0.008 * s, -0.100, -0.0710), Vector3(0.0, 0.0, -0.25), 0.002)
		kit.box(lo, "CamoG" + side, Vector3(0.042, 0.038, 0.006), "camo_mid", Vector3(-0.006 * s, -0.220, -0.0600), Vector3(0.0, 0.0, 0.30), 0.002)


static func _patches(kit: CharacterMeshKit) -> void:
	# нашивки на чёрном бомбере (Эльдар)
	kit.box("Chest", "PatchFlagTop", Vector3(0.060, 0.022, 0.010), "patch_blue", Vector3(0.095, 0.112, -0.134), Vector3(0.0, 0.28, 0.0), 0.004)
	kit.box("Chest", "PatchFlagMid", Vector3(0.062, 0.012, 0.011), "white", Vector3(0.095, 0.094, -0.136), Vector3(0.0, 0.28, 0.0), 0.003)
	kit.box("Chest", "PatchFlagLow", Vector3(0.060, 0.020, 0.010), "patch_red", Vector3(0.095, 0.078, -0.134), Vector3(0.0, 0.28, 0.0), 0.004)
	kit.box("Chest", "PatchStrip", Vector3(0.058, 0.018, 0.009), "white", Vector3(0.102, 0.050, -0.122), Vector3(0.0, 0.28, 0.0), 0.003)
	kit.box("Chest", "PatchEmblemA", Vector3(0.060, 0.060, 0.010), "white", Vector3(-0.098, 0.104, -0.130), Vector3(0.0, -0.30, 0.78), 0.006)
	kit.box("Chest", "PatchEmblemB", Vector3(0.044, 0.044, 0.012), "dark", Vector3(-0.098, 0.104, -0.134), Vector3(0.0, -0.30, 0.0), 0.006)
	kit.box("LeftUpperArm", "PatchSleeveA", Vector3(0.012, 0.062, 0.068), "patch_red", Vector3(0.060, -0.030, -0.006), Vector3.ZERO, 0.005)
	kit.box("LeftUpperArm", "PatchSleeveB", Vector3(0.012, 0.034, 0.036), "white", Vector3(0.064, -0.030, -0.006), Vector3.ZERO, 0.004)


static func _tee_logo(kit: CharacterMeshKit) -> void:
	# маленький белый логотип на чёрной футболке под бомбером
	kit.box("Chest", "TeeLogoA", Vector3(0.064, 0.014, 0.008), "white", Vector3(0.0, 0.176, -0.128), Vector3(0.0, 0.0, 0.55), 0.003)
	kit.box("Chest", "TeeLogoB", Vector3(0.064, 0.014, 0.008), "white", Vector3(0.0, 0.176, -0.128), Vector3(0.0, 0.0, -0.55), 0.003)


static func _hoodie_print(kit: CharacterMeshKit) -> void:
	# белый принт на синем худи (pgf): три буквы «PGF» (X зеркален, чтобы читались слева направо)
	var z := -0.129
	# P
	kit.box("Chest", "PrintP1", Vector3(0.020, 0.082, 0.012), "white", Vector3(0.124, 0.030, z), Vector3(0.0, -0.22, 0.0), 0.004)
	kit.box("Chest", "PrintP2", Vector3(0.062, 0.020, 0.012), "white", Vector3(0.088, 0.062, z), Vector3(0.0, -0.22, 0.0), 0.004)
	kit.box("Chest", "PrintP3", Vector3(0.062, 0.020, 0.012), "white", Vector3(0.088, 0.026, z), Vector3(0.0, -0.22, 0.0), 0.004)
	kit.box("Chest", "PrintP4", Vector3(0.020, 0.044, 0.012), "white", Vector3(0.057, 0.044, z), Vector3(0.0, -0.22, 0.0), 0.004)
	# G
	kit.box("Chest", "PrintG1", Vector3(0.020, 0.082, 0.012), "white", Vector3(0.040, 0.030, z), Vector3(0.0, -0.05, 0.0), 0.004)
	kit.box("Chest", "PrintG2", Vector3(0.060, 0.020, 0.012), "white", Vector3(0.004, 0.062, z), Vector3(0.0, -0.05, 0.0), 0.004)
	kit.box("Chest", "PrintG3", Vector3(0.060, 0.020, 0.012), "white", Vector3(0.004, -0.004, z), Vector3(0.0, -0.05, 0.0), 0.004)
	kit.box("Chest", "PrintG4", Vector3(0.020, 0.044, 0.012), "white", Vector3(-0.024, 0.020, z), Vector3(0.0, -0.05, 0.0), 0.004)
	# F
	kit.box("Chest", "PrintF1", Vector3(0.020, 0.082, 0.012), "white", Vector3(-0.044, 0.030, z), Vector3(0.0, 0.14, 0.0), 0.004)
	kit.box("Chest", "PrintF2", Vector3(0.058, 0.020, 0.012), "white", Vector3(-0.078, 0.062, z), Vector3(0.0, 0.14, 0.0), 0.004)
	kit.box("Chest", "PrintF3", Vector3(0.050, 0.018, 0.012), "white", Vector3(-0.072, 0.032, z), Vector3(0.0, 0.14, 0.0), 0.004)
	# маленькая нашивка у плеча и полосы на рукавах
	kit.box("Chest", "PrintTag", Vector3(0.046, 0.016, 0.010), "white", Vector3(0.118, 0.128, -0.118), Vector3(0.0, -0.35, 0.0), 0.003)
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		var up := side + "UpperArm"
		kit.box(up, "PrintSleeveA" + side, Vector3(0.024, 0.052, 0.078), "white", Vector3(0.058 * s, 0.020, -0.028), Vector3(0.0, 0.0, -0.25 * s), 0.008)
		kit.box(up, "PrintSleeveB" + side, Vector3(0.024, 0.024, 0.064), "white", Vector3(0.062 * s, -0.045, -0.012), Vector3(0.0, 0.0, -0.22 * s), 0.006)


static func _undershirt(kit: CharacterMeshKit) -> void:
	# серая футболка видна в вырезе худи
	kit.box("Chest", "UnderShirt", Vector3(0.118, 0.060, 0.032), "tee_grey", Vector3(0.0, 0.208, -0.086), Vector3(0.34, 0.0, 0.0), 0.014)


static func _hood_up(kit: CharacterMeshKit) -> void:
	# капюшон, надетый на голову (Никита): мягче и округлее
	kit.box("Head", "HoodBack", Vector3(0.204, 0.258, 0.074), "top_dark", Vector3(0.0, 0.064, 0.088), Vector3(-0.06, 0.0, 0.0), 0.036)
	kit.box("Head", "HoodTop", Vector3(0.206, 0.058, 0.186), "top_dark", Vector3(0.0, 0.197, 0.010), Vector3(0.06, 0.0, 0.0), 0.028)
	kit.box("Head", "HoodSideL", Vector3(0.040, 0.232, 0.150), "top_dark", Vector3(0.100, 0.058, 0.032), Vector3(0.0, 0.0, -0.05), 0.018)
	kit.box("Head", "HoodSideR", Vector3(0.040, 0.232, 0.150), "top_dark", Vector3(-0.100, 0.058, 0.032), Vector3(0.0, 0.0, 0.05), 0.018)
	kit.box("Head", "HoodBrim", Vector3(0.186, 0.034, 0.060), "top_dark", Vector3(0.0, 0.176, -0.070), Vector3(-0.25, 0.0, 0.0), 0.016)
	kit.box("Head", "HoodNeck", Vector3(0.214, 0.086, 0.176), "top_dark", Vector3(0.0, -0.046, 0.026), Vector3.ZERO, 0.032)


static func _cap_baseball(kit: CharacterMeshKit) -> void:
	# чёрная бейсболка с белым логотипом (Дима)
	kit.loft("Head", "CapCrownDark", "cap_crown_dark",
		[[0.082, 0.094, 0.103, 0.0, 0.010], [0.126, 0.093, 0.101, 0.0, 0.012], [0.170, 0.066, 0.072, 0.0, 0.018], [0.186, 0.028, 0.030, 0.0, 0.020]],
		12, "dark", 0.88, true, true)
	kit.box("Head", "CapVisorDark", Vector3(0.150, 0.018, 0.110), "dark", Vector3(0.0, 0.104, -0.142), Vector3(-0.14, 0.0, 0.0), 0.008)
	kit.box("Head", "CapLogoTop", Vector3(0.066, 0.024, 0.010), "white", Vector3(0.0, 0.150, -0.072), Vector3(0.30, 0.0, 0.0), 0.004)
	kit.box("Head", "CapLogoLow", Vector3(0.036, 0.016, 0.010), "white", Vector3(0.0, 0.132, -0.088), Vector3(0.30, 0.0, 0.0), 0.004)


static func _plaid(kit: CharacterMeshKit) -> void:
	# клетчатые шорты (Наруто): редкая клетка, тонкие полосы
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		var up := side + "UpperLeg"
		for xi in [-0.040, 0.040]:
			kit.box(up, "PlaidV%s%.2f" % [side, float(xi)], Vector3(0.010, 0.310, 0.010), "bottom_dark", Vector3(float(xi), -0.155, -0.089), Vector3(0.0, 0.12 * s, 0.0), 0.003)
		for yi in [-0.085, -0.225]:
			kit.box(up, "PlaidH%s%.2f" % [side, float(yi)], Vector3(0.104, 0.010, 0.010), "bottom_dark", Vector3(0.0, float(yi), -0.091), Vector3(0.0, 0.12 * s, 0.0), 0.003)
		kit.box(up, "PlaidSide" + side, Vector3(0.010, 0.310, 0.124), "bottom_dark", Vector3(0.080 * s, -0.155, 0.0), Vector3.ZERO, 0.003)
		kit.box(up, "PlaidBack" + side, Vector3(0.104, 0.010, 0.010), "bottom_dark", Vector3(0.0, -0.155, 0.083), Vector3.ZERO, 0.003)


static func _ninja_extras(kit: CharacterMeshKit) -> void:
	# белые воротнички-вставки и синие боковые полосы куртки
	for s in [1.0, -1.0]:
		kit.box("Chest", "SideStripe" + ("L" if s > 0 else "R"), Vector3(0.022, 0.245, 0.026), "accent",
			Vector3(0.170 * s, 0.02, -0.050), Vector3(0.0, 0.32 * s, 0.04 * s), 0.010)
		kit.box("Chest", "CollarLight" + ("L" if s > 0 else "R"), Vector3(0.045, 0.060, 0.022), "white",
			Vector3(0.070 * s, 0.262, -0.076), Vector3(0.22, 0.32 * s, 0.08 * s), 0.010)
