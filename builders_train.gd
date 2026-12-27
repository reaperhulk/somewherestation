extends RefCounted

# Each pair of neighbouring works charters a train before the home opening.
# A single town building twice brings in the home depot as its partner.
const Feeder = preload("res://feeder.gd")
var called := false
var delivered := false
var button: Button

static func stops(home: int,a: int,b: int) -> Array:
	var partner := home if a==b else b
	return Feeder.STOPS[3-a-partner]

static func route(c,round_index: int,front: int) -> Array:
	var i := 3*round_index
	if front not in range(3) or c.home not in range(3) or i<0 or i+1>=c.built.size(): return []
	if c.home in [c.built[i],c.built[i+1]]: return []
	var pair := stops(c.home,c.built[i],c.built[i+1])
	return [front,pair[0]+pair[1]-front] if front in pair else []

static func restore(c,data):
	if not data is Array or data.size()!=3: return
	for i in 3:
		if data[i] is int and route(c,i,data[i]): c.builders[i] = data[i]

static func open_run(c) -> bool:
	var n: int = c.built.size()
	return n in [2,5,8] and c.builders[n/3]<0

static func amount(c,town: int) -> int:
	return 3 if c.built.count(town)>=2 else 2

static func compare(ui,town: int):
	var c = ui.s.council
	if ui.page!="builders_train" or town not in c.options(): return
	c.prioritize(town)
	ui.game.store_progress()
	ui.open("council")

static func spring(ui,town: int):
	ui.open("spring_sites",{"town":town,"builders":true})

static func key(ui,code: int):
	var c = ui.s.council
	if code==KEY_ESCAPE: ui.open("council")
	elif code==KEY_B: drive(ui)
	elif code in [KEY_A,KEY_D] and c.options().size()==2:
		spring(ui,c.options()[0 if code==KEY_A else 1])
	elif code-KEY_1 in range(c.options().size()): compare(ui,c.options()[code-KEY_1])

