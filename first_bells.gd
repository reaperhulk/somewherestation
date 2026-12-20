extends PanelContainer

# A short visit to the live layout. The map stays mounted underneath
# so returning never reserves a car or displaces the player's plan.
const CUES = preload("res://first_bell_cues.gd")
const TITLES := ["Cottonwood","Silver Bend","The school steps","Two First Bells"]
const WORDS := [
	"Mrs. Reed rings for school. The valley sends back the very same note.",
	"Mr. Bell has stationed three men on the hill to improve the echo.",
	"Ben tries the trick with a cider jug. This time the echo plays along.",
	"Two stops, one tune. Mrs. Reed leaves the windows open."
]
var game
var before := []
var overview := []
var source := ""
var button: Button
var caption: Label
var place: Label
var pause_button: Button
var music := AudioStreamPlayer.new()
var reading := false
var elapsed := 0.
var scene := -1

static func opened(s) -> int:
	if s.stamps[1]<2 or not s.stamps[2]: return -1
	var school := absi(s.charter.dates[4])
	var band := absi(s.charter.dates[6])
	return maxi(school,band) if school and band else 0

static func offer(ui, parent):
	var item = ui.button(parent,"Two First Bells    /    16 s",start.bind(ui,parent,parent.get_child_count()),ui.RED)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func start(ui, parent, index: int):
	if ui.game.moving or ui.game.special: return
	var show = new()
	ui.game.special = show
	show.begin(ui,parent.get_child(index))

func begin(ui, item: Button):
	game = ui.game
	button = item
	source = ui.page
	before = game.view_book.snapshot(game)
	overview = game.whole_shot.duplicate()
	game.porch_music.silence()
	game.band.stop()
	game.chime.silence()
	game.bend_stop.rest()
	var model = game.cottonwood.plots
	model.players.sync(model,game.porch_music,game.camera)
	ui.page = "special"
	ui.shade.hide()
	ui.controls.hide()
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE,24)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_top = -112
	add_theme_stylebox_override("panel",ui.box("122826ed",14,15))
	var row := HBoxContainer.new()
	add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	place = ui.label(text,"",17,ui.HONEY,true)
	caption = ui.label(text,"",19)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_button = ui.button(row,"Pause    ·    Space",toggle_reading,ui.INK)
	var back = ui.button(row,"Map    ·    Esc",finish)
	for control in [pause_button,back]:
		control.focus_mode = Control.FOCUS_NONE
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(music)
	music.stream = load("res://audio/first_bells.ogg")
	music.volume_db = -19. if game.porch_music.level==1 else -12.
	game.reset_view()
	resume_music()
	advance(0.)

func toggle_reading():
	reading = not reading
	pause_button.text = "Resume    ·    Space" if reading else "Pause    ·    Space"
	if reading: music.stop()
	else: resume_music()

func resume_music():
	if not reading and not game.muted and game.porch_music.level: music.play(elapsed)

func advance(delta: float):
	if game.muted and music.playing: music.stop()
	if reading: return
	elapsed += delta
	if elapsed>=16.:
		finish()
		return
	var shot := int(elapsed/4.)
	var model = game.cottonwood.plots
	if shot!=scene:
		scene = shot
		var day := opened(game.service)
		place.text = TITLES[scene]+("    /    Day %d"%day if day else "")
		caption.text = WORDS[scene]
		game.bend_stop.rest()
		model.players.rest(model)
		model.swing_bell(0.)
		if scene==3:
			game.whole_line()
			# Keep the near edge clear of the caption.
			game.focus.z += 4.5
	var t := smoothstep(0.,4.,fmod(elapsed,4.))
	match scene:
		0:
			game.focus = Vector3(23.72,2.12,-.34)
			game.distance = lerpf(10.7,9.1,t)
			game.yaw = lerpf(-.49,-.29,t)
			game.pitch = .23
			model.swing_bell(.44*sin(TAU*(elapsed-.22))*exp(-2.*maxf(0.,elapsed-1.5)))
		1:
			game.focus = game.bend_stop.Plaza.SQUARE+Vector3(0,1.02,.42)
			game.distance = lerpf(4.48,3.2,t)
			game.yaw = lerpf(-.23,.08,t)
			game.pitch = .17
			game.bend_stop.phrase(elapsed,CUES.HORNS)
		2:
			game.focus = game.view_book.PLAYERS_FOCUS-Vector3.UP*.07
			game.distance = lerpf(2.74,2.1,t)
			game.pitch = .145
			game.yaw = lerpf(-.22,-.09,t)
			model.players.perform(model,2,elapsed-8.08+3.3)
		3:
			game.distance = game.board_distance()*lerpf(1.06,1.15,t)
			game.yaw = lerpf(-.14,-.07,t)
	game.update_view()

func finish():
	if game.special!=self: return
	music.stop()
	game.special = null
	game.bend_stop.rest()
	var model = game.cottonwood.plots
	model.players.rest(model)
	model.swing_bell(0.)
	var book = preload("res://view_book.gd").new()
	book.slots[0] = before
	book.recall(0,game)
	game.whole_shot = overview
	var ui = game.desk
	ui.page = source
	ui.controls.show()
	ui.shade.show()
	button.grab_focus()
	queue_free()
