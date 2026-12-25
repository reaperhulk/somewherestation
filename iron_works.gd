extends RefCounted

const PARTS := ["Air brake","Wide cylinders","Orchard rack","Stage rack","Fruit springs","Parlor coach"]
const BENEFIT := [
	"30% stronger braking", "25% faster acceleration",
]
const SPEEDS := [[3.2],[4.6],[3.1,4.5],[4.5,3.1],[4.,2.7,4.2],[3.1,4.6,3.2]]
const LETTERS := [
	"Inés sends six eggs in a straw nest. She wants them back unbroken.",
	"Mr. Bell wants the band at the platform before the curtain rises.",
	"The packers can stack return rails under the empty fruit boxes.",
	"The carpenters can stow rail lengths beneath the portable stage.",
	"Inés has saved the first ripe peaches for the freight crew.",
	"Mrs. Reed wants a quiet carriage for pupils on their first night out."
]
var proven := 0
var fitted := [-1,-1,-1]
var selected := -1
var pending := -1

func unlocked(c,id: int) -> bool:
	return c.home==0 and id in range(6) and c.built.size()>=3*(id/2)

func sponsor(id: int) -> int:
	return 1+id%2

func rate(c,id: int) -> int:
	var shops: int = c.built.count(sponsor(id))
	if id<4: return 1+shops/2
	return (8 if id==4 else 6)+shops

func effect(c,id: int) -> String:
	if id<2: return BENEFIT[id]
	if id<4:
		if c.built.size()==9: return "+$%d per %s load"%[rate(c,id),c.NAMES[sponsor(id)]]
		return "Steel at "+c.NAMES[sponsor(id)]+"    +%d iron"%rate(c,id)
	return "+$%d per "%rate(c,id)+("smooth stop" if id==4 else "Silver Bend passenger")

func steel(line: int) -> bool:
	return line==0 or (fitted[1]>=0 and line==sponsor(fitted[1]))

func install(c,id: int) -> bool:
	if not unlocked(c,id) or not proven&(1<<id): return false
	fitted[id/2] = id
	c.report = PARTS[id]+" fitted    •    "+effect(c,id)
	return true

func certify(s,id: int) -> String:
	var c = s.council
	if not unlocked(c,id) or proven&(1<<id) or not s.register.entries: return ""
	var entry: Dictionary = s.register.entries[0]
	if entry.day!=s.day-1 or entry.train!=c.LINES[sponsor(id)]: return ""
	proven |= 1<<id
	install(c,id)
	entry.notes.append(c.report)
	return c.report

func restore(c,data: Variant):
	if c.home!=0 or not data is Array or data.size()!=2 or not data[0] is int or data[0] not in range(64): return
	if not data[1] is Array or data[1].size()!=3: return
	for i in 3:
		var id = data[1][i]
		var mask: int = data[0]&(3<<(2*i))
		if not id is int: return
		if mask:
			if not unlocked(c,id) or id/2!=i or not mask&(1<<id): return
		elif id!=-1: return
	proven = data[0]
	fitted = data[1].duplicate()

func preview(ui,id: int):
	selected = id
	ui.open("trial_card")

func start(ui):
	var c = ui.s.council
	if not unlocked(c,selected): return
	if install(c,selected):
		ui.game.store_progress()
		ui.game.refresh()
		ui.open("iron_works")
		return
	pending = selected
	ui.chapter.board.choose(ui,sponsor(selected))
	pending = -1

func inspect_tank(ui):
	ui.close()
	ui.game.tender_view()

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Red Bluff    /    Engine works")
	ui.copy("Prove a fitting on a local train to keep it. One part in each pair can be fitted at a time. Swap proven parts here for free.")
	for i in 3:
		if not unlocked(c,2*i):
			ui.copy("Next pair opens after %d works."%(3*i))
			break
		ui.label(ui.sheet,["Handling","Steel supply","Contracts"][i],18,ui.RED,true)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for id in [2*i,2*i+1]:
			var state := "Fitted" if fitted[i]==id else ("Fit" if proven&(1<<id) else "Test")
			var b: Button = ui.button(row,state+"    /    "+PARTS[id]+"\n"+effect(c,id),preview.bind(ui,id),ui.RED if state=="Fitted" else ui.GREEN)
			b.custom_minimum_size.x = 316
	if proven: ui.button(ui.sheet,"See the tender    /    Green for Cottonwood, blue for Silver Bend",inspect_tank.bind(ui),ui.INK)
	ui.button(ui.sheet,"Back to the railway",ui.close,ui.INK)

func card(ui):
	var c = ui.s.council
	if not unlocked(c,selected): return
	var town := sponsor(selected)
	ui.heading(PARTS[selected]+"    /    "+c.NAMES[town])
	ui.copy(LETTERS[selected])
	ui.label(ui.sheet,effect(c,selected),19,ui.GREEN,true)
	if selected in [2,3]:
		ui.copy("Each pair of works here adds one more iron on this local. After all nine works open, earn that many dollars per paid freight load here instead.")
	elif selected>=4: ui.copy("Each work in "+c.NAMES[town]+" adds $1 to this bonus.")
	var old: int = fitted[selected/2]
	if old>=0 and old!=selected: ui.copy("Replaces "+PARTS[old]+". You can switch back at the works.")
	if not proven&(1<<selected):
		var labels := []
		for speed in SPEEDS[selected]: labels.append("%.1f"%speed)
		ui.copy("The needle predicts your speed at the post if you coast now. Use ↑ for power and Space to slow down. Press → when the needle reaches blue. Finish on gold to fit the part. A missed test keeps the fare.")
		ui.label(ui.sheet,"Speed posts    /    "+"  →  ".join(labels)+" yd/s    ±0.6",18,ui.RED,true)
		ui.button(ui.sheet,"Drive "+c.NAMES[town]+"    /    Test "+PARTS[selected],start.bind(ui),ui.RED)
	elif old!=selected: ui.button(ui.sheet,"Fit "+PARTS[selected],start.bind(ui),ui.RED)
	else: ui.copy("Fitted on No. 7")
	ui.button(ui.sheet,"Back to engine works",ui.open.bind("iron_works"),ui.INK)
