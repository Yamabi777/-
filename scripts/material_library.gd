class_name MatLib
extends RefCounted
## Библиотека PBR-материалов. CC0-текстуры ambientCG + процедурные карты.

const CC0 := {
	"asphalt": "Asphalt026C", "paving": "PavingStones138", "brick": "Bricks105",
	"plaster": "PaintedPlaster017", "rooftile": "RoofingTiles006", "corrugated": "CorrugatedSteel007A",
	"wood": "Planks037A", "grass": "Grass004", "ground": "Ground037", "bark": "Bark016",
	"wallpaper_a": "Wallpaper001A", "wallpaper_b": "Wallpaper002A", "concrete": "Concrete034",
	"roof_slate": "CorrugatedSteel005",
}

static var _cache: Dictionary = {}
static var glass_mat: StandardMaterial3D
static var lamp_lens_mat: StandardMaterial3D
static var water_mat: ShaderMaterial
static var _tex_cache: Dictionary = {}


static func cc0_tex(alias: String, kind: String = "Color") -> Texture2D:
	var key := alias + "|" + kind
	if _tex_cache.has(key):
		return _tex_cache[key]
	var asset: String = CC0.get(alias, "")
	if asset == "":
		return null
	var path := "res://assets/textures/cc0/%s/%s_1K-JPG_%s.jpg" % [alias, asset, kind]
	if not ResourceLoader.exists(path):
		path = "res://assets/textures/cc0/%s/%s_1K-JPG_%s.png" % [alias, asset, kind]
		if not ResourceLoader.exists(path):
			_tex_cache[key] = null
			return null
	var t: Texture2D = load(path)
	_tex_cache[key] = t
	return t


static func world_material(alias: String, tint: Color = Color.WHITE, uv_scale: float = 0.3, rough_mul: float = 1.0, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "w|%s|%s|%.3f|%.2f|%.2f" % [alias, tint.to_html(), uv_scale, rough_mul, metallic]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = "World_" + alias
	m.albedo_color = tint
	m.albedo_texture = cc0_tex(alias, "Color")
	m.normal_enabled = cc0_tex(alias, "NormalGL") != null
	if m.normal_enabled:
		m.normal_texture = cc0_tex(alias, "NormalGL")
		m.normal_scale = 1.0
	m.roughness_texture = cc0_tex(alias, "Roughness")
	m.roughness = rough_mul
	m.metallic = metallic
	m.metallic_specular = 0.45
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.uv1_triplanar_sharpness = 3.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
	_cache[key] = m
	return m


static func local_material(alias: String, tint: Color = Color.WHITE, uv_scale: float = 1.0, rough_mul: float = 1.0, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var key := "l|%s|%s|%.3f|%.2f|%.2f|%s|%.2f" % [alias, tint.to_html(), uv_scale, rough_mul, metallic, emission.to_html(), emission_energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = cc0_tex(alias, "Color")
	m.normal_enabled = cc0_tex(alias, "NormalGL") != null
	if m.normal_enabled:
		m.normal_texture = cc0_tex(alias, "NormalGL")
	m.roughness_texture = cc0_tex(alias, "Roughness")
	m.roughness = rough_mul
	m.metallic = metallic
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	_cache[key] = m
	return m


static func flat_material(color: Color, roughness: float = 0.8, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0, double_sided: bool = false) -> StandardMaterial3D:
	var key := "f|%s|%.2f|%.2f|%s|%.2f|%s" % [color.to_html(), roughness, metallic, emission.to_html(), emission_energy, str(double_sided)]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.4
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


static func unshaded_material(color: Color, vertex_colors: bool = false) -> StandardMaterial3D:
	var key := "u|%s|%s" % [color.to_html(), str(vertex_colors)]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if vertex_colors:
		m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	_cache[key] = m
	return m


static func foliage_material(tex_name: String, tint: Color = Color.WHITE, alpha_scissor: float = 0.32, double_sided: bool = true) -> StandardMaterial3D:
	var key := "fol|%s|%s|%.2f|%s" % [tex_name, tint.to_html(), alpha_scissor, str(double_sided)]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/proc/%s.png" % tex_name)
	m.albedo_color = tint
	m.roughness = 0.92
	m.metallic_specular = 0.1
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = alpha_scissor
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if double_sided else BaseMaterial3D.CULL_BACK
	m.vertex_color_use_as_albedo = false
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.backlight_enabled = true
	m.backlight = Color(0.18, 0.24, 0.10)
	_cache[key] = m
	return m


static func glass_material() -> StandardMaterial3D:
	if glass_mat != null:
		return glass_mat
	glass_mat = StandardMaterial3D.new()
	glass_mat.resource_name = "WindowGlass"
	glass_mat.albedo_color = Color(0.09, 0.14, 0.19)
	glass_mat.roughness = 0.12
	glass_mat.metallic = 0.35
	glass_mat.metallic_specular = 0.75
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(1.0, 0.68, 0.34)
	glass_mat.emission_energy_multiplier = 0.0
	return glass_mat


static func lamp_lens_material() -> StandardMaterial3D:
	if lamp_lens_mat != null:
		return lamp_lens_mat
	lamp_lens_mat = StandardMaterial3D.new()
	lamp_lens_mat.resource_name = "LampLens"
	lamp_lens_mat.albedo_color = Color(1.0, 0.86, 0.6)
	lamp_lens_mat.roughness = 0.25
	lamp_lens_mat.emission_enabled = true
	lamp_lens_mat.emission = Color(1.0, 0.74, 0.42)
	lamp_lens_mat.emission_energy_multiplier = 0.25
	return lamp_lens_mat


static func water_material() -> ShaderMaterial:
	if water_mat != null:
		return water_mat
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("normal_a", load("res://assets/textures/proc/water_normal_a.png"))
	water_mat.set_shader_parameter("normal_b", load("res://assets/textures/proc/water_normal_b.png"))
	return water_mat


static func set_night_factor(night: float) -> void:
	var gm := glass_material()
	gm.emission_energy_multiplier = night * 1.35
	var lm := lamp_lens_material()
	lm.emission_energy_multiplier = 0.2 + night * 6.0
