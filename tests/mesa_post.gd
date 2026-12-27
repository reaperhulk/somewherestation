extends "res://tests/town_plans.gd"

func open_post(c):
	var f = c.cable
	for i in 4:
		f.setup(c,i)
		while f.state!=f.goal: assert(f.play(f.hint()))
		f.complete()
	game.build_shop(4)
	game.refresh()
	ui.open("works_ledger")
	case_key(KEY_M)
	assert(game.mesa_line.postbox and game.mesa_line.postbox.town==1)

func profile(post):
	if not render or "--profile-post" not in OS.get_cmdline_user_args(): return
	var viewport := root.get_viewport_rid()
	for tier in [0,2,1]:
		game.quality = tier
		game.configure()
		for show in [false,true]:
			post.visible = show
			for frame in 4: await RenderingServer.frame_post_draw
			var calls := RenderingServer.viewport_get_render_info(viewport,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var triangles := RenderingServer.viewport_get_render_info(viewport,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
			var shadow := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			print("Post tier ",tier," visible ",show," draws ",calls," primitives ",triangles," shadows ",shadow)
			if show: root.get_texture().get_image().save_png("build/post-tier-%d.png"%tier)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,2))
	c.built = [0,1,2,0,0,2,0,1,2]
	open_post(c)
	var f = c.cable
	var before = f.get_script().new()
	before.restore(c,f.pack().slice(0,3))
	assert(before.best==f.best and not before.letters)
	await capture("post-line")
	case_key(KEY_O)
	var post = game.mesa_line.postbox
	assert(post.box_ui and not ui.visible)
	await capture("post-empty")
	case_key(KEY_3)
	case_key(KEY_D)
	assert(game.driver and s.manifest==[2,1])
	case_key(KEY_ESCAPE)
	for i in 1500:
		if not game.driver and not game.moving: break
		game._process(.06)
	assert(f.letters==[2] and reload_game(s).council.cable.letters==[2])
	for pair in [[2,1],[1,0],[0,1],[1,1]]:
		assert(s.book_pair(pair[0],pair[1]) and (s.done==7 or s.serve(2)))
		assert(s.dispatch()>0)
	assert(f.letters==[2,0,1] and reload_game(s).council.cable.letters==[2,0,1])
	game.refresh()
	ui.open("mesa_line")
	case_key(KEY_O)
	post = game.mesa_line.postbox
	assert(post.selected==1 and post.send.disabled)
	case_key(KEY_3)
	assert(post.ENDINGS[2] in post.caption.text)
	var j: int = post.envelopes[2][0]
	var batch: MultiMesh = post.batches[0]
	var rest := batch.get_instance_transform(j)
	game._process(.15)
	assert(post.elapsed>.1)
	game._process(.3)
	if render: assert(batch.get_instance_transform(j).origin.z>rest.origin.z+.13)
	await capture("post-moon")
	await profile(post)
	case_key(KEY_D)
	assert(not game.driver)
	case_key(KEY_ESCAPE)
	assert(ui.visible and ui.page=="mesa_line")
	assert(batch.get_instance_transform(j).is_equal_approx(rest))
	for first in 2:
		f.letters = [first,1-first,2]
		game.refresh()
		ui.open("mesa_line")
		case_key(KEY_O)
		var office = game.mesa_line.postbox
		assert(office.ENDINGS[first] in office.caption.text)
		case_key(KEY_1+first)
		game._process(.5)
		await capture("post-bell" if first==0 else "post-trees")
		case_key(KEY_ESCAPE)
	ui.close()
	c.built = [0,0,2,0,0,2,0,0,2]
	c.cable = f.get_script().new()
	open_post(c)
	case_key(KEY_O)
	await capture("post-coach")
	case_key(KEY_ESCAPE)
	ui.close()
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Mesa post tests passed")
	quit()
