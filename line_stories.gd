extends RefCounted

# Save the line, never a row number or a chapter. New lines can move
# the buttons and trips booked elsewhere can finish whole chapters.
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

func bend(s) -> Array:
	if not s.birds.unlocked(s):
		if s.stamps[2]<3:
			var next := "Fountain" if s.stamps[2]==1 else "Clinic"
			return ["Silver Bend",s.stamps[2]+int(s.register.punches.has("bend")),4,"bend",next+"   •   "+s.charter.needs(s,2)]
		return ["Silver Bend",3,4,"bend","Ride the Silver Bend train to meet Dr. Chen"]
	var n: int = s.birds.count()
	var task := "Choose a bird"
	if n==5: return ["Pia’s Railway",s.birds.pia.days.size(),4,"window_trains",s.birds.pia.task(s)]
	elif n==4: task = "Hang the birds" if s.birds.balanced() else "Balance the rail"
	if n<5:
		if s.album.selected>=0: task = "Finish the photograph first"
		elif s.district.pledge>=0: task = "Finish the donation first"
		elif (s.done&3)==3:
			var i: int = s.birds.KEYS.find(s.manifest[0]*3+s.manifest[1])
			if i>=0 and not s.birds.dates[i] and (i<4 or (n==4 and s.birds.balanced())):
				task = ("Ride" if s.done==7 else "Fill tender")+"   •   "+(s.birds.NAMES[i] if i<4 else "Hang the birds")
	return ["Four Little Birds",n,5,"birds",task]

func rows(ui) -> Array:
	var s = ui.s
	var list := []
	if ui.game.bluff: list.append(west(s)+["west"])
	if s.stamps[1]==3: list.append(east(s)+["east"])
	if ui.game.bluff and s.level>=3: list.append(creek(s)+["creek"])
	if s.replies==7: list.append(letters(s)+["letters"])
	if s.stamps[2] and ui.game.bend_stop: list.append(bend(s)+["bend"])
	if s.fair.opened:
		var flags = s.fair.flags
		var i: int = flags.commission
		var task := "Invite a group back" if flags.count()<18 else "See the full string"
		if i>=0: task = "Invitation   •   "+flags.STORIES[i][0]
		list.append(["Fair bunting",flags.count(),18,"bunting",task,"fair"])
	return list

func progress(row: Array) -> String:
	return "%d of %d"%[row[1],row[2]]+(" trips" if row[3] in ["birds","window_trains"] else "")

func pinned(ui) -> Array:
	if ui.s.story_pin!="":
		for row in rows(ui):
			if row[5]==ui.s.story_pin: return row
	return []

func resume(ui):
	var list := rows(ui)
	for i in list.size():
		if list[i][5]==ui.s.story_pin:
			choose(ui,i)
			return

func pin_focused(ui):
	var control = ui.get_viewport().gui_get_focus_owner()
	if control and control.has_meta("line"): toggle(ui,control.get_meta("line"))

func toggle(ui,line: String):
	if ui.page!="line_stories": return
	var old: String = ui.s.story_pin
	ui.s.story_pin = "" if old==line else line
	if not ui.game.store_progress():
		ui.s.story_pin = old
		return
	ui.game.desk_sound(preload("res://audio/clack.wav"))
	ui.open("line_stories")
	for item in ui.sheet.get_children():
		if item is HBoxContainer and item.get_child(0).get_meta("line")==line:
			item.get_child(0).grab_focus()

func focus(ui,choices: Array):
	var first: Button = choices[0]
	for i in choices.size()-1:
		var b: Button = choices[i]
		var pin: Button = b.get_parent().get_child(1)
		b.focus_neighbor_right = b.get_path_to(pin)
		pin.focus_neighbor_left = pin.get_path_to(b)
		pin.focus_neighbor_top = pin.get_path_to(choices[i-1])
		pin.focus_neighbor_bottom = pin.get_path_to(choices[i+1])
		pin.focus_previous = pin.get_path_to(b)
		pin.focus_next = pin.focus_neighbor_bottom
		choices[i+1].focus_previous = choices[i+1].get_path_to(pin)
		b.focus_next = b.focus_neighbor_right
		if b.get_meta("line")==ui.s.story_pin: first = b
	first.grab_focus()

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
	if previous not in ["bunting","line_stories"]: from_notes = previous=="notes"
	var list := rows(ui)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Along the line    /    Day %d"%ui.s.day)
	ui.copy("Press a number to open a story. Pin one with P to resume it from the title screen.")
	for i in list.size():
		var row: Array = list[i]
		var pair := HBoxContainer.new()
		ui.sheet.add_child(pair)
		var marked: bool = row[5]==ui.s.story_pin
		var b: Button = ui.button(pair,"%d     %s     /     %s"%[i+1,row[0],progress(row)],choose.bind(ui,i),ui.INK if row[1]==row[2] else ui.GREEN)
		var pin: Button = ui.button(pair,"Unpin" if marked else "Pin",toggle.bind(ui,row[5]),ui.RED if marked else ui.INK)
		pin.custom_minimum_size.x = 96
		pin.tooltip_text = ("Unpin " if marked else "Pin ")+row[0]+"    /    P"
		for node in [b,pin]: node.set_meta("line",row[5])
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
