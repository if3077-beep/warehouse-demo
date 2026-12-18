extends Node3D

const Layout = preload("res://warehouse_layout.gd")
const Door = preload("res://warehouse_door.gd")
const RoundedBox = preload("res://rounded_box.gd")
const WALL_HEIGHT := 4.20
const AMBIENT_LIGHTS_ON := 0.135
const AMBIENT_LIGHTS_OFF := 0.032
const DELIVERY_PAD := Rect2(-2.63, -1.85, 1.9, 1.9)
const CONSOLE_POSITION := Vector3(1.58, 0.0, -1.4)

var console: StaticBody3D
var cameras: Array[Camera3D] = []
var camera_rooms: Array[Vector2i] = []
var objectives: Array[StaticBody3D] = []
var facility_lights_on := false

var _room_environment: Environment
var _ceiling_lights: Array[SpotLight3D] = []

var _wall := _surface("concrete", Color("#aab3aa"), 0.43)
var _floor := _surface("floor_slab", Color("#acb4af"), 0.44, 0.86)
var _roof := _surface("concrete", Color("#626c69"), 0.74)
var _door_paint := _surface("painted_steel", Color("#83755a"), 0.46, 0.72, 0.2)
var _steel := _surface("painted_steel", Color("#778780"), 0.51, 0.65, 0.29)
var _cold := _surface("painted_steel", Color("#83acc0"), 0.53, 0.64, 0.25)
var _tread := _surface("tread_plate", Color("#94a29f"), 0.64, 0.73, 0.29)
var _wood := _surface("pallet_wood", Color("#baae98"), 0.63)
var _hazard := _surface("safety_stripe", Color.WHITE, 0.73)
var _safety_green := _paint(Color("#49aa93"), 0.24)
var _pipe := _paint(Color("#a86b3b"))
var _screen := _paint(Color("#79cfbb"), 0.47)
var _dark := _paint(Color("#252c2b"))
var _lamp := _paint(Color("#c6d8da"), 0.8)
var _warm_lamp := _paint(Color("#e5d0b0"), 0.8)
var _fonts := SystemFont.new()
var _zone_paints: Dictionary[Color, Material] = {}
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _rounded_boxes: Dictionary[Vector4, ArrayMesh] = {}


func build() -> void:
	_fonts.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	var world_environment := WorldEnvironment.new()
	_room_environment = _environment(AMBIENT_LIGHTS_OFF)
	world_environment.environment = _room_environment
	add_child(world_environment)

	for cell: Vector2i in Layout.ROOMS:
		_build_room(cell)

	_build_depot()
	_build_objective(Vector2i(2, -4), Vector3(1.73, 0.0, -1.7), "蓝色冷藏箱", Color("#3997c9"))
	_build_objective(Vector2i(-2, -4), Vector3(-1.73, 0.0, -1.7), "黄色样本箱", Color("#d6a343"))
	for cell in Layout.CAMERAS:
		_add_camera(cell)
	set_facility_lights(facility_lights_on)


func set_facility_lights(enabled: bool) -> void:
	facility_lights_on = enabled
	_room_environment.ambient_light_energy = AMBIENT_LIGHTS_ON if enabled else AMBIENT_LIGHTS_OFF
	for light in _ceiling_lights:
		light.visible = enabled
	for surface in [_lamp, _warm_lamp, _screen, _safety_green]:
		surface.emission_enabled = enabled
	for item in objectives:
		var crate_surface: StandardMaterial3D = item.get_meta("surface")
		crate_surface.emission_enabled = enabled


func room_name_at(point: Vector3) -> String:
	var cell := Vector2i(roundi(point.x / Layout.ROOM_SIZE), roundi(point.z / Layout.ROOM_SIZE))
	return Layout.ROOMS.get(cell, "")


func _environment(ambient_energy: float) -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0c1117")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a1b3b0")
	environment.ambient_light_energy = ambient_energy
	return environment


