extends RefCounted

# The six symbols name the three passenger groups and three shipments.
# Each clue refers to slots in the answer, then takes its wording from
# the group or load in that slot. Both columns are permutations.
const ORDERS := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const NAMES := ["Pupils","Gardeners","Boatmen","Ink","Seeds","Rope"]
const BEFORE := 0
const NEXT := 1
const WITH := 2
const APART := 3
const NEIGHBOR := 4
const LINKS := ["before","just before","on the same train as","on a different train from","immediately before or after"]
const CLUES := [
	[[3,BEFORE,4],[1,NEXT,5],[2,WITH,5],[0,APART,4]],
	[[1,NEIGHBOR,3],[0,BEFORE,5],[2,APART,4],[3,BEFORE,4]],
	[[0,APART,5],[3,NEXT,1],[2,NEIGHBOR,4],[3,BEFORE,4]]
]
const CHAPTERS := ["The shade map","A map of sounds","The long way home"]
const INTRO := [
	"The class wants a route a barefoot child can walk at noon. Mark every patch of shade.",
	"With their eyes shut, the pupils draw the valley by ear. They need three quiet stops.",
	"The children leave the tracks off their last map. Find the paths people take after the whistle."
]
const REPORTS := [
	["The school steps fit six pairs of bare feet.","The oldest pear tree casts a shadow across two fences.","Under the landing, the river paints moving squares of light."],
	["A loose shutter keeps time with the school bell.","The bees go quiet a moment before the wind turns.","A ferry chain sings a different note at each bank."],
	["The chalk trail ends at the back door of the bakery.","Two rows of trees part just wide enough for a handcart.","The ferry boy has worn a path to the hill where he can see the train."]
]
const ENDINGS := [
	"Edith pins the map low on the school gate. By noon a line of small footprints has followed it all the way to the river.",
	"Inés borrows the map for her father. He taps each sound on the kitchen table until his granddaughter guesses the stop.",
	"Mr. Bell unfolds all three sheets. A child points to an empty corner. “That’s where the next road goes.”"
]
var number := 0
var board := [0,1,2,3,4,5]
var sealed := false
var dates := []
var previous := 0
var echoes := 0
var favorite := -1

func displayed() -> int:
	return favorite if favorite>=0 else bound()-1

func hang(ui,chapter: int):
	if chapter not in range(bound()) or ui.game.moving or ui.s.stamps[1]<2: return
	favorite = chapter
	ui.game.store_progress()
	ui.view(ui.game.board_view)

func title() -> String:
	return "Sunday atlas    /    Sheet %d    •    %d of 3"%[number+1,dates.size()]

func solution(sheet := number) -> Array:
	var index := (sheet%36*13+22)%36
	var result: Array = ORDERS[index/6].duplicate()
	for town in ORDERS[index%6]: result.append(town+3)
	return result

func clues() -> Array:
	var answer := solution()
	var list := []
	for rule in CLUES[number%3]:
		list.append([answer[rule[0]],rule[1],answer[rule[2]]])
	return list

func matches(rule: Array) -> bool:
	var a := board.find(rule[0])%3
	var b := board.find(rule[2])%3
	match rule[1]:
		BEFORE: return a<b
		NEXT: return a+1==b
		WITH: return a==b
		APART: return a!=b
		NEIGHBOR: return absi(a-b)==1
	return false

func solved() -> bool:
	return clues().all(matches)

func swap_slot(index: int):
	if sealed or index not in range(6): return
	var other := index/3*3+(index+1)%3
	var old: int = board[index]
	board[index] = board[other]
	board[other] = old

# Place one symbol without disturbing the prefix already in order.
func hint() -> int:
	var answer := solution()
	for i in 6:
		if board[i]==answer[i]: continue
		var j := board.find(answer[i])
		return j if j-i==2 else i
	return -1

func route(i: int) -> int:
	return board[i]*3+board[3+i]-3

func rides(s,p: int,f: int) -> bool:
	return sealed and dates.size()<3 and s.district.pledge<0 and p in range(3) and f in range(3) and route(dates.size())==p*3+f

func task() -> String:
	var leg := dates.size()
	return "Sunday atlas    /    %s + %s"%[NAMES[board[leg]],NAMES[board[leg+3]].to_lower()]

func deliver(day: int) -> String:
	var result := task()
	dates.append(day)
	if dates.size()==3: result += "    •    "+CHAPTERS[number%3]+" complete"
	return result

func advance():
	if dates.size()!=3: return
	number += 1
	previous = dates.back()
	dates = []
	sealed = false
	board = [0,1,2,3,4,5]
	if board==solution(): swap_slot(0)

func pack() -> Array:
	return [number,board,sealed,dates,previous,echoes,favorite]

