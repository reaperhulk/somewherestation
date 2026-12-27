extends RefCounted

# Only show unfinished partnerships that add at least one reverse service
# to a letter still on the desk. The winter express and tour may have
# opened all of them already.
static func options(c) -> Array:
	var choices := []
	if c.mail.job>=0 or not c.mail.unlocked(c): return choices
	for row in c.orders.Links.routes(c):
		if row.blocked>=0 or row.next<0: continue
		var lines := 0
		for slot in row.slots: lines |= 1<<(c.orders.corridor(c,row.buyer,slot.source)-3)
		var caption: String = c.orders.post_caption(c,row.buyer,lines)
		if not caption: continue
		row.lines = lines
		row.caption = caption
		choices.append(row)
	return choices

# Use the same stamp mask, signatures, office and rider requests as a
# real booking. Add the future tracks only to a disposable bag.
static func compare(c,row: Dictionary) -> Dictionary:
	var town: int = row.buyer
	var m = c.mail.get_script().new()
	m.delivered = c.mail.delivered.duplicate()
	m.prepare(c,town)
	var riders: bool = (c.mail.riders.requests & (1<<town))!=0 and m.routes[m.DEPOT].size()==2
	var now: int = m.riders.roster.quote(m)[1] if riders else m.target
	m.networks[town] |= row.lines
	m.prepare(c,town,true)
	var later: int = m.riders.roster.quote(m)[1] if riders else m.target
	var pickups: int = row.needed[0]+row.needed[1]+row.needed[2]
	var fares := []
	for source in 3:
		if not row.needed[source]: continue
		var line: int = c.orders.corridor(c,source,town)
		fares.append("+$%d %s"%[row.needed[source]*c.orders.FARE,c.tour.ABBR[line]])
	var lost := []
	for other in c.orders.Links.routes(c):
		if other.buyer==town or other.blocked>=0: continue
		for source in 3:
			if row.needed[source]+other.needed[source]>c.built.count(source)-c.orders.sent[source].size():
				lost.append(c.NAMES[other.buyer])
				break
	return {"fares":", ".join(fares),"now":now,"later":later,"pickups":pickups,"difference":pickups+later-now,"lost":lost,"riders":riders}

static func back(ui):
	ui.open("autumn_mail")
	var button = ui.sheet.find_child("MailPartners",true,false)
	if button: button.grab_focus()

static func key(ui,code: int):
	if code in [KEY_F,KEY_ESCAPE]:
		back(ui)
		return
	var choices := options(ui.s.council)
	var index := code-KEY_1
	if index in range(choices.size()): ui.s.council.orders.Links.action(ui,choices[index])

static func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Freight before the post")
	ui.copy("Compare trains for your next letter. Each pickup also raises fares on its line for every future paid trip. Opening the letter fixes its routes, even on replay.").custom_minimum_size.x = 875
	var index := 0
	for row in options(c):
		index += 1
		var result := compare(c,row)
		var buyer: int = row.buyer
		var head := HBoxContainer.new()
		ui.sheet.add_child(head)
		var title: String = "%d    "%index+c.NAMES[buyer]+"    /    "+c.mail.JOBS[buyer]
		if result.riders: title += "    + riders"
		ui.label(head,title,19,ui.GREEN,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(head,row.caption,16,ui.INK,true)
		var tally := "Same total"
		if result.difference!=0:
			tally = str(absi(result.difference))+(" fewer" if result.difference<0 else " more")
		var cost := "Mail now    %d      /      Freight first    %d pickups + %d mail = %d      •      %s"%[result.now,result.pickups,result.later,result.pickups+result.later,tally]
		if result.pickups==1: cost = cost.replace("pickups","pickup")
		var totals := HBoxContainer.new()
		ui.sheet.add_child(totals)
		ui.label(totals,cost,16,ui.GREEN if result.difference<=0 else ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(totals,result.fares,16,ui.RED,true)
		var text: String = "Review "+c.orders.shipment(row.next,c.orders.sent[row.next].size())+" → "+c.NAMES[buyer]
		if result.lost: text += "    •    Locks out "+", ".join(result.lost)
		var button = ui.button(ui.sheet,"",c.orders.Links.action.bind(ui,row),ui.GREEN if not result.lost else ui.RED)
		button.name = "Pair%d"%buyer
		button.custom_minimum_size = Vector2(940,88)
		button.accessibility_name = title+"    "+row.caption+"    "+cost+"    "+result.fares+"    "+text
		var strip := preload("res://freight_links.gd").Manifest.new()
		button.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.build(c,row,text)
	ui.button(ui.sheet,"Esc    Return to letters without ordering",back.bind(ui),ui.INK)
