extends PanelContainer

# A ceremonial circuit of the live layout. Keep the timetable, queued
# bookings, photo stops and construction completely outside this ride.
var game
var lines := []
var elapsed := 0.0
var scene := -1
var before := 0.0
var place: Label
var letter: Label

func begin(station):
	game = station
	var ui = game.desk
	lines = game.service.charter.memories(game.service)
	before = game.evening
	ui.page = "special"
	ui.shade.hide()
	ui.controls.hide()
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE,26)
	offset_top = -118
	add_theme_stylebox_override("panel",ui.box("122826ed",14,15))
	var row := HBoxContainer.new()
	add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	place = ui.label(text,"",17,ui.HONEY,true)
	letter = ui.label(text,"",19)
	letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var skip: Button = ui.button(row,"Return to ticket    ·    Esc",finish,ui.GREEN)
	skip.focus_mode = Control.FOCUS_NONE
	game.reset_view()
	game.scenery.crane.clear_track(game.scenery.platform.parts)
	for sequence in game.loading:
		sequence.sync(true,true,false)
	game.cars[2].boxes.mesh.material.set_shader_parameter("occupied",true)
	game.evening = 1.
	game.lighting()
	if not game.muted:
		game.start_waltz()
	game.play_effect(preload("res://audio/whistle.wav"))
	advance(0.)

func advance(delta: float):
	elapsed += delta
	if elapsed>=16.:
		finish()
		return
	var shot := int(elapsed/4.)
	if shot!=scene:
		scene = shot
		place.text = lines[scene][0]
		letter.text = lines[scene][1]
		match scene:
			0: game.number_seven()
			1: game.bridge_view()
			2: game.tunnel_view()
			3: game.postcard_view()
	var t := smoothstep(0.,4.,fmod(elapsed,4.))
	match scene:
		0:
			game.distance = lerpf(6.6,10.,t)
			game.yaw = lerpf(-1.03,-0.49,t)
			game.pitch = lerpf(0.11,0.24,t)
		1:
			game.focus = game.TRESTLE.lerp(Vector3(0.5,0.82,-5.36),t)
			game.distance = lerpf(12.5,27.,t)
			game.yaw = lerpf(-0.58,-1.27,t)
			game.pitch = lerpf(0.43,0.76,t)
		2:
			game.focus.y = lerpf(1.75,0.46,t)
			game.distance = lerpf(16.,14.,t)
			game.yaw = lerpf(-0.52,-0.32,t)
		3:
			game.distance = lerpf(19.,14.,t)
	modulate.a = 0.77+0.23*smoothstep(0.,0.38,fmod(elapsed,4.))
	game.journey = clampf((elapsed-1.)/14.,0.,1.)
	game.update_view()
	game.advance_steam(delta)

func finish():
	if not game or game.special!=self:
		return
	game.special = null
	game.band.stop()
	game.sounds.stop()
	game.silence_train()
	game.reset_view()
	game.evening = before
	game.lighting()
	game.journey = 0.
	game.travelled = 0.
	game.desk.controls.show()
	game.refresh()
	game.update_view()
	hide()
	queue_free()
	game.desk.open("finale")
