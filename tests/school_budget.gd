extends SceneTree

func _init():
	call_deferred("run")

func sample(title: String):
	for frame in 4: await RenderingServer.frame_post_draw
	var info := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			info.append(root.get_render_info(pass_type,metric))
	print(title," camera/shadow ",info)
	root.get_texture().get_image().save_png("build/"+title+".png")
	return info

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.stamps = [3,3,3]
	s.level = 2
	s.shades.hung = 0x16996
	s.orchard.dates = [4,5,6,6,7,8]
	s.orchard.order = [0,1,2,3,4,5]
	game.build_shop(2)
	game.refresh()
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	var passed := true
	for tier in 3:
		game.quality = tier
		game.configure()
		game.school_view()
		var title := "school-"+str(tier)
		var light = game.sun
		light.directional_shadow_mode = tier
		light.directional_shadow_max_distance = 75.
		light.directional_shadow_split_1 = .1
		var baseline = await sample(title+"-valley")
		game.shadow_tier = -1
		game.frame_shadows()
		var portrait = await sample(title+"-town")
		if portrait[0]!=baseline[0] or portrait[1]!=baseline[1] or portrait[2]>=baseline[2] or portrait[3]>=baseline[3]:
			printerr("Check school shadow range on preset ",tier)
			passed = false
		game.whole_line()
		game.update_view()
		var wide = await sample(title+"-wide")
		game.cottonwood.shades.hide()
		var bare = await sample(title+"-bare")
		if wide!=bare:
			printerr("School shades still drawn from the whole line on preset ",tier)
			passed = false
		game.cottonwood.shades.show()
	paused = false
	Engine.time_scale = 1.
	game.free()
	await create_timer(.35).timeout
	quit(0 if passed else 1)
