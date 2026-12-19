extends RefCounted

# Each fare can carry several jobs, but only one tag fits on its button.
# Keep the passenger stories in charter order even as fares change.
static func build(ui, pairs: bool) -> int:
	var s = ui.s
	var guests = s.introductions
	var dates: Array = guests.dates if pairs else s.seats.reunited
	var next := dates.find(0)
	var errands := not pairs and next<0
	if errands: next = s.keepsakes.next_errand(s)
	if pairs and guests.invited>=0: next = guests.invited
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading(("Shared carriages" if pairs else "Reunions")+"    /    %d of 9"%(9-dates.count(0)))
	if s.district.pledge>=0:
		ui.copy("Finish the donated trip before inviting travelers.")
	elif errands and next>=0:
		ui.copy("Open the highlighted ticket to plan a visit." if 0 not in s.keepsakes.dates else "Open the highlighted ticket to pass a keepsake on.")
	elif pairs:
		ui.copy("Choose a pair to invite them or read about their journey.")
	else:
		ui.copy("Open a ticket to remember the first ride or plan a reunion.")
	for i in 9:
		var route: int = guests.route(s,i) if pairs else i
		var who: String = guests.names(s,i) if pairs else s.letters.WRITERS[i]
		var status := ""
		if dates[i]:
			status = "Day %d    /    "%dates[i]+(guests.SCENES[i][0] if pairs else s.seats.REUNIONS[i][0])
			if not pairs:
				if s.keepsakes.visits[i]: status += "    •    Visited"
				elif s.keepsakes.ticket==i: status += "    •    Reserved"
				elif s.keepsakes.dates[i]: status += "    •    Reply"
				elif s.keepsakes.waiting==2*i or s.keepsakes.waiting==2*i+1: status += "    •    With porter"
		elif not pairs and s.seats.choices[i]<0:
			status = "Choose a memory"
		else:
			status = "%s passengers    •    %s freight"%[s.TOWNS[route/3],s.TOWNS[route%3]]
			if pairs and guests.invited==i: status = "Invited    /    "+status
		var callback: Callable = ui.book_pair_story.bind(i) if pairs else ui.visit_seat.bind(i)
		var ticket: Button = ui.button(ui.sheet,who+"    /    "+status,callback,ui.RED if i==next else (ui.INK if dates[i] else ui.GREEN))
		ticket.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal","pressed","hover","focus"]:
			var style := ticket.get_theme_stylebox(state)
			style.content_margin_top = 5
			style.content_margin_bottom = 5
		var stamp := AtlasTexture.new()
		stamp.atlas = preload("res://art/letters.png")
		stamp.region = Rect2(i%3*256,i/3*216,256,216)
		ticket.icon = stamp
		ticket.add_theme_constant_override("icon_max_width",36)
		ticket.add_theme_constant_override("h_separation",12)
	if 0 not in s.seats.reunited:
		ui.button(ui.sheet,"Reunion keepsakes" if pairs else "Shared carriages",ui.open.bind("passenger_book" if pairs else "pairs"))
	ui.button(ui.sheet,"Back to the planner    /    Esc",ui.open.bind("planner"),ui.INK)
	return maxi(next,0)
