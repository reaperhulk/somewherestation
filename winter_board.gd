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
var credit_run: Button
var engine: Button
var inspect: Button
var timetable: Button
var workshop: Button
var drive: Button
var hint: Button
var crew: Button
var passengers: Button
var joint: Button
var hold: Button
var actions := []
var prediction := {}
var gesture
var prior_rows := []
var left_title := "On the sidings"
var right_title := "After your plan"

# Tag the nine wagons once per visit. These numbers describe a preview
# only and never substitute for a switch-engine slot or a service key.
var tags := []
var following_id := -1
var hovered_id := -1

func start_tags():
	tags = [yard.ids,yard.ids]
	mouse_exited.connect(func(): hover_tag(-1))

func follow_tag():
	if not tags: return
	hovered_id = -1
	following_id = (following_id+2)%10-1
	queue_redraw()

func hover_tag(id: int):
	if hovered_id!=id:
		hovered_id = id
		queue_redraw()

func tag_at(p: Vector2) -> int:
	if not tags: return -1
	var col := int(p.x>=530)
	var x := p.x-196-334*col
	var y := p.y-29
	var row := floori(y/51)
	var slot := floori(x/80)
	if row not in range(3) or slot not in range(yard.sizes[row]): return -1
	if x-slot*80>76 or y-row*51>44: return -1
	return tags[col][yard.offsets[row]+slot]

func tag_input(event) -> bool:
	if not tags: return false
	if event is InputEventMouseMotion:
		hover_tag(-1 if event.button_mask else tag_at(event.position))
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		hover_tag(-1)
		if Rect2(0,0,181,25).has_point(event.position):
			follow_tag()
			accept_event()
			return true
	return false

func tag_label(column: Array,id: int) -> String:
	var slot := column.find(id)
	var row: int = yard.goal[slot]
	return "%s    •    %d of %d"%[c.NAMES[row],slot-yard.offsets[row]+1,yard.sizes[row]]

func badge(font: Font,p: Vector2,id: int,selected: bool):
	var paper := Color("ffd272") if selected else CREAM
	if selected: draw_rect(Rect2(p-Vector2(2,2),Vector2(80,38)),paper,false,3)
	draw_rect(Rect2(p+Vector2(28,30),Vector2(20,16)),INK)
	draw_rect(Rect2(p+Vector2(30,31),Vector2(16,14)),paper)
	draw_string(font,p+Vector2(30,43),str(id+1),HORIZONTAL_ALIGNMENT_CENTER,16,13,INK)

func cancel_drag():
	if gesture and gesture.source>=0: gesture.reset(self)

func _gui_input(event):
	if tag_input(event): return
	if gesture: gesture.input(self,event)

