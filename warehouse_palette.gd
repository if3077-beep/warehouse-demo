extends RefCounted

var concrete := textured("concrete_weathered", Color("#c4c6c2"), 0.68, 0.95, 0.0, 0.31)
var floor := textured("floor_worn", Color("#a9afaf"), 0.48, 0.96, 0.0, 0.38)
var ceiling := textured("concrete_weathered", Color("#8d989b"), 0.72, 0.96, 0.0, 0.24)
var enamel := textured("enamel_chipped", Color("#849b9a"), 0.78, 0.89, 0.18, 0.31)
var door := textured("enamel_chipped", Color("#afa083"), 0.68, 0.89, 0.16, 0.28)
var cold := textured("enamel_chipped", Color("#91b1bd"), 0.74, 0.88, 0.20, 0.29)
var steel := textured("steel_brushed", Color("#a5afb1"), 0.90, 0.80, 0.34, 0.24)
var rust := textured("rusted_iron", Color("#c1a08b"), 0.86, 0.98, 0.24, 0.40)
var tread := textured("tread_plate", Color("#a0a8a9"), 0.64, 0.84, 0.32, 0.36)
var wood := textured("timber_used", Color("#c3b29a"), 0.78, 0.97, 0.0, 0.34)
var rubber := textured("rubber_worn", Color("#a0a6a7"), 1.1, 0.99, 0.0, 0.23)
var hazard := textured("safety_stripe", Color("#d6c899"), 0.73, 0.92)
var safety_green := flat(Color("#49aa93"), 0.24)
var screen := flat(Color("#79cfbb"), 0.47)
var dark := flat(Color("#293235"))
var paper := flat(Color("#ae9f84"))
var lamp_cool := flat(Color("#c9d8d8"), 0.95)
var lamp_warm := flat(Color("#e9d0a4"), 0.95)
var lamp_red := flat(Color("#b75648"), 1.18)
var wear := decal("wear_atlas", Color.WHITE)
var mist := decal("mist_soft", Color(0.61, 0.72, 0.70, 0.15), false)


static func flat(tint: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.78
	material.emission_enabled = emission > 0.0
	material.emission = tint
	material.emission_energy_multiplier = emission
	return material


static func textured(name: String, tint: Color, frequency: float, roughness: float, metalness: float = 0.0, normal_strength: float = 0.34) -> StandardMaterial3D:
	var material := flat(tint)
	var path := "res://art/warehouse/" + name
	material.albedo_texture = load(path + ".png") as Texture2D
	material.roughness = roughness
	material.metallic = metalness
	material.metallic_specular = 0.32
	material.uv1_scale = Vector3.ONE * frequency
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if ResourceLoader.exists(path + "_normal.png"):
		material.normal_enabled = true
		material.normal_texture = load(path + "_normal.png") as Texture2D
		material.normal_scale = normal_strength
	if ResourceLoader.exists(path + "_rough.png"):
		material.roughness_texture = load(path + "_rough.png") as Texture2D
	return material


static func decal(name: String, tint: Color, unlit: bool = true) -> StandardMaterial3D:
	var material := flat(tint)
	material.albedo_texture = load("res://art/warehouse/" + name + ".png") as Texture2D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unlit else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return material
