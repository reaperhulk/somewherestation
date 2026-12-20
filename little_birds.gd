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

func deliver(s,train: String,notes: Array):
	if train!="bend" or not unlocked(s) or s.register.punches.bend>=s.day: return
	if dates[4]:
		pia.deliver(s,notes)
		return
	var i := KEYS.find(s.manifest[0]*3+s.manifest[1])
	if i<0 or dates[i] or (i==4 and (count()!=4 or not balanced())): return
	dates[i] = s.day
	if i==4:
		picked = -1
		notes.append("Four Little Birds    •    Meet Pia at the clinic window with Shift B.")
	else:
		notes.append("Four Little Birds    •    "+NAMES[i]+"    /    "+str(count())+" of 4    •    Shift B")

func restore(s,data: Variant):
	if not unlocked(s) or not data is Array or data.size()!=2: return
	if not s.integers(data[0],5,0) or not s.integers(data[1],4,0): return
	for i in 4:
		if i not in data[1]: return
	for i in 5:
		var day: int = data[0][i]
		if not day: continue
		if day<=s.register.punches.bend or day>=s.day or data[0].count(day)!=1: return
		for entry in s.register.entries:
			if entry.day==day and (entry.get("train")!="bend" or entry.pair!=[KEYS[i]/3,KEYS[i]%3]): return
	if data[0][4] and (0 in data[0] or data[0][4]!=data[0].max()): return
	if 0 in data[0].slice(0,4) and data[1]!=order: return
	order = data[1].duplicate()
	if data[0][4] and not balanced():
		order = [0,1,2,3]
		return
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
	var days := dates.slice(0,4)
	days.sort()
	for day in days:
		if not day: continue
		var i := dates.find(day)
		ui.label(ui.sheet,"Day %d    •    %s    /    %d oz"%[day,NAMES[i],OZ[i]],18,ui.GREEN,true)
		ui.copy(LETTERS[i])
	ui.button(ui.sheet,"Back to the birds    /    Esc",ui.open.bind("birds"),ui.INK)