func setup(desk):
	name = "WinterBoard"
	gesture = preload("res://yard_drag.gd").new()
	mouse_exited.connect(func():
		if gesture.source<0 and gesture.hover>=0:
			gesture.hover = -1
			mouse_default_cursor_shape = CURSOR_ARROW
			queue_redraw())
	desk.get_window().focus_exited.connect(cancel_drag)
	ui = desk
	c = ui.s.council
	yard = c.winter
	start_tags()
	yard.tariff(c.plans.partner)
	ui.sheet.add_theme_constant_override("separation",5)
	var heading: String = "Winter freight    /    "+yard.TARGETS[yard.job]
	if yard.snow>=0:
		heading = "Snow rescue    /    "+yard.TARGETS[yard.job] if not yard.supplied else heading+"    •    "+c.NAMES[yard.snow]+" crew"
	ui.heading(heading)
	var rule := "Sidings grow at two and five works."
	if yard.supplied.size()==2:
		var express: int = c.orders.corridor(c,yard.supplied[0],yard.supplied[1])
		rule = c.NAMES[express]+" swaps the first two on each siding."
	ui.copy("Match each wagon to its row. Drag a lead wagon on the right to another row to swap, or to its own rear to rotate. "+rule)
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	var shared := HBoxContainer.new()
	ui.sheet.add_child(shared)
	passengers = ui.button(shared,"",ui.open.bind("excursions"),ui.INK)
	passengers.size_flags_horizontal = SIZE_EXPAND_FILL
	joint = ui.button(shared,"T    Postcards",key.bind(KEY_T),ui.GREEN)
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
	credit_run = ui.button(moves,"",key.bind(KEY_K),ui.RED)
	credit_run.tooltip_text = "Use saved and earned credits to shunt empty locals. Includes partner moves. Esc stops after this train."
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	hint = ui.button(tools,"H   Suggest",key.bind(KEY_H),ui.INK)
	ui.button(tools,"Z   Undo",key.bind(KEY_Z))
	ui.button(tools,"X   Clear",key.bind(KEY_X))
	timetable = ui.button(tools,"A   All crews",key.bind(KEY_A),ui.GREEN)
	inspect = ui.button(tools,"See load",show_load,ui.INK)
	workshop = ui.button(tools,"R    "+c.WORKS[c.built[0]][0]+"    /    "+c.first.WINTER[c.built[0]],key.bind(KEY_R),ui.GREEN)
	if yard.pact_partner>=0: workshop.text = "R    Workshop or pact"
	if yard.store_slots: workshop.text = "R    Workshop + store"
	if yard.stage_swaps: workshop.text = "R    Workshop + stage"
	if yard.builders: workshop.text = "R    Workshop + builders"
	if yard.teamsters>=0: workshop.text = "R    Workshop + teamsters"
	if yard.bay: workshop.text = "R    Workshop + partner bay"
	if yard.relay: workshop.text = "R    Workshop + all nine"
	elif yard.reunion: workshop.text = "R    Workshop + reunion"
	if yard.sister_slots:
		workshop.text = "R    Workshop + sister towns"
		workshop.tooltip_text = "X    "+yard.sister_route(c)
		if yard.sister_slots.size()==6: workshop.tooltip_text += "\nC    "+yard.sister_route(c,yard.SIX)
	workshop.add_theme_font_size_override("font_size",16)
	workshop.size_flags_horizontal = SIZE_EXPAND_FILL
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
	gesture.reset(self)
	if code==KEY_T:
		if joint.visible: ui.open("winter_post")
		return
	if code==KEY_A:
		if not yard.plan: ui.open("yard_timetable")
		return
	if code==KEY_R:
		if workshop.visible: ui.open("winter_workshop")
		return
	if code==KEY_W:
		if engine.visible and not engine.disabled: ui.open("switch_engine")
		return
	if code==KEY_K:
		if credit_run.visible: c.dispatcher.start(ui,c.dispatcher.Duty.FREIGHT,true,-1,true)
		return
	if code==KEY_J:
		if yard_run.visible: c.dispatcher.start(ui,c.dispatcher.Duty.FREIGHT,true)
		return
	if code==KEY_C:
		if not crew.disabled: c.dispatcher.start(ui,c.dispatcher.Duty.FREIGHT)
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
			if prediction.get("with_cards",0)<0:
				schedule.text = "Postcard missed. Undo a train or change requests with T on an empty plan."
				hint.text = "H   Review"
				return
			var result: Array = yard.shared_hint(c,at,prediction.pos,{},prediction.get("requests",0))
			line = result[2]
			if result[3]: suffix = " + B"
			var extra: int = result[0]+prediction.trains-c.outings.target
			schedule.text = ("With cards" if c.outings.cards.wanted else "Shortest freight plan")+"    •    "+("Gold ticket possible" if not extra else "%d over gold"%extra)+"    •    %d passenger trains left after delivery"%result[1]
		elif yard.siding>=0:
			line = yard.economical(at)
			var price: int = yard.prices[at]
			schedule.text = "Use S on "+c.NAMES[yard.siding]+" locals    •    %d moves in %d trains from here    •    Excludes earned shunts"%[price%yard.TRAIN,price/yard.TRAIN]
		gesture.indicated = line
		queue_redraw()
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
	joint.visible = o.host>=0 and not yard.plan
	hold.visible = o.host>=0 and not joint.visible
	hold.disabled = not yard.plan
	hold.text = "B   Allow riders" if yard.plan and yard.held&(1<<(yard.plan.size()-1)) else "B   Freight only"
	if not prediction:
		passengers.text = "Add spring passengers    •    Share these trains with an outing"
	else:
		var pace := "Gold possible" if not prediction.extra else "%d over gold"%prediction.extra
		if not prediction.left and not prediction.extra: pace = "Gold ticket"
		var left: int = prediction.left
		var title: String = o.EVENTS[o.host]
		if o.cards.wanted:
			title = "Postcards"
			if prediction.with_cards<0: pace = "Card missed"
			else:
				left = prediction.with_cards
				var extra: int = prediction.trains+left-o.target
				pace = "Gold possible" if not extra else "%d over gold"%extra
		passengers.text = "%s   •   %d/9 arrive   •   %d rides left   •   %s"%[title,prediction.arrived,left,pace]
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
	tags[1] = tags[0]
	for line in yard.plan: tags[1] = yard.step(tags[1],line)
	seating()
	crew.disabled = at!=yard.goal
	var left: int = yard.distances[at]
	status.text = "Trains run    %d    •    Planned    %d    •    "%[yard.runs,yard.plan.size()]+("Sorted    •    Crew can run the plan. Esc stops after one trip." if not left else "%d more by ordinary service"%left)
	if yard.siding>=0 and left and not (prediction and prediction.left):
		status.text = "Run    %d    •    Planned    %d    •    Left    %d moves min.    /    %d trains with %s"%[yard.runs,yard.plan.size(),left,yard.prices[at]/yard.TRAIN,c.NAMES[yard.siding]]
	for line in 6: buttons[line].disabled = yard.plan.size()>=18 or not yard.legal(at,line)
	hint.text = "H   Suggest"
	hint.disabled = not left or yard.plan.size()>=18
	var free: Array = yard.switches(c) if not crew.disabled else []
	shunt.tooltip_text = ""
	engine.visible = not yard.plan and (yard.free_pulls(c) or yard.credit)
	engine.tooltip_text = "Pull one wagon to the front before planning. "+c.NAMES[yard.engine_home(c.built)]+" lends its engine once per job."
	if yard.shared_stops(): engine.tooltip_text = "One free pull per delivery. Choose "+yard.engine_names(c)+"."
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
	timetable.visible = not yard.plan
	inspect.visible = not timetable.visible
	inspect.disabled = not yard.plan or ui.s.manifest!=[-1,-1]
	workshop.visible = not yard.plan and not yard.workshop_used
	drive.visible = not workshop.visible
	drive.disabled = not yard.plan
	drive.text = "Drive "+c.NAMES[yard.plan.front()] if yard.plan else "Plan a train first"
	drive.tooltip_text = yard.waybill(c)
	yard_run.visible = not free.is_empty()
	if yard_run.visible:
		var runs: int = yard.plan.size()-free.size()
		yard_run.text = "J   %d %s + %d %s"%[runs,"train" if runs==1 else "trains",free.size(),"shunt" if free.size()==1 else "shunts"]
		if shunt.disabled: shunt.visible = false
	var paid: Array = yard.switches(c,true) if not crew.disabled else []
	credit_run.visible = paid.size()>free.size()
	if credit_run.visible:
		var cost: int = paid.size()-free.size()
		var runs: int = yard.plan.size()-paid.size()
		credit_run.text = "K   Spend %d credit%s   •   %d train%s"%[cost,"" if cost==1 else "s",runs,"" if runs==1 else "s"]
		if shunt.disabled: shunt.visible = false
	var numbers := []
	for i in yard.plan.size(): numbers.append(str(yard.plan[i]+1)+("★" if i in free else "◆" if i in paid else "")+("F" if yard.held&(1<<i) else ""))
	schedule.text = "Plan with 1–6. Drive the first train to move wagons. Other routes leave them in place."
	if not numbers and engine.visible:
		schedule.text = "W    "+c.NAMES[yard.engine_home(c.built)]+" lends the engine. Open it and press H for a freight route." if not yard.engine_used else "W    Gold shunt available. Open the switch engine and press H for a freight route."
		if yard.shared_stops() and not yard.engine_used:
			schedule.text = "W    One free engine pull    /    "+yard.engine_names(c)
		elif yard.clock_ready(c):
			schedule.text = "W    Free clock pull at "+c.NAMES[c.plans.host]+"    •    H inside the switch engine finds a freight route."
		if yard.star_ready(): schedule.text = "W    ★ One free loading crew pull    /    "+yard.stop_names(c,yard.loading_stops)
	if numbers:
		schedule.text = "Next    "+" → ".join(numbers)
		if (free or prediction) and numbers.size()>10:
			schedule.text = "Next    "+" → ".join(numbers.slice(0,4))+" … "+" → ".join(numbers.slice(-4))
		if credit_run.visible:
			schedule.text += "    •    K spends credits on ◆"+(" and shunts ★" if free else "")+"    /    C drives all"
		elif free:
			schedule.text += "    •    J shunts ★    /    C drives all"+("    /    F holds riders" if yard.held else "")
		elif prediction:
			schedule.text += "    •    B changes the last train. F = freight only."
		elif numbers.size()<=10 and not yard.credit and yard.plan.front()>=3:
			if c.winter_crew(yard.plan.front()):
				var crew := "Roadside crew" if c.plans.roadside_crew(yard.plan.front()) else "Shared crew"
				schedule.text += "    •    "+crew+"    /    Gold at the second stop earns a free shunt"
			else: schedule.text += "    •    Two gold stops on a through train earn a free shunt"
	queue_redraw()

