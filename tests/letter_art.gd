extends SceneTree

# Make the prints on the letters from the same people and luggage as
# the opening nine jobs. Run under Xvfb at 960 x 540 with --integration.
func _init():
	call_deferred("shoot")

func shoot():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	assert(not game.persist)
	game.set_process(false)
	game.desk.controls.hide()
	var sheet := Image.create_empty(768,648,false,Image.FORMAT_RGB8)
	for i in 9:
		var town := i/3
		game.service.done = 0
		game.service.manifest = [-1,-1]
		for sequence in game.loading:
			sequence.sync(false,true,false)
		game.refresh()
		game.service.stamps[town] = i%3
		game.desk.reserve(0,town)
		game.desk.reserve(1,town)
		game.desk.controls.hide()
		var kind := 1 if i in [1,2,5,7] else 0
		game.platform_view(kind)
		game.evening = [0.,0.52,0.12,0.4,0.,0.28,0.24,0.14,0.5][i]
		game.lighting()
		game.yaw = PI+[0.12,0.48,-0.44,-0.44,0.19,0.26,-0.24,-0.31,0.31][i]
		game.distance = 3.3 if kind==0 else 3.84
		game.pitch = 0.17 if kind==0 else 0.38
		game._process([0.76,0.88,0.98,0.34,0.67,0.69,0.86,0.82,0.61][i])
		for j in 4: await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		var crop := Vector2i(picture.get_height()*32/27,picture.get_height())
		var print_image := picture.get_region(Rect2i((picture.get_size()-crop)/2,crop))
		print_image.resize(256,216,Image.INTERPOLATE_LANCZOS)
		print_image.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(print_image,Rect2i(0,0,256,216),Vector2i(i%3*256,town*216))
	assert(sheet.save_png("art/letters.png")==OK)
	quit()
