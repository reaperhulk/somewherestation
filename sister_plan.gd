extends RefCounted

# One step is a coach and a freight car. The third town is never needed
# to link this pair. Each town can hold either half of its current order.
var pinned := -1
var selected := -1

static func possible(s,line: int) -> bool:
	if s.celebrated or s.level>=4 or line not in range(3,6): return false
	var key: int = s.council.KEYS[line]
	var a := key/3
	var b := key%3
	if s.stamps[a]>=2 or s.stamps[b]>=2: return false
	return s.stamps[a]!=1 or s.stamps[b]!=1 or not s.charter.held[a] or s.charter.held[a]!=s.charter.held[b]

static func route(s,line: int) -> Array:
	if not possible(s,line): return []
	var key: int = s.council.KEYS[line]
	var a := key/3
	var b := key%3
	# At most 36 unfinished states. Discard any arrival that gives
	# just one town its second stamp, since the dates can never match.
	var queue := [[s.stamps.duplicate(),s.charter.held.duplicate(),[]]]
	var seen := {}
	for entry in queue:
		var state := [entry[0],entry[1]]
		if seen.has(state): continue
		seen[state] = true
		for ticket in [key,b*3+a,a*4,b*4]:
			var stamps: Array = entry[0].duplicate()
			var held: Array = entry[1].duplicate()
			held[ticket/3] |= s.charter.PEOPLE
			held[ticket%3] |= s.charter.GOODS
			for town in [a,b]:
				if held[town]==s.charter.COMPLETE:
					stamps[town] += 1
					held[town] = s.charter.EMPTY
			if stamps[a]==2 and stamps[b]==2: return entry[2]+[ticket]
			if stamps[a]<2 and stamps[b]<2: queue.append([stamps,held,entry[2]+[ticket]])
	return []

func restore(s,value):
	pinned = value if value is int and possible(s,value) else -1

static func available(s) -> bool:
	return not s.celebrated and s.level<4 and s.stamps.count(2)+s.stamps.count(3)<2

func begin(ui):
	if not available(ui.s): return
	selected = pinned
	if selected<0:
		for line in range(3,6):
			if possible(ui.s,line):
				selected = line
				break
	ui.open("sister_plan")

func key(ui,code: int):
	if ui.page!="sister_plan" or ui.game.moving or ui.game.driver: return
	var s = ui.s
	if code==KEY_ESCAPE:
		ui.open("town_plans")
	elif code in [KEY_1,KEY_2,KEY_3] and possible(s,code-KEY_1+3):
		selected = code-KEY_1+3
		ui.open("sister_plan")
	elif code==KEY_P and possible(s,selected):
		pinned = -1 if pinned==selected else selected
		ui.game.store_progress()
		ui.game.refresh()
		ui.open("sister_plan")
	elif code==KEY_D and can_drive(s):
		var tickets := route(s,selected)
		if not tickets: return
		pinned = selected
		ui.chapter.depart(tickets.front())

static func can_drive(s) -> bool:
	return not s.done and s.reminder()<0 and s.reminder(1)<0 and s.district.pledge<0 and s.album.selected<0 and s.letters.draft<0 and s.introductions.invited<0 and not s.story_pin and s.parcels.handcar<0

func page(ui):
	var s = ui.s
	var c = s.council
	ui.heading("Sister towns")
	ui.copy("Finish two towns’ second projects on the same day. Choose a line to compare schedules. Pass optional flags to keep these dates.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var tickets := []
	for line in range(3,6):
		var path := route(s,line)
		var ticket: int = c.KEYS[line]
		var a := ticket/3
		var b := ticket%3
		var status := "Already opened" if maxi(s.stamps[a],s.stamps[b])>=2 else "Both need the same car"
		if path: status = "Today" if path.size()==1 else "%d trips"%path.size()
		var title: String = "%d    "%(line-2)+c.NAMES[line]+"\n"+c.NAMES[a]+" + "+c.NAMES[b]+"\n"+status
		var button = ui.button(row,title,key.bind(ui,KEY_1+line-3),ui.RED if line==selected else ui.GREEN)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not path
		if line==selected: tickets = path
	if tickets:
		var pair: int = c.KEYS[selected]
		var goods := [0,0,0]
		goods[pair/3] = 1
		goods[pair%3] = 1
		ui.label(ui.sheet,"♥    "+c.NAMES[selected]+"    /    Two gold stops earn +"+c.quantities(goods)+" and a winter crew",17,ui.GREEN,true)
		ui.copy("After choosing home, drive this line. Each work increases the other town’s shipment up to three. Three works in both towns let the crew exchange six wagons.")
		var future = s
		for i in tickets.size():
			var ticket: int = tickets[i]
			var p := ticket/3
			var f := ticket%3
			var detail: String = "Day %d    "%future.day+c.NAMES[p]+"    /    "+future.request(0,p)+"    +    "+c.NAMES[f]+"    /    "+future.request(1,f)
			ui.label(ui.sheet,detail,16,ui.INK,true)
			future = future.next_day(ticket)
		ui.label(ui.sheet,"Open together    /    "+preload("res://booking_preview.gd").WORK[pair/3][1]+" and "+preload("res://booking_preview.gd").WORK[pair%3][1],17,ui.GREEN,true)
		var ready := can_drive(s)
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		ui.button(tools,"P    Unpin" if pinned==selected else "P    Pin plan",key.bind(ui,KEY_P),ui.GREEN)
		var departure := "D    Drive today’s train and keep this plan" if tickets.size()>1 else "D    Drive today’s train and link the towns"
		var button = ui.button(tools,departure if ready else "Finish your current booking first",key.bind(ui,KEY_D),ui.RED)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not ready
	else:
		ui.copy("This railway can no longer open two second projects together. You can still choose any qualified home and sign a freight partner.")
	ui.button(ui.sheet,"Esc    Back to town plans",key.bind(ui,KEY_ESCAPE),ui.INK)
