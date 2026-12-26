extends "res://winter_board.gd"

# Play the actual first delivery on a private yard. Only the reunion
# crews are on duty, so the only variable is the proposed building order.
var planner
var moves := []
var starts := []
var targets := []
var crew_moves := []
var trains := 0
var spent := false
var tools := {}
var orders: Label
var message: Label
var pin: Button

func prepare(base: int,sites: Array):
	c = preload("res://valley_council.gd").new()
	c.home = base
	c.built = sites.duplicate()
	yard = c.winter
	yard.prepare(c)
	var r = c.tour.reunions
	if r.balanced(c):
		yard.relay = [base,sites[0],3-base-sites[0]]
		crew_moves = [yard.RELAY,yard.RELAY+1,yard.RELAY+2]
	else:
		yard.reunion = [r.crew_town(c),base]
		crew_moves = [yard.REUNION]
	for i in 3:
		yard.job = i
		yard.tracks = yard.initial(c,i)
		starts.append(yard.tracks)
		targets.append(guide().moves)

func guide() -> Dictionary:
	var ordinary: int = yard.distances[yard.tracks]
	if spent or not ordinary: return {"moves":ordinary,"town":-1,"path":[]}
	return yard.workshop_route(c.built[0],crew_moves)

func next_action() -> int:
	var route := guide()
	if route.path: return route.path.front()
	if route.town>=0: return route.town
	return yard.suggest(yard.tracks)

func reset_job(job: int):
	yard.job = job
	yard.tracks = starts[job]
	yard.ids = range(9)
	moves.clear()
	trains = 0
	spent = false

func play(action: int) -> bool:
	if yard.tracks==yard.goal: return false
	var crew := action in crew_moves
	if crew:
		if spent or not yard.workshop_move(c.built[0],action,yard.tracks): return false
	elif not yard.legal(yard.tracks,action): return false
	moves.append([yard.tracks,yard.ids,action])
	if crew:
		yard.tracks = yard.crew_order(c.built[0],action,yard.tracks)
		yard.ids = yard.crew_order(c.built[0],action,yard.ids)
		spent = true
	else:
		yard.tracks = yard.step(yard.tracks,action)
		yard.ids = yard.step(yard.ids,action)
		trains += 1
	return true

func undo():
	if not moves: return
	var step: Array = moves.pop_back()
	yard.tracks = step[0]
	yard.ids = step[1]
	if step[2] in crew_moves: spent = false
	else: trains -= 1

func row():
	var strip := HBoxContainer.new()
	ui.sheet.add_child(strip)
	return strip

func add(strip,text: String,code: int,color: String):
	var b = ui.button(strip,text,key.bind(code),color)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	tools[code] = b
	return b

func setup(desk):
	name = "YardPractice"
	ui = desk
	planner = ui.chapter.board.planner
	prepare(planner.base,planner.draft)
	reset_job(planner.winter_order.front() if planner.winter_order else c.home)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Winter practice    /    "+c.NAMES[c.home]+" railway")
	ui.copy("Match each load to its row. Locals send the front wagon to the back. Two-stop trains swap front wagons. Try one free crew move per delivery.")
	var jobs = row()
	for i in 3:
		add(jobs,"",KEY_A+i,ui.GREEN)
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	start_tags()
	var lines = row()
	for i in 6:
		var b = add(lines,"%d   "%[i+1]+c.NAMES[i],KEY_1+i,ui.INK)
		b.add_theme_font_size_override("font_size",15)
		if i>=3:
			var pair: Array = yard.PAIRS[i-3]
			b.tooltip_text = c.NAMES[pair[0]]+" ↔ "+c.NAMES[pair[1]]
			b.text += "\n"+c.tour.ABBR[pair[0]]+" ↔ "+c.tour.ABBR[pair[1]]
		else: b.text += "\nFront → rear"
	var crew = row()
	if yard.relay:
		ui.label(crew,yard.relay_route(c),16,ui.GREEN,true)
		for i in 3: add(crew,["N    Front","K    First 2","J    All 3"][i],[KEY_N,KEY_K,KEY_J][i],ui.RED)
	else:
		add(crew,"J    "+yard.reunion_route(c),KEY_J,ui.RED)
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	message = ui.label(ui.sheet,"",16,ui.INK)
	orders = ui.label(ui.sheet,"",16,ui.RED,true)
	var actions_row = row()
	for entry in [["H    Hint",KEY_H],["Z    Undo",KEY_Z],["X    Reset",KEY_X]]:
		add(actions_row,entry[0],entry[1],ui.INK)
	pin = add(actions_row,"P    Plan first",KEY_P,ui.GREEN)
	add(actions_row,"Esc    Nine works",KEY_ESCAPE,ui.INK)
	refresh_board()

