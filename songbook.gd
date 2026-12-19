extends RefCounted

# The grid includes future outings so a player can look ahead without
# committing to a vote, replacing a booking or starting another picnic.
static func status(s, slot: int) -> String:
	var trip = s.picnic
	if trip.songs & (1<<slot): return "Play"
	if trip.can_play(slot): return "Learn"
	var date: int = trip.outing(slot)
	if date!=trip.number(): return "Picnic %d"%date
	if trip.dates.is_empty(): return "Invite"
	if trip.dates[slot/6]: return "Vote"
	return "Preview" if s.district.pledge<0 else "Donation"

# Each column is a different opening. An incomplete row links straight
# to the missing solo, even when the player already knows the opener.
static func missing(trip, slot: int) -> int:
	return slot^1 if trip.songs & (1<<slot) else slot

static func duet_status(trip, slot: int) -> String:
	if trip.duets & (1<<slot): return "Replay"
	if trip.paired(slot): return "Ready"
	return "Find "+["Game","Music"][missing(trip,slot)%2]

static func first_duet(trip) -> int:
	for slot in 18:
		if trip.paired(slot) and not (trip.duets & (1<<slot)): return slot
	for slot in 18:
		if trip.songs & (1<<slot) and not trip.paired(slot): return slot^1
	return 0

static func describe(ui, slot: int, info: Label):
	var s = ui.s
	var trip = s.picnic
	var i := slot/2
	var name: String = s.letters.WRITERS[i]
	var action: String = ["Game","Music"][slot%2]
	if ui.page=="duets":
		if trip.duets & (1<<slot):
			info.text = name+"    /    "+action+" first\n"+trip.DUETS[i][slot%2]
		elif trip.paired(slot):
			info.text = name+"    /    "+action+" first\n"+trip.PLANS[i][slot%2][0]+"  →  "+trip.PLANS[i][1-slot%2][0]
		else:
			var target := missing(trip,slot)
			info.text = name+"    /    Learn both tunes for this duet.\n"+trip.PLANS[i][target%2][0]+"    /    "+status(s,target)
		return
	var detail := ""
	match status(s,slot):
		"Play":
			if trip.duets & (1<<slot): detail = "Duet played. Play again to hear the ending."
			elif trip.paired(slot): detail = "Both tunes learned. Open this tune for a new duet."
			else: detail = "Learn the other tune in this row to play a duet."
		"Learn": detail = "Play all seven notes to keep this tune."
		"Invite": detail = "Invite the crew in the picnic book first."
		"Vote": detail = "Sit with "+name+" and choose "+action+"."
		"Donation": detail = "Finish the donation before bringing this guest."
		"Preview": detail = "Preview %s passengers and %s freight."%[s.TOWNS[slot/6],s.TOWNS[trip.freight(s,slot/6)]]
		_: detail = "Choose %s with %s at picnic %d."%[action,name,trip.outing(slot)]
	info.text = name+"    /    "+trip.PLANS[i][slot%2][0]+"\n"+detail

static func choose(ui, slot: int, info: Label):
	var trip = ui.s.picnic
	if ui.page=="duets":
		if trip.paired(slot):
			ui.song_slot = slot
			ui.open("mandolin")
		else:
			ui.song_slot = missing(trip,slot)
			ui.open("songbook")
		return
	if ui.page!="songbook": return
	var town := slot/6
	ui.song_slot = slot
	match status(ui.s,slot):
		"Play","Learn": ui.open("mandolin")
		"Vote": ui.visit_picnic_guest(town)
		"Preview": ui.preview_route(town*3+trip.freight(ui.s,town))
		"Invite": ui.open("picnic")
		_: describe(ui,slot,info)

static func build(ui) -> Array:
	var trip = ui.s.picnic
	ui.sheet.add_theme_constant_override("separation",6)
	var pairs: bool = ui.page=="duets"
	if pairs: ui.heading("Picnic duets    /    %d of 18"%trip.performed())
	else: ui.heading("Picnic songbook    /    %d of 18"%trip.learned())
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",4)
	ui.sheet.add_child(grid)
	for heading in ["Guest","Game first","Music first"] if pairs else ["Guest","Game","Music"]:
		ui.label(grid,heading,18,ui.RED,true)
	var cells := []
	var paper = ui.panel(ui.sheet,"fff1d4",12)
	var info: Label = ui.label(paper,"",16,ui.INK)
	info.custom_minimum_size = Vector2(495,68 if pairs else 46)
	if pairs: info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 9:
		var writer: Label = ui.label(grid,ui.s.letters.WRITERS[i],18,ui.INK,true)
		writer.custom_minimum_size.x = 122
		for pick in 2:
			var slot := i*2+pick
			var line := duet_status(trip,slot) if pairs else status(ui.s,slot)
			var color: String = ui.GREEN if line in ["Play","Replay"] else (ui.RED if line in ["Learn","Vote","Preview","Ready"] else ui.INK)
			var key: Button = ui.button(grid,line,choose.bind(ui,slot,info),color)
			key.name = ("Duet%d" if pairs else "Tune%d")%slot
			key.custom_minimum_size = Vector2(165,36)
			key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for state in ["normal","hover","pressed","focus","disabled"]:
				var style := key.get_theme_stylebox(state)
				style.content_margin_top = 4
				style.content_margin_bottom = 4
			if pairs: key.focus_entered.connect(ui.set.bind("song_slot",slot))
			key.focus_entered.connect(describe.bind(ui,slot,info))
			key.mouse_entered.connect(describe.bind(ui,slot,info))
			cells.append(key)
	if pairs:
		ui.button(ui.sheet,"Back to the songbook    /    Esc",ui.open.bind("songbook"),ui.INK)
	else:
		ui.button(ui.sheet,"Duets    /    D    •    %d of 18 played"%trip.performed(),ui.open.bind("duets"),ui.RED)
		ui.button(ui.sheet,"Back to the picnic    /    Esc",ui.open.bind("picnic"),ui.INK)
	return cells

static func focus(cells: Array, footer: Array, index: int):
	var first: Button = footer[0]
	var back: Button = footer[-1]
	for i in 18:
		var key: Button = cells[i]
		key.focus_next = key.get_path_to(cells[i+1] if i<17 else first)
		key.focus_previous = key.get_path_to(cells[i-1] if i>0 else back)
		key.focus_neighbor_left = key.get_path_to(cells[i-i%2])
		key.focus_neighbor_right = key.get_path_to(cells[i-i%2+1])
		key.focus_neighbor_top = key.get_path_to(cells[i-2] if i>=2 else back)
		key.focus_neighbor_bottom = key.get_path_to(cells[i+2] if i<16 else first)
	back.focus_next = back.get_path_to(cells[0])
	back.focus_neighbor_bottom = back.focus_next
	first.focus_previous = first.get_path_to(cells[17])
	first.focus_neighbor_top = first.focus_previous
	cells[index].grab_focus()