func _build_room(cell: Vector2i) -> void:
	var center := Layout.center(cell)
	var size := Layout.ROOM_SIZE
	var half := size * 0.5
	var code: String = Layout.ROOMS[cell].left(2)
	var floor_surface := _tread if code in ["C4", "N5", "E2"] else _floor
	_solid(center + Vector3(0, -0.12, 0), Vector3(size, 0.24, size), floor_surface)
	_solid(center + Vector3(0, WALL_HEIGHT + 0.1, 0), Vector3(size, 0.2, size), _roof)

	_boundary(center + Vector3(half, 0, 0), Vector3.FORWARD,
		cell, cell + Vector2i.RIGHT, Layout.EAST_DOORS.get(cell, 0.0))
	_boundary(center + Vector3(0, 0, half), Vector3.RIGHT,
		cell, cell + Vector2i.DOWN, Layout.SOUTH_DOORS.get(cell, 0.0))
	if not Layout.ROOMS.has(cell + Vector2i.LEFT):
		_boundary(center + Vector3(-half, 0, 0), Vector3.FORWARD, cell, cell + Vector2i.LEFT, 0.0)
	if not Layout.ROOMS.has(cell + Vector2i.UP):
		_boundary(center + Vector3(0, 0, -half), Vector3.RIGHT, cell, cell + Vector2i.UP, 0.0)

	_furnish_room(center, code)
	if code in ["S0", "A1", "A4", "B2", "W2", "C4", "N1", "N5"]:
		var color := Color("#b0cfdf") if cell.x >= 1 else Color("#f2c692")
		_ceiling_light(center + Vector3(0, WALL_HEIGHT - 0.16, 0), color, 0.90 if code == "S0" else 0.60)
	elif code in ["A0", "W3", "B3", "N2", "C0", "C2", "C5", "E3"]:
		_ceiling_light(center + Vector3(0, WALL_HEIGHT - 0.16, 0), Layout.sector(cell), 0.22)


func _boundary(center: Vector3, along: Vector3, from: Vector2i, to: Vector2i, width: float) -> void:
	var span := Layout.ROOM_SIZE + 0.24
	if width == 0.0:
		_wall_side(center, along, span)
		return

	var direction := Vector3(to.x - from.x, 0, to.y - from.y)
	var wide := width >= Layout.WIDE_OPENING
	var height := 3.14 if wide else 2.32
	var side_width := (span - width) * 0.5
	for side: float in [-1.0, 1.0]:
		_wall_side(center + along * (width + side_width) * 0.5 * side, along, side_width)
		var jamb := center + along * (width * 0.5 + 0.055) * side
		_segment(jamb, along, 0.20, 0.0, height, 0.38, _steel, 0.055)
	_segment(center, along, width, height, WALL_HEIGHT - height, 0.24, _wall)
	_segment(center, along, width + 0.24, height - 0.06, 0.19, 0.40, _steel, 0.065)

	var threshold := _door_dimensions(along, width, 0.012, 0.42 if wide else 0.30)
	_mesh_box(center + Vector3.UP * 0.009, threshold, _hazard if wide else _tread)
	_door_sign(center - direction * 0.17, -direction, to, height + 0.34)
	_door_sign(center + direction * 0.17, direction, from, height + 0.34)
	if not wide:
		_sliding_door(center, along, direction, width, height, from.x >= 1 or to.x >= 1)


func _sliding_door(center: Vector3, along: Vector3, direction: Vector3, width: float, height: float, cold: bool) -> void:
	var door := Door.new()
	door.position = center + Vector3.UP * (height * 0.5 - 0.019)
	door.slide_offset = along * (width + 0.08)
	add_child(door)
	var panel := _door_dimensions(along, width - 0.05, height - 0.08, 0.18)
	_mesh_box(Vector3.ZERO, panel, _cold if cold else _door_paint, door, 0.063)
	_box_collision(door, panel)

	for side: float in [-1.0, 1.0]:
		var face := direction * side
		var guard := face * 0.089 + Vector3.DOWN * 0.72
		_mesh_box(guard, _door_dimensions(along, width - 0.24, 0.45, 0.04), _steel, door, 0.016)
		var handle := face * 0.118 - along * (width * 0.27)
		_mesh_box(handle, _door_dimensions(along, 0.19, 0.31, 0.067), _dark, door, 0.031)
		_mesh_box(handle + face * 0.041, _door_dimensions(along, 0.084, 0.22, 0.061), _tread, door, 0.028)


func _door_dimensions(along: Vector3, span: float, height: float, depth: float) -> Vector3:
	return Vector3(span, height, depth) if along.x != 0.0 else Vector3(depth, height, span)

