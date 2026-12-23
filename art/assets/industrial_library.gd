extends RefCounted

const Catalog = preload("res://art/assets/catalog.gd")
const Palette = preload("res://warehouse_palette.gd")
# Keep original assets independent of the generated CC0 catalogue.
const ORIGINAL := {
	"b3_compressor":"空气压缩机", "b3_diesel":"柴油发电机", "b3_overpack":"污染物密封桶",
	"b3_pallet_jack":"液压托盘车", "b3_roll_cage":"运输笼", "b3_eyewash":"洗眼器",
	"b3_switchgear":"配电柜", "b3_wash_booth":"冲洗舱", "b3_floodlight":"工作灯",
	"b3_sample_case":"样本箱",
}
const GRID_STEP := 0.25

var _models: Dictionary = {}
var _materials: Dictionary = {}
var _meshes: Dictionary = {}
var _palette: Palette


func _init(palette: Palette = null) -> void:
	_palette = palette if palette != null else Palette.new()


func descriptor(id: String) -> Dictionary:
	if ORIGINAL.has(id):
		var kind := "decoration"
		if id in ["b3_overpack","b3_roll_cage","b3_sample_case"]:
			kind = "container"
		elif id in ["b3_switchgear","b3_compressor","b3_diesel"]:
			kind = "equipment"
		return {"path":"res://art/assets/original/"+id+".glb","source":"original","yaw":0,"kind":kind}
	return Catalog.MODELS.get(id, {})


func model(id: String) -> Dictionary:
	if _models.has(id):
		return _models[id]
	var entry := descriptor(id)
	assert(not entry.is_empty(), "Unknown industrial asset: " + id)
	var scene := load(entry.path) as PackedScene
	assert(scene != null, "Missing industrial asset: " + entry.path)
	var instance := scene.instantiate() as Node3D
	var parts: Array[Dictionary] = []
	var orientation := Transform3D(Basis(Vector3.UP, deg_to_rad(float(entry.yaw))), Vector3.ZERO)
	_collect(instance, orientation, entry.source, parts)
	instance.free()
	assert(not parts.is_empty(), "Industrial asset has no geometry: " + id)
	var bounds: AABB = parts[0].bounds
	for part: Dictionary in parts:
		bounds = bounds.merge(part.bounds)
	var bottom_center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	for part: Dictionary in parts:
		var transform: Transform3D = part.transform
		transform.origin -= bottom_center
		part.transform = transform
	_models[id] = {"parts": parts, "size": bounds.size}
	return _models[id]


func size_for(id: String, requested := Vector3.ZERO) -> Vector3:
	var native: Vector3 = model(id).size
	return Vector3(requested.x if requested.x > 0.0 else native.x,
		requested.y if requested.y > 0.0 else native.y,
		requested.z if requested.z > 0.0 else native.z)


func placement(id: String, point: Vector3, size: Vector3, basis: Basis) -> Transform3D:
	var native: Vector3 = model(id).size
	var target := size_for(id, size)
	var scale := Vector3(target.x / maxf(native.x, 0.0001), target.y / maxf(native.y, 0.0001),
		target.z / maxf(native.z, 0.0001))
	return Transform3D(basis * Basis.from_scale(scale), point)


func snap(point: Vector3) -> Vector3:
	return point.snapped(Vector3.ONE * GRID_STEP)


func cache_count() -> int:
	return _models.size()


func visual_mesh(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var result := ArrayMesh.new()
	for part: Dictionary in model(id).parts:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.append_from(part.mesh, part.surface, part.transform)
		surface.set_material(part.material)
		surface.commit(result)
	_meshes[id] = result
	return result


func visual(id: String, size: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = visual_mesh(id)
	instance.transform = placement(id, Vector3.ZERO, size, Basis.IDENTITY)
	return instance


func _collect(node: Node3D, parent_transform: Transform3D, source: String, parts: Array[Dictionary]) -> void:
	var transform := parent_transform * node.transform
	if node is MeshInstance3D and node.mesh != null:
		var mesh: Mesh = node.mesh
		for index in mesh.get_surface_count():
			var original := node.get_active_material(index) as StandardMaterial3D
			if source == "quaternius" and original != null and original.resource_name.begins_with("M_Decal"):
				continue
			var material := _industrial_material(original, source)
			parts.append({"mesh": mesh, "surface": index, "material": material,
				"transform": transform, "bounds": transform * mesh.get_aabb()})
	for child in node.get_children():
		if child is Node3D:
			_collect(child, transform, source, parts)


func _industrial_material(original: StandardMaterial3D, source: String) -> StandardMaterial3D:
	var name := original.resource_name if original != null else "plain"
	if source == "quaternius" and name == "M_Black":
		return _palette.dark
	var texture_path := ""
	if original != null and original.albedo_texture != null:
		texture_path = original.albedo_texture.resource_path
	if source == "psx" and name.begins_with("tex_"):
		texture_path = "res://art/assets/textures/psx/" + name + ".png"
	var key := source + ":" + (texture_path if not texture_path.is_empty() else name)
	if _materials.has(key):
		return _materials[key]
	var material := original.duplicate() as StandardMaterial3D if original != null else Palette.flat(Color("#788381"))
	material.resource_name = name
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.emission_enabled = false
	material.roughness = 0.87
	material.metallic = 0.14
	material.metallic_specular = 0.28
	material.normal_scale = 0.32
	if source == "original":
		material.albedo_texture = preload("res://art/assets/original/enamel.png")
		material.albedo_color = Color("#d0cfca")
		material.roughness = 0.79
		material.metallic = 0.18
	elif source == "psx":
		if ResourceLoader.exists(texture_path):
			material.albedo_texture = load(texture_path) as Texture2D
		material.albedo_color = Color("#c8c9bf")
		if "wood" in name or "concrete" in name:
			material.metallic = 0.0
			material.roughness = 0.96
		elif "steel" in name:
			material.metallic = 0.38
			material.roughness = 0.43
			material.metallic_specular = 0.42
		elif "rust" in name:
			material.metallic = 0.17
			material.roughness = 0.69
		elif name in ["tex_medical","tex_electronics","tex_military_olive","tex_hazard_red"]:
			material.roughness = 0.54
	else:
		if "Glass" in name:
			material.albedo_color = Color("#48585b")
			material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		else:
			material.albedo_color = Color("#aeb6ae")
		material.metallic = 0.09
		material.roughness = 0.24 if "Glass" in name else 0.61
		material.metallic_specular = 0.48 if "Glass" in name else 0.32
	_materials[key] = material
	return material
