extends RefCounted

const Tray = preload("res://peach_tray.gd")
const Crate = preload("res://peach_crate.gd")
var cab
var game
var puzzle: Tray
var rack: Crate
var row := HBoxContainer.new()
var origin := []
var elapsed := 0.
var duration := 0.
var span := 0.
var direction := Vector3.ZERO
var done := false
var limit := 0.
var cue: Button

static func available(s) -> bool:
	if not s.rain.planted or s.rain.harvest or not s.register.entries: return false
	var trip: Dictionary = s.register.entries[0]
	return trip.day==s.day-1 and trip.pair==[2,2] and trip.train in ["local","bend"]

func begin(driver):
	cab = driver
	game = cab.game
	puzzle = Tray.new(game.service.rain.planted)
	puzzle.resume(game.service.rain.packing)
	rack = Crate.new()
	game.cars[3].add_child(rack)
	rack.build(puzzle)
	game.cars[3].lift_roof(true)
	limit = minf(cab.target-8.,cab.metres+14.)
	cab.buttons.hide()
	cab.scale_line.hide()
	if cab.dairy: cab.dairy.hide()
	cab.offset_top = -123
	cab.buttons.get_parent().add_child(row)
	row.add_theme_constant_override("separation",8)
	for j in 4: button(["←   Left","↑   Up","↓   Down","→   Right"][j],tip.bind(j))
	button("Z   Undo",undo)
	button("H   Hint",hint)
	cue = button("Esc   Engine",leave)
	game.engine_view()
	game.pitch = 1.50
	game.distance = 3.18
	game.yaw = 0.
	game.update_view()
	prompt()

func button(text: String, action: Callable) -> Button:
	var b: Button = game.desk.button(row,text,action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	return b

func prompt():
	cab.label.text = "Tilt the tray    /    Roll all three peaches onto the straw rings together."
	cab.report.text = "%d / 3    •    %d tilts"%[puzzle.count(),puzzle.history.size()]
	for j in 4:
		row.get_child(j).disabled = puzzle.slide(puzzle.fruit,Tray.STEP[j])==puzzle.fruit
	row.get_child(4).disabled = not puzzle.history

func hint():
	if done or duration: return
	cab.label.text = "Elena suggests    /    Tilt "+Tray.ARROWS[puzzle.hint()].to_lower()+". The peaches roll until something stops them."

func undo():
	if done or duration or not puzzle.history: return
	puzzle.fruit = puzzle.history.pop_back()
	rack.rest(puzzle.fruit)
	prompt()

func tip(key: int):
	if done or duration: return
	origin = puzzle.fruit
	if not puzzle.tilt(key): return
	direction = [Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT][key]
	span = 0.
	for i in 3:
		span = maxf(span,Crate.cell(origin[i]).distance_to(Crate.cell(puzzle.fruit[i])))
	duration = .19+.48*sqrt(span)
	elapsed = 0.
	for b in row.get_children(): b.disabled = b!=cue
	game.desk_sound(preload("res://audio/clack.wav"),.76)

func advance(delta: float):
	# Walk the boxcar out of the depot. Hold well clear of the braking zone.
	# A timed ice-cream delivery resumes at the same speed and location.
	if not cab.dairy:
		cab.speed = minf(move_toward(cab.speed,.69,delta*4.),sqrt(maxf(0.,2.*(limit-cab.metres))))
		cab.metres = minf(limit,cab.metres+cab.speed*delta)
	if not duration: return
	elapsed += delta
	var t := clampf(elapsed/duration,0.,1.)
	var incline := .092*smoothstep(0.,.24,t)*(1.-smoothstep(.76,1.,t))
	rack.roll(origin,puzzle.fruit,direction,span*t*t,incline)
	if t<1.: return
	duration = 0.
	rack.rest(puzzle.fruit)
	row.get_child(5).disabled = false
	prompt()
	if puzzle.count()<3:
		game.desk_sound(preload("res://audio/clack.wav"),1.27)
		return
	done = true
	for b in row.get_children(): b.visible = b==cue
	cue.text = "Return    Back to the engine"
	cab.label.text = "Packed for Mr. Bell    /    Look for the peaches on the bandstand."
	var s = game.service
	s.rain.packing = []
	s.rain.harvest = s.day-1
	s.register.entries[0].notes.append("Elena’s peaches    •    Three for the band at Silver Bend")
	game.desk_sound(game.CHECK_MARK)
	game.store_progress()

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key := [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT].find(event.keycode)
	if key>=0: tip(key)
	elif event.keycode==KEY_H: hint()
	elif event.keycode==KEY_Z: undo()
	elif event.keycode==KEY_ESCAPE or (done and event.keycode in [KEY_ENTER,KEY_KP_ENTER]): leave()

func leave():
	if cab.peaches!=self: return
	if not done:
		# Only completed tilts carry over. Leaving mid-roll cancels that move.
		var state: Array = origin if duration else puzzle.fruit
		game.service.rain.packing = state if state!=puzzle.START[puzzle.layout] else []
		game.store_progress()
	game.cars[3].lift_roof(false)
	rack.free()
	row.hide()
	row.queue_free()
	cab.peaches = null
	cab.buttons.show()
	cab.scale_line.show()
	if cab.dairy: cab.dairy.show()
	cab.offset_top = -222 if cab.dairy else -159
	cab.peach_button.visible = not done and cab.metres<cab.target-9.
	game.engine_view()
	if not cab.dairy: cab.set_lever(cab.Lever.POWER)
	cab.instruments()
	game.update_view()