static func page(ui):
	var s = ui.s
	var c = s.council
	var n: int = c.built.size()
	var stage := n/3
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Builders’ train    /    Round %d of 3"%(stage+1))
	ui.copy("Open two works in the same town to link it with home. Split them to link both neighbours. Run the train before opening work %d."%(3*stage+3)).custom_minimum_size.x = 775
	if n%3<2:
		ui.copy("Choose a plan below to return to Council. No supplies are spent. Your chosen crew can trade its front two wagons for the other town’s rear two on one winter delivery of your choice.")
		var number := 0
		for town in c.options():
			number += 1
			var k: int = c.built.count(town)
			ui.label(ui.sheet,c.STORY[town][k],17,ui.GREEN,true)
			var text: String = "%d    "%number+c.NAMES[town]+"    /    "+c.name_for(town)+"    •    "+c.PERKS[k]
			if n%3:
				var pair := stops(c.home,c.built.back(),town)
				text += "\n"+c.NAMES[c.orders.corridor(c,pair[0],pair[1])]+"    /    "+c.NAMES[pair[0]]+" → "+c.NAMES[pair[1]]
			else:
				text += "\nBuild here again for "+c.NAMES[c.orders.corridor(c,c.home,town)]+"    •    Split for "+c.NAMES[5-c.home]
			ui.button(ui.sheet,text,compare.bind(ui,town),ui.RED if c.goal()==town else ui.GREEN)
			var need: Array = c.missing(town)
			var note: String = "Still need "+c.quantities(need) if need.max() else "Supplies ready"
			if k==1: note += "    •    Unlocks peddler trains and local wire tools"
			elif k==2: note += "    •    Double spring local"
			elif k==3: note += "    •    Spring through coach"
			ui.label(ui.sheet,note,16,ui.INK)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 2:
			var town: int = c.options()[i]
			var title: String = "AD"[i]+"    Spring via "+c.NAMES[town]+"    /    "+preload("res://spring_sites.gd").consequence(c,town)
			ui.button(row,title,spring.bind(ui,town),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.bid_pin or c.partnership or c.shift.future>=0 or c.morning or c.opening:
			ui.copy("Switching towns clears any pinned bill, opening route and wagon reservation.")
	else:
		var pair := stops(c.home,c.built[n-2],c.built[n-1])
		var front: int = c.builders[stage]
		var line: int = c.orders.corridor(c,pair[0],pair[1])
		ui.label(ui.sheet,c.NAMES[line]+"    /    "+c.NAMES[pair[0]]+" → "+c.NAMES[pair[1]],21,ui.RED,true)
		if front<0:
			ui.copy("Whistle with X while rolling toward the stop you want, then brake on gold there. For the second town, wait until you leave the first. One crew can sign. Its exchange uses the free workshop move.")
		for town in pair:
			if front>=0 and front!=town: continue
			var other: int = pair[1-pair.find(town)]
			var cargo: String = "+%d "%amount(c,town)+c.GOODS[town]
			ui.label(ui.sheet,("Signed at " if front>=0 else "Call ")+c.NAMES[town]+"    •    "+cargo,19,ui.GREEN,true)
			ui.copy("Winter crew %d    /    "%(stage+1)+c.NAMES[town]+" front two for "+c.NAMES[other]+" rear two.")
		if front<0:
			var blocked: bool = s.CabSchool.blocked(s)
			var b = ui.button(ui.sheet,"Finish the current booking first" if blocked else "B    Drive "+c.NAMES[line]+"    /    Regular load + crew bonus",drive.bind(ui),ui.RED)
			b.disabled = blocked
		else: ui.copy("Press B in Winter freight to assign this crew to a delivery.")
	ui.button(ui.sheet,"Esc    Back to Council",ui.open.bind("council"),ui.INK)

static func drive(ui):
	var s = ui.s
	var c = s.council
	if ui.page!="builders_train" or not open_run(c) or s.CabSchool.blocked(s) or ui.game.moving: return
	var pair := stops(c.home,c.built[-2],c.built[-1])
	ui.chapter.depart(3*pair[0]+pair[1])
	var cab = ui.game.driver
	if not cab or not cab.junction or cab.second_town=="": return
	cab.school = new()
	cab.choose(2)

func start(cab):
	cab.add_key("X    Call builders",cab.sound_call,cab.game.desk.RED)
	button = cab.buttons.get_child(-1)

func sample(_cab,_travel: float):
	pass

func next_stop(_cab):
	called = false

func whistle(cab):
	if not delivered and cab.speed>0.: called = true

func display(cab,aim: float):
	button.visible = not delivered and not called and cab.waiting<=0.
	if delivered or cab.waiting>0.: return
	button.disabled = cab.speed<=0. or not cab.game.whistle_ready()
	var c = cab.game.service.council
	var town: int = c.NAMES.find(cab.destination)
	if town not in range(3): return
	var action := "Brake now" if absf(aim)<=cab.TOLERANCE else "Brake on gold"
	if not called: action = "X to call builders" if cab.second_leg else "X here or wait for "+cab.second_town
	cab.label.text = cab.destination+"    /    "+action
	cab.report.text = "+%d "%amount(c,town)+c.GOODS[town]+"    •    Front pair in winter"

func settle(cab,_gap: float) -> String:
	if delivered: return ""
	if not called: return "Builders waiting at "+cab.second_town if not cab.second_leg else "No crew signed"
	var s = cab.game.service
	var c = s.council
	var town: int = c.NAMES.find(cab.destination)
	var stage: int = c.built.size()/3
	if not open_run(c) or not route(c,stage,town): return ""
	delivered = true
	c.builders[stage] = town
	c.stock[town] += amount(c,town)
	var result: String = "Builders    •    "+cab.destination+" +%d "%amount(c,town)+c.GOODS[town]+"    /    Winter crew %d"%(stage+1)
	s.register.entries.front().notes.append(result)
	return result
