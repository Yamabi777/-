class_name CharacterBodyBuilder
extends RefCounted
## Сборка базового тела персонажа: торс, голова, конечности, обувь, причёска, лицо.


static func build(kit: CharacterMeshKit) -> void:
	_build_torso(kit)
	_build_head(kit)
	_build_arms(kit)
	_build_legs(kit)
	_build_hair(kit)
	_build_belt(kit)


static func _build_torso(kit: CharacterMeshKit) -> void:
	var style: String = kit.data.outfit_style
	var top_mat := "top"
	if style == "spartan":
		top_mat = "bronze_dark"
	# Таз / бёдра (верх скрыт под ремнём, не вылезает на живот)
	kit.loft("Hips", "Pelvis", "pelvis_v3",
		[[-0.115, 0.148, 0.104], [-0.045, 0.168, 0.118], [0.050, 0.156, 0.110], [0.098, 0.144, 0.100]],
		10, "bottom", 0.82, true, true)
	# Живот
	if style == "tshirt_shorts":
		# свободная футболка oversize
		kit.loft("Spine", "Abdomen", "abdomen_oversize",
			[[-0.075, 0.152, 0.108], [-0.01, 0.160, 0.114], [0.085, 0.172, 0.120], [0.175, 0.186, 0.127]],
			10, top_mat, 0.82, true, true)
		kit.loft("Chest", "Ribcage", "chest_oversize",
			[[-0.12, 0.178, 0.122], [-0.065, 0.197, 0.132], [0.035, 0.216, 0.140], [0.125, 0.223, 0.139], [0.195, 0.211, 0.127], [0.255, 0.145, 0.098]],
			12, top_mat, 0.80, true, true)
		# тёмная «внутренность» горловины: из-под низа не видно щели до спины
		kit.box("Chest", "ChestInner", Vector3(0.220, 0.028, 0.140), "top_dark", Vector3(0.0, 0.240, 0.0), Vector3.ZERO, 0.010)
	else:
		kit.loft("Spine", "Abdomen", "abdomen_v3",
			[[-0.030, 0.146, 0.102], [0.020, 0.150, 0.105], [0.085, 0.16, 0.112], [0.175, 0.173, 0.118]],
			10, top_mat, 0.82, true, true)
		# Грудная клетка / плечи
		kit.loft("Chest", "Ribcage", "chest_v2",
			[[-0.12, 0.168, 0.113], [-0.065, 0.186, 0.123], [0.035, 0.205, 0.132], [0.125, 0.213, 0.132], [0.195, 0.203, 0.121], [0.255, 0.138, 0.094]],
			12, top_mat, 0.80, true, true)
		# тёмная «внутренность» горловины: из-под низа не видно щели до спины
		kit.box("Chest", "ChestInner", Vector3(0.208, 0.028, 0.150), "top_dark", Vector3(0.0, 0.236, 0.0), Vector3.ZERO, 0.010)
	# Шея
	kit.loft("Neck", "NeckMesh", "neck_v2",
		[[-0.075, 0.054, 0.056], [-0.01, 0.049, 0.051], [0.055, 0.048, 0.050], [0.10, 0.052, 0.054]],
		8, "skin", 0.95, true, false)
	match style:
		"bomber", "jacket", "coat":
			# воротник-стойка
			kit.loft("Chest", "Collar", "collar_v2",
				[[0.205, 0.118, 0.096, 0.0, 0.006], [0.265, 0.108, 0.088, 0.0, 0.010], [0.30, 0.097, 0.082, 0.0, 0.010]],
				12, "top_dark", 0.85, true, false)
			kit.box("Chest", "Zipper", Vector3(0.018, 0.34, 0.012), "accent", Vector3(0.0, -0.015, -0.126), Vector3.ZERO, 0.003)
		"hoodie":
			kit.loft("Chest", "Hood", "hood_v2",
				[[0.165, 0.150, 0.095, 0.0, 0.075], [0.23, 0.142, 0.080, 0.0, 0.105], [0.30, 0.11, 0.058, 0.0, 0.12], [0.335, 0.065, 0.035, 0.0, 0.115]],
				10, "top_dark", 0.85, true, true)
			kit.box("Chest", "DrawstringL", Vector3(0.010, 0.10, 0.010), "white", Vector3(0.035, 0.135, -0.128), Vector3(0, 0, 0.05), 0.002)
			kit.box("Chest", "DrawstringR", Vector3(0.010, 0.10, 0.010), "white", Vector3(-0.035, 0.135, -0.128), Vector3(0, 0, -0.05), 0.002)
			kit.box("Chest", "HoodHem", Vector3(0.30, 0.032, 0.016), "top_dark", Vector3(0.0, -0.10, -0.120), Vector3.ZERO, 0.008)
		"shirt":
			# круглый ворот лонгслива
			kit.loft("Chest", "CrewNeck", "crew_neck_v1",
				[[0.226, 0.098, 0.082, 0.0, 0.002], [0.252, 0.088, 0.074, 0.0, 0.005], [0.268, 0.076, 0.064, 0.0, 0.008]],
				12, "top_dark", 0.85, true, false)
		"tshirt_shorts":
			# длинный свисающий край футболки поверх шорт
			kit.loft("Hips", "TshirtHem", "tshirt_hem_v1",
				[[-0.080, 0.188, 0.136], [-0.03, 0.186, 0.134], [0.03, 0.178, 0.128], [0.085, 0.168, 0.120]],
				12, "top", 0.85, true, false)
			# обтачка горловины, закрывающая щель между шеей и плечами
			kit.loft("Chest", "TshirtNeck", "tshirt_neck_v1",
				[[0.232, 0.122, 0.104, 0.0, 0.004], [0.256, 0.106, 0.090, 0.0, 0.006], [0.272, 0.088, 0.074, 0.0, 0.008]],
				12, top_mat, 0.86, true, false)
		"ninja":
			# высокий воротник оранжевой куртки
			kit.loft("Chest", "NinjaCollar", "ninja_collar",
				[[0.195, 0.125, 0.102, 0.0, 0.004], [0.285, 0.125, 0.104, 0.0, 0.006], [0.32, 0.112, 0.096, 0.0, 0.008]],
				12, "top", 0.85, true, false)
			kit.loft("Chest", "NinjaCollarTrim", "ninja_collar_trim",
				[[0.282, 0.128, 0.107, 0.0, 0.006], [0.302, 0.127, 0.106, 0.0, 0.007], [0.322, 0.114, 0.098, 0.0, 0.008]],
				12, "accent", 0.85, true, false)
			kit.box("Chest", "ChestBand", Vector3(0.34, 0.030, 0.022), "accent", Vector3(0.0, 0.085, -0.124), Vector3.ZERO, 0.010)
			kit.box("Chest", "ChestBandLight", Vector3(0.045, 0.042, 0.022), "white", Vector3(0.13, 0.085, -0.111), Vector3(0, 0.42, 0), 0.008)
			kit.box("Chest", "ZipStrip", Vector3(0.014, 0.31, 0.012), "accent", Vector3(0.0, -0.01, -0.130), Vector3.ZERO, 0.003)
			# синие вставки на плечах
			for s in [1.0, -1.0]:
				kit.box("Chest", "ShoulderPad" + ("L" if s > 0 else "R"), Vector3(0.105, 0.035, 0.155), "accent", Vector3(0.155 * s, 0.205, 0.0), Vector3(0, 0, -0.22 * s), 0.014)
		"spartan":
			# бронзовый нагрудник поверх тела
			kit.loft("Chest", "Cuirass", "cuirass_v2",
				[[-0.10, 0.177, 0.121], [-0.03, 0.198, 0.134], [0.07, 0.216, 0.141], [0.155, 0.220, 0.138], [0.215, 0.196, 0.122]],
				12, "bronze", 0.80, true, false)
			kit.box("Chest", "PecL", Vector3(0.135, 0.095, 0.028), "bronze", Vector3(0.082, 0.09, -0.130), Vector3(0.05, 0.12, 0.06), 0.020)
			kit.box("Chest", "PecR", Vector3(0.135, 0.095, 0.028), "bronze", Vector3(-0.082, 0.09, -0.130), Vector3(0.05, -0.12, -0.06), 0.020)
			kit.box("Chest", "AbLowerL", Vector3(0.085, 0.038, 0.022), "bronze", Vector3(0.055, -0.035, -0.121), Vector3.ZERO, 0.012)
			kit.box("Chest", "AbLowerR", Vector3(0.085, 0.038, 0.022), "bronze", Vector3(-0.055, -0.035, -0.121), Vector3.ZERO, 0.012)
			kit.box("Chest", "AbLowerL2", Vector3(0.085, 0.036, 0.022), "bronze", Vector3(0.055, -0.078, -0.117), Vector3.ZERO, 0.012)
			kit.box("Chest", "AbLowerR2", Vector3(0.085, 0.036, 0.022), "bronze", Vector3(-0.055, -0.078, -0.117), Vector3.ZERO, 0.012)
			# наплечники
			for s in [1.0, -1.0]:
				kit.box("Chest", "Pauldron" + ("L" if s > 0 else "R"), Vector3(0.165, 0.070, 0.195), "bronze",
					Vector3(0.218 * s, 0.222, 0.0), Vector3(0, 0, -0.30 * s), 0.028)
				kit.box("Chest", "PauldronTrim" + ("L" if s > 0 else "R"), Vector3(0.172, 0.022, 0.202), "bronze_dark",
					Vector3(0.222 * s, 0.198, 0.0), Vector3(0, 0, -0.30 * s), 0.010)
		"cherkeska":
			kit.loft("Chest", "CherkeskaCollar", "cherk_collar",
				[[0.21, 0.115, 0.094, 0.0, 0.006], [0.27, 0.108, 0.089, 0.0, 0.010], [0.30, 0.10, 0.084, 0.0, 0.01]],
				12, "top_dark", 0.85, true, false)
			kit.box("Chest", "NeckTrim", Vector3(0.018, 0.19, 0.014), "accent", Vector3(0.0, 0.06, -0.127), Vector3.ZERO, 0.004)
		_:
			pass


