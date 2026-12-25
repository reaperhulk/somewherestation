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
var shunt: Button
var yard_run: Button
var engine: Button
var inspect: Button
var drive: Button
var hint: Button
var crew: Button
var passengers: Button
var hold: Button
var actions := []
var prediction := {}

func setup(desk):
	name = "WinterBoard"
	ui = desk
	c = ui.s.council
	yard = c.winter
	yard.tariff(c.plans.partner)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Winter freight    /    "+yard.TARGETS[yard.job])
	var rule := "Sidings grow at two and five works."
	if yard.supplied.size()==2:
		var express: int = c.orders.corridor(c,yard.supplied[0],yard.supplied[1])
		rule = c.NAMES[express]+" swaps the first two on each siding."
	ui.copy("Match every wagon to its row. Locals send the left wagon to the back. Through trains swap the left wagons. "+rule)
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	var shared := HBoxContainer.new()
	ui.sheet.add_child(shared)
	passengers = ui.button(shared,"",ui.open.bind("excursions"),ui.INK)
	passengers.size_flags_horizontal = SIZE_EXPAND_FILL
	hold = ui.button(shared,"",key.bind(KEY_B),ui.GREEN)
	hold.tooltip_text = "Change the last planned train. Leave groups waiting so they can share a later ride."
	crew = ui.button(shared,"C    Crew 3×",key.bind(KEY_C),ui.RED)
	crew.custom_minimum_size.x = 138
	crew.tooltip_text = "Run a complete plan. Esc stops after this trip. Drive yourself to earn free shunts."
	for j in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for k in 3:
			var line := j*3+k
			var action := "Front to back" if line<3 else ("Swap first two" if yard.width(line)==2 else "Swap first")
			if line==c.plans.partner: action = "Free shunt"
			var b = ui.button(row,"%d    %s\n%s"%[line+1,c.NAMES[line],action],key.bind(KEY_1+line),ui.GREEN if line<3 else ui.INK)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			actions.append(action)
			buttons.append(b)
	schedule = ui.label(ui.sheet,"",16,ui.INK)
	var moves := HBoxContainer.new()
	ui.sheet.add_child(moves)
	engine = ui.button(moves,"W    Switch engine",key.bind(KEY_W),ui.INK)
	shunt = ui.button(moves,"",use_credit,ui.GREEN)
	shunt.size_flags_horizontal = SIZE_EXPAND_FILL
	yard_run = ui.button(moves,"",key.bind(KEY_J),ui.RED)
	yard_run.tooltip_text = "Run the plan at 3×. Shunt partner locals when nobody boards. Keep earned shunts. Esc stops after this trip."
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	hint = ui.button(tools,"H   Suggest",key.bind(KEY_H),ui.INK)
	ui.button(tools,"Z   Undo",key.bind(KEY_Z))
	ui.button(tools,"X   Clear",key.bind(KEY_X))
	inspect = ui.button(tools,"See load",show_load,ui.INK)
	drive = ui.button(tools,"",depart,ui.RED)
	drive.size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(tools,"Back",ui.open.bind("council"),ui.INK)
	refresh()

func use_credit():
	if not yard.shunt(c): return
	ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("winter")

func show_load():
	if inspect.disabled: return
	ui.close()
	var g = ui.game
	g.platform_view(1)
	g.focus = Vector3(3.69,.765,5.58)
	g.distance = 3.12
	g.pitch = .37
	g.yaw = PI-.175
	g.update_view()

func depart():
	if yard.plan: ui.chapter.board.choose(ui,yard.plan.front())

