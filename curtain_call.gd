extends PanelContainer

const KEYS := [KEY_1,KEY_2,KEY_3,KEY_Q,KEY_E]
var game
var company
var act: int
var players: Array
var stage
var buttons := []
var clues := []
var raise: Button
var hint: Button
var caption: Label
var done := false
var clock := 0.
var previous_near: float

func row(parent):
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation",12)
	parent.add_child(h)
	return h

func start(g,index: int):
	game = g
	act = index
	company = g.service.council.troupe
	players = (company.cast if act==company.shows.size() else company.shows[act]).duplicate()
	var ui = game.desk
	ui.close()
	ui.controls.hide()
	ui.page = "curtain"
	game.reset_view()
	game.scenery.hide()
	game.bend_stop.lift.hide()
	game.focus = Vector3(0,2.59,-12.36)
	game.distance = 4.1
	game.pitch = .18
	game.yaw = 0.
	# The board edge and telegraph line cross this locked sightline.
	previous_near = game.camera.near
	game.camera.near = game.distance-1.1
	game.update_view()
	game.frame_shadows()
	ui.add_child(self)
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 18
	offset_right = -18
	offset_top = -214
	offset_bottom = -16
	add_theme_stylebox_override("panel",ui.box("142425f5",12,12))
	var v := VBoxContainer.new()
	add_child(v)
	var top = row(v)
	ui.label(top,company.TITLES[act],22,ui.HONEY,true)
	caption = ui.label(top,"",17)
	var rules = row(v)
	for text in company.CLUES[act]: clues.append(ui.label(rules,text,17))
	var cast_row = row(v)
	for i in 5:
		var button = ui.button(cast_row,"",move.bind(i))
		button.custom_minimum_size.x = 240 if i<3 else 106
		buttons.append(button)
	cast_row.move_child(buttons[3],1)
	cast_row.move_child(buttons[4],3)
	buttons[3].text = "Q   Swap"
	buttons[4].text = "E   Swap"
	var actions = row(v)
	hint = ui.button(actions,"H   Suggest a move",suggest)
	raise = ui.button(actions,"Enter   Raise curtain",perform,ui.RED)
	ui.button(actions,"Esc   Return",leave)
	for b in find_children("*","Button",true,false): b.focus_mode = Control.FOCUS_NONE
	refresh_cast()

func refresh_cast():
	if stage:
		stage.hide()
		stage.queue_free()
	stage = preload("res://footlights.gd").new()
	game.add_child(stage)
	stage.build(players)
	var checks: Array = company.checks(act,players)
	var c = game.service.council
	for i in 3:
		var id: int = players[i]
		buttons[i].text = "%d   %s   /   %s\n%s"%[i+1,company.PEOPLE[id],"Dark" if id%2 else "Pale",c.NAMES[id/2]]
		buttons[i].tooltip_text = "Change to "+company.PEOPLE[id^1]
		clues[i].text = ("✓   " if checks[i] else "○   ")+company.CLUES[act][i]
		clues[i].add_theme_color_override("font_color",Color("a9e8b4" if checks[i] else "ffe2bb"))
	raise.disabled = false in checks
	hint.disabled = not raise.disabled
	caption.text = "Change a player or swap places.    Middle plays the lead."
	if c.built.size()<9: caption.text += "    +2 "+c.GOODS[players[1]/2]+" per tour."

func move(i: int):
	if done: return
	players = company.change(players,i)
	if act==company.shows.size():
		company.cast = players.duplicate()
		game.store_progress()
	refresh_cast()

func suggest():
	if done or hint.disabled: return
	var i: int = company.hint(act,players)
	caption.text = "Try "+("changing "+company.PEOPLE[players[i]]+" to "+company.PEOPLE[players[i]^1] if i<3 else "swapping the "+("left pair" if i==3 else "right pair"))+"."

func perform():
	if done or not company.perform(game.service.council,act,players): return
	done = true
	clock = 0.
	for b in buttons: b.disabled = true
	hint.hide()
	raise.hide()
	var lead: int = players[1]
	caption.text = company.PEOPLE[lead]+"    “"+company.LINES[act][lead/2]+"”"
	var music = game.porch_music
	music.begin(game,[music.WEST[2],music.LOCAL[0],music.BEND][lead/2])
	for i in 3: clues[i].hide()
	var c = game.service.council
	if c.built.size()<9:
		clues[0].show()
		clues[0].text = "Full tours now bring    "+c.quantities([4+company.bonus(0),4+company.bonus(1),4+company.bonus(2)])
	game.store_progress()

func _process(delta):
	clock += delta
	for i in 3:
		var lift := smoothstep(0.,.48,clock-i*.19) if done else 0.
		stage.pose(stage.actors[i],lift,.11*sin(clock*1.8+i*2),clock*7+i)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode in KEYS: move(KEYS.find(event.keycode))
	elif event.keycode==KEY_H: suggest()
	elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: perform()
	elif event.keycode==KEY_ESCAPE: leave()

func leave():
	if done: game.porch_music.silence()
	game.curtain_call = null
	game.camera.near = previous_near
	game.scenery.show()
	game.bend_stop.lift.show()
	stage.queue_free()
	game.desk.controls.show()
	game.desk.close()
	stage.hide()
	game.reset_view()
	game.update_view()
	game.frame_shadows()
	game.refresh()
	queue_free()
