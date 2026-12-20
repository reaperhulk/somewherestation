extends "res://departure_map.gd"

# The conductor's pass already records each first departure. Read those
# punches on resume so the invitation needs no separate saved flag.
const LINES := ["west","east","bend"]
const LETTERS := [
	"The store’s first shipment is due. Come west and watch us work the dock.   — Marta",
	"From our new schoolhouse we can hear the whistle twice. Come see why.   — Mrs. Reed",
	"The bandstand is up. Look for the little cable lift below us.   — Mr. Bell"
]
var offers := {}
var tickets := {}

static func available(s) -> bool:
	if s.celebrated or s.album.selected>=0 or s.district.pledge>=0: return false
	return untried(s,2) or untried(s,1) or untried(s,0)

static func untried(s, town: int) -> bool:
	if s.register.punches.has(LINES[town]): return false
	match town:
		0: return s.level>=2
		1: return s.stamps[1]>=2
		2: return s.stamps[2]>0
	return false

static func proposal(s, town: int) -> int:
	var best := -1
	var rank := -1
	for key in 9:
		var p := key/3
		var f := key%3
		if s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]: continue
		if s.reminder()>=0 and not (s.done&3) and key!=s.reminder(): continue
		if town!=f and (town!=p or (town==0 and s.level<3)): continue
		var score: int = s.charter.awards(s,p,f).size()*1000+int(p==f)*100+s.pair_quote(p,f)
		if score>rank:
			best = key
			rank = score
	return best

func show_lines(ui):
	var s = ui.s
	var jobs = ui.branch_jobs
	ui.heading("First rides    /    Day %d"%s.day)
	ui.copy("Pick a stop for a scenic ride. We’ll keep any tickets you’ve already booked.")
	var cargo := {}
	for town in [2,1,0]:
		var train: String = LINES[town]
		if not untried(s,town): continue
		var key := proposal(s,town)
		offers[train] = key
		cargo[train] = key%3 if key>=0 else town
	build(ui,offers,cargo)
	rows.custom_minimum_size.x = 522
	for train in offers:
		var town := LINES.find(train)
		var key: int = offers[train]
		var action := "Review tickets"
		var details: String = "Needs "+s.TOWNS[town]+(" freight" if town==0 and s.level<3 else " passengers or freight")
		if key>=0:
			var pair := [key/3,key%3]
			action = "Book both" if not (s.done&3) else "Book missing fare"
			if s.manifest==pair: action = "Start scenic ride" if s.done==7 else "Fill tender"
			details = "Coach to %s    /    Freight to %s    /    +$%d"%[s.TOWNS[pair[0]],s.TOWNS[pair[1]],s.pair_quote(pair[0],pair[1])]
		else:
			history[train] = "Example stop"
			if s.reminder()>=0 and not (s.done&3): action = "Review pencil note"
		var choice = ui.button(rows,"%s    •    %s s    /    %s"%[s.TOWNS[town],jobs.TIMES[train],action],take.bind(ui,train))
		add_train(choice,train)
		ui.label(rows,details,16,ui.INK)
		var letter = ui.label(rows,LETTERS[town],16,ui.GREEN,true)
		letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tickets[train] = s.manifest.duplicate()
	ui.button(ui.sheet,"Back to the station    /    Esc",ui.close,ui.INK)

func take(ui, train: String):
	var s = ui.s
	if not is_visible_in_tree() or ui.page!="first_rides" or ui.game.moving or not available(s): return
	var key: int = offers[train]
	if tickets[train]!=s.manifest or not untried(s,LINES.find(train)) or proposal(s,LINES.find(train))!=key: return
	if key<0:
		if s.reminder()>=0 and not (s.done&3): ui.preview_route(s.reminder())
		else: ui.open("freight")
		return
	if s.manifest!=[key/3,key%3]:
		preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	elif s.done!=7:
		ui.game.act(2)
	else:
		if train in ui.branch_jobs.stops(s,false):
			ui.branch_jobs.dispatch(ui,train)
			if ui.game.moving: ui.ride_map.toggle_tour()
		return
	ui.open("first_rides")
	for item in ui.sheet.get_children():
		if item.get_script()==get_script(): item.buttons[train].grab_focus()
