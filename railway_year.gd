extends RefCounted

const TITLES := ["Winter freight","Spring excursions","Summer water trains","Autumn mail","Midnight wire","The acequia"]
const PAGES := ["winter","excursions","water_trains","autumn_mail","midnight_wire","acequia"]
const LIMIT := [3,3,3,3,9,9]
const BLOCKED := ["","","Finish winter and one outing","Supply all three water stops","Finish all four seasons","Light all nine lamps"]
const PICTURES := preload("res://art/railway_year.jpg")

static func progress(c) -> Array:
	return [c.winter.supplied.size(),c.outings.count(),c.water.served.size(),c.mail.delivered.size(),c.midnight.visits.size(),c.ditch.count()]

static func unlocked(c) -> Array:
	return [true,true,c.water.available(c),c.mail.unlocked(c),c.midnight.unlocked(c),c.ditch.unlocked(c)]

static func active(c) -> Array:
	return [c.winter.job,c.outings.host,c.water.job,c.mail.job,-1,c.ditch.job]

# A live booking takes precedence over a new chapter. Spring and winter
# can share departures. After the first outing, summer can start early.
static func priority(c) -> int:
	var jobs := active(c)
	for i in [0,1,2,3,5]:
		if jobs[i]>=0: return i
	var counts := progress(c)
	var access := unlocked(c)
	for i in [0,2,3,1,4,5]:
		if access[i] and counts[i]<LIMIT[i]: return i
	return -1

static func description(c,i: int) -> String:
	var w = c.winter
	var o = c.outings
	var d = c.ditch
	match i:
		0:
			if w.job>=0: return "Resume "+w.TARGETS[w.job]
			if w.supplied.size()==3: return "Express trials    •    +$%d"%w.trials.premium()+("    •    Sealed" if w.trials.medals==7 else " to +$14")
			if w.supplied.size()>=2: return c.NAMES[c.orders.corridor(c,w.supplied[0],w.supplied[1])]+"    +$8"
			return "Choose the next express stop" if w.supplied else "First two towns form an express"
		1:
			if o.host>=0: return "Resume "+o.EVENTS[o.host]
			if o.sponsor>=0: return "Double local at "+c.NAMES[o.sponsor]
			return "First host keeps a double local"
		2:
			if c.water.job>=0: return "Resume "+c.water.JOBS[c.water.job]
			if c.water.served: return "Meter at "+c.NAMES[c.water.served[0]]
			return "First town gets the meter"
		3:
			if c.mail.job>=0: return "Resume "+c.mail.JOBS[c.mail.job]
			if c.mail.delivered: return "Night office at "+c.NAMES[c.mail.delivered[0]]
			return "Choose a permanent night office"
		4:
			if c.midnight.visits.size()==9: return "All lamps lit    /    Replay for gold"
			return "Match wires to light the depot"
		5:
			if d.job>=0: return "Resume "+d.PROJECTS[d.job/3][d.job%3]
			if d.hub>=0: return "Headgate at "+c.NAMES[d.hub]
			return "Choose a permanent headgate"
	return ""

static func guide(c,step: int) -> String:
	if c.clocks.active>=0: return "Resume "+c.season_title()
	if step<0: return "Visit the garden    /    All nine projects are in bloom"
	if active(c)[step]>=0: return c.season_title()
	match step:
		0: return "Finish winter and one spring outing to open summer."
		1: return "Finish the remaining outings to open Midnight wire." if c.mail.delivered.size()==3 else "Finish one outing to open summer."
		2: return "Deliver water to all three towns to open autumn mail."
		3: return "Finish the mail relays and all three outings to open Midnight wire."
		4: return "Light all nine depot lamps to bring water to the gardens."
		5: return "Choose a water source for all nine projects." if c.ditch.hub<0 else "Finish the nine projects to fill the garden."
	return ""

static func page(ui,c,joint):
	var counts := progress(c)
	var access := unlocked(c)
	var step := priority(c)
	var total: int = counts.reduce(func(a,b): return a+b)
	var paired: bool = joint.available(c)
	var lead := step
	if paired and c.winter.job<0 and c.outings.host<0: lead = 6
	if c.clocks.active>=0: lead = 7
	var title := "Milestones    %d / 30    •    "%total+guide(c,step)
	if lead==7:
		ui.button(ui.sheet,title,ui.open.bind("town_clocks"),ui.RED).name = "NextChapter"
	elif step<0:
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		ui.button(links,"Milestones    30 / 30    •    Visit the garden",c.ditch.visit.bind(ui),ui.GREEN).name = "NextChapter"
		if c.markets.available(c):
			ui.button(links,"Market days    /    %d of 6"%(6-c.markets.best.count(0)),ui.open.bind("market_days"),ui.GREEN)
		ui.button(links,"Last coach    /    %d of 6 evenings"%(6-c.coach.best.count(0)),ui.open.bind("last_coach"),ui.RED)
	else:
		ui.label(ui.sheet,title,16,ui.GREEN,true)
	if paired:
		var pair = ui.button(ui.sheet,"Pair winter freight with spring passengers    /    Compare timetables",joint.begin.bind(ui),ui.RED if lead==6 else ui.INK)
		if lead==6: pair.name = "NextChapter"
	var jobs := active(c)
	var row: HBoxContainer
	for i in 6:
		if i%2==0:
			row = HBoxContainer.new()
			ui.sheet.add_child(row)
		var note: String = description(c,i) if access[i] else BLOCKED[i]
		if not access[i] and i==2:
			if counts[0]==3: note = "Finish one spring outing"
			elif counts[1]: note = "Finish winter freight"
		if not access[i] and i==4 and counts[3]==3: note = "Finish all three outings"
		var state := "%d / %d"%[counts[i],LIMIT[i]] if access[i] else "Locked"
		var text: String = TITLES[i]+"    •    "+state+"    ["+str(i+1)+"]\n"+note
		var done: bool = counts[i]==LIMIT[i] and jobs[i]<0
		var b = ui.button(row,text,ui.open.bind(PAGES[i]),ui.RED if i==lead else ui.INK if done else ui.GREEN)
		b.name = "NextChapter" if i==lead else "Season"+str(i)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not access[i]
		b.custom_minimum_size.x = 410
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var photo := AtlasTexture.new()
		photo.atlas = PICTURES
		photo.region = Rect2(0,i*120,192,120)
		b.icon = photo
		for style in ["normal","pressed","hover","disabled","focus"]:
			var box = b.get_theme_stylebox(style)
			box.content_margin_top = 7
			box.content_margin_bottom = 7
		b.add_theme_constant_override("icon_max_width",80)
		b.add_theme_constant_override("h_separation",12)
		b.add_theme_font_size_override("font_size",15)
