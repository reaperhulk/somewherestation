extends RefCounted

# Slots are specific orders. An earlier tour job has already been spent,
# even when its goods went to the right buyer.
static func routes(c) -> Array:
	var rows := []
	if c.built.size()!=9: return rows
	var hub: int = c.outings.terminal(c)
	var balanced: bool = c.outings.stage(c)>=0
	for buyer in 3:
		if not balanced and buyer==hub: continue
		var sources := [(buyer+1)%3,(buyer+2)%3] if balanced else [hub,hub]
		var slots := []
		var next := -1
		var blocked := -1
		var needed := [0,0,0]
		for i in 2:
			var source: int = sources[i]
			var sent: Array = c.orders.sent[source]
			var start: int = c.tour.linked[source]
			if i and not balanced: start = slots[0].rank+1
			var rank := sent.find(buyer,start) if start<sent.size() else -1
			var done := rank>=0
			if not done:
				rank = sent.size()+needed[source]
				needed[source] += 1
				if rank>=c.built.count(source): blocked = source
				elif next<0: next = source
			slots.append({"source":source,"rank":rank,"done":done})
		rows.append({"buyer":buyer,"slots":slots,"next":next,"blocked":blocked,"needed":needed})
	return rows

static func closes(c,source: int,buyer: int) -> int:
	for row in routes(c):
		if row.buyer==buyer or row.blocked>=0 or not row.needed[source]: continue
		if row.needed[source]==c.built.count(source)-c.orders.sent[source].size(): return row.buyer
	return -1

static func receipt_link(c,buyer: int) -> bool:
	var m = c.mail
	return m.unlocked(c) and m.job in [-1,buyer] and (m.open_for_stamp(buyer) or not m.receipts.eligible(c,buyer).is_empty())

static func action(ui,row: Dictionary):
	if row.blocked>=0: return
	var c = ui.s.council
	if row.next>=0:
		c.orders.offer(ui,row.next,row.buyer)
		ui.sheet.get_node("Buyer%d"%row.buyer).grab_focus()
	elif c.finished():
		var book = ui.chapter.board.planner.stories
		if receipt_link(c,row.buyer):
			ui.open("autumn_mail")
			if c.mail.job<0: ui.sheet.get_node("Bag%d"%row.buyer).grab_focus()
		elif book.available(c) and c.orders.spring_invite(c,row.buyer):
			book.open(ui)
		else: ui.open("winter")
	else: ui.open("council")

static func back(ui):
	var buyer: int = ui.chapter.board.order_link
	if ui.chapter.board.order_from_mail:
		ui.open("mail_partners")
		ui.sheet.get_node("Pair%d"%buyer).grab_focus()
		return
	ui.open("freight_links")
	ui.sheet.get_node("Link%d"%buyer).grab_focus()

static func key(ui,code: int):
	if code in [KEY_F,KEY_ESCAPE]:
		ui.open("work_orders")
		return
	var rows := routes(ui.s.council)
	var index := code-KEY_1
	if index in range(rows.size()): action(ui,rows[index])