func _wall_side(point: Vector3, along: Vector3, span: float) -> void:
	_segment(point, along, span, 0.0, WALL_HEIGHT, 0.24, _wall)
	var skirting := Vector3(span, 0.79, 0.29) if along.x != 0.0 else Vector3(0.29, 0.79, span)
	_mesh_box(point + Vector3.UP * 0.395, skirting, _steel)


func _segment(point: Vector3, along: Vector3, span: float, bottom: float, height: float, depth: float, surface: Material, bevel := 0.0) -> void:
	var size := Vector3(span, height, depth) if along.x != 0.0 else Vector3(depth, height, span)
	_solid(point + Vector3.UP * (bottom + height * 0.5), size, surface, bevel)


func _door_sign(point: Vector3, facing: Vector3, destination: Vector2i, height: float) -> void:
	var title: String = Layout.ROOMS[destination]
	var center := point + Vector3.UP * height
	var width := 1.10 + 0.11 * title.length()
	var backing := Vector3(width, 0.33, 0.035) if facing.x == 0.0 else Vector3(0.035, 0.33, width)
	_mesh_box(center, backing, _dark, self, 0.014)
	var tint := Layout.sector(destination)
	if not _zone_paints.has(tint):
		_zone_paints[tint] = _paint(tint)
	var bar_size := Vector3(width, 0.035, 0.045) if facing.x == 0.0 else Vector3(0.045, 0.035, width)
	_mesh_box(center - Vector3.UP * 0.15 + facing * 0.015, bar_size, _zone_paints[tint])
	_sign(title, center + facing * 0.024, facing, 0.0046, tint.lightened(0.42))


func _build_depot() -> void:
	var pad := Vector3(DELIVERY_PAD.get_center().x, 0.012, DELIVERY_PAD.get_center().y)
	_mesh_box(pad, Vector3(1.9, 0.024, 1.9), _safety_green)
	_mesh_box(pad + Vector3.UP * 0.017, Vector3(1.65, 0.018, 1.65), _tread)
	_sign("道具交付区", Vector3(-1.7, 1.5, -3.84), Vector3.BACK, 0.006)
	_sign("S0   交接控制室", Vector3(0.0, 2.58, -3.84), Vector3.BACK, 0.0067)

	console = _solid(CONSOLE_POSITION + Vector3.UP * 0.54, Vector3(1.6, 1.08, 0.74), _steel, 0.09)
	_mesh_box(CONSOLE_POSITION + Vector3(0, 1.1, 0), Vector3(1.67, 0.12, 0.86), _tread, self, 0.045)
	_mesh_box(CONSOLE_POSITION + Vector3(0, 1.37, -0.2), Vector3(1.34, 0.54, 0.16), _dark, self, 0.054)
	_mesh_box(CONSOLE_POSITION + Vector3(0, 1.37, -0.112), Vector3(1.16, 0.41, 0.025), _screen)
	_box_collision(console, Vector3(1.4, 0.58, 0.2), Vector3(0, 0.83, -0.2))
	_sign("监控台", CONSOLE_POSITION + Vector3(0, 1.37, -0.09), Vector3.BACK, 0.0047, Color("#b5ded1"))


func _furnish_room(center: Vector3, code: String) -> void:
	match code:
		"S0":
			return
		"A4", "A6", "A3", "C6":
			var cladding := _cold if code == "C6" else _steel
			_shelf(center + Vector3(-2.16, 0, -2.0), cladding)
			_shelf(center + Vector3(2.16, 0, 2.0), cladding)
		"B1", "B2", "C3":
			_conveyor(center + Vector3(2.22, 0.0, -2.15))
			_wooden_load(center + Vector3(-2.12, 0.0, 2.6))
			_mesh_box(center + Vector3(0, 0.011, 2.99), Vector3(4.9, 0.014, 0.15), _hazard)
		"W2", "W3", "C2", "E1", "E2", "N3":
			_utility_bank(center + Vector3(-2.66, 0, -2.26))
			_pipe_bank(center + Vector3(3.52, 0, 2.18))
		"A0", "C0", "B3", "N2", "C5", "E3":
			_pipe_bank(center + Vector3(-3.52, 0, -2.14))
			_mesh_box(center + Vector3(0, 0.017, 0), Vector3(0.53, 0.016, 5.4), _tread)
		"N1", "N5":
			_shelf(center + Vector3(2.24, 0, 2.01), _cold if code == "N5" else _steel)
			_utility_bank(center + Vector3(-2.58, 0, 2.32))
		"C4", "N4":
			_solid(center + Vector3(-2.52, 0.9, -2.22), Vector3(2.17, 1.8, 1.72), _cold, 0.11)
			_pipe_bank(center + Vector3(3.52, 0, 2.18))
		_:
			_wooden_load(center + Vector3(-2.04, 0, 2.32))
			_wooden_load(center + Vector3(2.24, 0, -2.32))


