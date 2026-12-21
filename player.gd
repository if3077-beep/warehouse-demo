extends CharacterBody3D

const SPEED := 3.6
const MOUSE_SENSITIVITY := 0.0024
const FLASHLIGHT_RANGE := 16.0
const FLASHLIGHT_HALF_ANGLE := 46.0
const FLASHLIGHT_ENERGY := 4.1
const FLASHLIGHT_NEAR_LIMIT := 1.15
const FLASHLIGHT_HAZE_LAYER := 20
const FLASHLIGHT_HAZE := preload("res://flashlight_haze.gdshader")

var active := true
var camera: Camera3D
var flashlight: SpotLight3D
var near_visibility: OmniLight3D
var held_box: MeshInstance3D
var _head: Node3D
var _beam_haze: MeshInstance3D
var _facility_lights_on := false
var _local_mist := false
var _ignore_mouse_until := 0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 0.29
	body_shape.height = 1.68
	var collision := CollisionShape3D.new()
	collision.shape = body_shape
	collision.position.y = 0.84
	add_child(collision)

	_head = Node3D.new()
	_head.position.y = 1.56
	add_child(_head)

	camera = Camera3D.new()
	camera.fov = 78.0
	camera.near = 0.05
	_head.add_child(camera)
	camera.make_current()

	flashlight = _make_flashlight_beam()
	flashlight.position = Vector3(0.0, -0.045, -0.06)
	flashlight.hide()
	camera.add_child(flashlight)
	_create_beam_haze()

	# Very weak nearby fill keeps the floor and door shapes legible in a blackout.
	near_visibility = OmniLight3D.new()
	near_visibility.position = Vector3(0.0, 1.21, 0.0)
	near_visibility.omni_range = 2.72
	near_visibility.omni_attenuation = 1.34
	near_visibility.light_color = Color("#b5c3b8")
	near_visibility.light_energy = 0.40
	near_visibility.shadow_enabled = true
	near_visibility.shadow_bias = 0.065
	near_visibility.shadow_normal_bias = 1.05
	add_child(near_visibility)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.29, 0.22, 0.24)
	held_box = MeshInstance3D.new()
	held_box.mesh = mesh
	held_box.position = Vector3(0.25, -0.23, -0.56)
	held_box.rotation_degrees = Vector3(8, -12, 2)
	held_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	held_box.hide()
	camera.add_child(held_box)


func _make_flashlight_beam() -> SpotLight3D:
	var light := SpotLight3D.new()
	light.spot_range = FLASHLIGHT_RANGE
	light.spot_attenuation = 1.0
	light.spot_angle = FLASHLIGHT_HALF_ANGLE
	light.spot_angle_attenuation = 5.0
	light.light_energy = FLASHLIGHT_ENERGY
	light.light_color = Color("#fff6e9")
	light.light_specular = 0.18
	light.shadow_enabled = true
	light.shadow_bias = 0.065
	light.shadow_normal_bias = 1.05
	light.shadow_blur = 1.45
	return light


func _create_beam_haze() -> void:
	var material := ShaderMaterial.new()
	material.shader = FLASHLIGHT_HAZE
	material.set_shader_parameter("beam_range", FLASHLIGHT_RANGE)
	material.set_shader_parameter("outer_cos", cos(deg_to_rad(FLASHLIGHT_HALF_ANGLE)))
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_beam_haze = MeshInstance3D.new()
	_beam_haze.mesh = quad
	_beam_haze.material_override = material
	_beam_haze.position.z = -0.12
	_beam_haze.extra_cull_margin = 1.0
	_beam_haze.layers = 1 << (FLASHLIGHT_HAZE_LAYER - 1)
	_beam_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_haze.ignore_occlusion_culling = true
	_beam_haze.hide()
	camera.add_child(_beam_haze)


func set_flashlight(enabled: bool) -> void:
	flashlight.visible = enabled
	if not enabled:
		flashlight.light_energy = FLASHLIGHT_ENERGY
	_refresh_local_lighting()


func set_facility_lights(enabled: bool) -> void:
	_facility_lights_on = enabled
	_refresh_local_lighting()


func set_local_mist(enabled: bool) -> void:
	if _local_mist == enabled:
		return
	_local_mist = enabled
	_refresh_local_lighting()


func _refresh_local_lighting() -> void:
	near_visibility.visible = not _facility_lights_on and not flashlight.visible
	_beam_haze.visible = flashlight.visible and _local_mist


func _update_flashlight_exposure(delta: float) -> void:
	if not flashlight.visible:
		return
	var origin := flashlight.global_position
	var end := origin - flashlight.global_transform.basis.z * FLASHLIGHT_NEAR_LIMIT
	var query := PhysicsRayQueryParameters3D.create(origin, end, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target := FLASHLIGHT_ENERGY
	if not hit.is_empty():
		var distance := origin.distance_to(hit["position"])
		target *= lerpf(0.42, 1.0, smoothstep(0.3, FLASHLIGHT_NEAR_LIMIT, distance))
	# Only very close surfaces reduce the output; blend to prevent visible jumps.
	flashlight.light_energy = lerpf(flashlight.light_energy, target, 1.0 - exp(-delta * 18.0))


func capture_mouse() -> void:
	_ignore_mouse_until = Time.get_ticks_msec() + 120
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if Time.get_ticks_msec() < _ignore_mouse_until:
		return
	if active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * MOUSE_SENSITIVITY)
		_head.rotation.x = clampf(_head.rotation.x - event.screen_relative.y * MOUSE_SENSITIVITY, -1.45, 1.45)


func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	if active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		direction = transform.basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as RigidBody3D
		if body != null and body.get_meta("asset_kind", "") == "pushable" and direction.dot(-collision.get_normal()) > 0.1:
			body.apply_central_impulse(-collision.get_normal().slide(Vector3.UP).normalized() * 230.0 * delta)
	_update_flashlight_exposure(delta)
