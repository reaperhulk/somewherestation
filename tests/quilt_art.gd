extends SceneTree

# Bake the three finished boards with the same stitching used at the desk.
# Run with --resolution 384x384 before importing the resulting atlas.
func _init():
	call_deferred("bake")

func bake():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sewing = preload("res://sewing.gd").new()
	var q = preload("res://quilt.gd").new()
	var atlas := Image.create_empty(384,1152,false,Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	for pattern in 3:
		var border := ColorRect.new()
		root.add_child(border)
		border.size = Vector2(384,384)
		border.color = Color("30222a")
		for i in 9:
			var square := Button.new()
			border.add_child(square)
			square.focus_mode = Control.FOCUS_NONE
			square.mouse_filter = Control.MOUSE_FILTER_IGNORE
			square.size = Vector2(112,112)
			square.position = Vector2(22+114*(i%3),22+114*(i/3))
			var patch := StyleBoxFlat.new()
			patch.bg_color = Color(sewing.CLOTH[pattern][(i+i/3)%3])
			square.add_theme_stylebox_override("normal",patch)
			square.draw.connect(sewing.stitch.bind(square,i,q.PATTERNS[pattern][i],true,q.START[pattern] if i==0 else 0,q.END[pattern] if i==q.LAST[pattern] else 0))
		for frame in 3:
			await RenderingServer.frame_post_draw
		var print_image := root.get_texture().get_image()
		assert(print_image.get_size()==Vector2i(384,384))
		for y in 384:
			for x in 384:
				var edge := mini(mini(x,383-x),mini(y,383-y))
				var color := print_image.get_pixel(x,y)
				if edge in [5,6,15,16] or (edge==11 and (x+y)%7<4):
					color = Color("f3ca87")
				elif edge in range(7,15):
					color = Color(sewing.CLOTH[pattern][0])
				var weave := rng.randf_range(0.91,1.08)+0.048*((x+y)%2)-0.044*(x%2)
				atlas.set_pixel(x,y+384*pattern,color*weave)
		border.free()
	assert(atlas.save_png("art/quilts.png")==OK)
	quit()
