extends RefCounted

# Three correspondents per host, exactly the workplace visitors who
# later sign that town's letter. Bits follow through lines 3, 4 and 5.
var mailed := [0,0,0]
var wanted := 0
var cache := {}
const SCENES := [
	["A trestle drawn in pencil","The smith’s hand in soot","A pressed desert marigold"],
	["The first apple bloom","A pear tree in green ink","Two bees drawn at the margin"],
	["A ticket from the matinee","A paper moon in silver ink","The orchestra’s seating plan"]
]

func reset():
	wanted = 0
	cache.clear()

func restore(o,data):
	if not data is Array or data.size()!=4: return
	for mask in data:
		if not mask is int or mask not in range(8): return
	for town in 3:
		if o.best[town] or o.host==town: mailed[town] = data[town]
	if o.host>=0: wanted = data[3]&~mailed[o.host]

func count(mask: int) -> int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

func site(host: int,i: int) -> int:
	var row := (host+i)%3
	return row*3+(host+row)%3

func stamp(c,o,pos: Array,line: int,seats: Array) -> int:
	if line<3: return 0
	var index := site(o.host,line-3)
	var row := index/3
	if row not in seats or pos[row]/2!=index%3: return 0
	# Only the rail portion of a stage journey takes a postmark.
	if not c.MASK[line]&(1<<int(o.stops[row*6+pos[row]])): return 0
	return 1<<(line-3)

func board(c,o,line: int,seats: Array,notes: Array) -> int:
	if not wanted: return -1
	var sent := wanted&stamp(c,o,o.at,line,seats)
	if not sent: return -1
	mailed[o.host] |= sent
	wanted &= ~sent
	var name: String = o.parties[site(o.host,line-3)]
	notes.append(name+" mailed a card on "+c.NAMES[line]+". "+SCENES[o.host][line-3]+"    •    +$1 at "+c.NAMES[o.host])
	return o.host*3+line-3

func preview(c,path: Array) -> int:
	var o = c.outings
	var marks := 0
	for i in o.plan.steps.size():
		var line: int = o.plan.steps[i]
		marks |= stamp(c,o,path[i],line,o.riders(c,path[i],line))
	return marks

# The queue positions only move forward. A missed request cannot be
# restored by any suffix. Ordinary gold remains the player's other option.
func solve(c,o,pos: Array,mask: int) -> Array:
	if not mask: return [o.distance(c,pos),o.suggest_from(c,pos)]
	var key: int = ((pos[0]*49+pos[1]*7+pos[2])<<3)|mask
	if cache.has(key): return cache[key]
	for i in 3:
		var index := site(o.host,i)
		if mask&(1<<i) and pos[index/3]/2>index%3: return [-1,-1]
	var best := [-1,-1]
	for line in [3,4,5,0,1,2]:
		var seats: Array = o.riders(c,pos,line)
		if not seats: continue
		var left := mask&~stamp(c,o,pos,line,seats)
		var n: int = solve(c,o,o.step(pos,seats),left)[0]
		if n>=0 and (best[0]<0 or n+1<best[0]):
			best = [n+1,line]
			if best[0]==o.distance(c,pos): break
	cache[key] = best
	return best

func key(ui,code: int):
	var o = ui.s.council.outings
	if o.host<0: return
	if code in [KEY_ESCAPE,KEY_M,KEY_ENTER,KEY_KP_ENTER]:
		ui.open("spring_plan")
		return
	var bit := code-KEY_1
	if bit not in range(4): return
	var free: int = 7^mailed[o.host]
	if bit==3: wanted = 0 if wanted==free else free
	else: wanted ^= free&(1<<bit)
	o.plan.hint = -1
	ui.game.store_progress()
	ui.open("spring_cards")

func status(ui,path: Array,marks: int):
	var c = ui.s.council
	var o = c.outings
	var left := wanted&~marks
	var cost: int = solve(c,o,path.back(),left)[0]
	var title := "%d mailed    •    %d planned"%[count(mailed[o.host]),count(marks&wanted)]
	if cost<0: title += "    /    Missed a card. Undo or deselect it."
	elif left:
		var n: int = o.history.size()+o.plan.steps.size()+cost
		title += "    /    With cards %d    •    Gold %d"%[n,o.target]
	elif wanted: title += "    /    All selected cards planned"
	ui.label(ui.sheet,title,16,ui.GREEN if cost>=0 else ui.RED,true)

