extends "res://winter_board.gd"

const RULES := [
	"Marta swaps the second wagon at Red Bluff with the second on another siding.",
	"Inés trades the last wagon at Cottonwood for the first on another siding.",
	"Silver Bend moves its lead to the rear. Another town brings its last wagon to the front."
]
const GREETINGS := [
	"Marta   “We chalked numbers on the couplings. They’ll come back in the same order.”",
	"Inés   “First crate in, last crate out. Just like the shelves in the ice house.”",
	"Mr. Bell   “Second wagon first, then the third. Save the first for the curtain call.”"
]
var founder := -1
var selected := -1
var towns := []
var prefix := []
var result := {}
var confirm: Button
const COUNTS := "Counts use ordinary moves only. Other free moves can reduce departures."
var note: Label
var missing_crew := false

func setup_workshop(desk):
	name = "Workshop"
	ui = desk
	c = ui.s.council
	yard = c.winter
	start_tags()
	at = yard.tracks
	founder = c.built[0]
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading(c.WORKS[founder][0]+"    /    "+yard.TARGETS[yard.job])
	ui.copy(RULES[founder]).custom_minimum_size.x = 856
	if yard.relay:
		var line := HBoxContainer.new()
		ui.sheet.add_child(line)
		ui.label(line,"Relay    /    "+yard.relay_route(c),16,ui.GREEN,true)
		for i in 3:
			var after: Array = yard.workshop_move(founder,yard.RELAY+i,at)
			var count := "%d left"%yard.distances[after] if after else "No change"
			var title: String = ["N   Front","K   First 2","J   All 3"][i]
			var b = ui.button(line,title+"   /   "+count,choose.bind([KEY_N,KEY_K,KEY_J][i]),ui.GREEN)
			b.add_theme_font_size_override("font_size",15)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.disabled = not after
	elif yard.reunion:
		ui.sheet.add_theme_constant_override("separation",3)
		var after: Array = yard.workshop_move(founder,yard.REUNION,at)
		var count := "%d left"%yard.distances[after] if after else "No change"
		var b = ui.button(ui.sheet,"J    Reunion    /    "+yard.reunion_route(c)+"    •    "+count,choose.bind(KEY_J),ui.GREEN)
		b.disabled = not after
		b.tooltip_text = "Use the workshop turn for this delivery. Your engine, clock and gold moves remain available."
	elif yard.pact_partner>=0:
		ui.copy("Or swap the rear wagons at "+c.NAMES[yard.job]+" and "+c.NAMES[yard.pact_partner]+". Choose one free move per delivery.")
	else: ui.copy("One free move per delivery. No passengers board. Your engine, clock and gold shunts stay available.")
	custom_minimum_size = Vector2(856,181)
	right_title = "After the crew moves"
	ui.sheet.add_child(self)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for town in (4 if yard.pact_partner>=0 else 3):
		if town==founder: continue
		towns.append(town)
		var next: Array = yard.workshop_move(founder,town,at)
		var count := "%d left"%yard.distances[next] if next else "No change"
		var action: String = "Pact    •    Swap rears" if town==yard.PACT else c.NAMES[town]+" now"
		var b = ui.button(row,"%d    "%towns.size()+action+"    /    "+count,choose.bind(KEY_1+towns.size()-1),ui.GREEN)
		b.disabled = not next
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	if yard.sister_slots:
		ui.sheet.add_theme_constant_override("separation",2)
		var compact: bool = yard.bay or yard.stage_swaps or yard.builders or yard.teamsters>=0
		var choices := row
		if compact:
			for b in row.get_children():
				b.text = b.text.replace(" now","").replace("Pact    •    Swap rears","Pact").replace("    /    "," / ")
				b.add_theme_font_size_override("font_size",15)
		else:
			choices = HBoxContainer.new()
			ui.sheet.add_child(choices)
			ui.label(choices,"♥    "+c.NAMES[yard.sister_line],16,ui.GREEN,true)
		for action in [yard.SISTERS,yard.SIX]:
			var six: bool = action==yard.SIX
			if six and yard.sister_slots.size()<6: continue
			var next: Array = yard.workshop_move(founder,action,at)
			var count := "%d left"%yard.distances[next] if next else "No change"
			var title := "C   ♥ 6" if six else "X   ♥ 4"
			if not compact: title = "C   Ends + second wagons" if six else "X   Front for rear"
			var b = ui.button(choices,title+" / "+count,choose.bind(KEY_C if six else KEY_X),ui.GREEN)
			b.disabled = not next
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size",15)
			b.tooltip_text = yard.sister_route(c,action)
	var crews: HBoxContainer
	if yard.builders or yard.teamsters>=0:
		crews = HBoxContainer.new()
		ui.sheet.add_child(crews)
		ui.sheet.add_theme_constant_override("separation",3)
	if yard.builders:
		var next: Array = yard.workshop_move(founder,yard.BUILDERS,at)
		var count := "%d left"%yard.distances[next] if next else "No change"
		var button = ui.button(crews,"B    Builders    /    "+yard.builders_route(c)+"    •    "+count,choose.bind(KEY_B),ui.GREEN)
		button.disabled = not next
		button.size_flags_horizontal = SIZE_EXPAND_FILL
	if yard.teamsters>=0:
		var next: Array = yard.workshop_move(founder,yard.TEAMSTERS,at)
		var count := "%d left"%yard.distances[next] if next else "No change"
		var b = ui.button(crews,"T    Teamsters    /    "+yard.team_route(c)+"    •    "+count,choose.bind(KEY_T),ui.GREEN)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.disabled = not next
		b.tooltip_text = "The town without works lends its mules after your first delivery there."
		if yard.builders:
			for action in crews.get_children():
				action.text = action.text.replace("    /    ","\n")
	if yard.store_slots:
		var next: Array = yard.workshop_move(founder,yard.STORE,at)
		var count := "%d left"%yard.distances[next] if next else "No change"
		var store = ui.button(ui.sheet,"S    Store    /    "+yard.store_route(c)+"    •    "+count,choose.bind(KEY_S),ui.GREEN)
		store.disabled = not next
	if yard.bay:
		ui.sheet.add_theme_constant_override("separation",3)
		var row_bay := HBoxContainer.new()
		ui.sheet.add_child(row_bay)
		ui.label(row_bay,yard.bay_route(c),16,ui.INK,true)
		for i in (2 if yard.paired_bay else 1):
			var next: Array = yard.workshop_move(founder,yard.BAY+i,at)
			var count := "%d left"%yard.distances[next] if next else "No change"
			var title := "P   6 wagons" if i else "L   3 wagons"
			var b = ui.button(row_bay,title+"   /   "+count,choose.bind(KEY_P if i else KEY_L),ui.GREEN)
			b.add_theme_font_size_override("font_size",16)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.disabled = not next
			b.tooltip_text = "Three works at "+c.NAMES[yard.bay[0]]+" let the crew move two wagons from each siding together." if i else "The partner bay moves one wagon from each siding."
	if yard.stage_swaps:
		var roads := HBoxContainer.new()
		ui.sheet.add_child(roads)
		var index := 0
		for action in yard.stage_swaps:
			var next: Array = yard.workshop_move(founder,action,at)
			var count := "%d left"%yard.distances[next] if next else "No change"
			var label: String = ("D" if not index else "E")+"   Stage   /   "+yard.stage_route(c,action)+"   •   "+count
			if yard.stage_swaps.size()>1: label = label.replace(" rear    /    "," rear\n")
			var b = ui.button(roads,label,choose.bind(KEY_D if not index else KEY_E),ui.GREEN)
			b.add_theme_font_size_override("font_size",15)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.disabled = not next
			index += 1
	if yard.reunion or yard.relay: ui.sheet.add_theme_constant_override("separation",2)
	status = ui.label(ui.sheet,"Choose a town to preview the move. H checks whether waiting helps.",17,ui.GREEN,true)
	note = ui.label(ui.sheet,COUNTS,16,ui.INK)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if ui.game.stage_stop:
		for line in 6:
			if c.plans.stage_source(line)>=0 and not yard.stage_swaps.has(yard.STAGE+line):
				missing_crew = true
				break
	if missing_crew:
		ui.button(tools,"V    Drive for a stage crew",choose.bind(KEY_V),ui.GREEN)
	ui.button(tools,"H    Best timing",choose.bind(KEY_H),ui.GREEN)
	confirm = ui.button(tools,"Choose a town",commit_move,ui.RED)
	confirm.size_flags_horizontal = SIZE_EXPAND_FILL
	confirm.disabled = true
	ui.button(tools,"Esc    Back",choose.bind(KEY_ESCAPE),ui.INK)

