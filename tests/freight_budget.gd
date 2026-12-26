extends "res://tests/workshop_car.gd"

# Compare the same moving shot against the previous works camera.
# Sum each preset separately so one lighter preset cannot hide a regression.
var totals := {}

func run():
	assert(DisplayServer.get_name()!="headless")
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
	assert(c.found(s,0))
	game.build_shop(4)
	if render: DirAccess.make_dir_recursive_absolute("res://build")
	for owner in 3:
		c.home = (owner+2)%3
		c.built = [owner,owner,c.home]
		c.first = c.first.get_script().new()
		c.first.restore(c,[c.home,5,2,7^(1<<owner)])
		game.build_shop(4)
		game.refresh()
		var cab = launch([3,2,0][owner])
		assert(game.transfer_car and cab.line)
		cab.toggle_wagon()
		Engine.time_scale = 0.
		paused = true
		ui.hide()
		for tier in [1,0,2]:
			if tier!=1 and "--balanced-only" in OS.get_cmdline_user_args(): continue
			game.quality = tier
			game.configure()
			for k in 4:
				game.journey = [.1,.4,.73,1.][k]*cab.line.arrival/cab.line.duration
				await compare("freight-%d-%d-%d"%[owner,k,tier],tier)
		ui.show()
		paused = false
		Engine.time_scale = 1.
		cab.toggle_wagon()
		cab.delegate()
		home()
	for tier in totals:
		var counts: Array = totals[tier]
		print("Tier ",tier," shadow draws and primitives ",counts)
		assert(counts[0]>counts[2] and counts[1]>counts[3])
	game.free()
	await process_frame
	print("Freight budget tests passed")
	quit()

func compare(label: String,tier: int):
	game.update_view()
	assert(game.shadow_range==game.ShadowRange.FREIGHT)
	game.sun.directional_shadow_max_distance = 24.
	game.sun.directional_shadow_split_1 = 7.5/24.
	var before := await measure()
	if render: assert(root.get_texture().get_image().save_png("build/"+label+"-wide.png")==OK)
	game.shadow_range = -1
	game.frame_shadows()
	var after := await measure()
	if render: assert(root.get_texture().get_image().save_png("build/"+label+"-near.png")==OK)
	if not totals.has(tier): totals[tier] = [0,0,0,0]
	for i in 2:
		totals[tier][i] += before[i+2]
		totals[tier][i+2] += after[i+2]
	print(label," ",before," -> ",after)
	assert(before[0]>0 and before.slice(0,2)==after.slice(0,2))