func page(ui):
	var c = ui.s.council
	var o = c.outings
	if o.host<0: return
	var path: Array = o.plan.trace(c,o.plan.steps)
	var marks := preview(c,path)
	var free: int = 7^mailed[o.host]
	ui.heading("Postcards    /    "+c.NAMES[o.host])
	ui.copy("Choose the senders. Carry each sender on the named train for either stop. Only a rail stop counts. H in the timetable looks for the quickest finish with your cards.")
	var locked: bool = o.host in c.mail.delivered or c.mail.job==o.host
	ui.copy("Each mailed card adds $1 per passenger booking here after the outing. "+("This autumn letter already has its stamps set." if locked else "The first train on this town’s autumn letter will collect those through stamps too."))
	for i in 3:
		var index := site(o.host,i)
		var bit := 1<<i
		var title: String = "%d    "%(i+1)+o.parties[index]+"    /    "+c.NAMES[c.built[index]]+"    →    "+c.NAMES[i+3]
		var note: String = SCENES[o.host][i]
		if not free&bit: note += "    •    Mailed  ✓"
		else:
			note += "    •    "+("Carry" if wanted&bit else "Add card")
			if marks&bit: note += "    /    In timetable"
			else:
				var cost: int = solve(c,o,path.back(),bit)[0]
				note += "    /    Missed" if cost<0 else "    /    %d trains for this card"%(cost+o.history.size()+o.plan.steps.size())
		var button = ui.button(ui.sheet,title+"\n"+note,key.bind(ui,KEY_1+i),ui.GREEN if wanted&bit else ui.INK)
		button.disabled = not free&bit
	status(ui,path,marks)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if free: ui.button(row,"4    Put all back" if wanted==free else "4    Carry all",key.bind(ui,KEY_4),ui.INK)
	ui.button(row,"A    Album",album.bind(ui),ui.GREEN)
	var back = ui.button(row,"Return    Timetable",key.bind(ui,KEY_ENTER),ui.RED)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.name = "CardsBack"

var leaf := 0
var source := "excursions"

func total() -> int:
	return count(mailed[0])+count(mailed[1])+count(mailed[2])

func album(ui):
	source = ui.page
	var town: int = ui.s.council.outings.host
	if town>=0: leaf = town*3
	elif not has_card(leaf):
		for i in 9:
			if has_card(i):
				leaf = i
				break
	show_leaf(ui,leaf)

func has_card(i: int) -> bool:
	return bool(mailed[i/3]&(1<<(i%3)))

func show_leaf(ui,i: int):
	leaf = posmod(i,9)
	ui.open("spring_album")

func browse(ui,code: int):
	match code:
		KEY_LEFT: show_leaf(ui,leaf-1)
		KEY_RIGHT: show_leaf(ui,leaf+1)
		KEY_ESCAPE,KEY_A: ui.open(source)
		KEY_M:
			if ui.s.council.outings.host==leaf/3 and not has_card(leaf):
				key(ui,KEY_1+leaf%3)
		_:
			if code-KEY_1 in range(9): show_leaf(ui,code-KEY_1)

func arrows(event,ui):
	if event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		ui.sheet.get_viewport().set_input_as_handled()
		browse(ui,event.keycode)

func illustration(ui,index: int):
	var c = ui.s.council
	var slot := site(index/3,index%3)
	var town: int = c.built[slot]
	var sender: String = c.tour.GUESTS[town][c.built.slice(0,slot).count(town)]
	var card := preload("res://spring_album.gd").new()
	card.setup(ui,index,has_card(index),sender+"  ·  "+c.NAMES[town],c.NAMES[3+index%3])
	return card

func album_page(ui):
	var c = ui.s.council
	var o = c.outings
	var town := leaf/3
	var line := leaf%3
	var earned := has_card(leaf)
	var train: String = c.NAMES[3+line]
	ui.heading("Spring post    /    %d of 9 collected"%total())
	ui.sheet.add_child(illustration(ui,leaf))
	var info: String
	if earned:
		info = "+$1 at "+c.NAMES[town]+" after the outing. "
		if town in c.mail.delivered or c.mail.job==town:
			info += train+" stamp on first departure." if c.mail.networks[town]&(16<<line) else "Autumn letter opened before this card arrived."
		else: info += "Adds the "+train+" stamp when autumn mail departs."
	elif o.host==town:
		info = "Carry the sender on "+train+" for either rail stop. Press H in the timetable for help."
	else:
		info = "Choose "+o.EVENTS[town]+", then P → M → %d to request this card."%(line+1)
	ui.copy(info)
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for i in 9:
		if i in [3,6]: tabs.add_spacer(false)
		var label := "%d   "%(i+1)+("✓" if has_card(i) else "·")
		var tab = ui.button(tabs,label,show_leaf.bind(ui,i),ui.RED if i==leaf else (ui.GREEN if has_card(i) else ui.INK))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i==leaf: tab.name = "AlbumTab"
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"←    Previous",browse.bind(ui,KEY_LEFT),ui.INK)
	ui.button(row,"Next    →",browse.bind(ui,KEY_RIGHT),ui.INK)
	if not earned and o.host==town:
		ui.button(row,"M    Drop request" if wanted&(1<<line) else "M    Carry this card",browse.bind(ui,KEY_M),ui.GREEN)
	ui.button(row,"Esc    Back",ui.open.bind(source),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for group in [tabs,row]:
		for item in group.get_children():
			if item is Button: item.gui_input.connect(arrows.bind(ui))
