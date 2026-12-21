extends RefCounted

# Two visitors carry their birds. The larger carvings travel by boxcar.
const KEYS := [6,7,2,5,8]
const NAMES := ["Wren","Finch","Jay","Quail"]
const OZ := [1,2,3,5]
const LETTERS := [
	"Marta brought a wren in her hat. I heard her asking it to sit still all the way up the lift.",
	"Mrs. Reed’s finch has a yellow breast. She mixed the paint from the last of the schoolhouse trim.",
	"The blue jay came wrapped in a Red Bluff price list. Three cents for a pencil. No price at all for a bird.",
	"Under the quail, every child in Cottonwood carved a little X. There was just room for mine."
]
const Case = preload("res://bird_case.gd")
const START := [1,3,2,1]
var turns := START.duplicate()
var pin := 0
var open_rail := false
var pia := preload("res://window_trains.gd").new()
var dates := [0,0,0,0,0]
var order := [0,1,2,3]
var picked := -1

func unlocked(s) -> bool:
	return s.stamps[2]==3 and s.register.punches.has("bend")

func count() -> int:
	return 5-dates.count(0)

func pull(start: int) -> int:
	return OZ[order[start]]*2+OZ[order[start+1 if start==0 else start-1]]

func balanced() -> bool:
	return pull(0)==pull(3)

func packed() -> bool:
	return 0 not in Case.layout(turns)

func turn(ui,i: int):
	if ui.page!="bird_case" or count()>=4 or packed(): return
	turns[i] = (turns[i]+1)%4
	pin = i
	ui.game.desk_sound(preload("res://audio/atlas_bell.wav"),1.27-OZ[i]*.08)
	ui.game.store_progress()
	ui.open("bird_case")

