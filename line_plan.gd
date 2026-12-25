extends RefCounted

const Map = preload("res://charter_map.gd")
const RULES := [
	"Build the freight office and finish three projects including Marta’s road. Build the general store to open the west line for freight.",
	"Supply the corral, then the schoolhouse. Cottonwood opens its east line with the second stamp.",
	"Bring the band and sheet music. The first stamp opens a stop below the bandstand."
]
var town := -1
var back := ""
var row_index := 0
var steps := []
var keys := []
var inset
var build_first := false
var entry_action: Button

static func opened(s) -> Array:
	return Map.access(s.level,s.stamps[1],s.stamps[2])

func start(ui):
	if ui.page not in ["passengers","freight"] or ui.s.level>=4 or ui.s.celebrated: return
	back = ui.page
	row_index = maxi(0,ui.sheet.get_child(-1).selected)
	if town<0 or opened(ui.s)[town]: town = opened(ui.s).rfind(false)
	if town>=0: ui.open("line_plan")

func select(ui,i: int):
	if ui.page!="line_plan" or opened(ui.s)[i]: return
	town = i
	ui.open("line_plan")

# Fill missing halves before chasing a higher fare. A held passenger
# group still needs freight, so a spare coach can start another stamp.
func train(s) -> int:
	var best := -1
	var high := -1
	for key in 9:
		var p := key/3
		var f := key%3
		if s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]: continue
		var rank: int = s.pair_quote(p,f)
		for i in 3:
			if s.stamps[i]>=3: continue
			var given: int = s.charter.held[i]
			var after: int = s.charter.after(s,i,p,f)
			var needed: bool = (s.remaining(1,s.stamps)>0 and (i==0 or s.stamps[0]>0)) if town==0 else i==town
			if after!=given:
				if town==0 and not s.stamps[i]: rank += 200
				var halves := int(i==p and not (given&1))+int(i==f and not (given&2))
				rank += halves*(1000 if needed else 20)
				if after==s.charter.COMPLETE: rank += 100 if needed else 30
		if rank>high:
			high = rank
			best = key
	return best

func project(s):
	steps.clear()
	keys.clear()
	build_first = false
	var state = s
	# Buildings are only necessary on the west line. Simulate them as
	# soon as affordable, including purchases possible before departure.
	while not opened(state)[town]:
		if town==0 and state.ready_to_build():
			if state==s:
				state = s.charter_copy()
				state.manifest = s.manifest.duplicate()
			var level: int = state.level
			state.improve()
			steps.append([state.day,"Build "+s.PROJECTS[level],-s.COSTS[level],state.funds,"West line" if level else "Fares +$4"])
			continue
		var key: int = s.reminder(keys.size())
		if key<0 or (keys.is_empty() and (s.done&3)): key = train(state)
		var next = state.next_day(key)
		var stamps := []
		for i in 3:
			if next.stamps[i]>state.stamps[i]: stamps.append(preload("res://booking_preview.gd").WORK[i][state.stamps[i]])
		var result: String = "2 stamps" if stamps.size()==2 else ("—" if not stamps else stamps[0])
		steps.append([state.day,"%s   /   %s"%[s.TOWNS[key/3],s.TOWNS[key%3]],next.funds-state.funds,next.funds,result])
		keys.append(key)
		state = next
	build_first = steps.size()>1 and steps[0][2]>0 and steps[1][2]<0
	return state

func page(ui):
	var s = ui.s
	var future = project(s)
	ui.heading("Open a line    /    $%d in the till"%s.funds)
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for i in 3:
		if opened(s)[i]: continue
		var button = ui.button(tabs,"%d    %s"%[i+1,s.TOWNS[i]],select.bind(ui,i),ui.RED if i==town else ui.GREEN)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.copy(RULES[town])
	var plan := HBoxContainer.new()
	plan.add_theme_constant_override("separation",16)
	ui.sheet.add_child(plan)
	inset = Map.new()
	inset.title = ui.title_font
	plan.add_child(inset)
	inset.completed(s,future)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",8)
	plan.add_child(grid)
	for title in ["DAY","COACH   /   FREIGHT","EARNS","CHANGE","TILL"]:
		ui.label(grid,title,14,ui.GREEN)
	for row in steps:
		var color = ui.INK if row[2]>0 else ui.RED
		ui.label(grid,str(row[0]),16,color)
		ui.label(grid,row[1],16,color,true)
		ui.label(grid,row[4],15,ui.GREEN if row[2]>0 else ui.RED)
		ui.label(grid,("+$" if row[2]>0 else "−$")+str(abs(row[2])),16,color)
		ui.label(grid,"$%d"%row[3],16,color)
	var first_build: bool = steps[0][2]<0
	var action := "Book today and pencil in tomorrow" if keys.size()>1 else "Book this train"
	var hint := "Keep your tickets. Fill the tender and dispatch each train yourself."
	if not (s.done&3) and s.reminder()>=0: hint = "Today follows your pencil note. Fill the tender and dispatch each train yourself."
	if first_build:
		action = "Visit Town    /    "+s.PROJECTS[s.level]
		hint = "You can build now. Return here after buying to plan the next step."
	elif (s.done&3)==3 and (keys.size()==1 or s.reminder(1)>=0):
		action = "Keep tickets and return to the depot"
		hint = "Today’s train is ready to leave." if s.done==7 else "Both tickets are booked. Fill the tender before departure."
	if town==0 and not first_build: hint += " Buy buildings separately in Town."
	ui.copy(hint)
	entry_action = ui.button(ui.sheet,action,accept.bind(ui),ui.RED)
	ui.button(ui.sheet,"Back to tickets    /    Esc",ui.open.bind(back),ui.INK)

func accept(ui):
	if ui.page!="line_plan" or ui.game.moving: return
	if steps[0][2]<0:
		ui.open("town")
		return
	if (ui.s.done&3)==3 and (keys.size()==1 or ui.s.reminder(1)>=0):
		ui.close()
		return
	preload("res://planner.gd").reserve_plan(ui,keys[0],keys[1] if keys.size()>1 else -1,build_first)