func code_for(action: int) -> int:
	if action<6: return KEY_1+action
	return KEY_J if action==yard.REUNION else [KEY_N,KEY_K,KEY_J][action-yard.RELAY]

func key(code: int):
	if ui.page!="yard_practice": return
	match code:
		KEY_ESCAPE: ui.open("works_plan"); return
		KEY_F: follow_tag(); return
		KEY_H:
			if yard.tracks!=yard.goal:
				message.text = "Try "+tools[code_for(next_action())].text.replace("\n","    /    ")
			return
		KEY_A,KEY_B,KEY_C: reset_job(code-KEY_A)
		KEY_X: reset_job(yard.job)
		KEY_Z: undo()
		KEY_P:
			var order: Array = planner.winter_order.duplicate() if planner.winter_order else [0,1,2]
			order.erase(yard.job)
			order.push_front(yard.job)
			planner.winter_order = order
		_:
			var action := code-KEY_1 if code-KEY_1 in range(6) else -1
			for crew in crew_moves:
				if code==code_for(crew): action = crew
			if not play(action): return
	refresh_board()

func refresh_board():
	at = yard.tracks
	prior_rows = moves.back()[0] if moves else yard.tracks
	tags = [moves.back()[1] if moves else yard.ids,yard.ids]
	left_title = "Before last move" if moves else "Starting wagons"
	right_title = "Sorted" if at==yard.goal else "Now    /    "+yard.TARGETS[yard.job]
	for i in 3:
		var btn = tools[KEY_A+i]
		btn.text = "%s    %s    /    %d → %d"%["ABC"[i],yard.TARGETS[i],yard.distances[starts[i]],targets[i]]
		btn.disabled = i==yard.job
	for i in 6: tools[KEY_1+i].disabled = not yard.legal(at,i)
	for action in crew_moves:
		tools[code_for(action)].disabled = spent or not yard.workshop_move(c.built[0],action,at)
	tools[KEY_Z].disabled = not moves
	tools[KEY_H].disabled = at==yard.goal
	status.text = "Trains    %d    /    Target    %d    •    "%[trains,targets[yard.job]]
	if at==yard.goal:
		var extra: int = trains-targets[yard.job]
		status.text += "Perfect delivery" if not extra else "Delivered    •    %d extra train%s"%[extra,"" if extra==1 else "s"]
	else:
		status.text += "Crew used" if spent else "Crew ready"
		status.text += "    •    Ordinary moves left    %d"%yard.distances[at]
	message.text = "Earn the relay by reuniting one crew per town on tour. Counts show ordinary trains → best with the relay." if yard.relay else "Reunite a ◆ crew and finish a charter. Counts show ordinary trains → best with the exchange."
	if at==yard.goal:
		var steps := []
		for move in moves.slice(-16): steps.append(String.chr(code_for(move[2])))
		message.text = ("Your route    /    " if moves.size()<=16 else "Last 16 moves    /    ")+" → ".join(steps)
	var towns := []
	for i in planner.winter_order: towns.append(c.NAMES[i])
	orders.text = "Draft    /    "+" → ".join(towns) if towns else "Choose your first winter delivery. The first two towns form your express."
	pin.disabled = not towns.is_empty() and planner.winter_order[0]==yard.job
	queue_redraw()
