extends "res://winter_board.gd"

# The salesman's model yard is separate from the live railway. Each
# lesson uses the real stage exchange and two ordinary wagon moves.
const Map = preload("res://road_survey.gd")
const CREW := 6
const KEYS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_D]
var routes := []
var sponsor := -1
var index := 0
var action := -1
var preview := -1
var history := []
var heading: Label
var prize: Label
var confirm: Button
var undo: Button
var hint_button: Button

func begin(desk):
	name = "FreightSchool"
	ui = desk
	routes = Map.options(ui).keys()
	routes.sort()
	sponsor = Map.Flags.sponsor(ui.s)
	c = ui.s.council.get_script().new()
	c.built = [0,1,2,0,1,2,0,1,2]
	yard = c.winter
	yard.prepare(c)
	start_tags()
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Freight school    /    Try a stage road")
	var selector := HBoxContainer.new()
	ui.sheet.add_child(selector)
	ui.button(selector,"←    Previous",key.bind(KEY_LEFT),ui.INK)
	heading = ui.label(selector,"",19,ui.GREEN,true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(selector,"Next    →",key.bind(KEY_RIGHT),ui.INK)
	ui.copy("Match each wagon to its row in three moves. Use two trains and the stage crew once, in any order. The front is on the left.").custom_minimum_size.x = 856
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	for i in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for j in 3:
			var line := 3*i+j
			var label: String = "Rotate "+c.NAMES[line]
			if i: label = c.NAMES[yard.PAIRS[j][0]]+" + "+c.NAMES[yard.PAIRS[j][1]]
			var b = ui.button(row,str(line+1)+"   "+label,key.bind(KEY_1+line),ui.GREEN)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			buttons.append(b)
	buttons.append(ui.button(ui.sheet,"",key.bind(KEY_D),ui.RED))
	for i in buttons.size():
		buttons[i].mouse_entered.connect(show_move.bind(i))
		buttons[i].mouse_exited.connect(clear_move.bind(i))
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	prize = ui.label(ui.sheet,"",16,ui.INK)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	undo = ui.button(tools,"Z    Undo",key.bind(KEY_Z),ui.INK)
	hint_button = ui.button(tools,"H    Hint",key.bind(KEY_H))
	confirm = ui.button(tools,"Return    Sign and pin",key.bind(KEY_ENTER),ui.RED)
	confirm.size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(tools,"Esc    Map",key.bind(KEY_ESCAPE),ui.INK)
	select(maxi(0,routes.find(ui.s.council.plans.road_pin)))

func move(pos: Array,code: int) -> Array:
	if code==CREW: return yard.crew_order(0,action,pos)
	return yard.step(pos,code)

# Work backwards from a sorted yard. Require every step and make the
# stage exchange indispensable, even if the player tries three trains.
func lesson(id: int) -> Array:
	var town := id%3
	var p = c.plans
	p.stage_hub = town if id<3 else -1
	p.double_stage = (1<<(3-town-sponsor)) if id in range(3,6) else 0
	p.express_from = sponsor if id>=6 else -1
	p.express_to = town if id>=6 else -1
	var line := 5-town if id<3 else (sponsor if id<6 else town)
	p.driver_badges = 1<<line
	yard.job = town
	yard.fit_stage(c)
	action = yard.STAGE+line
	for n in 36:
		var pair := (n+id*7+sponsor*11)%36
		var path := [pair/6,pair%6]
		path.insert(id/3,CREW)
		var pos: Array = yard.goal
		for code in path:
			pos = move(pos,CREW) if code==CREW else yard.step(pos,code,true)
		if yard.distances[pos]>3 and not solve(pos,1,true): return pos
	return []

func solve(pos: Array,trains: int,crew: bool) -> Array:
	if pos==yard.goal: return []
	for code in 7:
		if (code==CREW and not crew) or (code!=CREW and not trains): continue
		var next := move(pos,code)
		if next==pos: continue
		if next==yard.goal: return [code]
		var tail := solve(next,trains-int(code!=CREW),crew and code!=CREW)
		if tail: return [code]+tail
	return []

func select(i: int):
	index = posmod(i,routes.size())
	var id: int = routes[index]
	yard.tracks = lesson(id)
	heading.text = "%d / %d    •    "%[index+1,routes.size()]+Map.goal(ui.s,id)
	prize.text = "Open this road for $6 and a free shunt on "+yard.TARGETS[yard.job]+". Only one road can be signed."
	buttons[CREW].text = "D    Stage crew    /    "+yard.stage_route(c,action)
	history.clear()
	following_id = -1
	refresh()

func show_move(i: int):
	if buttons[i].disabled: return
	preview = i
	queue_redraw()

func clear_move(i: int):
	if preview==i:
		preview = -1
		queue_redraw()

func highlighted(column: int,row: int,slot: int) -> bool:
	var i: int = yard.offsets[row]+slot
	return tags[0][i]!=tags[1][i] and (preview>=0 or not history.is_empty())

func _draw():
	if preview<0 and history:
		super._draw()
		return
	# Preview a prospective move without touching history or spending it.
	var actual := at
	var labels := tags
	var before := prior_rows
	var left := left_title
	var right := right_title
	prior_rows = actual
	left_title = "Your wagons"
	if preview>=0:
		at = move(actual,preview)
		tags = [labels[1],move(labels[1],preview)]
		right_title = "Preview    /    "+("Stage crew" if preview==CREW else "Train "+str(preview+1))
	else:
		at = yard.goal
		var order := []
		for town in 3:
			for i in actual.size():
				if actual[i]==town: order.append(labels[1][i])
		tags = [labels[1],order]
		right_title = "Goal    /    Match the loads"
	super._draw()
	at = actual
	tags = labels
	prior_rows = before
	left_title = left
	right_title = right

func refresh():
	preview = -1
	at = yard.tracks
	tags = [yard.ids,yard.ids]
	prior_rows = []
	for code in history:
		prior_rows = at
		tags[0] = tags[1]
		tags[1] = move(tags[1],code)
		at = move(at,code)
	var crew := CREW not in history
	var trains := 2-history.size()+int(not crew)
	var won: bool = at==yard.goal
	left_title = "Before the last move" if history else "Practice yard"
	right_title = "Sorted" if won else "Your wagons"
	for i in 7:
		buttons[i].disabled = won or (not crew if i==CREW else not trains) or move(at,i)==at
	undo.disabled = history.is_empty()
	confirm.disabled = not won
	hint_button.disabled = won
	status.text = "%d trains left    •    "%trains+("Crew ready" if crew else "Crew used")+"    /    1–3 rotate the front wagon. 4–6 swap the fronts."
	if won: status.text = "All nine wagons sorted    •    Pin this road to sign the agreement."
	elif not solve(at,trains,crew): status.text = "You need another move. Undo with Z to try a different order."
	queue_redraw()

func key(code: int):
	if ui.page!="freight_school": return
	match code:
		KEY_LEFT: select(index-1)
		KEY_RIGHT: select(index+1)
		KEY_ESCAPE: ui.open("road_survey")
		KEY_F: follow_tag()
		KEY_Z:
			if history:
				history.pop_back()
				refresh()
		KEY_H:
			var crew := CREW not in history
			var path := solve(at,2-history.size()+int(not crew),crew)
			if path:
				show_move(path[0])
				status.text = "Try    "+buttons[path[0]].text
		KEY_ENTER,KEY_KP_ENTER:
			if confirm.disabled: return
			ui.s.council.plans.trained_road = routes[index]
			Map.pin(ui,index)
		_:
			var i := KEYS.find(code)
			if i<0 or buttons[i].disabled: return
			history.append(i)
			refresh()
			ui.game.play_effect(preload("res://audio/punch.wav") if at==yard.goal else preload("res://audio/clack.wav"))