static func _build_head(kit: CharacterMeshKit) -> void:
	kit.loft("Head", "HeadMesh", "head_v3",
		[[-0.088, 0.038, 0.041, 0.0, 0.008], [-0.048, 0.068, 0.078, 0.0, 0.002], [0.015, 0.085, 0.094, 0.0, 0.0],
		 [0.070, 0.087, 0.096, 0.0, 0.006], [0.125, 0.078, 0.088, 0.0, 0.012], [0.166, 0.045, 0.055, 0.0, 0.016]],
		14, "skin", 0.9, true, true)
	# нос, уши
	kit.loft("Head", "Nose", "nose_v2",
		[[-0.040, 0.020, 0.026, 0.0, -0.093], [-0.012, 0.018, 0.035, 0.0, -0.102], [0.018, 0.011, 0.020, 0.0, -0.094], [0.050, 0.008, 0.014, 0.0, -0.090]],
		6, "skin", 0.9, true, true)
	kit.box("Head", "EarL", Vector3(0.022, 0.062, 0.040), "skin", Vector3(0.093, 0.020, 0.006), Vector3(0, 0.12, 0.06), 0.009)
	kit.box("Head", "EarR", Vector3(0.022, 0.062, 0.040), "skin", Vector3(-0.093, 0.020, 0.006), Vector3(0, -0.12, -0.06), 0.009)
	# материал лица (уникальный для каждого персонажа)
	var fm := StandardMaterial3D.new()
	fm.resource_name = "Face_" + kit.data.character_id
	fm.albedo_texture = load("res://assets/textures/faces/face_neutral.png")
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 0.85
	fm.metallic_specular = 0.15
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	fm.render_priority = 2
	kit.mats["face_mat"] = fm
	# отдельный кэш квада лица
	if not CharacterMeshKit._mesh_cache.has("face_quad_mesh"):
		CharacterMeshKit._mesh_cache["face_quad_mesh"] = ProcMesh.face_quad(0.158, 0.172, null)
	kit.part("Head", "FaceOverlay", CharacterMeshKit._mesh_cache["face_quad_mesh"], fm, Vector3(0.0, 0.028, -0.0980))


