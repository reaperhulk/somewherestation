extends RefCounted

const HOME := [
	"Marta found the old survey under the spike. She laid it beside the new timetable. Where the pencil had stopped, there were now three pages of departures.",
	"Inés set two places at the end of the harvest table, just as she did on opening day. This time the driver and fireman arrived early enough to help peel the peaches.",
	"Mr. Bell called for the old platform song. Halfway through the second verse he lowered his baton. The children knew the rest."
]
const GATE := [
	"At Red Bluff the men put down their hammers to hear the first drops strike the iron gate.",
	"The Cottonwood children followed the water all the way from the orchard gate, racing little boats made of bark.",
	"By the Silver Bend gate, Ada had painted a blue line on the stone to show how high the river stood that morning."
]
const DEPOT := [
	"That evening the Red Bluff warehouse sent a tin box with forty-two slots for the tickets. The lid still smelled of the forge.",
	"That evening a basket came down from the Cottonwood warehouse. Beneath the peaches lay forty-two tickets bound with orchard twine.",
	"That evening the Silver Bend warehouse sent a book bound in blue cloth. There was a pocket for each of the forty-two tickets."
]

# Rows follow the town that supplied the first load of each market.
# Columns follow the warehouse that filled the wagon on the return trip.
const TICKETS := [
	[
		"Red Bluff stamped forty-two tin tickets. The last still bore the thumbprint of the boy who had stacked the first sheets.",
		"Cottonwood sent back forty-two tickets in a Red Bluff lunch pail. A peach stone rattled under the false bottom.",
		"Silver Bend stitched forty-two tickets into a sash. At the buckle a little tin engine from Red Bluff caught the light."
	],[
		"The Red Bluff tinsmith cut forty-two apple shapes for the tickets. Inés picked out the crooked one from her own tree.",
		"Inés laid the forty-two tickets in an empty fruit crate. On the lid, in her father’s hand, was the date of the first harvest.",
		"Silver Bend wrapped the forty-two tickets in a quilt. Each square bore the old red apple stamp from a Cottonwood crate."
	],[
		"Red Bluff riveted a brass clasp to a Silver Bend carpetbag. Inside were forty-two tickets and the key to the old hall.",
		"Cottonwood sent forty-two tickets tied with a strip of blue cloth. Mr. Bell knew the frayed hem of his first curtain.",
		"The Silver Bend seamstress made a little coat with forty-two ticket pockets. Nell had to help her count them twice."
	]
]

static func complete(c) -> bool:
	return c.finished() and c.markets.available(c) and c.markets.job<0 and not 0 in c.markets.best

static func gold(c) -> Array:
	var beds := []
	var markets := []
	for i in 9: beds.append(c.ditch.best[i]==c.ditch.depths[i])
	for i in 6: markets.append(c.markets.best[i]==c.markets.targets[c.markets.supplier][i])
	return [beds,c.coach.gold,markets]

static func replay(ui,group: int,index: int):
	var c = ui.s.council
	if not complete(c): return
	match group:
		0: c.ditch.start(ui,index)
		1: c.coach.start(ui,index)
		2: c.markets.choose(ui,index)

static func page(ui):
	var c = ui.s.council
	if not complete(c): return
	var marks := gold(c)
	var total := 0
	for row in marks: total += row.count(true)
	var m = c.markets
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading("The Sunday book    /    "+c.NAMES[c.home])
	ui.label(ui.sheet,"%d of 54 milestones    •    %d of 21 garden stars    •    "%[m.Register.total(m),total]+c.HOMES[c.home],17,ui.RED,true)
	ui.copy(HOME[c.home]).custom_minimum_size.x = 738
	ui.copy(GATE[c.ditch.hub])
	ui.copy(TICKETS[m.patron][m.supplier] if m.patron>=0 else DEPOT[m.supplier])
	ui.label(ui.sheet,"From the station garden    /    Visit your collection",17,ui.GREEN,true)
	var shelf := HBoxContainer.new()
	ui.sheet.add_child(shelf)
	var gate = ui.game.headgate
	var visits := [c.ditch.visit,gate.cabinet.visit,gate.toys.visit]
	var titles := ["Flower beds","Coach cabinet","Toy train"]
	for i in 3:
		var stars := []
		for earned in marks[i]: stars.append("★" if earned else "☆")
		var b = ui.button(shelf,titles[i]+"    •    %d / %d\n"%[marks[i].count(true),marks[i].size()]+" ".join(stars),visits[i].bind(ui),ui.GREEN)
		b.add_theme_color_override("font_color",Color("ffe2a2"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if total==21:
		ui.copy("Nell pins the twenty-first garden star above the station clock.")
	else:
		ui.copy("Optional return trips earn garden stars. Your best records stay with you.")
		for i in 3:
			var n: int = marks[i].find(false)
			if n<0: continue
			var title: String
			var record: int
			var target: int
			match i:
				0:
					title = c.ditch.PROJECTS[n/3][n%3]
					record = c.ditch.best[n]
					target = c.ditch.depths[n]
				1:
					title = c.coach.TITLES[n]
					var trial = c.coach.get_script().new()
					trial.fleet = c.coach.fleet
					trial.begin(c,n)
					target = trial.par
					record = c.coach.scores[trial.fleet][n] if c.coach.scores else c.coach.best[n]
					if trial.fleet: title += "    /    Brigade" if trial.fleet>=6 else "    /    Shuttle" if trial.fleet>=3 else "    /    Relief"
				2:
					title = c.markets.DAYS[n]
					record = c.markets.best[n]
					target = c.markets.targets[c.markets.supplier][n]
			var score := "Best %d    /    "%record if record else ""
			ui.button(ui.sheet,"Replay    /    "+title+"    •    "+score+"Gold in %d trains"%target,replay.bind(ui,i,n),ui.INK)
	ui.label(ui.sheet,m.Register.prompt(m),17,ui.RED,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var stage := 0 if 0 in m.week.best else 1 if 0 in m.hospital.best else 2
	var chapter_titles := ["F    Founders’ Week   %d/6"%(6-m.week.best.count(0)),"V    Hospital   %d/6"%(6-m.hospital.best.count(0)),"N    Night register"]
	for i in stage+1:
		var page_name: String = ["founders_week","valley_hospital","night_register"][i]
		var b = ui.button(row,chapter_titles[i],ui.open.bind(page_name),ui.RED if i==stage else ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i==stage: b.name = "NextChapter"
	ui.button(row,"Back to Council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
