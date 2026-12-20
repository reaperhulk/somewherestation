extends SceneTree

func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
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
	g.service.day = 1011
	g.refresh()
	var card = g.bluff.portrait.receipt
	g.desk.controls.hide()
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["back","night","front","platform"]:
			match shot:
				"front": g.print_view()
				"platform": g.halt_view()
				_:
					g.receipt_view()
					g.zoom_by(.74)
			g.evening = float(shot=="night")
			g.lighting()
			g.update_view()
			var rear: bool = shot in ["back","night"]
			assert(card.visible==rear and g.bluff.portrait.photo.visible!=rear)
			var baseline := []
			for active in [false,true]:
				card.visible = active and rear
				g.bluff.portrait.photo.visible = not active or not rear
				g.bluff.portrait.ink.visible = not active or not rear
				for i in 3: await RenderingServer.frame_post_draw
				var row := []
				for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
					for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						row.append(root.get_render_info(pass_type,metric))
				if not active:
					baseline = row
					continue
				print(shot,tier,baseline," -> ",row)
				assert(row.slice(2)==baseline.slice(2))
				if not rear: assert(row==baseline)
				if rear: assert(row[0]<baseline[0])
				assert(root.get_texture().get_image().save_png("build/receipt-"+shot+str(tier)+".png")==OK)
	quit()
