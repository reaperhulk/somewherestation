extends HBoxContainer

# Either keep the teacher's full load or coast four yards to trade.
# The choice becomes permanent only when the player brakes on gold.
const TRADE := 3
const DISTANCE := 4.
const LABELS := ["5 iron","5 food","5 hands","1 iron, 1 food, 1 hand"]
var town := -1
var coast := 0.
var crate: Label
var cue: Label
var meter: ProgressBar

static func contents(kind: int) -> Array:
	if kind==TRADE: return [1,1,1]
	var stock := [0,0,0]
	if kind in range(3): stock[kind] = 5
	return stock

static func offer(cab):
	var s = cab.game.service
	if cab.first_load or cab.line or cab.automatic or cab.pennants or cab.guided or cab.flags.calls: return
	if s.celebrated or s.council.home>=0 or s.cab_ticket<0 or s.first_load>=0: return
	var box = new()
	cab.first_load = box
	box.town = s.cab_teacher()
	var ui = cab.game.desk
	var stack = cab.buttons.get_parent()
	stack.add_child(box)
	stack.move_child(box,0)
	cab.offset_top -= 40
	box.add_theme_constant_override("separation",16)
	box.crate = ui.label(box,"",17,ui.HONEY,true)
	box.meter = ProgressBar.new()
	box.meter.show_percentage = false
	box.meter.max_value = DISTANCE
	box.meter.step = .01
	box.meter.custom_minimum_size = Vector2(120,10)
	box.meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.meter.add_theme_stylebox_override("background",ui.box("3a5756",5,0))
	box.meter.add_theme_stylebox_override("fill",ui.box(ui.HONEY,5,0))
	box.add_child(box.meter)
	box.cue = ui.label(box,"",16,ui.CREAM)
	box.refresh(cab)

func choice() -> int:
	return TRADE if coast>=DISTANCE else town

func refresh(cab):
	var s = cab.game.service
	var use: String = s.council.WORKS[town][0] if choice()!=TRADE else "Any first work"
	crate.text = s.CabSchool.PEOPLE[town]+"    •    "+LABELS[choice()]+"    /    "+use
	meter.value = coast
	if choice()==TRADE:
		cue.text = "Traded    •    Brake on gold to keep all three supplies"
	else:
		cue.text = "Brake on gold to keep    /    → Coast %.1f yd for one of each"%maxf(.1,DISTANCE-coast)

func sample(cab,travel: float):
	if cab.lever!=cab.Lever.COAST or coast>=DISTANCE or travel<=0.: return
	coast = minf(DISTANCE,coast+travel)
	refresh(cab)
	if coast>=DISTANCE: cab.game.desk_sound(preload("res://audio/clack.wav"))

func deliver(s) -> String:
	s.first_load = choice()
	var note: String = "Saved for your railway    •    "+LABELS[s.first_load]
	s.register.entries.front().notes.append(note)
	return note
