extends CanvasLayer

# A single exposure from the playing camera. Time stops while the
# photographer reviews a proof, and the previous print stays on file.
var game
var proof := preload("res://album.gd").new()
var clock := 0.
var focus_guest := -1
var exposing := false
var reviewing := false
var light := 0.
var caught := false
var result: Label
var live: PanelContainer
var review: PanelContainer
var caption: Label
var card := TextureRect.new()
var matte := ColorRect.new()
var frame := Control.new()

func begin(station):
	game = station
	var ui = game.desk
	ui.close()
	ui.hide()
	light = game.evening
	game.picnic_view()
	game.bluff.party.set_process(false)
	fit()
	get_viewport().size_changed.connect(fit)
	if game.bluff.portrait: game.bluff.portrait.hide()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.draw.connect(crop)
	live = ui.panel(self)
	var row := HBoxContainer.new()
	live.add_child(row)
	caption = ui.label(row,"",16,ui.HONEY)
	ui.button(row,"Pose   P",pose)
	ui.button(row,"Light   L",toggle)
	ui.button(row,"Shutter   Return",expose,ui.RED)
	ui.button(row,"Leave   Esc",leave)
	layout(live,row)
	add_child(matte)
	matte.color = Color("201814")
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	matte.add_child(card)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.offset_bottom = -92
	matte.hide()
	review = ui.panel(self)
	row = HBoxContainer.new()
	review.add_child(row)
	result = ui.label(row,"Rosa’s proof",18,ui.HONEY,true)
	ui.button(row,"Retake   R",again)
	ui.button(row,"Keep print   Return",keep,ui.RED)
	ui.button(row,"Discard   Esc",leave)
	layout(review,row)
	review.hide()
	reset_pose()

func layout(panel: PanelContainer,row: HBoxContainer):
	row.add_theme_constant_override("separation",12)
	for node in row.get_children():
		if node is Button: node.focus_mode = Control.FOCUS_NONE
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM,true)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -20
	panel.offset_bottom = -20

func fit():
	var size := get_viewport().get_visible_rect().size
	game.distance = 5.55*maxf(1.,size.y*16./(size.x*9.))
	game.update_view()
	frame.queue_redraw()

func crop():
	var size := frame.size
	var inside := Vector2(16,9)*minf(size.x/16.,size.y/9.)
	var rim := (size-inside)*.5
	for side in [0,1]:
		frame.draw_rect(Rect2(side*(size.x-rim.x),0,rim.x,size.y),Color("201814cc"))
		frame.draw_rect(Rect2(0,side*(size.y-rim.y),size.x,rim.y),Color("201814cc"))

func reset_pose():
	clock = 0.
	var book = game.service.juniper
	caption.text = "Raised paw earns gilt" if focus_guest<0 else book.GUESTS[focus_guest]+" leads the wave"
	advance(0.)

func pose():
	focus_guest = (focus_guest+2)%5-1
	reset_pose()

func advance(delta: float):
	if exposing or reviewing: return
	clock = fmod(clock+delta,3.6)
	var party = game.bluff.party
	for actor in party.actors:
		var delay: float = actor[0]*.11 if focus_guest<0 else ((actor[0]-focus_guest+4)%4)*.51
		var t: float = clock-delay
		var lift := smoothstep(0.,.48,t)*(1.-smoothstep(1.62 if focus_guest<0 else .87,1.99 if focus_guest<0 else 1.39,t))
		party.pose(actor,lift,-.21*lift,t*9.)
	party.greet(clock,3.6,true)

func toggle():
	game.evening = 0. if game.evening>.5 else 1.
	game.lighting()

func expose():
	if exposing or reviewing: return
	exposing = true
	hide()
	await RenderingServer.frame_post_draw
	develop(get_viewport().get_texture().get_image())

func develop(image: Image):
	show()
	exposing = false
	proof.selected = 0
	if not proof.develop(image):
		caption.text = "Try the shutter again"
		return
	caught = clock>=.74 and clock<=1.34
	result.text = "Paw up!   •   Gilt border" if caught else "Rosa’s proof"
	reviewing = true
	live.hide()
	frame.hide()
	card.texture = ImageTexture.create_from_image(proof.photo(0))
	matte.show()
	review.show()

func again():
	reviewing = false
	matte.hide()
	review.hide()
	card.texture = null
	live.show()
	frame.show()
	reset_pose()

func keep():
	if not reviewing: return
	var book = game.service.juniper
	var previous: String = book.plate
	var old_gilt: bool = book.gilt
	book.gilt = old_gilt or caught
	book.plate = proof.plates[0]
	# Keep the earned border on later exposures.
	if not game.store_progress():
		book.plate = previous
		book.gilt = old_gilt
		result.text = "Save failed"
		return
	if game.bluff.portrait: game.bluff.portrait.set_plate(book)
	leave(true)

func leave(saved := false):
	if exposing: return
	game.bluff.party.stop_visit()
	if game.bluff.portrait: game.bluff.portrait.show()
	game.evening = light
	game.lighting()
	game.rosa = null
	game.desk.show()
	if saved and game.bluff.portrait:
		game.print_view()
	else:
		game.desk.open("halt")
	hide()
	queue_free()

func handle(event):
	if exposing or not event is InputEventKey or not event.pressed or event.echo or event.is_command_or_control_pressed(): return
	match event.keycode:
		KEY_ESCAPE: leave()
		KEY_ENTER,KEY_KP_ENTER:
			if reviewing: keep()
			else: expose()
		KEY_R:
			if reviewing: again()
		KEY_L:
			if not reviewing: toggle()
		KEY_P:
			if not reviewing: pose()