static func page(ui):
	var c = ui.s.council
	var balanced: bool = c.outings.stage(c)>=0
	var rows := routes(c)
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Shared depots" if balanced else "Return coaches")
	var rule: String = "Send one order from each neighbour to the same town." if balanced else "Send two orders from "+c.NAMES[c.outings.terminal(c)]+" to the same town."
	ui.copy(rule+" Only shipments after the ninth opening count.").custom_minimum_size.x = 875
	var index := 0
	for row in rows:
		index += 1
		var buyer: int = row.buyer
		var name: String = c.NAMES[buyer]
		var title: String = str(index)+"    "+name
		if c.orders.Lists.fits(c.orders.guests,c.built) and c.orders.guests[0]&(1<<buyer): title += "    ★"
		var reward: String = preload("res://town_stories.gd").TITLES[buyer]
		if c.orders.spring_invite(c,buyer):
			reward += "    /    "+("both lines" if balanced else c.NAMES[c.orders.corridor(c,buyer,c.outings.terminal(c))])
			if not c.winter.supplied: reward += " if supplied first"
		else: reward = "First winter town already chosen" if not c.winter.supplied or c.winter.supplied.front()!=buyer else "Homecoming reward earned"
		if row.blocked<0 and c.winter.supplied.size()==3:
			var lines := 0
			for slot in row.slots: lines |= 1<<(c.orders.corridor(c,buyer,slot.source)-3)
			var post: String = c.orders.post_caption(c,buyer,lines)
			if post: reward = ("Earn    /    " if row.next>=0 else "")+post
		var complete: bool = row.blocked<0 and row.next<0
		var receipts = c.mail.receipts
		var available: Array = receipts.eligible(c,buyer) if complete else []
		var signed_count := 0
		var earnings := {}
		for entry in available:
			if receipts.signed[entry[0]]&(1<<entry[1]):
				signed_count += 1
				earnings[entry[3]] = earnings.get(entry[3],0)+receipts.TIP
		if earnings:
			var credits := []
			for line in earnings: credits.append("+$%d "%earnings[line]+c.tour.ABBR[line])
			reward = "Smooth stops    •    "+"    /    ".join(credits)
		if balanced and buyer not in c.winter.supplied and not (c.winter.job==buyer and c.winter.engine_used):
			reward = "All sidings    •    "+reward
		var card := HBoxContainer.new()
		ui.sheet.add_child(card)
		var summary = ui.label(card,title,20,ui.GREEN,true)
		summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(card,reward,16,ui.INK)
		var button = ui.button(ui.sheet,"",action.bind(ui,row),ui.GREEN)
		button.name = "Link%d"%buyer
		button.custom_minimum_size = Vector2(924,88)
		button.disabled = row.blocked>=0
		var text: String = "Review "+c.orders.shipment(row.next,c.orders.sent[row.next].size())+" → "+name if row.next>=0 else "Open    /    "+("Winter freight" if c.finished() else "Finish tour")
		if row.blocked>=0: text = "Closed    /    Too few orders in "+c.NAMES[row.blocked]
		elif row.next>=0:
			var lost := closes(c,row.next,buyer)
			if lost>=0: text += "    •    Closes "+c.NAMES[lost]
		elif c.finished() and ui.chapter.board.planner.stories.available(c) and c.orders.spring_invite(c,buyer): text = "Open    /    Town stories"
		if complete:
			if receipt_link(c,buyer):
				text = "Open    /    Autumn mail"
				if c.mail.job==buyer: text = "Resume    /    "+c.mail.JOBS[buyer]
				elif buyer in c.mail.delivered: text = "Replay    /    "+c.mail.JOBS[buyer]
				text += "    •    Receipts signed" if available and signed_count==available.size() else "    •    I in cab for receipts"
			elif c.winter.supplied.size()<3:
				var post: String = c.orders.post_offer(c,buyer)
				if post: text += "    •    "+post
		button.tooltip_text = text
		button.accessibility_name = title+"    "+text
		var strip := Manifest.new()
		button.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.build(c,row,text)
	ui.copy("Choose a row to review the next order. You decide where to send it before driving.")
	var bar := HBoxContainer.new()
	ui.sheet.add_child(bar)
	ui.button(bar,"P    Evening invitations",ui.chapter.board.evenings.open.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(bar,"Esc    Back to orders",key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Give the two actual waybills their own columns. Drawing inside a single
# focusable button keeps a whole route one target for both mouse and keys.
class Manifest extends Control:
	var cards := []
	var action_text: String

	func build(c,row: Dictionary,caption: String,preview := false):
		action_text = caption
		for slot in row.slots:
			var town: int = slot.source
			var missing: bool = not preview and slot.rank>=c.built.count(town)
			var name: String = "No orders left" if missing else c.orders.shipment(town,slot.rank)
			var state := "HOLD" if preview else "CLOSED" if missing else "DELIVERED" if slot.done else "NEXT" if town==row.next and slot.rank==c.orders.sent[town].size() else "WAITING"
			if state=="DELIVERED" and c.mail.receipts.signed[town]&(1<<slot.rank): state = "SIGNED"
			cards.append([c.NAMES[town],name,state])

	func _draw():
		var font := get_theme_default_font()
		var cream := Color("fae9ca")
		var gold := Color("ffd385")
		for i in 2:
			var x := 14.+i*size.x*.315
			var card: Array = cards[i]
			var paper := Color("c5d9c5") if card[2] in ["SIGNED","DELIVERED"] else Color("c6c1b5") if card[2]=="CLOSED" else cream
			var ink := Color("1c423c") if card[2] in ["SIGNED","DELIVERED"] else Color("81381f")
			draw_rect(Rect2(x,12,size.x*.315-24,64),paper)
			draw_rect(Rect2(x+5,17,size.x*.315-34,54),ink,false,1)
			draw_string(font,Vector2(x+12,37),card[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink)
			draw_string(font,Vector2(x+10,37),card[2],HORIZONTAL_ALIGNMENT_RIGHT,size.x*.315-46,12,ink)
			draw_string(font,Vector2(x+12,61),card[1],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("182c2c"))
		var parts := action_text.split("    •    ")
		var start := size.x*.63
		draw_string(font,Vector2(start,38 if parts.size()>1 else 50),parts[0],HORIZONTAL_ALIGNMENT_CENTER,size.x-start-8,16,cream)
		if parts.size()>1:
			draw_string(font,Vector2(start,62),parts[1],HORIZONTAL_ALIGNMENT_CENTER,size.x-start-8,15,gold)
