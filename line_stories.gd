extends RefCounted

# Keep only the return destination. Rebuild every chapter from the railway,
# including after a restore or a trip booked outside this sheet.
var from_notes := false

func west(s) -> Array:
	var j = s.juniper
	if s.bluff_street.count()<5: return ["Bluff Street",s.bluff_street.count(),5,"bluff_book","Open the next shop"]
	if s.parcels.total()<10:
		return ["Return parcels",s.parcels.total(),10,"parcels","Deliver the waiting parcel" if s.parcels.waiting()>=0 else "Collect a parcel on the west line"]
	if j.count()<4: return ["Juniper Halt",j.count(),4,"halt","Bring the builders"]
	if j.party()<4: return ["Juniper picnic",j.party(),4,"halt","Invite the builders back"]
	if j.signatures()<4: return ["Four signatures",j.signatures(),4,"halt","Sign Rosa’s photograph"]
	if j.pieces()<4: return ["The fifth signature",j.pieces(),4,"badge","Hire the porter" if not j.badge else "Bring a piece of the badge"]
	if j.torn.total()<4: return ["Torn tags",j.torn.total(),4,"tags","Return the luggage" if j.torn.checked>=0 else "Read the next torn tag"]
	var count: int = j.calls.days.size()
	return ["The last call",count,4,"calls","Watch the quartet" if count==4 else ("Book the next guest" if j.calls.pending()>=0 else "Arrange the whistles")]

func east(s) -> Array:
	if s.orchard.count()<6: return ["Orchard songbook",s.orchard.count(),6,"orchard","Gather apples for the bridge"]
	var house = s.packing
	var n: int = house.dates.size()
	if n<3: return ["Packing house",n,3,"packing",house.WORK[n]]
	n = house.casks.dates.size()
	if n<3:
		var task := "Balance the car"
		if house.casks.balanced(): task = "Book the train" if not house.ready(s) else "Ready to depart"
		return ["Five casks",n,3,"casks",house.casks.TITLES[n]+"   •   "+task]
	if not house.book_open(): return ["Three tin cups",house.verses,3,"cups","Echo the next phrase"]
	if s.sundays.unlocked(s):
		n = s.sundays.guests.size()
		if n==9:
			var chair = house.chair
			var k: int = chair.keys.size()
			var next: String = chair.TITLES[k] if k<3 else "Visit the table"
			if chair.choice>=0: next = chair.NAMES[chair.choice]
			return ["The little chair",k,3,"joinery",next]
		var task: String = s.sundays.ROLES[n%3]
		if s.sundays.invited>=0: task = "Bring "+s.letters.WRITERS[s.sundays.invited]
		return ["One more place",n,9,"sundays",task]
	var book = house.book
	n = book.dates.size()
	return ["The sandwich book",n,3,"sandwich","Read the recipes" if n==3 else ("Pack lunch" if book.solved() else book.TITLES[n])]

func creek(s) -> Array:
	var f = s.ferry
	if f.dates.size()<4: return ["The Ferry Bell",f.dates.size(),4,"wire",f.TITLES[f.dates.size()]]
	var boat = f.crossing
	if boat.best.size()<3: return ["The Last Ferry",boat.best.size(),3,"boat",boat.NAMES[boat.chapter]+("   •   Next crossing" if boat.won() else "")]
	var n: int = f.market.slips.size()
	return ["Market Day",n,6,"market","Read the six receipts" if n==6 else ("Start a market round" if not n else "Next coach to "+s.TOWNS[f.market.slips.back()[2]])]

func letters(s) -> Array:
	if s.postmarks.mask!=511: return ["Postmarks",s.postmarks.count(),9,"postmarks","Complete the album"]
	var rounds = s.postmarks.rounds
	var n: int = rounds.count()
	return ["Round-robin letters",n,6,"round_letters",rounds.hint() if rounds.active>=0 else ("Read the returned letters" if n==6 else "Choose a letter")]

func rows(ui) -> Array:
	var s = ui.s
	var list := []
	if ui.game.bluff: list.append(west(s))
	if s.stamps[1]==3: list.append(east(s))
	if ui.game.bluff and s.level>=3: list.append(creek(s))
	if s.replies==7: list.append(letters(s))
	if s.fair.opened:
		var flags = s.fair.flags
		var i: int = flags.commission
		var task := "Invite a group back" if flags.count()<18 else "See the full string"
		if i>=0: task = "Invitation   •   "+flags.STORIES[i][0]
		list.append(["Fair bunting",flags.count(),18,"bunting",task])
	return list

func back(ui):
	if from_notes: ui.open("notes")
	else: ui.close()

func choose(ui, index: int):
	var list := rows(ui)
	if index<0 or index>=list.size(): return
	var page: String = list[index][3]
	if ui.cover.visible: ui.cover.enter_station()
	match page:
		"wire","boat","market":
			ui.work_switch()
			ui.switch_panel.toggle_wire()
			if page=="boat": ui.switch_panel.crossing()
			elif page=="market": ui.switch_panel.market_day()
		"cups": ui.play_cups()
		"round_letters":
			var rounds = ui.s.postmarks.rounds
			if rounds.active>=0: rounds.read(ui,rounds.active)
			else: ui.open(page)
		_: ui.open(page)

func build(ui, previous: String):
	if previous!="bunting": from_notes = previous=="notes"
	var list := rows(ui)
	ui.heading("Along the line    /    Day %d"%ui.s.day)
	ui.copy("Choose a story or press its number. Your tickets stay as booked.")
	for i in list.size():
		var row: Array = list[i]
		var b: Button = ui.button(ui.sheet,"%d     %s     /     %d of %d"%[i+1,row[0],row[1],row[2]],choose.bind(ui,i),ui.INK if row[1]==row[2] else ui.GREEN)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(690,46)
		var strip := Punches.new()
		strip.done = row[1]
		strip.total = row[2]
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ui.label(ui.sheet,"        "+row[4],16,ui.INK)
	ui.button(ui.sheet,"Station notes    /    Esc" if from_notes else "Back to the train    /    Esc",back.bind(ui),ui.INK)

class Punches extends Control:
	var done: int
	var total: int
	func _draw():
		var start := Vector2(size.x-31-(total-1)*17,size.y*.5)
		draw_line(start,Vector2(size.x-31,start.y),Color("93a69b"),2.)
		for i in total:
			var p := start+Vector2.RIGHT*i*17
			draw_circle(p,6.,Color("f4ddab"),true,-1,true)
			draw_circle(p,4.5,Color("d88a36" if i<done else "183637"),true,-1,true)
			if i<done: draw_circle(p,2.,Color("fff1c5"),true,-1,true)
