extends "res://tests/bio_worker_capture.gd"
const Library = preload("res://art/assets/industrial_library.gd")

func _run():
	output=OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://worker-preview"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	vp=SubViewport.new()
	vp.size=Vector2i(1440,810)
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size=root.positional_shadow_atlas_size
	vp.positional_shadow_atlas_16_bits=root.positional_shadow_atlas_16_bits
	vp.positional_shadow_atlas_quad_0=root.positional_shadow_atlas_quad_0
	vp.positional_shadow_atlas_quad_1=root.positional_shadow_atlas_quad_1
	vp.positional_shadow_atlas_quad_2=root.positional_shadow_atlas_quad_2
	vp.positional_shadow_atlas_quad_3=root.positional_shadow_atlas_quad_3
	root.add_child(vp)
	var game=Game.instantiate()
	game.generation_seed=17
	game.show_worker_preview=false
	vp.add_child(game)
	game.set_physics_process(false)
	world=game.get("_warehouse")
	player=game.get("_player")
	player.set_physics_process(false)
	game.get("_hud").hide()
	for child in world.get_children():
		if child is Door and child.position.z < -8 and child.position.z > -28: child.open()
	var rooms := {}
	for cell in world.layout.rooms:
		rooms[world.layout.code(cell)]=Layout.center(cell)
	await create_timer(0.5).timeout
	for id in Library.ORIGINAL:
		print(id," ",world._art.placed_models.get(id,0))
	for body in world.find_children("*","StaticBody3D",true,false):
		if str(body.get_meta("asset_id","")).begins_with("b3_"):
			print(body.get_meta("asset_id"),body.global_position)
	var c:Vector3=rooms.A6
	await _shot("compressor",c+Vector3(-0.31,0.01,2.54),c+Vector3(-2.48,0.72,1.84),true,true)
	await _shot("freight",c+Vector3(-0.24,0.01,1.18),c+Vector3(2.32,0.72,2.04),true,true)
	await _shot("entrance",c+Vector3(0,0.01,1.53),c+Vector3(0,1.13,-2.94),true,true)
	c=rooms.B3
	await _shot("corridor",c+Vector3(0,0.01,3.83),c+Vector3(-0.75,1.1,0),true,true)
	await _shot("eye",c+Vector3(0.81,0.01,0.56),c+Vector3(-1,1.07,-0.42),true,true)
	c=rooms.E1
	await _shot("power",Vector3(16,0.01,-33),Vector3(18.86,1.02,-34.21),true,true)
	await _shot("diesel",Vector3(16,0.01,-29),Vector3(13.6,0.79,-29.64),true,true)
	c=rooms.N1
	await _shot("wash",c+Vector3(-0.05,0.01,-0.81),c+Vector3(2.77,1.12,-1.79),true,true)
	vp.queue_free()
	await process_frame
	await _sheet()
	quit()


func _sheet():
	var lib := Library.new()
	var view := SubViewport.new()
	view.size=Vector2i(380,380)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("#343e40")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("#c1cdd9")
	camera.environment.ambient_light_energy=0.55
	view.add_child(camera)
	for angle in [Vector3(-48,-35,0),Vector3(-26,135,0)]:
		var light:=DirectionalLight3D.new()
		light.light_energy=1.7 if angle.y<0 else 1.25
		light.rotation_degrees=angle
		view.add_child(light)
	var result:=Image.create_empty(1900,760,false,Image.FORMAT_RGB8)
	var label:=Label.new()
	label.position=Vector2(16,336)
	label.add_theme_font_size_override("font_size",17)
	label.modulate=Color("#e8c173")
	view.add_child(label)
	var i:=0
	for id in Library.ORIGINAL:
		var item:=lib.visual(id,Vector3.ZERO)
		view.add_child(item)
		var size:=lib.size_for(id)
		camera.size=maxf(size.x+size.z*0.55,size.y+size.z*0.34+size.x*0.14)*1.26
		var focus:=Vector3.UP*(size.y/2-camera.size*0.035)
		camera.position=focus+Vector3(2.65,2.0,5)
		camera.look_at(focus)
		label.text="%02d    /    %s" % [i+1,id.substr(3).to_upper()]
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		var pic:=view.get_texture().get_image()
		pic.convert(Image.FORMAT_RGB8)
		result.blit_rect(pic,Rect2i(0,0,380,380),Vector2i(i%5,i/5)*380)
		i+=1
		item.queue_free()
	result.save_png(output.path_join("sheet.png"))