func highlighted(_column: int,row: int,index: int) -> bool:
	var i: int = yard.offsets[row]+index
	return (prior_rows if prior_rows else yard.tracks)[i]!=at[i]

func choose(code: int):
	if ui.page!="winter_workshop": return
	if code==KEY_V and missing_crew:
		ui.game.take_reins()
		return
	if code==KEY_F:
		follow_tag()
		return
	if code==KEY_ESCAPE:
		ui.open("winter")
		return
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		commit_move()
		return
	var town := -1
	var path := []
	if code==KEY_H:
		if not result: result = yard.workshop_route(founder)
		town = result.town
		path = result.path
	elif code in [KEY_D,KEY_E] and yard.stage_swaps.size()>int(code==KEY_E):
		town = yard.stage_swaps.keys()[int(code==KEY_E)]
	elif code==KEY_C and yard.sister_slots.size()==6: town = yard.SIX
	elif code==KEY_X and yard.sister_slots: town = yard.SISTERS
	elif yard.relay and code in [KEY_N,KEY_K,KEY_J]: town = yard.RELAY+[KEY_N,KEY_K,KEY_J].find(code)
	elif code==KEY_J and yard.reunion: town = yard.REUNION
	elif code==KEY_L and yard.bay: town = yard.BAY
	elif code==KEY_P and yard.paired_bay: town = yard.DOUBLE_BAY
	elif code==KEY_T and yard.teamsters>=0: town = yard.TEAMSTERS
	elif code==KEY_B and yard.builders: town = yard.BUILDERS
	elif code==KEY_S and yard.store_slots: town = yard.STORE
	elif code-KEY_1 in range(towns.size()):
		town = towns[code-KEY_1]
	else: return
	var next: Array = yard.tracks
	for line in path: next = yard.step(next,line)
	var before: Array = next
	if town>=0:
		next = yard.workshop_move(founder,town,next)
		if not next: return
	tags[0] = yard.ids
	for line in path: tags[0] = yard.step(tags[0],line)
	tags[1] = yard.crew_order(founder,town,tags[0]) if town>=0 else tags[0]
	prior_rows = before
	left_title = "After %d %s"%[path.size(),"train" if path.size()==1 else "trains"] if path else "On the sidings"
	note.text = COUNTS
	status.add_theme_color_override("font_color",Color(ui.GREEN))
	selected = town
	prefix = path
	at = next
	queue_redraw()
	confirm.disabled = town<0
	if town<0:
		status.text = "Ordinary trains already match the best route. Save the crew for a detour."
		confirm.text = "No move needed"
		return
	var remaining: int = yard.distances[at]
	var title: String
	if town in [yard.SISTERS,yard.SIX]: title = "C   Sisters ×6" if town==yard.SIX else "X   Sisters ×4"
	elif town>=yard.RELAY: title = "Relay ×%d"%[3*(town-yard.RELAY+1)]
	elif town==yard.REUNION: title = "Reunion"
	elif town==yard.BAY: title = "Bay ×3"
	elif town==yard.DOUBLE_BAY: title = "Bay ×6"
	elif town==yard.TEAMSTERS: title = "Teamsters"
	elif town==yard.BUILDERS: title = "Builders"
	elif town>=yard.STAGE: title = "Stage "+("D" if town==yard.stage_swaps.keys()[0] else "E")
	elif town==yard.STORE: title = "Store"
	elif town==yard.PACT: title = "Pact"
	else: title = c.NAMES[town]
	status.text = "Ordinary moves    %d → %d    /    "%[yard.distances[yard.tracks],prefix.size()+remaining]
	if prefix:
		var steps := []
		for line in prefix: steps.append(str(line+1))
		status.text += "Run "+" → ".join(steps)+" then R with "+title+"    •    %d left"%remaining
		confirm.text = "Return    Plan first %d"%prefix.size()
		note.text = "Run the plan, then press R and H again. The crew stays available until you confirm its move."
	else:
		status.text += "Move now with "+title
		if remaining>yard.distances[yard.tracks]:
			status.add_theme_color_override("font_color",Color(ui.RED))
			status.text += "    •    Longer route"
		confirm.text = "Return    Swap rear wagons" if town==yard.PACT else "Return    Move wagons with "+title
		if town in [yard.BAY,yard.DOUBLE_BAY]: confirm.text = "Return    Rotate "+("six" if town==yard.DOUBLE_BAY else "three")+" wagons"
		elif town in [yard.SISTERS,yard.SIX]:
			confirm.text = "Return    Exchange six wagons" if town==yard.SIX else "Return    Exchange four wagons"
			note.text = "“We still have the two tickets from opening day. You can read the same date on both.”"
		elif town>=yard.RELAY:
			confirm.text = "Return    Rotate %d wagons"%[3*(town-yard.RELAY+1)]
			note.text = "“At the whistle we each send the same number of wagons one town along.”"
		elif town==yard.REUNION:
			confirm.text = "Return    Exchange three pairs"
			note.text = GREETINGS[yard.reunion[0]]
		elif town>=yard.STAGE: confirm.text = "Return    Exchange two pairs"
		if town==yard.STORE: confirm.text = "Return    Rotate three wagons"
	confirm.grab_focus()

func commit_move():
	if ui.page!="winter_workshop" or selected<0 or yard.job<0 or yard.plan or yard.workshop_used: return
	if prefix:
		yard.plan = prefix.duplicate()
	else:
		if not yard.call_workshop(c,selected): return
		ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("winter")