func _shelf(point: Vector3, frame: Material) -> void:
	var body := StaticBody3D.new()
	body.position = point
	add_child(body)
	_box_collision(body, Vector3(2.6, 2.66, 1.3), Vector3.UP * 1.33)
	for x: float in [-1.25, 1.25]:
		for z: float in [-0.60, 0.60]:
			_mesh_box(Vector3(x, 1.33, z), Vector3(0.09, 2.66, 0.09), frame, body, 0.021)
	for level: float in [0.19, 1.12, 2.08]:
		_mesh_box(Vector3(0, level, 0), Vector3(2.6, 0.11, 1.3), frame, body, 0.042)
	_mesh_box(Vector3(-0.53, 0.47, 0), Vector3(1.0, 0.45, 0.91), _wood, body, 0.065)
	_mesh_box(Vector3(0.49, 1.37, 0.07), Vector3(0.76, 0.38, 0.78), _cold, body, 0.06)


func _wooden_load(point: Vector3) -> void:
	_solid(point + Vector3.UP * 0.17, Vector3(1.95, 0.34, 1.43), _wood, 0.054)
	_solid(point + Vector3(-0.47, 0.75, 0.07), Vector3(0.88, 0.82, 1.12), _wood, 0.066)
	_solid(point + Vector3(0.47, 0.59, 0.05), Vector3(0.82, 0.5, 1.05), _steel, 0.064)


func _conveyor(point: Vector3) -> void:
	_solid(point + Vector3.UP * 0.49, Vector3(1.38, 0.98, 2.86), _steel, 0.10)
	for index in 8:
		var z := (float(index) - 3.5) * 0.31
		_mesh_box(point + Vector3(0, 0.99, z), Vector3(1.14, 0.09, 0.19), _tread, self, 0.035)
	_mesh_box(point + Vector3(0, 0.66, 1.44), Vector3(1.09, 0.16, 0.02), _hazard)


func _utility_bank(point: Vector3) -> void:
	_solid(point + Vector3.UP * 1.1, Vector3(1.95, 2.2, 1.1), _steel, 0.093)
	for x: float in [-0.6, 0.0, 0.6]:
		_mesh_box(point + Vector3(x, 1.54, 0.563), Vector3(0.33, 0.28, 0.025), _dark)
		_mesh_box(point + Vector3(x - 0.09, 1.54, 0.58), Vector3(0.07, 0.055, 0.023), _screen)


func _pipe_bank(point: Vector3) -> void:
	_pipe_section(point + Vector3(0, 2.47, 0), Vector3.FORWARD, 3.05, 0.095, _pipe)
	_pipe_section(point + Vector3(0, 2.77, 0), Vector3.FORWARD, 3.05, 0.086, _steel)
	for offset: float in [-1.12, 1.12]:
		_mesh_box(point + Vector3(0, 2.62, offset), Vector3(0.33, 0.57, 0.12), _steel)


func _pipe_section(point: Vector3, axis: Vector3, length: float, radius: float, surface: Material) -> void:
	var pipe := CylinderMesh.new()
	pipe.top_radius = radius
	pipe.bottom_radius = radius
	pipe.height = length
	pipe.radial_segments = 12
	pipe.rings = 1
	var instance := MeshInstance3D.new()
	instance.position = point
	instance.mesh = pipe
	instance.material_override = surface
	add_child(instance)
	instance.rotate(Vector3.UP.cross(axis).normalized(), PI / 2.0)


