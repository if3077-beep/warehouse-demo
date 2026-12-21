extends SceneTree

const Library = preload("res://art/assets/industrial_library.gd")
const Catalog = preload("res://art/assets/catalog.gd")
const Prefabs = preload("res://art/assets/prefabs/industrial_prefabs.gd")
const Art = preload("res://warehouse_art.gd")
const Palette = preload("res://warehouse_palette.gd")
const Layout = preload("res://warehouse_layout.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var library := Library.new()
	for id: String in Catalog.MODELS:
		var entry := library.model(id)
		assert(not entry.parts.is_empty(), id)
		var size: Vector3 = entry.size
		assert(size.is_finite() and size.x >= 0 and size.y >= 0 and size.z >= 0, id)
		var transform := library.placement(id, Vector3(1, 0, 2), Vector3.ZERO, Basis.IDENTITY)
		for part: Dictionary in entry.parts:
			assert(part.material != null and (transform * part.transform).is_finite(), id)
		print(id, " ", size)
	assert(library.cache_count() == Catalog.MODELS.size())
	assert(library.snap(Vector3(1.11, 0.02, 0.37)) == Vector3(1, 0, 0.25))
	print("INDUSTRIAL_ASSET_OK: ", library.cache_count(), " normalized models")
	var art := Art.new(Palette.new())
	root.add_child(art)
	var count := 0
	for kind in ["storage", "freight", "repair", "equipment", "discarded", "monitor", "emergency", "office", "service"]:
		for variant in 2:
			var cell := Vector2i(count, 0)
			art.begin_room(cell, 17)
			Prefabs.group(art, kind, Layout.center(cell), Basis.IDENTITY, variant)
			art.finish_room()
			var chunk := art.get_node("Details_%d_0" % count)
			assert(chunk.get_child_count() > 0, kind)
			count += 1
	assert(art.placed_models.has("psx_metal_shelf") and art.placed_models.has("q_prop_computer"))
	var barrels := art.find_children("*", "RigidBody3D", true, false)
	assert(not barrels.is_empty(), "pushable barrels are separate physics bodies")
	print("INDUSTRIAL_PREFABS_OK: ", count, " variants, ", barrels.size(), " pushable props")
	art.queue_free()
	await process_frame
	quit()