func key(code: int):
	if code==KEY_W:
		if engine.visible and not engine.disabled: ui.open("switch_engine")
		return
	if code==KEY_J:
		if yard_run.visible: c.dispatcher.start(ui,true,true)
		return
	if code==KEY_C:
		if not crew.disabled: c.dispatcher.start(ui,true)
		return
	if code==KEY_S:
		use_credit()
		return
	if code==KEY_B:
		if not hold.visible or hold.disabled: return
		yard.held ^= 1<<(yard.plan.size()-1)
	elif code==KEY_Z:
		if yard.plan: yard.plan.pop_back()
		yard.held &= (1<<yard.plan.size())-1
	elif code==KEY_X:
		yard.plan.clear()
		yard.held = 0
	elif code==KEY_H:
		if hint.disabled: return
		var line: int = yard.suggest(at)
		var suffix := ""
		if prediction and prediction.left:
			var result: Array = yard.shared_hint(c,at,prediction.pos,{})
			line = result[2]
			if result[3]: suffix = " + B"
			var extra: int = result[0]+prediction.trains-c.outings.target
			schedule.text = "Shortest freight plan    •    "+("Gold ticket possible" if not extra else "%d over gold"%extra)+"    •    %d passenger trains left after delivery"%result[1]
		elif yard.siding>=0:
			line = yard.economical(at)
			var price: int = yard.prices[at]
			schedule.text = "Use S on "+c.NAMES[yard.siding]+" locals    •    %d moves in %d trains from here    •    Excludes earned shunts"%[price%yard.TRAIN,price/yard.TRAIN]
		hint.text = "Try "+str(1+line)+suffix
		return
	elif code in range(KEY_1,KEY_7) and not buttons[code-KEY_1].disabled:
		yard.plan.append(code-KEY_1)
	else: return
	ui.game.store_progress()
	refresh()

func seating():
	var o = c.outings
	prediction = o.forecast(c,yard.plan,yard.held)
	hold.visible = o.host>=0
	hold.disabled = not yard.plan
	hold.text = "B   Allow riders" if yard.plan and yard.held&(1<<(yard.plan.size()-1)) else "B   Freight only"
	if not prediction:
		passengers.text = "Add spring passengers    •    Share these trains with an outing"
	else:
		var pace := "Gold possible" if not prediction.extra else "%d over gold"%prediction.extra
		if not prediction.left and not prediction.extra: pace = "Gold ticket"
		passengers.text = "%s   •   %d/9 arrive   •   %d rides left   •   %s"%[o.EVENTS[o.host],prediction.arrived,prediction.left,pace]
	for line in 6:
		var b: Button = buttons[line]
		var action: String = actions[line]
		var tip := ""
		if prediction and prediction.left and at!=yard.goal:
			var seats: Array = o.riders(c,prediction.pos,line)
			if seats:
				if line==yard.siding: action = "Drive"
				action += "  •  %d aboard"%seats.size()
				tip = o.names(prediction.pos,seats)
				var next: Array = o.step(prediction.pos,seats)
				if o.distance(c,next)>=prediction.left: tip += "    •    Adds a train to the outing"
			else: action += "  •  Freight only"
		b.text = "%d    %s\n%s"%[line+1,c.NAMES[line],action]
		b.tooltip_text = tip