static func _build_arms(kit: CharacterMeshKit) -> void:
	var style: String = kit.data.outfit_style
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		var upper_bone := side + "UpperArm"
		var lower_bone := side + "LowerArm"
		var hand_bone := side + "Hand"
		var arm_mat := "skin" if style == "spartan" else "top"
		var fore_mat := "skin" if style == "spartan" else "top"
		if style == "ninja":
			arm_mat = "top"
			fore_mat = "top"
		if style == "tshirt_shorts":
			# короткий рукав футболки: предплечье открыто
			fore_mat = "skin"
		# плечо с округлым, слегка покатым верхом (без выступающих «наплечников»)
		kit.loft(upper_bone, "UpperArmMesh", "upperarm_v4",
			[[0.042, 0.028, 0.032, -0.026 * s, 0.0], [0.026, 0.048, 0.054, -0.018 * s, 0.0], [0.000, 0.059, 0.064, -0.012 * s, 0.0],
			 [-0.050, 0.062, 0.067, -0.006 * s, 0.0], [-0.13, 0.060, 0.064, 0.0, 0.0], [-0.27, 0.054, 0.058, 0.0, 0.0], [-0.30, 0.050, 0.054, 0.0, 0.0]],
			10, arm_mat, 0.95, true, true)
		# предплечье
		kit.loft(lower_bone, "LowerArmMesh", "lowerarm_v2",
			[[0.035, 0.056, 0.060], [-0.06, 0.054, 0.058], [-0.19, 0.045, 0.049], [-0.275, 0.039, 0.043]],
			8, fore_mat, 0.92, true, true)
		# кисть
		kit.loft(hand_bone, "HandMesh", "hand_v2",
			[[0.018, 0.038, 0.042], [-0.035, 0.044, 0.034], [-0.095, 0.042, 0.025], [-0.132, 0.033, 0.018]],
			7, "skin", 0.78, true, true)
		kit.box(hand_bone, "Thumb", Vector3(0.026, 0.062, 0.028), "skin", Vector3(-0.043 * s, -0.035, -0.014), Vector3(0.25, 0.0, -0.52 * s), 0.009)
		if style == "ninja":
			kit.box(upper_bone, "SleeveBand" + side, Vector3(0.148, 0.028, 0.158), "accent", Vector3(-0.006 * s, 0.005, 0.0), Vector3.ZERO, 0.012)
			kit.box(lower_bone, "Cuff" + side, Vector3(0.118, 0.035, 0.128), "accent", Vector3(0.0, -0.255, 0.0), Vector3.ZERO, 0.012)
		elif style == "bomber" or style == "jacket":
			kit.box(lower_bone, "Cuff" + side, Vector3(0.114, 0.036, 0.122), "top_dark", Vector3(0.0, -0.26, 0.0), Vector3.ZERO, 0.012)
		elif style == "hoodie" or style == "shirt":
			kit.box(lower_bone, "Cuff" + side, Vector3(0.112, 0.034, 0.120), "top_dark", Vector3(0.0, -0.26, 0.0), Vector3.ZERO, 0.012)
		elif style == "tshirt_shorts":
			kit.box(upper_bone, "SleeveHem" + side, Vector3(0.136, 0.032, 0.144), "top_dark", Vector3(0.0, -0.205, 0.0), Vector3.ZERO, 0.012)
		elif style == "cherkeska":
			kit.box(lower_bone, "Cuff" + side, Vector3(0.114, 0.03, 0.122), "accent_dark", Vector3(0.0, -0.262, 0.0), Vector3.ZERO, 0.010)


