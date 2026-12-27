extends "res://winter_board.gd"

const KEYS := [KEY_A,KEY_S,KEY_D]
var worker := Thread.new()
var model
var rounds := []
var towns := []
var crews := []
var jobs := []
var forecasts := {}
var selected := 0
var town := 0
var confirm: Button

# Prepare one yard for all combinations. The station, its save and the
# passengers stay on the main thread. Only the four wagon slots change.
static func solve(copy,available: Array,stops: Array) -> Dictionary:
	var w = copy.winter
	w.prepare(copy)
	# Keep prospective deliveries off the yard graph. Advancing the
	# supplied list there would change the express exchange width.
	var spring = copy.get_script().new()
	spring.home = copy.home
	spring.built = copy.built.duplicate()
	spring.outings.sponsor = copy.outings.sponsor
	var results := {}
	for dest in stops:
		w.job = dest
		w.tracks = w.initial(copy,dest)
		w.pact_partner = copy.peddler.partners[dest]
		w.builders = []
		var local: Dictionary = w.workshop_route(copy.built[0])
		for slot in available:
			w.builders = copy.Builders.route(copy,slot,copy.builders[slot])
			var best: Dictionary = w.workshop_route(copy.built[0]) if w.builders else local
			var trains := -1
			if w.builders:
				spring.winter.supplied = [dest]
				spring.builders = copy.builders.duplicate()
				spring.winter.roster = [slot,(slot+1)%3,(slot+2)%3]
				spring.outings.prepare(spring,dest,spring.outings.Thanks.ID)
				trains = spring.outings.target
			results[[dest,slot]] = [local.moves,best,trains]
	return results

func begin(desk):
	ui = desk
	c = ui.s.council
	name = "BuilderRoster"
	model = c.get_script().new()
	model.home = c.home
	model.winter.sister_line = c.winter.sister_line
	model.tour.charter_record = c.tour.charter_record.duplicate()
	model.tour.reunions.earned = c.tour.reunions.earned
	model.built = c.built.duplicate()
	model.builders = c.builders.duplicate()
	model.outings.sponsor = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
	model.plans.copy_roads(c.plans)
	model.plans.partner = c.plans.partner
	model.peddler.partners = c.peddler.partners.duplicate()
	yard = model.winter
	yard.snow = c.winter.snow
	yard.supplied = c.winter.supplied.duplicate()
	yard.roster = c.winter.roster.duplicate()
	yard.fit_store(c)
	rounds = yard.roster.slice(yard.supplied.size())
	for i in 3:
		if i not in yard.supplied: towns.append(i)
	town = towns.front()
	for i in c.winter.preferred:
		if i in towns:
			town = i
			break
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Assign builders    /    Delivery %d of 3"%(yard.supplied.size()+1))
	ui.copy("Each round covers one delivery. Choose a crew and a town. Keep the other rounds for later." if rounds.size()>1 else "One delivery remains. Check when to use the last crew before setting out.").custom_minimum_size.x = 860
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for i in rounds.size():
		var slot: int = rounds[i]
		var pair: Array = c.Builders.route(c,slot,c.builders[slot])
		var title: String = c.NAMES[pair[0]]+" → "+c.NAMES[pair[1]] if pair else "Local workshop only"
		var b = ui.button(row,"ASD"[i]+"    Round %d\n"%(slot+1)+title,choose.bind(KEYS[i]),ui.GREEN)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.disabled = true
		crews.append(b)
	status = ui.label(ui.sheet,"Checking workshop timing…",17,ui.RED,true)
	row = HBoxContainer.new()
	ui.sheet.add_child(row)
	for i in towns:
		var b = ui.button(row,c.NAMES[i],choose.bind(KEY_1+i),ui.INK)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.disabled = true
		jobs.append(b)
	ui.copy("Workshop alone → with builders. Free shunts and pulls can help. Spring shows thank-you train counts for each outing with the current host, or each outing first.")
	custom_minimum_size = Vector2(856,181)
	visible = false
	ui.sheet.add_child(self)
	schedule = ui.label(ui.sheet,"",16,ui.GREEN,true)
	row = HBoxContainer.new()
	ui.sheet.add_child(row)
	confirm = ui.button(row,"Checking deliveries…",choose.bind(KEY_ENTER),ui.RED)
	confirm.size_flags_horizontal = SIZE_EXPAND_FILL
	confirm.disabled = true
	ui.button(row,"Esc    Back",choose.bind(KEY_ESCAPE),ui.INK)
	if worker.start(solve.bind(model,rounds,towns))!=OK: forecasts = solve(model,rounds,towns)

