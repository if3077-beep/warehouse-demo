extends RefCounted

# Recipes use metre-based bottom-centre positions. The caller supplies an existing
# clear furnishing footprint and an orthogonal basis for each room.
const ROOM_TYPES := {
	"S0": "monitor", "A0": "corridor", "C0": "corridor", "B3": "corridor", "W3": "corridor",
	"N2": "corridor", "C2": "corridor", "C5": "corridor", "E3": "corridor",
	"A3": "storage", "A4": "storage", "A6": "storage", "C1": "storage", "C6": "storage", "N5": "storage",
	"E2": "equipment", "C4": "equipment", "E1": "electrical", "N3": "electrical",
	"W1": "repair", "W2": "repair", "W4": "repair", "B1": "freight", "B2": "freight",
	"A1": "freight", "A2": "freight", "C3": "freight", "N1": "laboratory",
	"A5": "office", "C7": "break_room", "N4": "emergency",
}

const POOLS := {
	"storage": ["storage", "freight", "discarded"],
	"equipment": ["equipment", "equipment", "emergency"],
	"electrical": ["equipment", "equipment", "monitor"],
	"repair": ["repair", "repair", "discarded"],
	"monitor": ["monitor", "monitor", "office"],
	"office": ["office", "monitor", "emergency"],
	"freight": ["freight", "freight", "storage"],
	"laboratory": ["repair", "emergency", "equipment"],
	"break_room": ["office", "emergency", "discarded"],
	"emergency": ["emergency", "emergency", "office"],
}


static func room_type(code: String) -> String:
	return ROOM_TYPES.get(code, "storage")


static func choose_group(code: String, rng: RandomNumberGenerator) -> String:
	var pool: Array = POOLS.get(room_type(code), ["equipment"])
	return pool[rng.randi_range(0, pool.size() - 1)]


static func primary_group(code: String) -> String:
	match room_type(code):
		"electrical": return "equipment"
		"laboratory": return "repair"
		"break_room": return "office"
		"corridor": return "equipment"
		_: return room_type(code)


static func footprint(kind: String) -> Vector2:
	match kind:
		"storage": return Vector2(2.56, 0.95)
		"freight": return Vector2(1.95, 1.45)
		"repair", "monitor", "office": return Vector2(2.5, 1.85)
		"equipment": return Vector2(2.02, 1.15)
		"discarded": return Vector2(2.05, 1.25)
		"emergency": return Vector2(2.50, 1.10)
		"service": return Vector2(1.65, 1.65)
		_: return Vector2(2.5, 1.8)


static func group(art, kind: String, point: Vector3, basis: Basis, variant: int) -> void:
	match kind:
		"storage": _storage(art, point, basis, variant)
		"freight": _freight(art, point, basis, variant)
		"repair", "monitor", "office": _workstation(art, kind, point, basis, variant)
		"equipment": _equipment(art, point, basis, variant)
		"discarded": _discarded(art, point, basis, variant)
		"emergency": _emergency(art, point, basis, variant)
		"service": _service_cabinet(art, point, basis, variant)


static func _place(art, id: String, point: Vector3, basis: Basis, offset: Vector3,
		size := Vector3.ZERO, angle := 0.0, collision := false) -> void:
	art.place_model(id, point + basis * offset, size, basis * Basis(Vector3.UP, angle), collision)


static func _storage(art, point: Vector3, basis: Basis, variant: int) -> void:
	# Two independent shelf frames leave bays empty at eye level.
	for side: float in [-1.0, 1.0]:
		_place(art, "psx_metal_shelf", point, basis, Vector3(side * 0.65, 0, 0), Vector3(1.26, 2.45, 0.95))
	_place(art, "psx_wooden_crate", point, basis, Vector3(-0.75, 0.213, -0.05), Vector3(0.57, 0.57, 0.56), 0.06)
	_place(art, "psx_military_ammo_box", point, basis, Vector3(0.72, 0.213, 0.02), Vector3(0.63, 0.44, 0.45), -0.12)
	if art.room_code in ["A6","N1"]:
		_place(art, "b3_sample_case", point, basis, Vector3(-0.79, 0.942, 0.04), Vector3.ZERO, 0.11)
	else:
		_place(art, "psx_toolbox_red", point, basis, Vector3(-0.79, 0.942, 0.04), Vector3(0.44, 0.24, 0.28), 0.11)
	if variant % 2 == 0:
		_place(art, "q_prop_crate3", point, basis, Vector3(0.85, 0.942, -0.05), Vector3(0.43, 0.38, 0.43), -0.10)
		_place(art, "psx_gas_can", point, basis, Vector3(0.42, 1.67, -0.02), Vector3(0.22, 0.37, 0.18), 0.10)
	else:
		_place(art, "psx_medkit", point, basis, Vector3(0.83, 1.67, 0.04), Vector3(0.31, 0.25, 0.18), -0.14)
		_place(art, "psx_military_ammo_box", point, basis, Vector3(-0.62, 1.67, -0.03), Vector3(0.58, 0.31, 0.38), 0.05)
	art.floor_shadow(point, Vector2(3.0, 1.5))


