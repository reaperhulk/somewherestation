extends SceneTree

# Run on the same renderer with a fixed timestep. Keep the camera order
# and frame count stable so wind, steam and shadow updates line up.
const VIEWS := ["reset_view","postcard_view","bridge_view","approach","joint"]
const DECK := ["postcard_view","posts","barrels","platform","carts"]
const REFERENCE := "res://build/track-reference/"

func _init():
	call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	if "--integration" not in args or args.count("--record")+args.count("--compare")!=1:
		push_error("Pass --integration and either --record or --compare.")
		quit(1)
		return
	var record := "--record" in args
	if record and DirAccess.make_dir_recursive_absolute(REFERENCE)!=OK:
		push_error("Cannot create "+REFERENCE)
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	var failures := 0
	var views := DECK if "--deck" in args else VIEWS
	for level in 3:
		game.quality = level
		game.configure()
		for view in views:
			if "--deck" in args:
				for car in game.cars: car.visible = view not in ["posts","barrels"]
				for child in game.cargo.get_children():
					if child is Node3D: child.visible = view!="carts"
				game.cargo.shade(0,Vector3(3.99,0,5.86),Vector3.RIGHT,-1.)
				game.cargo.shade(1,Vector3(3.30,0,5.86),Vector3.RIGHT,-1.)
				game.cargo.shade(2,Vector3.ZERO,Vector3.RIGHT,0.)
			if view in ["posts","barrels"]:
				game.reset_view()
				game.focus = Vector3(-2.,.34,5.96) if view=="posts" else Vector3(4.47,.34,4.99)
				game.pitch = .86
				game.distance = 3.2
				game.yaw = -.38 if view=="posts" else .58
			elif view in ["platform","carts"]:
				game.platform_view(1)
				if view=="carts":
					game.focus = Vector3(3.5,.34,5.8)
					game.pitch = 1.14
					game.distance = 2.83
					# Expose the footprints without a load covering the penumbra.
					game.cargo.show()
					for i in 3:
						game.cargo.shade(i,Vector3(2.61+i*.85,0,5.81),Vector3.RIGHT.rotated(Vector3.UP,i*.56),[1.,.54,-1.][i])
			elif view in ["approach","joint"]:
				game.bridge_view()
				game.cycle_bridge()
				game.cycle_bridge()
				if view=="joint":
					game.distance = 1.6
					game.orbit(Vector2(0,42))
			else:
				game.call(view)
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			var name := ("deck-" if "--deck" in args else "")+"%d-%s.png"%[level,view]
			var path := REFERENCE+name
			print("TRACK ",name," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				" primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			if record:
				if picture.save_png(path)!=OK:
					push_error("Cannot save "+path)
					failures += 1
				continue
			var baseline := Image.new()
			if baseline.load(path)!=OK:
				push_error("Missing reference "+path)
				failures += 1
				continue
			baseline.convert(Image.FORMAT_RGB8)
			if baseline.get_size()!=picture.get_size() or baseline.get_data()!=picture.get_data():
				push_error("Changed pixels in "+name)
				picture.save_png("res://build/changed-"+name)
				failures += 1
	print("Track captures failed: ",failures," of ",3*views.size())
	quit(int(failures>0))