func _exit_tree():
	if worker.is_started(): worker.wait_to_finish()

func _process(_delta):
	if worker.is_started():
		if worker.is_alive(): return
		forecasts = worker.wait_to_finish()
	set_process(false)
	start_tags()
	for b in jobs+crews: b.disabled = false
	confirm.disabled = false
	visible = true
	display()

func choose(code: int):
	if ui.page!="builder_roster": return
	if code==KEY_ESCAPE:
		ui.open("winter")
		return
	if not forecasts: return
	if code==KEY_F:
		follow_tag()
		return
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if c.winter.assign(c,town,rounds[selected]):
			ui.game.store_progress()
			ui.open("winter")
		return
	if code-KEY_1 in towns: town = code-KEY_1
	elif code in KEYS and KEYS.find(code)<rounds.size(): selected = KEYS.find(code)
	else: return
	display()

func display():
	var slot: int = rounds[selected]
	yard.builders = c.Builders.route(c,slot,c.builders[slot])
	yard.job = town
	yard.tracks = yard.initial(c,town)
	var rule: String = yard.builders_route(c) if yard.builders else "No builders signed. Other workshops remain available."
	for i in crews.size(): crews[i].add_theme_color_override("font_color",Color(ui.HONEY if i==selected else ui.CREAM))
	status.text = "Round %d    /    "%(slot+1)+rule
	for i in towns.size():
		var dest: int = towns[i]
		var counts: Array = forecasts[[dest,slot]]
		jobs[i].add_theme_color_override("font_color",Color(ui.HONEY if dest==town else ui.CREAM))
		jobs[i].text = "%d    "%(dest+1)+c.NAMES[dest]+"    /    "+yard.TARGETS[dest]+"\n%d → %d moves"%[counts[0],counts[1].moves]
		if counts[2]>=0: jobs[i].text += "    •    Spring %d"%counts[2]
	var best: Dictionary = forecasts[[town,slot]][1]
	prior_rows = yard.tracks
	tags[0] = yard.ids
	var prefix := []
	if best.town==yard.BUILDERS:
		for line in best.path:
			prior_rows = yard.step(prior_rows,line)
			tags[0] = yard.step(tags[0],line)
			prefix.append(str(line+1))
	at = prior_rows
	tags[1] = tags[0]
	left_title = "Starting wagons"
	right_title = "After builders"
	if yard.builders:
		at = yard.crew_order(c.built[0],yard.BUILDERS,prior_rows)
		tags[1] = yard.crew_order(c.built[0],yard.BUILDERS,tags[0])
		schedule.text = "Preview only    /    Calling builders now gives no advantage over the workshop’s best plan."
		if best.town==yard.BUILDERS:
			if prefix: left_title = "After one move" if prefix.size()==1 else "After %d moves"%prefix.size()
			var when := "before the first train"
			if prefix: when = ("after line " if prefix.size()==1 else "after lines ")+" → ".join(prefix)
			var left: int = yard.distances[at]
			var outcome := "Delivery complete" if left==0 else "One move left" if left==1 else "%d moves left"%left
			schedule.text = "Use R then B "+when+"    /    "+outcome+" after the exchange."
	else:
		right_title = "No exchange"
		schedule.text = "Other rounds stay available for later deliveries."
	confirm.text = "Return    Start "+yard.TARGETS[town]+"    /    Round %d"%(slot+1)
	queue_redraw()
