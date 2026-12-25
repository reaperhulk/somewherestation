extends Control

const PAINT := [Color("993923"),Color("175146"),Color("374569")]
const INK := Color("222f32")
const CREAM := Color("fff1cf")
var ui
var c
var yard
var at: Array
var buttons := []
var status: Label
var schedule: Label
var drive: Button
var hint: Button

func setup(desk):
	name = "WinterBoard"
	ui = desk
	c = ui.s.council
	yard = c.winter
	ui.heading("Winter freight    /    "+yard.TARGETS[yard.job])
	var rule := "Sidings grow at two and five works."
	if yard.supplied.size()==2:
		var express: int = c.orders.corridor(c,yard.supplied[0],yard.supplied[1])
		rule = c.NAMES[express]+" swaps the first two on each siding."
	ui.copy("Match every wagon to its row. Locals send the left wagon to the back. Through trains swap the left wagons. "+rule)
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	for j in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for k in 3:
			var line := j*3+k
			var action := "Front to back" if line<3 else ("Swap first two" if yard.width(line)==2 else "Swap first")
			var b = ui.button(row,"%d    %s\n%s"%[line+1,c.NAMES[line],action],key.bind(KEY_1+line),ui.GREEN if line<3 else ui.INK)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			buttons.append(b)
	schedule = ui.label(ui.sheet,"",16,ui.INK)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	hint = ui.button(tools,"H   Suggest",key.bind(KEY_H),ui.INK)
	ui.button(tools,"Z   Undo",key.bind(KEY_Z))
	ui.button(tools,"X   Clear",key.bind(KEY_X))
	drive = ui.button(tools,"",depart,ui.RED)
	drive.size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(tools,"Back",ui.open.bind("council"),ui.INK)
	refresh()

func depart():
	if yard.plan: ui.chapter.board.choose(ui,yard.plan.front())

func key(code: int):
	if code==KEY_Z:
		if yard.plan: yard.plan.pop_back()
	elif code==KEY_X: yard.plan.clear()
	elif code==KEY_H:
		if not hint.disabled: hint.text = "Try "+str(1+yard.suggest(at))
		return
	elif code in range(KEY_1,KEY_7) and not buttons[code-KEY_1].disabled:
		yard.plan.append(code-KEY_1)
	else: return
	ui.game.store_progress()
	refresh()

func refresh():
	at = yard.preview()
	var left: int = yard.distances[at]
	status.text = "Trains run    %d    •    Planned    %d    •    "%[yard.runs,yard.plan.size()]+("All sorted after this plan" if not left else "At least %d more after this plan"%left)
	for line in 6: buttons[line].disabled = yard.plan.size()>=18 or not yard.legal(at,line)
	hint.text = "H   Suggest"
	hint.disabled = not left or yard.plan.size()>=18
	drive.disabled = not yard.plan
	drive.text = "Drive "+c.NAMES[yard.plan.front()] if yard.plan else "Plan a train first"
	var numbers := []
	for line in yard.plan: numbers.append(str(line+1))
	schedule.text = "Plan with 1–6. Drive the first train to move wagons. Other routes leave them in place." if not numbers else "Next    "+ "   →   ".join(numbers)+"    •    Only the next train moves wagons"
	queue_redraw()

func _draw():
	var font := get_theme_default_font()
	for col in 2:
		var x := 196+col*334
		draw_string(ui.title_font,Vector2(x,19),["On the sidings","After your plan"][col],HORIZONTAL_ALIGNMENT_LEFT,310,18,INK)
		var state: Array = at if col else yard.tracks
		for town in 3:
			var y := 29+town*51
			if col==0:
				draw_string(ui.title_font,Vector2(0,y+17),c.NAMES[town],HORIZONTAL_ALIGNMENT_LEFT,188,17,PAINT[town])
				draw_string(font,Vector2(0,y+37),"Needs "+yard.LOADS[yard.job][town].to_lower(),HORIZONTAL_ALIGNMENT_LEFT,188,15,INK)
			draw_rect(Rect2(x,y+41,80*yard.sizes[town],3),INK)
			for k in yard.sizes[town]:
				var cargo: int = state[yard.offsets[town]+k]
				var p := Vector2(x+80*k,y)
				draw_rect(Rect2(p,Vector2(76,35)),PAINT[cargo])
				for axle in [14,62]: draw_circle(p+Vector2(axle,36),5,INK)
				draw_string(font,p+Vector2(0,22),yard.LOADS[yard.job][cargo],HORIZONTAL_ALIGNMENT_CENTER,76,14,CREAM)
				if cargo==town: draw_rect(Rect2(p+Vector2(3,28),Vector2(70,3)),Color("f2b742"))
