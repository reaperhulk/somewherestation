extends RefCounted

const TITLES := ["Winter freight","Spring excursions","Summer water trains","Autumn mail","Midnight wire","The acequia","Last coach","Market days"]
const PAGES := ["winter","excursions","water_trains","autumn_mail","midnight_wire","acequia","last_coach","market_days"]
const LIMIT := [3,3,3,3,9,9,6,6]
const BLOCKED := ["","","Finish winter and one outing","Supply all three water stops","Finish all four seasons","Light all nine lamps","Finish nine garden projects","Finish six coach evenings"]
const PICTURES := preload("res://art/railway_year.jpg")

const TAIL := preload("res://art/year_tail.jpg")

static func progress(c) -> Array:
	return [c.winter.supplied.size(),c.outings.count(),c.water.served.size(),c.mail.delivered.size(),c.midnight.visits.size(),c.ditch.count(),6-c.coach.best.count(0),6-c.markets.best.count(0)]

static func unlocked(c) -> Array:
	return [true,true,c.water.available(c),c.mail.unlocked(c),c.midnight.unlocked(c),c.ditch.unlocked(c),c.coach.available(c),c.markets.available(c)]

static func active(c) -> Array:
	return [c.winter.job,c.outings.host,c.water.job,c.mail.job,-1,c.ditch.job,c.coach.job,c.markets.job]

# A live booking takes precedence over a new chapter. Spring and winter
# can share departures. After the first outing, summer can start early.
static func priority(c) -> int:
	var jobs := active(c)
	var access := unlocked(c)
	for i in [0,1,2,3,5,6,7]:
		if jobs[i]>=0 and access[i]: return i
	var counts := progress(c)
	for i in [0,2,3,1,4,5,6,7]:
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
			if c.water.served.size()==3: return "Volunteer brigade    •    %d of 3 drills"%(3-c.water.drills.count(0))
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
			if d.job>=0: return "Resume "+d.title(d.job)
			if d.hub>=0: return "Headgate at "+c.NAMES[d.hub]
			return "Choose a permanent headgate"
		6:
			if c.coach.job>=0: return "Resume "+c.coach.TITLES[c.coach.job]
			if c.coach.fair.ready(c): return "F    Lantern Fair    •    %d of 6 nights"%c.coach.fair.nights.size()
			return "Cabinet    •    %d gold stars"%c.coach.gold.count(true) if c.coach.best.count(0)<6 else "Bring three gardeners home"
		7:
			if c.markets.job>=0: return "Resume "+c.markets.DAYS[c.markets.job]
			if c.markets.supplier<0: return "Choose a permanent warehouse"
			return c.NAMES[c.markets.supplier]+" warehouse    +$%d"%(6-c.markets.best.count(0))
	return ""

static func guide(c,step: int) -> String:
	if c.clocks.active>=0: return "Resume "+c.season_title()
	if step<0: return "Sunday book    /    "+c.markets.Register.next(c.markets)
	if step==6:
		if c.coach.job>=0: return "%d trips run    •    %d planned    /    Return to resume"%[c.coach.history.size(),c.coach.plan.steps.size()]
		return "Finish six evenings to open Market days."
	if step==7:
		if c.markets.job>=0: return "%d trips run    •    %d planned    /    Return to resume"%[c.markets.runs,c.markets.plan.size()]
		return "Fill six toy wagons for the Sunday book."
	if active(c)[step]>=0: return c.season_title()
	match step:
		0: return "Finish winter and one spring outing to open summer."
		1: return "Finish the remaining outings to open Midnight wire." if c.mail.delivered.size()==3 else "Finish one outing to open summer."
		2: return "Deliver water to all three towns to open autumn mail."
		3: return "Finish the mail relays and all three outings to open Midnight wire."
		4: return "Light all nine depot lamps to bring water to the gardens."
		5: return "Choose a water source for all nine projects." if c.ditch.hub<0 else "Finish nine projects to open Last coach."
	return ""

static func page(ui,c,joint):
	var counts := progress(c)
	var access := unlocked(c)
	var step := priority(c)
	var total: int = counts.reduce(func(a,b): return a+b)
	var paired: bool = joint.available(c)
	var lead := step
	if paired and c.winter.job<0 and c.outings.host<0: lead = -2
	if c.clocks.active>=0: lead = -3
	total += c.markets.Register.extra(c.markets)
	var title := "Milestones    %d / %d    •    "%[total,c.markets.Register.COUNT]+guide(c,step)
	if lead==-3:
		ui.button(ui.sheet,title,ui.open.bind("town_clocks"),ui.RED).name = "NextChapter"
	elif step<0:
		ui.button(ui.sheet,title,ui.open.bind("sunday_book"),ui.RED).name = "NextChapter"
	else:
		ui.label(ui.sheet,title,16,ui.GREEN,true)
	if paired:
		var pair = ui.button(ui.sheet,"Pair winter freight with spring passengers    /    Compare timetables",joint.begin.bind(ui),ui.RED if lead==-2 else ui.INK)
		if lead==-2: pair.name = "NextChapter"
	var jobs := active(c)
	var row: HBoxContainer
	for i in PAGES.size():
		if i%2==0:
			row = HBoxContainer.new()
			ui.sheet.add_child(row)
		var note: String = description(c,i) if access[i] else BLOCKED[i]
		if not access[i] and i==2:
			if counts[0]==3: note = "Finish one spring outing"
			elif counts[1]: note = "Finish winter freight"
		if not access[i] and i==4 and counts[3]==3: note = "Finish all three outings"
		if not access[i] and i>=6 and counts[5]==9 and (i==6 or counts[6]==6): note = "Finish the active service"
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
		photo.atlas = PICTURES if i<6 else TAIL
		photo.region = Rect2(0,(i%6)*120,192,120)
		b.icon = photo
		for style in ["normal","pressed","hover","disabled","focus"]:
			var box = b.get_theme_stylebox(style)
			box.content_margin_top = 5
			box.content_margin_bottom = 5
		b.add_theme_constant_override("icon_max_width",68)
		b.add_theme_constant_override("h_separation",12)
		b.add_theme_font_size_override("font_size",15)