static func _build_legs(kit: CharacterMeshKit) -> void:
	var style: String = kit.data.outfit_style
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		var upper_bone := side + "UpperLeg"
		var lower_bone := side + "LowerLeg"
		var foot_bone := side + "Foot"
		kit.loft(upper_bone, "ThighMesh", "thigh_v2",
			[[0.035, 0.088, 0.094], [-0.08, 0.086, 0.092], [-0.24, 0.075, 0.080], [-0.38, 0.064, 0.068], [-0.46, 0.057, 0.061]],
			9, "bottom", 0.88, true, true)
		var shin_mat := "bottom"
		if style == "spartan":
			shin_mat = "skin"
		if style == "tshirt_shorts":
			# шорты: голени открыты
			shin_mat = "skin"
			kit.box(upper_bone, "ShortsHem" + side, Vector3(0.168, 0.036, 0.180), "bottom_dark", Vector3(0.0, -0.345, 0.0), Vector3.ZERO, 0.012)
		kit.loft(lower_bone, "ShinMesh", "shin_v2",
			[[0.035, 0.061, 0.066], [-0.08, 0.066, 0.073], [-0.22, 0.054, 0.060], [-0.36, 0.043, 0.049], [-0.425, 0.040, 0.045]],
			8, shin_mat, 0.94, true, true)
		# Обувь (каблук + носок + подошва) крепится к стопе
		if style == "tshirt_shorts":
			# босиком: ступня и лодыжка цвета кожи
			kit.box(foot_bone, "FootMesh" + side, Vector3(0.098, 0.062, 0.235), "skin", Vector3(0.0, -0.050, -0.060), Vector3.ZERO, 0.022)
			kit.box(foot_bone, "AnkleMesh" + side, Vector3(0.080, 0.080, 0.092), "skin", Vector3(0.0, 0.000, 0.010), Vector3.ZERO, 0.020)
		else:
			kit.box(foot_bone, "ShoeHeel" + side, Vector3(0.106, 0.105, 0.195), "shoe", Vector3(0.0, -0.033, 0.010), Vector3.ZERO, 0.024)
			kit.box(foot_bone, "ShoeToe" + side, Vector3(0.108, 0.068, 0.165), "shoe", Vector3(0.0, -0.052, -0.145), Vector3.ZERO, 0.022)
			kit.box(foot_bone, "ShoeSole" + side, Vector3(0.112, 0.024, 0.360), "sole", Vector3(0.0, -0.078, -0.070), Vector3.ZERO, 0.008)
		if style == "ninja":
			kit.box(foot_bone, "SandalStrap" + side, Vector3(0.116, 0.030, 0.060), "accent", Vector3(0.0, -0.024, -0.105), Vector3.ZERO, 0.008)
		if style == "spartan":
			kit.box(foot_bone, "SandalStrap" + side, Vector3(0.114, 0.028, 0.052), "brown", Vector3(0.0, -0.030, -0.095), Vector3.ZERO, 0.008)
			kit.box(foot_bone, "SandalAnkle" + side, Vector3(0.112, 0.030, 0.195), "brown", Vector3(0.0, -0.005, 0.010), Vector3.ZERO, 0.008)


