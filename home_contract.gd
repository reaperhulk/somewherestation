extends RefCounted

const TASK := ["Coast across blue","Keep 3–5½ yd/s in blue","Whistle in blue"]
const PARTNER := ["Marta","Inés","Mr. Bell"]
var paused := false
var panel: HBoxContainer
var accepted := false
var home := -1
var source := -1

static func unit(town: int) -> int:
	return (town+2)%3

static func supplier(c) -> int:
	return c.contract_source if c.contract_source>=0 else unit(c.home)

static func line_for(town: int) -> int:
	# The supplier is the one town this train does not visit.
	return [5,4,3][town]

static func rate(c,town: int) -> int:
	return load_for_count(c.built.count(town))

static func load_for_count(count: int) -> int:
	return 1+mini(2,count/2)

static func reward(c,town := -1) -> String:
	if town<0: town = supplier(c)
	var count := rate(c,town)
	return "+%d "%count+("hand" if town==2 and count==1 else c.GOODS[town])+" on "+c.NAMES[line_for(town)]+" until work nine"

static func restore(c,data):
	if c.home<0: return
	# The first edition stored only the home town.
	if data is int and data==c.home: data = [c.home,unit(c.home),0]
	if not data is Array or data.size()!=3 or not data.all(func(v): return v is int): return
	if data[0]!=c.home or data[1] not in range(3) or data[1]==c.home: return
	if data[2] not in range(3) or data[2]>c.built.size()/3: return
	c.contract = true
	c.contract_source = data[1]
	c.contract_round = data[2]

static func available(s) -> bool:
	return s.celebrated and s.council.home>=0 and s.council.built.size()<9

static func can_sign(c) -> bool:
	return not c.contract or c.contract_round<c.built.size()/3

static func drive(ui,index: int):
	var s = ui.s
	var c = s.council
	if ui.page!="supply_contract" or not available(s) or not can_sign(c) or s.done&3 or index not in [0,1]: return
	var town: int = (unit(c.home)+2*index)%3
	if c.contract and town==supplier(c): return
	ui.chapter.board.choose(ui,line_for(town))
	var cab = ui.game.driver
	if cab and cab.junction: cab.supply_town = town

static func growth(c,town: int) -> String:
	var count: int = c.built.count(town)
	if count>=4: return "Full load"
	if not c.sites: return "Next increase at %d works here"%(2 if count<2 else 4)
	var steps := []
	for i in range(c.built.size(),8):
		if c.sites[i]!=town: continue
		count += 1
		if count in [2,4]: steps.append("+%d after work %d"%[1+count/2,i+1])
	return "No increase planned" if not steps else "    •    ".join(steps)

static func page(ui):
	var s = ui.s
	var c = s.council
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Supply contract    /    "+c.NAMES[c.home])
	ui.copy("The supplier sends goods to the line that skips its town. Two works there double the load. Four triple it. After work nine, your final supplier sends that many crates to start each Market Day.")
	if not c.contract:
		ui.copy("Stop on gold to take two "+c.GOODS[c.home]+" or try for four supplies and the contract. This trip leaves platform letters for later.")
	elif can_sign(c):
		ui.copy("A new home workshop lets you change suppliers. Your current contract stays until you win the new one. Switching pays no signing bonus.")
	else:
		ui.copy(("You can switch suppliers after work %d."%(3*(c.contract_round+1)) if c.contract_round<2 else "This is your final supplier."))
	ui.label(ui.sheet,c.name_for(c.goal())+"    /    "+c.quantities(c.missing(c.goal())),17,ui.RED,true)
	for i in 2:
		var town: int = (unit(c.home)+2*i)%3
		var active: bool = c.contract and town==supplier(c)
		var count: int = rate(c,town)
		var goods: String = "hand" if town==2 and count==1 else c.GOODS[town]
		var title: String = c.NAMES[town]+" sends %d "%count+goods+"    •    "+growth(c,town)
		var tag: String = "✓ Current" if active else ("Drive %d"%(i+1) if can_sign(c) else "Closed")
		var b = ui.button(ui.sheet,tag+"    •    "+c.NAMES[line_for(town)]+"\n"+title,drive.bind(ui,i),ui.GREEN if i==0 else ui.RED)
		b.disabled = active or not can_sign(c) or bool(s.done&3)
		if b.disabled: b.add_theme_color_override("font_disabled_color",Color(ui.CREAM))
	if s.done&3: ui.copy("Finish the booking on the platform first.")
	elif can_sign(c): ui.copy("Brake on gold at both stops. Between stops, "+TASK[c.home].to_lower()+". Works three and six each open a new chance to switch.")
	ui.button(ui.sheet,"Edit nine works    /    Forecast uses your saved plan" if c.sites else "Plan nine works to forecast larger loads",ui.chapter.board.planner.begin.bind(ui),ui.GREEN)
	ui.button(ui.sheet,"Esc    Back to council",ui.open.bind("council"),ui.INK)

func pause(cab):
	var s = cab.game.service
	var c = s.council
	home = c.home
	paused = true
	cab.buttons.hide()
	cab.label.text = PARTNER[home]+" offers a trade    /    "+reward(c,source)
	cab.report.text = "Paused    •    Choose one"
	panel = HBoxContainer.new()
	cab.buttons.get_parent().add_child(panel)
	var ui = cab.game.desk
	var need: Array = c.missing(c.goal())
	var item := source
	var safe: String = "1    Keep 2 "+c.GOODS[home]+" now\n"+c.name_for(c.goal())+" needs %d"%need[home]
	var risk: String = "2    Risk it for 4 "+c.GOODS[item]+" and the contract\n"+TASK[home]+", then brake on gold"
	if c.contract:
		safe = "1    Keep "+c.NAMES[supplier(c)]+"\n"+reward(c)
		risk = "2    Switch to "+c.NAMES[source]+"\n"+TASK[home]+", then brake on gold"
	for i in 2:
		var b = ui.button(panel,[safe,risk][i],choose.bind(cab,i),ui.GREEN if i==0 else ui.RED)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	ui.button(panel,"Esc    Pass",choose.bind(cab,-1),ui.INK).focus_mode = Control.FOCUS_NONE

func choose(cab,i: int):
	if not paused: return
	paused = false
	panel.hide()
	panel.queue_free()
	cab.buttons.show()
	var s = cab.game.service
	accepted = i==1
	cab.report.text = "Next stop    /    "+cab.second_town
	if i==0 and not s.council.contract:
		s.council.stock[home] += 2
		cab.label.text = PARTNER[home]+"    /    +2 "+s.council.GOODS[home]+" in stores"
		s.register.entries[0].notes.append(cab.label.text)
		cab.game.store_progress()
	else:
		cab.label.text = TASK[home]+", then brake on gold" if accepted else "Regular service"

func begin(cab):
	cab.pilot = preload("res://pilot_run.gd").new()
	cab.buttons.get_parent().add_child(cab.pilot)
	cab.buttons.get_parent().move_child(cab.pilot,1)
	cab.pilot.begin(cab)
	cab.seed_button.hide()

func award(s) -> String:
	var c = s.council
	if not accepted or not can_sign(c) or (c.contract and supplier(c)==source): return ""
	var label: String = "New supplier" if c.contract else "+4 "+c.GOODS[source]
	if not c.contract: c.stock[source] += 4
	c.contract = true
	c.contract_source = source
	c.contract_round = c.built.size()/3
	var text: String = label+"    •    "+reward(c)
	s.register.entries[0].notes.append(text)
	c.report = text
	return text
