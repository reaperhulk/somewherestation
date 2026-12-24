extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var party = game.party
	assert(party.actors.size()==3)
	var skirt: int = party.actors[1][3]
	assert(skirt>=0 and party.actors[0][3]==-1)
	ui.controls.hide()
	game.platform_view(0)
	var enamel: ShaderMaterial = game.scenery.platform.parts[game.scenery.HEAD].mesh.surface_get_material(0)
	enamel.set_shader_parameter("blink_phase",0.)
	if render: assert(party.batches[1].get_instance_custom_data(skirt).r==party.SKIRT)
	for mode in [1,0,2]:
		game.quality = mode
		game.configure()
		await capture("painted-party-"+str(mode))
	game.quality = 1
	game.configure()
	ui.reserve(0,0)
	ui.reserve(1,0)
	ui.choose(2)
	ui.choose(3)
	assert(game.moving)
	game._process(4.2)
	game.reset_view()
	game.clock_view()
	game.clock_view()
	assert(game.focus==game.KEEPER_FOCUS)
	await capture("painted-keeper")
	if render:
		await capture("keeper-waving")
		enamel.set_shader_parameter("blink_phase",.04)
		await capture("keeper-lowering")
		enamel.set_shader_parameter("blink_phase",.086)
		await capture("keeper-blink")
		enamel.set_shader_parameter("blink_phase",0.)
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
	enamel.set_shader_parameter("blink_phase",-1.)
	game.free()
	await create_timer(.35).timeout
	print("Wooden people tests passed")
	quit()
