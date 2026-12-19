extends SceneTree

# Optional paired capture on Mesa. Freeze the wind, smoke and camera so
# the only variable between passes is the stone buffer and its prefix.
func _init():
	call_deferred("run")

func sample() -> Array:
	for frame in 5: await RenderingServer.frame_post_draw
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		root.get_texture().get_image().get_data()]

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.service.stamps = [1,1,1]
	game.service.level = 2
	game.build_shop(2)
	# Isolate the full western scenery with just two buildings back home.
	game.service.bluff_street.dates = [1,2,3,4,5]
	for shop in 5:
		for town in [1,2]:
			var day: int = 6+4*shop+2*(town-1)
			game.service.parcels.ledger.append([shop,day,day+1,town])
	game.service.juniper.dates = [26,27,28,29]
	game.refresh()
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	var stones = game.scenery.scatter
	var passed := true
	for tier in 3:
		game.quality = tier
		game.configure()
		game.west_view()
		var trimmed := await sample()
		stones.multimesh = stones.home
		stones.home.visible_instance_count = stones.active.size()
		var full := await sample()
		var same: bool = trimmed[2]==full[2] and not trimmed[2].is_empty()
		print("DOCK ",tier," calls ",full[0]," -> ",trimmed[0]," primitives ",full[1]," -> ",trimmed[1]," identical ",same)
		passed = passed and same and trimmed[0]<=full[0] and trimmed[1]>0 and trimmed[1]<full[1]
		game.reset_view()
		game.update_view()
	quit(0 if passed else 1)