func _build_objective(cell: Vector2i, offset: Vector3, title: String, tint: Color) -> void:
	var point := Layout.center(cell) + offset
	_solid(point + Vector3.UP * 0.16, Vector3(1.26, 0.32, 1.22), _wood)
	_mesh_box(point + Vector3.UP * 0.014, Vector3(1.72, 0.015, 1.63), _hazard)
	var surface := _paint(tint, 0.13)
	var box := _solid(point + Vector3.UP * 0.53, Vector3(0.58, 0.42, 0.48), surface, 0.052)
	box.set_meta("title", title)
	box.set_meta("surface", surface)
	for strap_x: float in [-0.17, 0.17]:
		_mesh_box(Vector3(strap_x, 0, 0), Vector3(0.042, 0.427, 0.487), _dark, box)
	var label := _sign(title, box.position + Vector3.UP * 0.35, Vector3.BACK, 0.0032, tint.lightened(0.52))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.reparent(box)
	objectives.append(box)


func _add_camera(cell: Vector2i) -> void:
	var center := Layout.center(cell)
	var mount := center + Vector3(-3.26, WALL_HEIGHT - 0.43, 3.23)
	var camera := Camera3D.new()
	camera.position = mount
	camera.fov = 83.0
	camera.near = 0.08
	camera.environment = _environment(1.05)
	add_child(camera)
	camera.look_at(center + Vector3(0.86, 0.64, -0.9))
	cameras.append(camera)
	camera_rooms.append(cell)
	_mesh_box(mount + Vector3(0, 0.2, 0.26), Vector3(0.34, 0.18, 0.41), _steel)
	_mesh_box(mount + Vector3(0, 0.48, 0.26), Vector3(0.085, 0.44, 0.08), _dark)


func _ceiling_light(point: Vector3, tint: Color, energy: float) -> void:
	_mesh_box(point + Vector3.UP * 0.05, Vector3(1.84, 0.14, 0.38), _steel)
	_mesh_box(point - Vector3.UP * 0.024, Vector3(1.63, 0.042, 0.24), _warm_lamp if tint.r > tint.b else _lamp)
	var light := SpotLight3D.new()
	light.position = point - Vector3.UP * 0.06
	light.rotation.x = -PI / 2.0
	light.light_color = tint
	light.light_energy = energy
	light.spot_range = 6.1
	light.spot_angle = 60.0
	add_child(light)
	_ceiling_lights.append(light)


func _sign(title: String, point: Vector3, facing: Vector3, pixel_size: float, tint := Color("#e4ece7")) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font = _fonts
	label.shaded = true
	label.font_size = 40
	label.outline_size = 7
	label.pixel_size = pixel_size
	label.modulate = tint
	label.outline_modulate = Color("#182222")
	label.position = point
	label.rotation.y = atan2(facing.x, facing.z)
	add_child(label)
	return label


func _solid(point: Vector3, size: Vector3, surface: Material, bevel := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = point
	add_child(body)
	_mesh_box(Vector3.ZERO, size, surface, body, bevel)
	_box_collision(body, size)
	return body


func _box_collision(body: PhysicsBody3D, size: Vector3, offset := Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = offset
	body.add_child(collision)


func _mesh_box(point: Vector3, size: Vector3, surface: Material, parent: Node3D = self, bevel := 0.0) -> void:
	var mesh: Mesh
	if bevel > 0.0:
		var radius := minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.47)
		var key := Vector4(size.x, size.y, size.z, radius)
		if not _rounded_boxes.has(key):
			_rounded_boxes[key] = RoundedBox.mesh(size, radius)
		mesh = _rounded_boxes[key]
	else:
		if not _boxes.has(size):
			var box := BoxMesh.new()
			box.size = size
			_boxes[size] = box
		mesh = _boxes[size]
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = surface
	instance.position = point
	parent.add_child(instance)

static func _paint(tint: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.76
	material.emission_enabled = emission > 0.0
	material.emission = tint
	material.emission_energy_multiplier = emission
	return material


static func _surface(name: String, tint: Color, frequency: float, roughness := 0.89, metallic := 0.0) -> StandardMaterial3D:
	var material := _paint(tint)
	var path := "res://art/warehouse/" + name
	material.albedo_texture = load(path + ".png") as Texture2D
	material.roughness = roughness
	material.metallic = metallic
	material.uv1_scale = Vector3.ONE * frequency
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	if ResourceLoader.exists(path + "_normal.png"):
		material.normal_enabled = true
		material.normal_texture = load(path + "_normal.png") as Texture2D
		material.normal_scale = 0.55
	return material
