extends SceneTree

func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.service.stamps = [1,1,1]
	g.service.level = 2
	g.build_shop(2)
	g.service.bluff_street.dates = [1,2,3,4,5]
	g.service.parcels.ledger.resize(10)
	g.service.parcels.ledger.fill([0,1,2,1])
	var book = g.service.juniper
	book.dates = [1,2,3,4]
	book.guests = [5,6,7,8]
	book.signed_on = [9,10,11,12]
	book.badge = [16,14,13,15]
	book.torn.dates = [998,1003,991,1010]
	book.calls.order = [2,0,1,3]
	book.calls.days = [1011,1012,1013,1014]
	g.service.day = 1015
	g.refresh()
	g.desk.controls.hide()
	g.concert_view()
	var party = g.bluff.party
	party.set_process(false)
	if "--film" in OS.get_cmdline_user_args():
		g.evening = 1.
		g.lighting()
		g.record_train = true
		g.porch_music.level = 2
		for frame in 120:
			if frame==9:
				g.play_calls()
				party.set_process(false)
			party.concert((frame-9)/24.)
			g.distance = lerpf(6.15,5.74,smoothstep(0.,119.,frame))
			g.update_view()
			await RenderingServer.frame_post_draw
		g.porch_music.silence()
		g.record_train = false
		for frame in 12: await RenderingServer.frame_post_draw
		print("Quartet finished")
		quit()
		return
	for tier in [1,0,2]:
		var rest := []
		g.quality = tier
		g.configure()
		for n in 6:
			g.evening = float(n>=3)
			g.lighting()
			g.update_view()
			if n%3==0: party.stop_visit()
			else: party.concert([0.,.47,1.47,0.,2.47,3.47][n])
			for frame in 3: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(tier,n," ",row)
			if n%3==0: rest = row
			else: assert(row==rest)
			assert(root.get_texture().get_image().save_png("build/chorus%d%d.png"%[tier,n])==OK)
	quit()
