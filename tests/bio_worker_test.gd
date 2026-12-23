extends SceneTree

const Scene = preload("res://art/characters/bio_recovery_worker.tscn")
const Worker = preload("res://art/characters/bio_worker.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _check_surface(part: MeshInstance3D) -> void:
	var arrays := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var continuous := 0
	var invalid := 0
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var face := (points[c]-points[a]).cross(points[b]-points[a]).normalized()
		for vertex in [a,b,c]:
			var n := normals[vertex]
			if not n.is_finite() or absf(n.length()-1)>0.002 or n.dot(face)<=0:
				invalid += 1
		if normals[a].dot(normals[b])<0.9999 or normals[a].dot(normals[c])<0.9999:
			continuous += 1
	_check(invalid==0, "%s: %d invalid normals" % [part.name,invalid])
	_check(continuous>indices.size()/7, "%s: interpolated normals" % part.name)
	if part.name=="HoodCloth":
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var matches := 0
		for i in points.size():
			for j in range(i):
				if points[i].is_equal_approx(points[j]) and absf(uv[i].x-uv[j].x)>59.0/256.0 and normals[i].dot(normals[j])>0.999:
					matches += 1
		_check(matches>=7,"hood normals match across UV seam")


func _run() -> void:
	var model := Scene.instantiate() as Worker
	root.add_child(model)
	await process_frame
	await process_frame
	var faces := 0
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		faces += part.mesh.get_faces().size()/3
	_check(faces < 6200, "triangle budget")
	for name in ["HoodCloth","StormCape","SealedCollar","PaddedJacket","Sleeve","GlovePalm","BaggyThigh","BaggyShin","FlexibleBreathingHose"]:
		_check_surface(model.find_child(name,true,false))
	var worst := 0.0
	for clip in ["idle","walk","run","crouch","crouch_walk","carry","carry_walk","pickup"]:
		model.animator.play(clip)
		model._motion = clip
		var duration := model.animator.get_animation(clip).length
		for step in 16:
			model.animator.seek(step*duration/16.0,true)
			model._update_footing()
			var low := INF
			for side in ["L","R"]:
				var pose := model.rig.get_bone_global_pose(model.rig.find_bone("Foot"+side))
				var shoe := model.rig.get_node("Boot"+side+"/RubberSole") as MeshInstance3D
				for point in shoe.mesh.get_faces():
					low = minf(low,(pose*point).y)
			worst = maxf(worst,absf(low))
	_check(worst < 0.012,"sole height error")
	model.set_motion(0,false,false,true)
	model.set_tool_visible(true)
	for angles in [Vector2(-1.3,0.5),Vector2(0.55,-0.64),Vector2(1.3,0),Vector2.ZERO]:
		model.set_look(angles.x,angles.y)
		await process_frame
		await process_frame
		var direction := Basis.from_euler(Vector3(angles.x,angles.y,0))*Vector3.FORWARD
		_check((-model._torch.global_basis.y).dot(direction)>0.999,"flashlight axis")
	model.set_carrying(true)
	_check(not model._torch.visible and model._case.visible,"carry hides torch")
	model.set_carrying(false)
	_check(model._torch.visible and not model._case.visible,"restore torch")
	for bone: PhysicalBone3D in model.ragdoll.get_children():
		_check(bone.get_bone_id()>=0,"ragdoll bone mapping")
	model.start_ragdoll()
	var pelvis := model.ragdoll.get_node("PhysicsPelvis") as PhysicalBone3D
	var initial_height := pelvis.global_position.y
	for i in 12:
		await physics_frame
	_check(model.ragdoll.is_simulating_physics() and pelvis.global_position.y < initial_height-0.08,"ragdoll gravity")
	_check(model.rig.get_node("WaistBelt").position.y < initial_height-0.06,"belt follows falling pelvis")
	model.stop_ragdoll()
	_check(not model.ragdoll.is_simulating_physics(),"ragdoll reset")
	print("BIO_TEST faces=",faces," max_sole_error_m=",worst," failures=",failures)
	quit(1 if failures else 0)
