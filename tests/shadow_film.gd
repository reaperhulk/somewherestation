extends SceneTree

func _init():
	call_deferred("record")

func caption(y: float, words: String, pixels: int) -> Label:
	var line := Label.new()
	line.position.y = y
	line.size.x = 1280
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia","DejaVu Serif","Times New Roman"])
	font.font_weight = 700
	line.add_theme_font_override("font",font)
	line.add_theme_font_size_override("font_size",pixels)
	line.add_theme_color_override("font_color",Color("f8e6bf"))
	line.text = words
	root.add_child(line)
	return line

func record():
	var cloth := ColorRect.new()
	cloth.color = Color("281923")
	cloth.size = Vector2(1280,720)
	root.add_child(cloth)
	caption(52,"S O M E W H E R E    S T A T I O N     /     1 8 8 7",18)
	caption(94,"Come Home Early",47)
	var stage := preload("res://shadow_stage.gd").new()
	stage.picks = [1,1,0]
	stage.position = Vector2(90,200)
	stage.scale = Vector2(2,2)
	stage.size = Vector2(550,150)
	root.add_child(stage)
	var line := caption(565,"At the canyon rim a letter waits for the night porter.",27)
	var player := preload("res://porch_music.gd").new()
	root.add_child(player)
	stage.music = player
	stage.tune = stage.score(stage.picks)
	player.stream = stage.tune
	player.play()
	for frame in 432:
		if frame==144: line.text = "A jackrabbit finds it just as the rain blurs every word."
		if frame==234: line.text = "Two long ears tap out the message in the old signal code."
		if frame==330: line.text = "“Come home early.” His children are holding the lamp."
		if frame in [80,180,310]:
			assert(stage.tune and player.playing and absf(stage.clock-frame/24.)<.18)
		await RenderingServer.frame_post_draw
	print("Shadow film finished")
	quit()
