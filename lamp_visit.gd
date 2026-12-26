extends "res://site_work.gd"

const MESSAGES := [
	["Marta here. The forge still has a fire. Send anyone who needs to get warm.",
	"Inés answering. We’ve put the last of the windfalls on the stove. How many cups?",
	"Bell at the theatre. We can hear you through the rain. The house is full tonight."],
	["Found the two men on the grade. Both safe. One wants to know who took his lunch.",
	"The water is down below the footbridge. We met the relief train with dry stockings.",
	"We hung a white sheet across the stage door. From the crossing it shines like a sail."],
	["There’s a little daylight on the anvil now. Come see what we made from the old wire.",
	"First light in the orchard. We’ve kept the stove going. Your cup is still on the shelf.",
	"The children have been counting your lights. Even the little one made it to morning."]
]
var title: Label
var reply: Label
var replay: Button
var previous_light: bool

func begin(g,i: int):
	game = g
	previous_light = game.sunset
	var ui = game.desk
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.sunset = true
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",8)
	title = ui.label(stack,"",19,ui.HONEY,true)
	reply = ui.label(stack,"",17,ui.CREAM)
	var row := HBoxContainer.new()
	stack.add_child(row)
	ui.button(row,"←    Previous",step.bind(-1))
	ui.button(row,"Next    →",step.bind(1))
	replay = ui.button(row,"R    Replay this train",leave.bind(true),ui.RED)
	ui.button(row,"Esc    Midnight wire",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_bottom = -18
	offset_top = -163
	index = i
	step(0)

func step(delta: int):
	var c = game.service.council
	var m = c.midnight
	index = posmod(index+delta,m.visits.size())
	var town: int = m.visits[index]
	var watch := index/3
	var keys: String = m.TOOLS[m.equipment(c.built,watch)] if watch else "Single keys"
	var award := "Gold    •    +$1 on smooth stops" if m.gold&(1<<index) else "Lit    •    Replay for gold"
	title.text = "Lamp %d of %d    /    "%[index+1,m.visits.size()]+c.NAMES[town]+"    /    "+m.WATCH[watch]+"    •    "+keys+"    /    "+award
	reply.text = "“"+MESSAGES[watch][town]+"”"
	replay.disabled = not m.available(c) or bool(game.service.done&3)
	game.focus = game.wire_lamps.centre(index)+Vector3.DOWN*.04
	game.yaw = .23
	game.pitch = .09
	game.distance = .69
	game.update_view()

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed: return
	match event.keycode:
		KEY_LEFT: step(-1)
		KEY_RIGHT: step(1)
		KEY_R: leave(true)
		KEY_ESCAPE: leave(false)
		_:
			var n: int = event.keycode-KEY_1
			if n in range(game.service.council.midnight.visits.size()): step(n-index)

func leave(keep: bool):
	if game.site_work!=self or (keep and replay.disabled): return
	game.site_work = null
	hide()
	queue_free()
	game.desk.controls.show()
	game.sunset = previous_light
	game.reset_view()
	game.update_view()
	game.desk.open("midnight_wire")
	if keep:
		var m = game.service.council.midnight
		m.start(game.desk,m.visits[index],index)
