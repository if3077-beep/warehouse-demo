extends SceneTree

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = preload("res://main.tscn").instantiate()
	game.generation_seed = 17
	root.add_child(game)
	var player = game._player
	player.set_flashlight(true)
	for i in 15: await physics_frame
	var origin: Vector3 = player.position
	for cycle in 2:
		game._fall_requested = true
		for frame in 110: await physics_frame
		var pelvis = player.avatar.ragdoll.get_node("PhysicsPelvis")
		print("Fall ",cycle," grounded ",player.is_on_floor()," pelvis ",pelvis.global_position," camera ",player.camera.global_position)
		if not player.fallen or pelvis.global_position.y < 0.07 or pelvis.global_position.y > 0.48 or not player.camera.global_transform.is_finite():
			quit(1)
			return
		game._fall_requested = true
		for frame in 10: await physics_frame
		if player.fallen or player.position.distance_to(origin)>0.05 or not player.flashlight.visible or player.camera.get_cull_mask_value(player.BODY_LAYER):
			quit(1)
			return
	print("WORKER_FALL_OK")
	quit()