func grippable(column: int,row: int,index: int) -> bool:
	return column==1 and index==0 and gesture!=null and gesture.can_start(self,row) and not gesture.preview

func highlighted(column: int,row: int,index: int) -> bool:
	return gesture!=null and (column==1 or not gesture.preview.is_empty()) and gesture.highlight(self,row,index)

func wagon(font: Font,p: Vector2,cargo: int,matched: bool,lit: bool,handle: bool,tracked: bool):
	var paint: Color = PAINT[cargo]
	var brass := Color("f3be61")
	# Baked-in highlights keep small painted bodies readable at 720p.
	draw_rect(Rect2(p+Vector2(0,31),Vector2(76,5)),INK)
	for axle in [14,62]:
		draw_circle(p+Vector2(axle,36),6,INK)
		draw_circle(p+Vector2(axle,36),3,Color("98734a"))
		draw_circle(p+Vector2(axle,36),1.5,CREAM)
	draw_rect(Rect2(p,Vector2(76,32)),paint)
	draw_rect(Rect2(p,Vector2(76,3)),paint.lightened(.27))
	for x in [3,71]:
		draw_rect(Rect2(p+Vector2(x,4),Vector2(2,25)),paint.darkened(.24))
	if matched: draw_rect(Rect2(p+Vector2(7,26),Vector2(62,3)),brass)
	if handle:
		for y in [10,15,20]: draw_circle(p+Vector2(4,y),1.4,CREAM)
	if lit: draw_rect(Rect2(p-Vector2.ONE,Vector2(78,34)),brass,false,3)
	if tracked: draw_rect(Rect2(p+Vector2(2,4),Vector2(72,20)),Color("ffd272"))
	draw_string(font,p+Vector2(0,20),yard.LOADS[yard.job][cargo],HORIZONTAL_ALIGNMENT_CENTER,76,14,INK if tracked else CREAM)

