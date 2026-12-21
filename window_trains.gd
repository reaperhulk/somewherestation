extends RefCounted

# Each hook rides once in each car. Reading the rail from the other end
# exchanges Red Bluff and Cottonwood without changing Pia's instructions.
const HOOKS := [[0,1],[2,0],[3,2],[1,3]]
const TOWNS := [0,1,2,2]
const CLUES := [
	"“My coach is the bird on the far left. My freight is its next-door neighbor.”",
	"“My first coach goes by freight today. For the new coach, count two hooks to its right.”",
	"“The bird that hasn’t ridden yet gets the coach. The last coach can carry its trunk.”",
	"“Every bird gets one turn in each car. Who’s still waiting for a seat? Who owes me a load?”"
]
const LETTERS := [
	"“I punched the tickets with Dr. Chen’s buttonhook. Please tell him it was already bent.”",
	"“I made a tunnel out of the good blanket. The nurses have to whistle to get in.”",
	"“I walked as far as the lift today. I could see your hat before I saw the engine.”",
	"“Look up! That’s me in the lift with the red scarf. I’m coming down to punch your ticket.”"
]
const Track = preload("res://table_track.gd")
# Zero denotes a tabletop ticket, with its working layout retained as a receipt.
var tables := [[],[],[],[]]
var days := []
var solved := false
var coach := -1
var missed := false

func key(birds,i: int) -> int:
	var pair: Array = HOOKS[i]
	return 3*TOWNS[birds.order[pair[0]]]+TOWNS[birds.order[pair[1]]]

func deliver(s,notes: Array):
	if not solved or s.day<=s.birds.dates[4]: return
	if s.manifest[0]*3+s.manifest[1]!=key(s.birds,days.size()): return
	tables[days.size()] = []
	days.append(s.day)
	solved = false
	notes.append("Pia’s Railway    •    %d of 4    /    Shift B"%days.size())

func restore(s,data: Variant):
	if not s.birds.dates[4] or not data is Array or data.size() not in [2,3]: return
	if not data[0] is Array or data[0].size()>4 or not data[1] is bool: return
	if not s.integers(data[0],data[0].size(),0) or (data[1] and data[0].size()==4): return
	var saved := [[],[],[],[]]
	if data.size()==3:
		if not data[2] is Array or data[2].size()!=4: return
		for i in 4:
			if not data[2][i] is Array: return
			if data[2][i].is_empty(): continue
			var track := Track.new(i)
			if not track.resume(data[2][i]): return
			if i<data[0].size():
				if data[0][i]!=0 or not track.trace(): return
			elif i!=data[0].size() or not data[1]: return
			saved[i] = track.turns
	var last: int = s.birds.dates[4]
	for i in data[0].size():
		var day: int = data[0][i]
		if day==0:
			if not saved[i]: return
			continue
		if day<=last or day>=s.day: return
		var fare := key(s.birds,i)
		for entry in s.register.entries:
			if entry.day==day and (entry.get("train")!="bend" or entry.pair!=[fare/3,fare%3]): return
		last = day
	tables = saved
	days = data[0].duplicate()
	solved = data[1]

func choose(ui,hook: int):
	if ui.page!="window_trains" or solved or days.size()==4 or hook not in range(4): return
	missed = false
	if coach<0: coach = hook
	else:
		solved = [coach,hook]==HOOKS[days.size()]
		missed = not solved
		coach = -1
		if solved: ui.game.store_progress()
	ui.game.desk_sound(preload("res://audio/atlas_bell.wav"),1.27-.08*ui.s.birds.OZ[ui.s.birds.order[hook]])
	ui.open("window_trains")

func tabletop(ui,stage: int):
	if ui.page!="window_trains" or ui.game.moving: return
	if days.size()!=4 and (not solved or stage!=days.size()): return
	ui.table_stage = stage
	ui.open("table_track")

func task(s) -> String:
	if days.size()==4: return "Meet Pia at the lift"
	if not solved: return "Solve ticket "+str(days.size()+1)
	if s.album.selected>=0: return "Finish the photograph first"
	if s.district.pledge>=0: return "Finish the donation first"
	var fare := key(s.birds,days.size())
	if s.manifest==[fare/3,fare%3]: return "Ride" if s.done==7 else "Fill tender"
	return "Rebook" if s.done&3 else "Book"

func page(ui):
	var s = ui.s
	var birds = s.birds
	var n := days.size()
	ui.heading("Pia’s Railway    /    "+("The last letter" if n==4 else "Ticket %d of 4"%(n+1)))
	if n==4:
		for j in 4:
			receipt(ui,j)
			ui.copy(LETTERS[j])
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 4:
			ui.button(row,"Model "+str(i+1),tabletop.bind(ui,i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(ui.sheet,"Meet Pia at the lift",ui.view.bind(ui.game.bend_stop.meet_pia.bind(ui.game)),ui.RED)
	else:
		if n==0: ui.copy("“I’m Pia. I live by the clinic window. I’ve made a railway up here, too. Will you run my trains down there?”")
		else:
			receipt(ui,n-1)
			ui.copy(LETTERS[n-1])
		ui.copy(CLUES[n])
		var rail = preload("res://bird_rail.gd").new()
		rail.birds = birds
		rail.tickets = self
		rail.custom_minimum_size.y = 158
		ui.sheet.add_child(rail)
		if solved:
			ui.button(ui.sheet,"Run Pia’s model    /    Earn the letter without a fare",tabletop.bind(ui,n),ui.RED)
			if s.album.selected>=0 or s.district.pledge>=0: ui.copy(task(s)+".")
			else:
				birds.ticket(ui)
				if s.reminder(1)>=0: ui.copy("Rebooking clears tomorrow’s pencil note.")
		else:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for j in 4:
				var b = ui.button(row,"%d    %s"%[j+1,birds.NAMES[birds.order[j]]],choose.bind(ui,j),ui.RED if j==coach else ui.INK)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var prompt := "Choose the coach, then freight. Click or press 1–4."
			if coach>=0: prompt = "Coach   •   "+birds.NAMES[birds.order[coach]]+"      /      Now choose freight."
			elif missed: prompt = "Try again. Each bird rides once in each car. Pick the coach first."
			ui.copy(prompt)
	ui.button(ui.sheet,"Four Little Birds    /    Esc",ui.open.bind("birds"),ui.INK)

func receipt(ui,i: int):
	var b = ui.s.birds
	var pair: Array = HOOKS[i]
	var date := "Model" if not days[i] else "Day %d"%days[i]
	ui.label(ui.sheet,"%s    •    %s coach    /    %s freight"%[date,b.NAMES[b.order[pair[0]]],b.NAMES[b.order[pair[1]]]],18,ui.GREEN,true)