func case_page(ui):
	ui.heading("Four Little Birds    /    The traveling case")
	var board := Case.new()
	board.custom_minimum_size = Vector2(515,264)
	board.birds = self
	board.ui = ui
	ui.sheet.add_child(board)
	if packed():
		ui.copy("“Everything fits. I’ll ride with the key. Send the case in the boxcar.”    — Marta")
		var s = ui.s
		var replace: bool = (s.done&3)!=0 and s.manifest!=[2,2]
		var title := "Rebook and ride" if replace else "Send case and ride"
		ui.button(ui.sheet,title+"    /    Both cars to Silver Bend    +$%d"%s.pair_quote(2,2),send_case.bind(ui),ui.RED).disabled = s.album.selected>=0 or s.district.pledge>=0
		if ui.s.album.selected>=0 or ui.s.district.pledge>=0: ui.copy("Finish your photograph or donation first.")
		elif s.manifest!=[2,2] and s.reminder(1)>=0: ui.copy("Rebooking clears tomorrow’s pencil note.")
	else:
		ui.copy("Turn the four felt liners to cover every square once. Click a pin or press 1–4. Each turn is saved.")
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 4:
			ui.button(row,str(i+1)+"   "+NAMES[i],turn.bind(ui,i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the birds    /    Esc",ui.open.bind("birds"),ui.INK)

func send_case(ui):
	var s = ui.s
	if ui.page!="bird_case" or count()>=4 or not unlocked(s) or not packed(): return
	if ui.game.moving or s.album.selected>=0 or s.district.pledge>=0: return
	if s.manifest!=[2,2]: preload("res://planner.gd").reserve_plan(ui,8,-1,false)
	if s.manifest!=[2,2]: return
	if s.done!=7: ui.game.act(2)
	ui.game.run_bend()
	if ui.game.moving:
		open_rail = true
		ui.ride_map.toggle_tour()

func deliver(s,train: String,notes: Array):
	if train!="bend" or not unlocked(s) or s.register.punches.bend>=s.day: return
	if dates[4]:
		pia.deliver(s,notes)
		return
	var i := KEYS.find(s.manifest[0]*3+s.manifest[1])
	if i==4 and count()<4 and packed():
		var remaining := 4-count()
		for j in 4:
			if not dates[j]: dates[j] = s.day
		notes.append("Four Little Birds    •    Case delivered (%d)    /    Shift B to balance the rail"%remaining)
		return
	if i<0 or dates[i] or (i==4 and (count()!=4 or not balanced())): return
	dates[i] = s.day
	if i==4:
		picked = -1
		notes.append("Four Little Birds    •    Meet Pia at the clinic window with Shift B.")
	else:
		notes.append("Four Little Birds    •    "+NAMES[i]+"    /    "+str(count())+" of 4    •    Shift B")

func restore(s,data: Variant):
	if not unlocked(s) or not data is Array or data.size() not in [2,3]: return
	if not s.integers(data[0],5,0) or not s.integers(data[1],4,0): return
	for i in 4:
		if i not in data[1]: return
	var saved := START.duplicate()
	if data.size()==3:
		if not s.integers(data[2],4,0) or data[2].max()>3: return
		saved = data[2].duplicate()
	var complete := 0 not in Case.layout(saved)
	var arrivals: Array = data[0].slice(0,4)
	var last: int = arrivals.max()
	for i in 5:
		var day: int = data[0][i]
		if not day: continue
		if day<=s.register.punches.bend or day>=s.day: return
		var shared: bool = i<4 and complete and day==last and 0 not in arrivals
		if data[0].count(day)!=1 and (not shared or day==data[0][4]): return
		for entry in s.register.entries:
			if entry.day!=day: continue
			if entry.get("train")!="bend": return
			if shared and entry.pair==[2,2]: continue
			if data[0].count(day)!=1 or entry.pair!=[KEYS[i]/3,KEYS[i]%3]: return
	if data[0][4] and (0 in data[0] or data[0][4]!=data[0].max()): return
	if 0 in data[0].slice(0,4) and data[1]!=order: return
	order = data[1].duplicate()
	if data[0][4] and not balanced():
		order = [0,1,2,3]
		return
	turns = saved
	dates = data[0].duplicate()

func swap(ui,i: int):
	if ui.page!="birds" or count()!=4: return
	if picked<0: picked = i
	else:
		var held: int = order[picked]
		order[picked] = order[i]
		order[i] = held
		picked = -1
		ui.game.store_progress()
	ui.game.desk_sound(preload("res://audio/atlas_bell.wav"),1.27-OZ[order[i]]*.08)
	ui.open("birds")

func take(ui,i: int):
	var s = ui.s
	if not unlocked(s) or ui.game.moving or s.album.selected>=0 or s.district.pledge>=0: return
	if i<0:
		if ui.page!="window_trains" or not pia.solved: return
	elif ui.page!="birds" or dates[i] or (i==4 and (count()!=4 or not balanced())): return
	var key: int = pia.key(self,pia.days.size()) if i<0 else KEYS[i]
	if s.manifest!=[key/3,key%3]:
		preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	elif s.done!=7: ui.game.act(2)
	else:
		ui.game.run_bend()
		if ui.game.moving: ui.ride_map.toggle_tour()
		return
	ui.open("window_trains" if i<0 else "birds")

func ticket(ui,i := -1):
	var s = ui.s
	var key: int = pia.key(self,pia.days.size()) if i<0 else KEYS[i]
	var pair := [key/3,key%3]
	var action := "Book"
	if s.manifest==pair: action = "Ride" if s.done==7 else "Fill tender"
	elif s.done&3: action = "Rebook"
	var name_text: String = "Pia’s train" if i<0 else (NAMES[i] if i<4 else "Hang the birds")
	var title := "%s    •    %s    /    %s coach, %s freight    +$%d"%[action,name_text,s.TOWNS[pair[0]],s.TOWNS[pair[1]],s.pair_quote(pair[0],pair[1])]
	var b = ui.button(ui.sheet,title,take.bind(ui,i),ui.RED if action=="Ride" else ui.GREEN)
	b.disabled = s.album.selected>=0 or s.district.pledge>=0
	return b

func page(ui):
	var n := count()
	ui.heading("Four Little Birds    /    "+("Clinic window" if n==5 else "%d of 4 birds"%n))
	if n<4:
		ui.copy("“Our youngest patient watches the ceiling for hours. Could we give her something to watch outside the window?”    — Dr. Chen")
		if n<3 or packed():
			ui.button(ui.sheet,"Send the packed case" if packed() else "Pack the case    /    Bring %d birds in one trip"%(4-n),ui.open.bind("bird_case"),ui.RED)
		for i in 4:
			if dates[i]: ui.label(ui.sheet,"Day %d    •    %s    /    %d oz"%[dates[i],NAMES[i],OZ[i]],18,ui.GREEN,true)
			else: ticket(ui,i)
		if n: ui.copy(LETTERS[dates.find(dates.max())])
	else:
		if n==4:
			ui.copy("“The rail tips toward the heavier side. The two outside hooks pull twice as hard. Can you make it hang level?”    — Dr. Chen")
		else:
			ui.copy("“She watched them for an hour. When the wind stopped she blew a great raspberry, and the wren began to turn again.”    — Dr. Chen")
		var rail = preload("res://bird_rail.gd").new()
		rail.birds = self
		rail.custom_minimum_size.y = 158
		ui.sheet.add_child(rail)
		if n==4:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for j in 4:
				var b = ui.button(row,"%d    %s    %d oz"%[j+1,NAMES[order[j]],OZ[order[j]]],swap.bind(ui,j),ui.RED if j==picked else ui.INK)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.copy("Choose two hooks to swap birds. Click or press 1–4." if picked<0 else "Holding the "+NAMES[order[picked]]+". Choose another hook to swap, or the same one to put it back.")
			if balanced(): ticket(ui,4)
		else:
			ui.button(ui.sheet,"Day %d    •    Watch the birds    /    ♪ A Little Air"%dates[4],ui.view.bind(ui.game.bend_stop.bird_view.bind(ui.game)),ui.RED)
			ui.button(ui.sheet,"Pia’s Railway    /    %d of 4 tickets"%pia.days.size(),ui.open.bind("window_trains"))
	if n<4 or (n==4 and balanced()):
		if ui.s.album.selected>=0 or ui.s.district.pledge>=0: ui.copy("Finish your photograph or donation first.")
		elif ui.s.reminder(1)>=0: ui.copy("Rebooking clears tomorrow’s pencil note.")
		else: ui.copy("Sets both fares. Take the Silver Bend train to deliver.")
	var nav := HBoxContainer.new()
	ui.sheet.add_child(nav)
	if n: ui.button(nav,"Delivery notes",ui.open.bind("bird_notes")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(nav,"Silver Bend    /    Esc",ui.open.bind("bend"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func notes_page(ui):
	ui.heading("Four Little Birds    /    Delivery notes")
	var birds := [0,1,2,3]
	birds.sort_custom(func(a,b): return dates[a]<dates[b] or (dates[a]==dates[b] and a<b))
	for i in birds:
		var day: int = dates[i]
		if not day: continue
		ui.label(ui.sheet,"Day %d    •    %s    /    %d oz"%[day,NAMES[i],OZ[i]],18,ui.GREEN,true)
		ui.copy(LETTERS[i])
	ui.button(ui.sheet,"Back to the birds    /    Esc",ui.open.bind("birds"),ui.INK)
