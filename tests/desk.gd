extends SceneTree

var game
var ui
var render := "--pictures" in OS.get_cmdline_user_args()

func _init():
	call_deferred("run")

func capture(title: String):
	if not render:
		return
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.save_png("build/"+title+".png")==OK)

func press(title: String):
	for node in ui.sheet.get_children():
		if node is Button and node.text.begins_with(title):
			assert(not node.disabled)
			node.pressed.emit()
			return
	assert(false,"No such control "+title)

func run():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(not game.persist)
	ui = game.desk
	ui.open("welcome")
	await capture("guide")
	press("Open the station")
	await capture("station")
	for trip in 9:
		var town := trip%3
		for i in 2:
			ui.actions[i].pressed.emit()
			if trip==0 and i==1:
				await capture("freight")
			press(game.service.TOWNS[town])
		ui.actions[2].pressed.emit()
		assert(not ui.actions[3].disabled)
		ui.actions[3].pressed.emit()
		assert(game.moving)
		ui.open("menu")
		game._process(1)
		assert(game.journey==0)
		press("Resume")
		game._process(7)
		game._process(7.1)
		assert(not game.moving)
		if game.service.ready_to_build():
			ui.actions[4].pressed.emit()
			if trip==8:
				await capture("town")
			press("Build")
	assert(ui.page=="finale" and game.service.level==4)
	await capture("dedication")
	press("Keep running")
	assert(game.service.celebrated)
	await capture("night")
	ui.open("menu")
	press("Sound")
	assert(game.muted)
	press("Graphics")
	assert(game.quality==2)
	await capture("menu")
	press("Resume")
	assert(ui.page=="")
	print("Desk tests passed")
	quit()
