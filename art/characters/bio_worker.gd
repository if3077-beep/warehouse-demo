extends Node3D

const Palette = preload("res://warehouse_palette.gd")
const MODULES := ["Hood","RespiratorMask","VisorModule","FilterL","FilterR","HelmetLight","CommunicationsSocket",
	"UpperSuit","UpperSleeveL","UpperSleeveR","ArmGuardL","ArmGuardR","GloveL","GloveR","WaistBelt","LowerSuit",
	"TrouserThighL","TrouserThighR","TrouserShinL","TrouserShinR","BootL","BootR","RespirationPack","EnergyBattery"]

@onready var rig: Skeleton3D = $Rig
@onready var animator: AnimationPlayer = $Animator
@onready var ragdoll: PhysicalBoneSimulator3D = $Rig/Ragdoll
@onready var _case: Node3D = $CarryCase
@onready var _torch: Node3D = $Rig/GloveR/HandheldFlashlight

var _beam_aim := Basis.IDENTITY
var _look := Vector2.ZERO
var _applied_look := Vector2.ZERO
var _motion := &"idle"
var _action_until := 0
var _carrying := false
var _hose: MeshInstance3D
var _hose_points := PackedVector3Array()
var _render_layer := 1
var _shadows: Array[MeshInstance3D] = []
var _torch_requested := false


func _ready() -> void:
	animator.play("idle")
	# Pose adjustments must run after animation sampling.
	process_priority = animator.process_priority + 1
	var contact := QuadMesh.new()
	contact.size = Vector2(0.40,0.49)
	var material := Palette.decal("wear_atlas",Color(1,1,1,0.86))
	material.uv1_scale = Vector3(248.0/1024,248.0/512,1)
	material.uv1_offset = Vector3(4.0/1024,4.0/512,0)
	for side in ["L","R"]:
		var shadow := MeshInstance3D.new()
		shadow.name = "BootContact"+side
		shadow.mesh = contact
		shadow.material_override = material
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
		_shadows.append(shadow)
	_hose = MeshInstance3D.new()
	_hose.name = "FlexibleBreathingHose"
	_hose.material_override = Palette.textured("rubber_worn", Color("#53534e"), 1.2, 0.68, 0.0, 0.13)
	_hose.material_override.uv1_world_triplanar = false
	_hose.layers = _render_layer
	add_child(_hose)


func set_render_layer(layer: int) -> void:
	_render_layer = 1 << (layer - 1)
	for item: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		item.layers = _render_layer


func set_look(pitch: float, yaw := 0.0) -> void:
	_beam_aim = Basis.from_euler(Vector3(pitch,yaw,0))
	_look = Vector2(clampf(pitch, -0.87, 0.80), clampf(yaw, -1.05, 1.05))


func set_motion(speed: float, sprinting: bool, crouched: bool, grounded: bool) -> void:
	if ragdoll.is_simulating_physics():
		return
	if not grounded:
		_motion = &"jump"
	elif crouched:
		_motion = &"crouch_walk" if speed > 0.12 else &"crouch"
	elif _carrying:
		_motion = &"carry_walk" if speed > 0.12 else &"carry"
	elif speed > 0.12:
		_motion = &"run" if sprinting else &"walk"
	else:
		_motion = &"idle"
	if Time.get_ticks_msec() >= _action_until and animator.current_animation != _motion and not (_motion == &"jump" and animator.assigned_animation == &"jump"):
		animator.play(_motion, 0.13)


func play_action(action: StringName) -> void:
	if not animator.has_animation(action) or ragdoll.is_simulating_physics():
		return
	_action_until = Time.get_ticks_msec() + roundi(animator.get_animation(action).length * 1000.0)
	animator.play(action, 0.08)


func set_tool_visible(enabled: bool) -> void:
	_torch_requested = enabled
	_torch.visible = enabled and not _carrying


func set_carrying(enabled: bool) -> void:
	_carrying = enabled
	_case.visible = enabled
	set_tool_visible(_torch_requested)
	set_motion(0, false, false, true)


func set_cargo_mesh(mesh: Mesh, material: Material, scale: Vector3) -> void:
	var cargo := _case.get_node("CargoMesh") as MeshInstance3D
	cargo.mesh = mesh
	cargo.material_override = material
	cargo.scale = scale * 0.82
	cargo.position.y = -0.17


func install_equipment(module: String, equipment: PackedScene) -> bool:
	if module not in MODULES:
		return false
	var socket := rig.get_node_or_null(module)
	if socket == null or equipment == null:
		return false
	var replacement := equipment.instantiate() as Node3D
	if replacement == null:
		return false
	var previous := socket.get_node_or_null("Replacement")
	if previous != null:
		socket.remove_child(previous)
		previous.queue_free()
	for child in socket.get_children():
		if child is Node3D and not child is Marker3D and child != _torch:
			child.hide()
	if replacement is MeshInstance3D:
		replacement.layers = _render_layer
	replacement.name = "Replacement"
	socket.add_child(replacement)
	for geometry: MeshInstance3D in replacement.find_children("*","MeshInstance3D",true,false):
		geometry.layers = _render_layer
	return true


func start_ragdoll(impulse := Vector3.ZERO) -> void:
	if ragdoll.is_simulating_physics():
		return
	animator.pause()
	_torch.hide()
	_case.hide()
	ragdoll.active = true
	for bone: PhysicalBone3D in ragdoll.get_children():
		bone.collision_layer = 2
		bone.linear_velocity = Vector3.ZERO
		bone.angular_velocity = Vector3.ZERO
	ragdoll.physical_bones_start_simulation()
	var chest := ragdoll.get_node_or_null("PhysicsChest") as PhysicalBone3D
	if chest != null and not impulse.is_zero_approx():
		chest.apply_central_impulse(impulse)