static func _freight(art, point: Vector3, basis: Basis, variant: int) -> void:
	_place(art, "psx_wooden_pallet", point, basis, Vector3.ZERO, Vector3(1.93, 0.16, 1.42))
	_place(art, "psx_wooden_crate", point, basis, Vector3(-0.48, 0.16, -0.02), Vector3(0.82, 0.82, 1.02))
	_place(art, "q_prop_crate3" if variant % 2 == 0 else "psx_military_ammo_box", point, basis,
		Vector3(0.49, 0.16, 0.04), Vector3(0.78, 0.55, 0.88), 0.04)
	art.floor_shadow(point, Vector2(2.5, 1.9))


static func _workstation(art, kind: String, point: Vector3, basis: Basis, variant: int) -> void:
	_place(art, "psx_metal_desk", point, basis, Vector3(-0.15, 0, -0.15), Vector3(1.55, 0.88, 0.78), 0.0, true)
	_place(art, "psx_crt_monitor", point, basis, Vector3(-0.53, 0.88, -0.20), Vector3(0.45, 0.5, 0.46), -0.13)
	_place(art, "psx_pc_tower" if kind == "monitor" else "psx_toolbox_red", point, basis,
		Vector3(0.22, 0.88, -0.15), Vector3.ZERO, 0.08)
	if kind == "repair":
		_place(art, "q_prop_clamp", point, basis, Vector3(0.03, 0.88, 0.10), Vector3(0.20, 0.08, 0.16), 0.12)
		_place(art, "psx_flashlight", point, basis, Vector3(-0.18, 0.88, 0.14), Vector3.ZERO, 0.22)
	else:
		_place(art, "psx_desk_radio", point, basis, Vector3(0.18, 0.88, 0.08), Vector3(0.26, 0.29, 0.14))
	_place(art, "psx_filing_cabinet", point, basis, Vector3(0.92, 0, -0.21), Vector3(0.46, 1.2, 0.62), 0.0, true)
	if variant % 2 == 0:
		_place(art, "psx_folding_chair", point, basis, Vector3(-0.12, 0, 0.69), Vector3.ZERO, PI + 0.25, true)
	art.floor_shadow(point, Vector2(2.6, 1.7))


static func _equipment(art, point: Vector3, basis: Basis, variant: int) -> void:
	_place(art, "psx_server_rack", point, basis, Vector3(-0.59, 0, 0), Vector3(0.77, 2.05, 0.85), 0.0, true)
	_place(art, "q_prop_computer", point, basis, Vector3(0.37, 0, -0.05), Vector3(0.77, 1.75, 0.85), 0.0, true)
	if variant % 2 == 0:
		_place(art, "psx_fuse_box", point, basis, Vector3(0.82, 1.05, 0.04), Vector3(0.4, 0.60, 0.2), PI / 2)
	art.floor_shadow(point, Vector2(2.4, 1.7))


static func _discarded(art, point: Vector3, basis: Basis, variant: int) -> void:
	_place(art, "psx_wooden_pallet", point, basis, Vector3(-0.45, 0, -0.05), Vector3(1.05, 0.12, 0.93), 0.05, true)
	art.place_pushable("psx_oil_barrel_rust", point + basis * Vector3(0.50, 0, -0.13), Vector3.ZERO, basis * Basis(Vector3.UP, 0.15))
	_place(art, "psx_wooden_crate" if variant % 2 == 0 else "psx_military_ammo_box", point, basis,
		Vector3(-0.40, 0.12, -0.03), Vector3(0.67, 0.54, 0.60), -0.20)
	art.floor_shadow(point, Vector2(2.3, 1.8))


static func _emergency(art, point: Vector3, basis: Basis, variant: int) -> void:
	_place(art, "psx_metal_locker", point, basis, Vector3(-0.58, 0, 0), Vector3(0.70, 1.95, 0.63), 0.0, true)
	_place(art, "psx_metal_locker" if variant % 2 == 0 else "psx_filing_cabinet", point, basis,
		Vector3(0.16, 0, -0.03), Vector3.ZERO, 0.0, true)
	_place(art, "psx_medkit", point, basis, Vector3(-0.56, 1.95, 0), Vector3(0.36, 0.32, 0.20), -0.17)
	if variant % 2 == 0:
		_place(art, "psx_gas_can", point, basis, Vector3(0.87, 0, 0.12), Vector3.ZERO, 0.05, true)
	else:
		art.place_pushable("psx_oil_barrel_rust", point + basis * Vector3(0.87, 0, 0.12), Vector3.ZERO, basis)
	art.floor_shadow(point, Vector2(2.1, 1.3))


static func _service_cabinet(art, point: Vector3, basis: Basis, variant: int) -> void:
	# Narrow arrangement for the space between a normal and a freight portal.
	_place(art, "psx_metal_locker", point, basis, Vector3(-0.44, 0, -0.27), Vector3(0.62, 1.95, 0.62), 0.0, true)
	_place(art, "psx_filing_cabinet", point, basis, Vector3(0.20, 0, -0.27), Vector3(0.48, 1.32, 0.62), 0.0, true)
	_place(art, "psx_medkit", point, basis, Vector3(-0.44, 1.95, -0.27), Vector3(0.34, 0.30, 0.18), 0.12)
	var barrel := "b3_overpack"
	art.place_pushable(barrel, point + basis * Vector3(0.43, 0, 0.48), Vector3.ZERO, basis)
	art.floor_shadow(point, Vector2(1.8, 1.7))
