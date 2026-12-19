extends PanelContainer

# One temporary camera looks at the depot's west wall. The player's camera
# and current framing stay in place, even when visiting from a cutaway.
const TRACKS := ["moon","trout","riverboat","pass","hand","last_show"]
var score := AudioStreamPlayer.new()
var action: Button
var credit: Label
var programme: Button
var running := false
var held := false
var elapsed := 0.
const CHANGE := 0.65
const CENTER := Vector3(-4.655,1.025,4.10)
var game
var ui
var yard
var prior := ""
var before := 0.
var cut := false
var current := 0
var count := 0
var lens := Camera3D.new()
var sheet := MeshInstance3D.new()
var lamp := ShaderMaterial.new()
var title: Label
var caption: Label

func begin(desk):
	ui = desk
	game = ui.game
	yard = ui.s.yard
	prior = ui.page
	before = game.evening
	cut = game.scenery.cut_open
	if cut: game.scenery.cutaway(false)
	count = mini(yard.shows,6)
	current = (yard.shows-1)%6
	ui.page = "projection"
	ui.controls.hide()
	ui.shade.hide()
	ui.add_child(self)
	game.band.stop()
	add_child(score)
	score.volume_db = -13
	game.add_child(lens)
	lens.environment = game.camera.environment
	lens.attributes = game.camera.attributes.duplicate()
	lens.attributes.dof_blur_near_distance = 1.96
	lens.attributes.dof_blur_far_distance = 3.56
	lens.fov = 37.
	lens.position = CENTER+Vector3(-3.08,0.16,1.12)
	lens.look_at(CENTER-Vector3.UP*0.115)
	lens.make_current()
	var cloth := QuadMesh.new()
	cloth.size = Vector2(1.55,1.255)
	cloth.subdivide_width = 30
	cloth.subdivide_depth = 5
	lamp.shader = preload("res://projection.gdshader")
	lamp.set_shader_parameter("slides",preload("res://art/lantern.svg"))
	cloth.material = lamp
	sheet.mesh = cloth
	sheet.position = CENTER
	sheet.rotation.y = -PI/2
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(sheet)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE,26)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_top = -126
	add_theme_stylebox_override("panel",ui.box("122826f2",14,15))
	var row := HBoxContainer.new()
	add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	title = ui.label(text,"",17,ui.HONEY,true)
	caption = ui.label(text,"",19)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit = ui.label(text,"",16,ui.HONEY)
	var buttons := GridContainer.new()
	buttons.columns = 3
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buttons)
	if count>1:
		programme = ui.button(buttons,"Play all   ·   P",toggle_show,"7e5026")
		ui.button(buttons,"Previous   ←",turn.bind(-1))
		ui.button(buttons,"Next   →",turn.bind(1))
	action = ui.button(buttons,"",music_action,ui.GREEN)
	ui.button(buttons,"Light   ·   L",light)
	ui.button(buttons,"Back   ·   Esc",finish,ui.RED)
	for item in buttons.get_children():
		item.focus_mode = Control.FOCUS_NONE
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game.evening = 1.
	game.lighting()
	turn(0)

func turn(step: int, sound := true):
	if game.projection!=self: return
	running = false
	held = false
	if programme: programme.text = "Play all   ·   P"
	set_process(false)
	lamp.set_shader_parameter("iris",1.)
	show_plate(posmod(current+step,count),sound)
	if step and count>1: game.play_effect(preload("res://audio/clack.wav"))

func show_plate(index: int, sound := true):
	current = index
	elapsed = 0.
	title.text = "Lantern show    /    %s    /    %d of %d"%[yard.TITLES_ON_GLASS[current],current+1,count]
	caption.text = yard.SLIDES[current]
	lamp.set_shader_parameter("slide",current)
	score.stop()
	score.stream_paused = false
	score.stream = null
	var date: int = yard.encores[current]
	var route: Vector2i = yard.LEGS[current]
	if date:
		credit.text = "%s    •    Day %d    /    %d of 6 scores"%[yard.INSTRUMENTS[current],date,6-yard.encores.count(0)]
		score.stream = load("res://audio/slide_%s.ogg"%TRACKS[current])
		action.text = "Replay    ·    R"
		action.disabled = false
		if sound or game.muted: play_music()
	else:
		credit.text = "Music    /    %s passengers    •    %s freight"%[ui.s.TOWNS[route.x],ui.s.TOWNS[route.y]]
		action.disabled = ui.s.district.pledge>=0
		action.text = "After donation" if action.disabled else "Plan music    ·    R"
	if running:
		action.disabled = false
		action.text = "Browse   ·   B"

func toggle_show():
	if not programme or game.projection!=self: return
	if not running:
		running = true
		show_plate(0)
		set_process(true)
		shutter()
	else:
		held = not held
		if score.stream and not game.muted: score.stream_paused = held
	programme.text = "Resume   ·   P" if held else "Pause   ·   P"

func duration() -> float:
	return 16. if score.stream else 8.

func shutter():
	# Close the lantern between plates. Leave the final picture lit.
	var left := duration()-elapsed if current<count-1 else CHANGE
	lamp.set_shader_parameter("iris",smoothstep(0.,CHANGE,minf(elapsed,left)))

func _process(delta: float):
	if not running or held or game.projection!=self: return
	elapsed += delta
	if elapsed>=duration():
		if current==count-1:
			turn(0,false)
			title.text += "    /    The end"
			return
		game.play_effect(preload("res://audio/clack.wav"))
		show_plate(current+1)
	shutter()

func play_music():
	if game.muted:
		action.text = "Unmute    ·    M"
		return
	action.text = "Replay    ·    R"
	score.play()

func music_action():
	if game.projection!=self or action.disabled: return
	if running:
		turn(0,false)
	elif score.stream:
		if game.muted: game.toggle_sound()
		play_music()
	else:
		var route: Vector2i = yard.LEGS[current]
		finish()
		ui.preview_route(3*route.x+route.y)

func light():
	game.evening = 1.-game.evening
	game.lighting()

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT: turn(-1)
			KEY_RIGHT: turn(1)
			KEY_SPACE:
				if running: toggle_show()
				else: turn(1)
			KEY_P: toggle_show()
			KEY_B:
				if running: turn(0,false)
			KEY_L: light()
			KEY_R:
				if not running and (not score.stream or not game.muted): music_action()
			KEY_M:
				game.toggle_sound()
				if running and score.stream:
					if game.muted: score.stop()
					else:
						score.play(elapsed)
						score.stream_paused = held
				elif score.stream:
					if game.muted:
						score.stop()
						action.text = "Unmute    ·    M"
					else: play_music()
			KEY_ESCAPE: finish()

func finish():
	if game.projection!=self: return
	score.stop()
	game.projection = null
	game.camera.make_current()
	lens.queue_free()
	sheet.hide()
	sheet.queue_free()
	if cut: game.scenery.cutaway(true,game.platform_mode)
	game.evening = before
	game.lighting()
	ui.controls.show()
	hide()
	queue_free()
	ui.open(prior)
