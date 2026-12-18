extends SceneTree

# Render the actual passenger miniatures for the hotel ledger. No second
# viewport or extra lighting is needed when the player reads a card.
func _init():
	call_deferred("record")

func record():
	root.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.21
	camera.position = Vector3(1.63,1.06,2.72)
	root.add_child(camera)
	camera.look_at(Vector3(0.041,0.5,0))
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe9db")
	env.ambient_light_energy = 0.58
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b88c5b")
	camera.environment = env
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffe7c1")
	key.light_energy = 1.38
	key.rotation_degrees = Vector3(-36,-27,0)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 6
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-28,132,0)
	rim.light_energy = 1.67
	rim.light_color = Color("fff2de")
	root.add_child(rim)
	var floorboard := preload("res://model.gd").new()
	root.add_child(floorboard)
	for i in 12:
		floorboard.part(Vector3(0,-0.046,i*0.3-1.8),Vector3(4,0.09,0.298),"b48358")
	floorboard.finish()
	var party := preload("res://travelers.gd").new()
	root.add_child(party)
	var atlas := Image.create_empty(3*320,420,false,Image.FORMAT_RGB8)
	for i in 3:
		party.prepare(party.Hotel.traveler(i),i,true)
		assert(party.actors.size()==1 and party.guest==i)
		for frame in 5:
			await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.get_size()==Vector2i(640,840))
		image.resize(320,420,Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGB8)
		atlas.blit_rect(image,Rect2i(0,0,320,420),Vector2i(i*320,0))
	assert(atlas.save_png("art/guests.png")==OK)
	quit()