static func _build_belt(kit: CharacterMeshKit) -> void:
	kit.loft("Hips", "Belt", "belt_v3",
		[[0.020, 0.170, 0.124], [0.050, 0.174, 0.127], [0.095, 0.170, 0.123], [0.112, 0.160, 0.116]],
		12, "leather" if kit.data.outfit_style != "spartan" else "accent_dark", 0.82, true, false)
	kit.box("Hips", "Buckle", Vector3(0.060, 0.050, 0.022), "steel" if kit.data.outfit_style != "spartan" else "bronze", Vector3(0.0, 0.066, -0.128), Vector3.ZERO, 0.008)


static func _build_hair(kit: CharacterMeshKit) -> void:
	var style: String = kit.data.hair_style
	if "hood_up" in kit.data.accessories:
		# волосы полностью убраны под капюшон
		return
	if style == "helmet" or style == "papakha":
		# под головным убором — короткие волосы на висках и затылке
		kit.loft("Head", "HairBack", "hair_back_v1",
			[[-0.060, 0.066, 0.058, 0.0, 0.055], [0.010, 0.088, 0.070, 0.0, 0.045], [0.080, 0.090, 0.078, 0.0, 0.030]],
			10, "hair", 0.9, true, true)
		return
	# базовый колпак волос
	kit.loft("Head", "HairCap", "hair_cap_v2",
		[[0.045, 0.091, 0.100, 0.0, 0.010], [0.10, 0.091, 0.100, 0.0, 0.014], [0.15, 0.070, 0.078, 0.0, 0.018], [0.185, 0.030, 0.038, 0.0, 0.020]],
		14, "hair", 0.88, true, true)
	kit.loft("Head", "HairNape", "hair_nape_v1",
		[[-0.035, 0.064, 0.048, 0.0, 0.062], [0.025, 0.084, 0.062, 0.0, 0.052], [0.085, 0.091, 0.074, 0.0, 0.036]],
		10, "hair", 0.9, true, true)
	if style == "short":
		kit.box("Head", "Quiff", Vector3(0.115, 0.050, 0.070), "hair", Vector3(0.012, 0.168, -0.048), Vector3(-0.25, 0.15, -0.08), 0.024)
		kit.box("Head", "SideburnL", Vector3(0.016, 0.062, 0.035), "hair", Vector3(0.089, 0.048, -0.018), Vector3(0.05, 0, 0), 0.006)
		kit.box("Head", "SideburnR", Vector3(0.016, 0.062, 0.035), "hair", Vector3(-0.089, 0.048, -0.018), Vector3(0.05, 0, 0), 0.006)
	elif style == "short_messy":
		kit.box("Head", "Tuft1", Vector3(0.092, 0.048, 0.086), "hair", Vector3(0.022, 0.172, -0.052), Vector3(-0.30, 0.22, 0.10), 0.028)
		kit.box("Head", "Tuft2", Vector3(0.076, 0.044, 0.074), "hair", Vector3(-0.032, 0.170, -0.036), Vector3(-0.20, -0.32, -0.12), 0.024)
		kit.box("Head", "Tuft3", Vector3(0.054, 0.038, 0.070), "hair_light", Vector3(0.012, 0.186, -0.026), Vector3(-0.24, 0.12, 0.06), 0.022)
		kit.cyl("Head", "Tuft4", 0.018, 0.003, 0.048, 5, "hair", Vector3(-0.036, 0.182, -0.058), Vector3(-0.50, -0.25, -0.30))
		kit.cyl("Head", "Tuft5", 0.016, 0.003, 0.044, 5, "hair_light", Vector3(0.038, 0.184, -0.052), Vector3(-0.42, 0.30, 0.22))
	elif style == "long":
		# длинные волосы: полотно на спине крепится к Chest и заканчивается на уровне плеч,
		# чтобы не проваливаться внутрь торса и не качаться с наклоном головы
		kit.loft("Chest", "HairLong", "hair_long_v3",
			[[0.255, 0.102, 0.052, 0.0, 0.086], [0.32, 0.104, 0.060, 0.0, 0.072], [0.38, 0.100, 0.066, 0.0, 0.052], [0.46, 0.090, 0.078, 0.0, 0.026]],
			10, "hair", 0.9, true, true)
		kit.box("Head", "Fringe", Vector3(0.162, 0.062, 0.052), "hair", Vector3(0.004, 0.126, -0.068), Vector3(-0.14, 0.06, 0.03), 0.024)
		kit.box("Head", "PartLine", Vector3(0.020, 0.026, 0.120), "hair_light", Vector3(0.030, 0.176, 0.008), Vector3(-0.04, 0.12, 0.0), 0.010)
		kit.box("Head", "SideLockL", Vector3(0.028, 0.180, 0.070), "hair", Vector3(0.093, 0.004, 0.000), Vector3(0.0, 0.0, 0.05), 0.014)
		kit.box("Head", "SideLockR", Vector3(0.028, 0.180, 0.070), "hair", Vector3(-0.093, 0.004, 0.000), Vector3(0.0, 0.0, -0.05), 0.014)
	elif style == "fringe":
		# густая короткая чёлка, слитая с шапкой волос, виски и бакенбарды (Игорь)
		kit.box("Head", "Fringe", Vector3(0.162, 0.078, 0.088), "hair", Vector3(0.006, 0.136, -0.058), Vector3(-0.22, 0.08, 0.06), 0.032)
		kit.box("Head", "FringeLock", Vector3(0.070, 0.058, 0.070), "hair", Vector3(0.048, 0.122, -0.078), Vector3(-0.18, -0.05, -0.22), 0.022)
		for s in [1.0, -1.0]:
			var side_name := "L" if s > 0 else "R"
			kit.box("Head", "Temple" + side_name, Vector3(0.030, 0.078, 0.096), "hair", Vector3(0.089 * s, 0.102, -0.014), Vector3(0.0, 0.0, 0.05 * s), 0.018)
			kit.box("Head", "Sideburn" + side_name, Vector3(0.014, 0.056, 0.034), "hair", Vector3(0.089 * s, 0.052, -0.012), Vector3(0.05, 0.0, 0.0), 0.006)
	elif style == "curly":
		# копна тёмных кудрей (Эльдар)
		var curls := [
			[0.000, 0.190, -0.020, 0.108], [0.060, 0.180, -0.048, 0.086], [-0.060, 0.180, -0.048, 0.086],
			[0.096, 0.150, -0.022, 0.076], [-0.096, 0.150, -0.022, 0.076], [0.046, 0.168, -0.088, 0.072],
			[-0.046, 0.168, -0.088, 0.072], [0.000, 0.156, -0.098, 0.066], [0.000, 0.180, 0.062, 0.102],
			[0.086, 0.150, 0.062, 0.082], [-0.086, 0.150, 0.062, 0.082], [0.042, 0.196, 0.022, 0.086],
			[-0.042, 0.196, 0.022, 0.086], [0.100, 0.108, 0.020, 0.062], [-0.100, 0.108, 0.020, 0.062],
			[0.028, 0.148, -0.108, 0.056], [-0.030, 0.146, -0.106, 0.056],
		]
		for i in curls.size():
			var cl: Array = curls[i]
			var cs := float(cl[3])
			kit.box("Head", "Curl%d" % i, Vector3(cs, cs * 0.92, cs), "hair" if i % 2 == 0 else "hair_light",
				Vector3(float(cl[0]), float(cl[1]), float(cl[2])), Vector3(float(i) * 0.37, float(i) * 0.61, float(i) * 0.29), 0.034)
	elif style == "shag":
		# небрежная густая чёлка, закрывающая лоб (pgf)
		kit.box("Head", "ShagTop", Vector3(0.188, 0.096, 0.188), "hair", Vector3(0.0, 0.166, -0.006), Vector3(-0.05, 0.0, 0.03), 0.036)
		kit.box("Head", "ShagFringe", Vector3(0.172, 0.108, 0.072), "hair", Vector3(0.006, 0.116, -0.078), Vector3(-0.20, 0.06, 0.03), 0.032)
		kit.box("Head", "ShagFringeR", Vector3(0.054, 0.112, 0.062), "hair_light", Vector3(-0.074, 0.102, -0.072), Vector3(-0.12, 0.0, -0.12), 0.024)
		kit.box("Head", "ShagFringeL", Vector3(0.052, 0.106, 0.062), "hair", Vector3(0.074, 0.104, -0.068), Vector3(-0.14, 0.0, 0.14), 0.024)
		kit.box("Head", "ShagSideL", Vector3(0.050, 0.112, 0.118), "hair", Vector3(0.093, 0.094, 0.010), Vector3(0.0, 0.0, 0.10), 0.024)
		kit.box("Head", "ShagSideR", Vector3(0.050, 0.112, 0.118), "hair", Vector3(-0.093, 0.094, 0.010), Vector3(0.0, 0.0, -0.10), 0.024)
		kit.box("Head", "ShagBack", Vector3(0.164, 0.118, 0.062), "hair", Vector3(0.0, 0.084, 0.076), Vector3(0.10, 0.0, 0.0), 0.024)
	elif style == "spiky":
		# фирменные светлые шипы: конусы, расходящиеся от макушки
		var spikes := [
			[0.000, 0.180, 0.010, -0.10, 0.0, 0.05, 0.145],
			[0.045, 0.172, -0.035, -0.52, 0.0, 0.48, 0.130],
			[-0.045, 0.172, -0.035, -0.52, 0.0, -0.48, 0.130],
			[0.080, 0.130, 0.000, -0.10, 0.0, 0.95, 0.125],
			[-0.080, 0.130, 0.000, -0.10, 0.0, -0.95, 0.125],
			[0.060, 0.155, 0.055, 0.52, 0.0, 0.55, 0.125],
			[-0.060, 0.155, 0.055, 0.52, 0.0, -0.55, 0.125],
			[0.000, 0.150, 0.078, 0.82, 0.0, 0.0, 0.130],
			[0.030, 0.170, 0.000, -0.22, 0.7, 0.25, 0.120],
			[-0.030, 0.170, 0.000, -0.22, -0.7, -0.25, 0.120],
		]
		for i in spikes.size():
			var sp: Array = spikes[i]
			kit.cyl("Head", "Spike%d" % i, 0.033, 0.003, float(sp[6]), 5, "hair" if i % 2 == 0 else "hair_light",
				Vector3(sp[0], sp[1], sp[2]), Vector3(sp[3], sp[4], sp[5]))
		for s in [1.0, -1.0]:
			kit.box("Head", "Sideburn" + ("L" if s > 0 else "R"), Vector3(0.020, 0.085, 0.042), "hair",
				Vector3(0.088 * s, 0.038, -0.010), Vector3(0.08, 0, 0), 0.010)
