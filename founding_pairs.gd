extends RefCounted

# Each example runs on four isolated railways. Hold the home, initial
# stores and first workplace's destination constant for a fair comparison.
const SAMPLES := [
	[[0,5,0,5],[0,0,5,3],[0,0,0,5],[1,2,4,0,0]],
	[[0,1,1,4],[0,2,1,2],[0,0,2,3,5],[0,2,1,1,3]],
	[[0,1,3,4,5],[0,1,1,4,4],[0,1,2]]
]
const KEYS := [KEY_A,KEY_B,KEY_C,KEY_D]
var trains := []
var example := 0
var choices := []

func begin(ui):
	example = 0
	trains = SAMPLES[ui.chapter.board.planner.base][0].duplicate()
	ui.open("founding_pairs")

func compare(s,home: int):
	choices.clear()
	for i in 4:
		var trial = s.council.get_script().new()
		trial.home = home
		trial.contract = home==s.council.home and s.council.contract
		trial.contract_source = s.council.contract_source
		trial.built = [(home+1+i/2)%3,(home+1+i%2)%3]
		trial.first.assign(trial,home)
		for line in trains: trial.arrive(s,trial.LINES[line],[])
		var normal: Array = trial.missing(home)
		var bill: Array = trial.Bids.bill(trial,home,trial.Bids.PACT,1)
		var trade: Array = trial.Bids.need(trial,bill)
		var use_deal: bool = trade[0]+trade[1]+trade[2]<normal[0]+normal[1]+normal[2]
		var need := trade if use_deal else normal
		var status: String = "✓ Ready" if not need.max() else "Need "+trial.quantities(need)
		if use_deal: status += " with trade"
		var locked: Array = s.council.built.slice(0,2)
		var allowed: bool = trial.built.slice(0,locked.size())==locked
		choices.append({"railway":trial,"ready":not need.max(),"status":status,"allowed":allowed})

func apply(ui,index: int):
	if ui.page!="founding_pairs": return
	if index>=0:
		if not choices[index].allowed: return
		var p = ui.chapter.board.planner
		var pair: Array = choices[index].railway.built
		if p.draft.slice(0,2)!=pair:
			p.remember()
			for i in 2:
				if p.draft[i]!=pair[i]:
					p.draft[i] = pair[i]
					p.service_edits.append(str(i+1))
	ui.open("works_plan")

func key(ui,code: int):
	if code==KEY_ESCAPE:
		apply(ui,-1)
		return
	if code in KEYS:
		apply(ui,KEYS.find(code))
		return
	if code==KEY_H:
		var samples: Array = SAMPLES[ui.chapter.board.planner.base]
		example = (example+1)%samples.size()
		trains = samples[example].duplicate()
	elif code==KEY_X: trains.clear()
	elif code==KEY_Z: trains.pop_back()
	elif code-KEY_1 in range(6) and trains.size()<6: trains.append(code-KEY_1)
	else: return
	ui.open("founding_pairs")

func page(ui):
	var p = ui.chapter.board.planner
	var c = ui.s.council
	var home: int = p.base
	compare(ui.s,home)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("First two works    /    "+c.NAMES[home])
	ui.copy("Can these trains supply the "+c.WORKS[home][0]+"? Start with empty stores and both works open. The first workplace serves home. Only the founding trade is available.")
	var sample = choices[0].railway
	ui.label(ui.sheet,"Home bill    /    "+c.quantities(sample.price(home)),17,ui.GREEN,true)
	var route := []
	for line in trains: route.append(preload("res://home_guide.gd").SHORT[line])
	ui.label(ui.sheet,"Practice    /    "+(" → ".join(route) if route else "Add up to six trains"),17,ui.RED,true)
	var runs := GridContainer.new()
	runs.columns = 3
	ui.sheet.add_child(runs)
	for line in 6:
		var b = ui.button(runs,str(line+1)+"    "+c.NAMES[line],key.bind(ui,KEY_1+line),ui.INK)
		b.disabled = trains.size()>=6
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	for i in 3:
		var b = ui.button(tools,["H    Next example","Z    Undo train","X    Clear"][i],key.bind(ui,[KEY_H,KEY_Z,KEY_X][i]),ui.INK)
		b.disabled = i>0 and not trains
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.copy("A–D change the draft. Open works stay put. Each pair uses the trade only if it helps.")
	var grid := GridContainer.new()
	grid.columns = 2
	ui.sheet.add_child(grid)
	for i in 4:
		var option: Dictionary = choices[i]
		var v = option.railway
		var pair: Array = v.built
		var title: String = ["A","B","C","D"][i]+"    "+c.NAMES[pair[0]]+" → "+c.NAMES[pair[1]]
		if pair==p.draft.slice(0,2): title += "    •    Draft"
		elif not option.allowed: title += "    •    Locked"
		title += "\n"+v.first.TITLES[pair[0]]+"    /    "+v.Bids.terms(pair)
		title += "\n"+(c.quantities(v.stock) if trains else "Empty")+"    •    "+option.status
		title += "\n"+("Guild    •    Summer pump moves 2 via Depot" if v.tour.guild(v) else "Co-op    •    Summer pump moves 1 between towns")
		var b = ui.button(grid,title,apply.bind(ui,i),ui.GREEN if option.ready else ui.INK)
		b.custom_minimum_size.x = 435
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",15)
		b.disabled = not option.allowed
		b.tooltip_text = v.first.STORY[pair[0]]+"\n"+v.water.promise(pair)+"\n"+v.tour.title(v)+"    /    "+c.NAMES[v.tour.route(v)]
	ui.button(ui.sheet,"Esc    Return without changes",apply.bind(ui,-1),ui.INK)