func _draw():
	var font := get_theme_default_font()
	var comparing: bool = gesture!=null and not gesture.preview.is_empty()
	var titles := ["Before this move","Release to add"] if comparing else [left_title,right_title]
	var numbers := tags
	if comparing: numbers = [tags[1],yard.step(tags[1],gesture.line)]
	var id := hovered_id if hovered_id>=0 else following_id
	if numbers:
		var caption := "F    Follow wagon"
		if id>=0:
			var cargo: int = yard.tracks[yard.ids.find(id)]
			caption = "F    #%d    %s"%[id+1,yard.LOADS[yard.job][cargo]]
			titles = ["From "+tag_label(numbers[0],id),"To "+tag_label(numbers[1],id)]
		draw_rect(Rect2(0,0,181,25),INK if id<0 else PAINT[yard.tracks[yard.ids.find(id)]])
		draw_string(font,Vector2(0,18),caption,HORIZONTAL_ALIGNMENT_CENTER,181,15,CREAM)
	for col in 2:
		var x := 196+col*334
		draw_string(ui.title_font,Vector2(x,19),titles[col],HORIZONTAL_ALIGNMENT_LEFT,310,18,INK)
		var state: Array = at if col else (prior_rows if prior_rows else yard.tracks)
		if comparing: state = gesture.preview if col else at
		for town in 3:
			var y := 29+town*51
			if col==0:
				draw_string(ui.title_font,Vector2(0,y+17),c.NAMES[town],HORIZONTAL_ALIGNMENT_LEFT,188,17,PAINT[town])
				draw_string(font,Vector2(0,y+37),"Needs "+yard.LOADS[yard.job][town].to_lower(),HORIZONTAL_ALIGNMENT_LEFT,188,15,INK)
			var width: int = 80*yard.sizes[town]
			for sleeper in range(6,width,14):
				draw_rect(Rect2(x+sleeper,y+39,7,7),Color("936846"))
			draw_rect(Rect2(x,y+41,width,3),INK)
			for k in yard.sizes[town]:
				var cargo: int = state[yard.offsets[town]+k]
				var p := Vector2(x+80*k,y)
				var tag: int = numbers[col][yard.offsets[town]+k] if numbers else -1
				var tracked := tag>=0 and tag==id
				wagon(font,p,cargo,cargo==town,highlighted(col,town,k),grippable(col,town,k),tracked)
				if numbers: badge(font,p,tag,tracked)