func refresh():
	at = yard.preview()
	seating()
	crew.disabled = at!=yard.goal
	var left: int = yard.distances[at]
	status.text = "Trains run    %d    •    Planned    %d    •    "%[yard.runs,yard.plan.size()]+("Sorted    •    Crew can run the plan. Esc stops after one trip." if not left else "At least %d more after this plan"%left)
	if yard.siding>=0 and left and not (prediction and prediction.left):
		status.text = "Run    %d    •    Planned    %d    •    Left    %d moves min.    /    %d trains with %s"%[yard.runs,yard.plan.size(),left,yard.prices[at]/yard.TRAIN,c.NAMES[yard.siding]]
	for line in 6: buttons[line].disabled = yard.plan.size()>=18 or not yard.legal(at,line)
	hint.text = "H   Suggest"
	hint.disabled = not left or yard.plan.size()>=18
	var free: Array = yard.switches(c) if not crew.disabled else []
	shunt.tooltip_text = ""
	engine.visible = not yard.plan and (not yard.engine_used or yard.credit)
	engine.disabled = true
	for town in 3:
		for slot in range(1,yard.sizes[town]):
			if yard.pull_preview(c,town,slot): engine.disabled = false
	engine.tooltip_text = "Pull one wagon to the front before planning. "+c.NAMES[yard.engine_home(c.built)]+" lends its engine once per job."
	shunt.visible = yard.credit or yard.siding>=0
	shunt.disabled = not yard.can_shunt(c)
	shunt.text = "S    Shunt at "+c.NAMES[yard.plan.front()]+"    •    Free, no departure" if yard.can_shunt(c) else "Free shunt saved    •    Use when a local is first in your plan"
	if yard.siding>=0:
		var town: String = c.NAMES[yard.siding]
		if yard.plan and yard.plan.front()==yard.siding:
			shunt.text = "S    Shunt at "+town+("    •    Keep credit" if yard.credit else "    •    No riders")
		elif not yard.credit:
			shunt.text = "Plan "+town+" first for a free shunt    •    S skips the train and its riders"
	if not shunt.disabled and prediction and not (yard.held&1):
		var seats: Array = c.outings.riders(c,c.outings.at,yard.plan.front())
		if seats:
			var skipped: Dictionary = c.outings.forecast(c,yard.plan,yard.held|1)
			var pace := "Gold possible" if not skipped.extra else "%d over gold"%skipped.extra
			shunt.text = "S    Free shunt    •    Leave %d waiting    •    %d rides left    •    %s"%[seats.size(),skipped.left,pace]
			shunt.tooltip_text = "Waiting    /    "+c.outings.names(c.outings.at,seats)
			if not free and yard.credit and yard.plan.front()==yard.siding: shunt.text += "    •    Keep credit"
	inspect.disabled = not yard.plan or ui.s.manifest!=[-1,-1]
	drive.disabled = not yard.plan
	drive.text = "Drive "+c.NAMES[yard.plan.front()] if yard.plan else "Plan a train first"
	drive.tooltip_text = yard.waybill(c)
	yard_run.visible = not free.is_empty()
	if yard_run.visible:
		var runs: int = yard.plan.size()-free.size()
		yard_run.text = "J   %d %s + %d %s"%[runs,"train" if runs==1 else "trains",free.size(),"shunt" if free.size()==1 else "shunts"]
		if shunt.disabled: shunt.visible = false
	var numbers := []
	for i in yard.plan.size(): numbers.append(str(yard.plan[i]+1)+("★" if i in free else "")+("F" if yard.held&(1<<i) else ""))
	schedule.text = "Plan with 1–6. Drive the first train to move wagons. Other routes leave them in place."
	if not numbers and engine.visible:
		if not yard.engine_used: schedule.text = "W    "+c.NAMES[yard.engine_home(c.built)]+" offers one free pull this job. Use before planning with 1–6."
		else: schedule.text = "W    Spend your gold shunt to pull a wagon in any town with three works."
		if engine.disabled: schedule.text = "No useful pull here. Plan a train with 1–6 and check the engine again after delivery."
	if numbers:
		schedule.text = "Next    "+" → ".join(numbers)
		if (free or prediction) and numbers.size()>10:
			schedule.text = "Next    "+" → ".join(numbers.slice(0,4))+" … "+" → ".join(numbers.slice(-4))
		if free:
			schedule.text += "    •    J shunts ★    /    C drives all"+("    /    F holds riders" if yard.held else "")
		elif prediction:
			schedule.text += "    •    B changes the last train. F = freight only."
		elif numbers.size()<=10 and not yard.credit and yard.plan.front()>=3:
			if c.winter_crew(yard.plan.front()):
				schedule.text += "    •    Shared crew    /    Gold at the second stop earns a free shunt"
			else: schedule.text += "    •    Two gold stops on a through train earn a free shunt"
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
