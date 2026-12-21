extends RefCounted

# Each wrapper records a trial recipe and the number of ingredients
# remembered correctly. The same comparisons drive the slate and dispatch.
const MENU := [["Rye","Wheat","Cornbread"],["Ham","Cheese","Egg"],["Pickle","Chile","Mustard"]]
const TRIALS := [
	[[0,0,1,1],[0,1,0,0],[1,1,2,2]],
	[[0,1,0,2],[0,1,1,1],[1,1,2,1]],
	[[0,0,1,2],[0,0,2,1],[1,0,1,1],[1,2,0,1]]
]
const PAIRS := [1,7,4]
const TITLES := ["He missed the mustard","The other half","The schoolhouse special"]
const LETTERS := [
	"“My brother keeps the wrapper from Red Bluff in his hat. We tried three sandwiches. I wrote down how many ingredients he got right each time.”",
	"“He cut it on the slant, same as when we were little. Now he wants to make the one I used to trade him for half of his.”",
	"“She says I owe her thirty years of lunches. The children want their own sandwich on the board before I start paying her back.”"
]
const REPLIES := [
	"He found the mustard on his cuff. His sister had brought a clean shirt, just in case.",
	"She gave him half without looking up. For a minute they were ten and twelve, sitting on the school steps.",
	"The children made a book of all three. They left a blank page for anyone who comes to Sunday lunch alone."
]
var dates := []
var picks := [0,0,0]
var focus := 0

func matches(trial: Array, choice: Array) -> int:
	var n := 0
	for j in 3:
		if trial[j]==choice[j]: n += 1
	return n

func fits(i: int, choice: Array) -> bool:
	for trial in TRIALS[i]:
		if matches(trial,choice)!=trial[3]: return false
	return true

func solved() -> bool:
	return dates.size()<3 and fits(dates.size(),picks)

func recipe(i: int) -> String:
	for code in 27:
		var choice := [code/9,code/3%3,code%3]
		if fits(i,choice): return "%s   ·   %s   ·   %s"%[MENU[0][choice[0]],MENU[1][choice[1]],MENU[2][choice[2]]]
	return ""

func restore(s, previous: int, data: Variant):
	if not data is Array or data.size()!=2 or not data[0] is Array or data[0].size()>3: return
	if not s.integers(data[1],3,0) or data[1].max()>2 or (data[0].size()==3 and data[1].max()): return
	for i in data[0].size():
		var day = data[0][i]
		if not day is int or day<=previous or day>=s.day or not s.parcels.consistent(s,day,PAIRS[i]): return
		for entry in s.register.entries:
			if entry.day==day and entry.train!="flats": return
		previous = day
	dates = data[0].duplicate()
	picks = data[1].duplicate()

func cycle(ui, j: int):
	if dates.size()==3: return
	focus = j
	picks[j] = (picks[j]+1)%3
	ui.game.desk_sound(load("res://audio/cup_%d.wav"%j),1.0)
	ui.open("sandwich")
	ui.game.store_progress()

func status(ui, text: String):
	var note = ui.label(ui.sheet,text,17,ui.GREEN,true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.custom_minimum_size.y = 44

func page(ui):
	var i := dates.size()
	ui.heading("The sandwich book    /    %d of 3"%i)
	if i==3:
		for j in 3:
			ui.label(ui.sheet,"Day %d    •    "%dates[j]+recipe(j),19,ui.GREEN,true)
			ui.copy(REPLIES[j])
		if ui.s.sundays.unlocked(ui.s):
			ui.button(ui.sheet,"One more place    /    %d of 9"%ui.s.sundays.guests.size(),ui.open.bind("sundays"),ui.RED)
		ui.button(ui.sheet,"Sunday lunch",ui.view.bind(ui.game.lunch_view),ui.RED)
	else:
		ui.label(ui.sheet,TITLES[i],20,ui.GREEN,true)
		ui.copy(LETTERS[i])
		ui.copy("Right shows how many ingredients in each row belong in the recipe. Click below or press 1–3 until Your Try matches every number.")
		var slate := Slate.new()
		slate.custom_minimum_size = Vector2(616,60+TRIALS[i].size()*33)
		slate.book = self
		slate.index = i
		ui.sheet.add_child(slate)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for j in 3:
			var text: String = "%d    "%(j+1)+MENU[j][picks[j]]+"    ›"
			ui.button(row,text,cycle.bind(ui,j)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Keep the controls still as the last match turns into a ticket.
		var right := 0
		for trial in TRIALS[i]:
			if matches(trial,picks)==trial[3]: right += 1
		if not solved():
			status(ui,"%d of %d rows match"%[right,TRIALS[i].size()])
		elif ui.s.album.selected>=0 or ui.s.district.pledge>=0:
			status(ui,"Finish your photograph or donation first")
		else:
			for job in ui.branch_jobs.ranked(ui.s):
				if job.train=="flats":
					ui.button(ui.sheet,"Pack lunch    •    "+TITLES[i],ui.branch_jobs.choose.bind(ui,job),ui.RED)
					break
	var nav := HBoxContainer.new()
	ui.sheet.add_child(nav)
	if i: ui.button(nav,"Read at the table",ui.view.bind(ui.game.recipes_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if i: ui.button(nav,"See the plate",ui.view.bind(ui.game.plate_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(nav,"Packing house    /    Esc",ui.open.bind("packing"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

class Slate extends Control:
	var book
	var index: int

	func ink(x: float, y: float, text: String, tint: Color, height := 17):
		draw_string(ThemeDB.fallback_font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,height,tint)

	func _draw():
		var cream := Color("fff2ce")
		var gold := Color("ffcc73")
		draw_rect(Rect2(Vector2.ZERO,size),Color("97542d"))
		draw_rect(Rect2(Vector2(4,4),size-Vector2(8,8)),Color("193d38"))
		var col := [25,158,287,419,509]
		for j in 5: ink(col[j],30,["BREAD","FILLING","EXTRA","RIGHT","YOUR TRY"][j],gold,14)
		draw_line(Vector2(21,40),Vector2(size.x-21,40),Color("82a59a"),1.)
		for n in TRIALS[index].size():
			var trial: Array = TRIALS[index][n]
			var y: int = 65+33*n
			for j in 3: ink(col[j],y,MENU[j][trial[j]],cream)
			ink(col[3]+18,y,str(trial[3]),gold,19)
			var actual: int = book.matches(trial,book.picks)
			ink(col[4]+15,y,str(actual),cream,19)
			if actual==trial[3]:
				draw_polyline(PackedVector2Array([Vector2(546,y-8),Vector2(554,y-1),Vector2(568,y-16)]),gold,3.,true)