func restore(s,data: Variant):
	if not data is Array or data.size() not in [5,6,7]: return
	if not data[0] is int or data[0]<0 or data[0]>s.day/3: return
	if not data[1] is Array or data[1].size()!=6 or not data[2] is bool: return
	if not data[3] is Array or data[3].size()>3 or not data[4] is int: return
	for i in 6:
		if not data[1][i] is int or data[1][i] not in range(6) or data[1][i]/3!=i/3 or data[1].count(data[1][i])!=1: return
	var last: int = s.yard.openings.dates.max()
	if data[0]==0:
		if data[4]!=0: return
	else:
		if data[4]<last+data[0]*3 or data[4]>=s.day: return
		last = data[4]
	if not data[2] and not data[3].is_empty(): return
	var candidate = get_script().new()
	candidate.number = data[0]
	candidate.board = data[1].duplicate()
	if data[2] and not candidate.solved(): return
	for i in data[3].size():
		var day = data[3][i]
		if not day is int or day<=last or day>=s.day: return
		var key: int = candidate.route(i)
		for record in s.register.entries:
			if record.day==day and record.pair!=[key/3,key%3]: return
		last = day
	number = candidate.number
	board = candidate.board
	sealed = data[2]
	dates = data[3].duplicate()
	previous = data[4]
	echoes = 0
	if bound()>=2 and data.size()>=6 and data[5] is int and data[5] in range(4):
		echoes = data[5]
	favorite = -1
	if data.size()==7 and data[6] is int and data[6] in range(bound()):
		favorite = data[6]

func revise(ui, index: int):
	if index==6:
		if not solved(): return
		sealed = true
	elif index==7:
		advance()
	else:
		swap_slot(index)
	ui.game.store_progress()
	ui.open("class_map")
	if index in range(6): ui.sunday_cells[index].grab_focus()

func page(ui):
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Sunday atlas    /    %d"%(number+1))
	var chapter := number%3
	ui.label(ui.sheet,CHAPTERS[chapter]+"    •    %d of 3 trains"%dates.size(),18,ui.GREEN,true)
	if not sealed:
		ui.copy("Swap a ticket with the one below it. The last swaps with the first. Match all four clues.")
		for rule in clues():
			var ok := matches(rule)
			var text := "%s %s %s"%[NAMES[rule[0]],LINKS[rule[1]],NAMES[rule[2]].to_lower()]
			ui.label(ui.sheet,("✓    " if ok else "·     ")+text,17,ui.GREEN if ok else ui.INK)
		ui.label(ui.sheet,"Train          Passengers                         Freight",16,ui.RED,true)
		ui.sunday_cells.resize(6)
		for row in 3:
			var strip := HBoxContainer.new()
			ui.sheet.add_child(strip)
			ui.label(strip,"  %d   "%(row+1),19,ui.INK,true)
			for slot in [row,row+3]:
				var symbol: int = board[slot]
				var ticket = ui.button(strip,NAMES[symbol]+"   /   "+ui.s.TOWNS[symbol%3],revise.bind(ui,slot),ui.GREEN if slot<3 else ui.INK)
				ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ui.sunday_cells[slot] = ticket
		if solved(): ui.button(ui.sheet,"Print timetable",revise.bind(ui,6),ui.RED)
		else: ui.button(ui.sheet,"Help me swap one pair",revise.bind(ui,hint()),ui.RED)
	else:
		ui.sheet.add_child(preload("res://class_map.gd").new(chapter,board.slice(0,dates.size())))
		ui.copy(INTRO[chapter])
		for i in 3:
			var key := route(i)
			var done := i<dates.size()
			var when := "Day %d"%dates[i] if done else "Train %d"%(i+1)
			ui.label(ui.sheet,"%s    •    %s passengers, %s freight"%[when,ui.s.TOWNS[key/3],ui.s.TOWNS[key%3]],16,ui.GREEN if done else ui.INK,true)
			if done: ui.copy(REPORTS[chapter][key/3])
		if dates.size()==3:
			ui.copy(ENDINGS[chapter])
			ui.button(ui.sheet,"Draw another sheet",revise.bind(ui,7),ui.RED)
		else:
			var held: bool = ui.s.district.pledge>=0
			ui.copy("Finish or cancel the donation first." if held else "The groups and supplies ride with regular bookings. Other trips can go between them.")
			ui.button(ui.sheet,"Preview train %d"%(dates.size()+1),ui.preview_route.bind(route(dates.size())),ui.RED).disabled = held
	var back := HBoxContainer.new()
	ui.sheet.add_child(back)
	if bound():
		ui.button(back,"Bound maps",read.bind(ui,bound()-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(back,"Back to opening days",ui.open.bind("openings"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func bound() -> int:
	return mini(number+int(dates.size()==3),3)

func read(ui,chapter: int):
	ui.class_leaf = chapter
	ui.open("class_book")

func book(ui):
	var chapter: int = ui.class_leaf
	ui.heading("The pupils’ maps")
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for i in 3:
		var tab = ui.button(tabs,["Shade","Sounds","Paths"][i],read.bind(ui,i),ui.RED if chapter==i else ui.GREEN)
		tab.disabled = i>=bound()
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var order := solution(chapter).slice(0,3)
	var map = preload("res://sound_map.gd").new(chapter,order) if chapter==1 else preload("res://class_map.gd").new(chapter,order)
	ui.sheet.add_child(map)
	ui.label(ui.sheet,CHAPTERS[chapter],20,ui.GREEN,true)
	for town in order:
		ui.copy(ui.s.TOWNS[town]+"    /    "+REPORTS[chapter][town])
	if chapter==1:
		ui.sheet.add_theme_constant_override("separation",6)
		map.attach(ui,self)
	else:
		ui.copy(ENDINGS[chapter])
	var back := HBoxContainer.new()
	ui.sheet.add_child(back)
	if ui.s.stamps[1]>=2:
		var title := "Visit the board" if displayed()==chapter and favorite>=0 else "Hang by the school"
		ui.button(back,title,hang.bind(ui,chapter),ui.RED).disabled = ui.game.moving
	ui.button(back,"Back to the timetable",ui.open.bind("class_map"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