func stop_ragdoll() -> void:
	ragdoll.physical_bones_stop_simulation()
	ragdoll.active = false
	for bone: PhysicalBone3D in ragdoll.get_children():
		bone.collision_layer = 0
	rig.reset_bone_poses()
	_case.visible = _carrying
	set_tool_visible(_torch_requested)
	_action_until = 0
	_motion = &"carry" if _carrying else &"idle"
	animator.play(_motion)
	animator.seek(0.0,true)


func _process(delta: float) -> void:
	if not ragdoll.is_simulating_physics():
		_applied_look = _applied_look.lerp(_look, 1.0-exp(-delta*18.0))
		var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).basis
		var aim := Basis.from_euler(Vector3(_applied_look.x,_applied_look.y,0))
		rig.set_bone_pose_rotation(rig.find_bone("Head"),(chest.inverse()*aim).get_rotation_quaternion())
		if _torch.visible and Time.get_ticks_msec() >= _action_until:
			var upper := Basis.from_euler(Vector3(0.33+_applied_look.x*0.55,_applied_look.y*0.55,0.11))
			rig.set_bone_pose_rotation(rig.find_bone("ArmR"),(chest.inverse()*upper).get_rotation_quaternion())
			rig.set_bone_pose_rotation(rig.find_bone("ForearmR"),(upper.inverse()*_beam_aim*Basis(Vector3.RIGHT,PI/2)).get_rotation_quaternion())
			rig.set_bone_pose_rotation(rig.find_bone("HandR"),(Basis(Vector3.RIGHT,-PI/2)*Basis(Vector3.UP,PI/2)*Basis(Vector3.RIGHT,0.76)).get_rotation_quaternion())
		elif _carrying and _motion in [&"crouch", &"crouch_walk", &"jump"] and Time.get_ticks_msec() >= _action_until:
			for side in ["L","R"]:
				var sign_x := 1 if side=="R" else -1
				rig.set_bone_pose_rotation(rig.find_bone("Arm"+side),Quaternion.from_euler(Vector3(1.24,0,-sign_x*0.12)))
				rig.set_bone_pose_rotation(rig.find_bone("Forearm"+side),Quaternion(Vector3.RIGHT,0.65))
				rig.set_bone_pose_rotation(rig.find_bone("Hand"+side),Quaternion(Vector3.UP,sign_x*1.32))
		if Time.get_ticks_msec() >= _action_until and animator.current_animation != _motion and not (_motion == &"jump" and animator.assigned_animation == &"jump"):
			animator.play(_motion,0.13)
	_update_footing()
	_update_hose()
	if _case.visible:
		var left: Marker3D = $Rig/GloveL/GripPoint
		var right: Marker3D = $Rig/GloveR/GripPoint
		_case.position = to_local((left.global_position + right.global_position)*0.5) + Vector3(0,-0.055,-0.04)


# The warehouse floors share a plane. Correct the lowest sole during animation
# blends as well as at the authored keyframes, without moving the collider.
func _update_footing() -> void:
	var grounded := _motion != &"jump" and not ragdoll.is_simulating_physics()
	var lowest := INF
	for i in 2:
		var stamp := _shadows[i]
		stamp.visible = grounded
		if not grounded:
			continue
		var pose := rig.get_bone_global_pose(rig.find_bone("FootL" if i==0 else "FootR"))
		var sole := pose * Vector3(0,-0.145,-0.043)
		var height := sole.y - absf(pose.basis.z.y)*0.138 - absf(pose.basis.x.y)*0.073
		lowest = minf(lowest,height)
		stamp.position = Vector3(sole.x,0.033,sole.z)
		stamp.rotation = Vector3(-PI/2,pose.basis.get_euler().y,0)
		stamp.transparency = smoothstep(0.02,0.14,height)
	if grounded:
		var pelvis := rig.find_bone("Pelvis")
		rig.set_bone_pose_position(pelvis,rig.get_bone_pose_position(pelvis)-Vector3.UP*lowest)


func _update_hose() -> void:
	var p0 := to_local($Rig/RespiratorMask/HoseMaskPort.global_position)
	var p3 := to_local($Rig/RespirationPack/HosePackPort.global_position)
	if _hose_points.size() == 2 and _hose_points[0].distance_squared_to(p0) < 0.00004 and _hose_points[1].distance_squared_to(p3) < 0.00004:
		return
	_hose_points = PackedVector3Array([p0,p3])
	var p1 := p0 + Vector3(0.125,-0.018,0.088)
	var p2 := p3 + Vector3(0.142,0.145,0.072)
	const STEPS := 14
	const SIDES := 10
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := Vector3.UP
	for i in range(STEPS+1):
		var t := float(i)/STEPS
		var center := p0.bezier_interpolate(p1,p2,p3,t)
		var tangent := p0.bezier_derivative(p1,p2,p3,t).normalized()
		# Transport the frame along the bend so it cannot flip at vertical tangents.
		axis = axis.slide(tangent).normalized()
		if axis.is_zero_approx():
			axis = tangent.cross(Vector3.RIGHT).normalized()
		var across := tangent.cross(axis)
		var radius := 0.022 + (0.002 if i%2==0 else 0.0)
		for side in SIDES:
			var angle := TAU*side/SIDES
			var radial := axis*cos(angle)+across*sin(angle)
			surface.set_normal(radial)
			surface.add_vertex(center+radial*radius)
			if i>0:
				var a := (i-1)*SIDES+side
				var b := (i-1)*SIDES+(side+1)%SIDES
				for index in [a,a+SIDES,b+SIDES,a,b+SIDES,b]:
					surface.add_index(index)
	_hose.mesh = surface.commit()
