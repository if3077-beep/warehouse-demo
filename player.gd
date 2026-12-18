extends CharacterBody3D

const SPEED := 3.6
const MOUSE_SENSITIVITY := 0.0024
const FLASHLIGHT_RANGE := 2.85

var active := true
var camera: Camera3D
var flashlight: SpotLight3D
var near_visibility: OmniLight3D
var held_box: MeshInstance3D
var _head: Node3D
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

	flashlight = _make_flashlight_beam(26.0, 3.70, 0.96)
	flashlight.position = Vector3(0.09, -0.08, -0.06)
	flashlight.hide()
	camera.add_child(flashlight)

	# A wider, weaker beam softens the rim of the central spot.
	var spill := _make_flashlight_beam(38.0, 1.23, 1.24)
	flashlight.add_child(spill)

	# Very weak nearby fill keeps the floor and door shapes legible in a blackout.
	near_visibility = OmniLight3D.new()
	near_visibility.position = Vector3(0.0, 1.21, 0.0)
	near_visibility.omni_range = 2.72
	near_visibility.omni_attenuation = 1.34
	near_visibility.light_color = Color("#b5c3b8")
	near_visibility.light_energy = 0.40
	near_visibility.shadow_enabled = true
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


func _make_flashlight_beam(angle: float, energy: float, angle_attenuation: float) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.spot_range = FLASHLIGHT_RANGE
	light.spot_attenuation = 0.78
	light.spot_angle = angle
	light.spot_angle_attenuation = angle_attenuation
	light.light_energy = energy
	light.light_color = Color("#fffaf2")
	light.light_specular = 0.32
	light.shadow_enabled = true
	return light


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
