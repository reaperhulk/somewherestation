extends RefCounted

# One sheet for the last week. Rebuild just the two columns as focus moves.
var days := []
var chosen := -1
var body := HBoxContainer.new()
var scroll := ScrollContainer.new()
var paging: Label
var title: Label
var route_pass: Button
var week_button: Button
var preview: Button
var back: Button
var notebook: Button
var press: Button
var passenger: Button
var swap: Button
var traveler := -1
var shared := false
var original := false

func build(ui):
	var archive = ui.s.register
	var entries: Array = archive.entries
	ui.sheet.add_theme_constant_override("separation",7)
	var heading := HBoxContainer.new()
	ui.sheet.add_child(heading)
	ui.label(heading,"Train register",29,ui.INK,true)
	var income := 0
	for i in entries.size():
		income += archive.total(i)
	var gross: Label = ui.label(heading,"%d train%s    •    $%d earned"%[entries.size(),"" if entries.size()==1 else "s",income],17,ui.RED,true)
	gross.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gross.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation",22)
	var count := 0
	for row in entries:
		count += row.get("errands",[]).size()
	if count or archive.theatre.invitation:
		week_button = ui.button(heading,"Errands    ·    %d"%count if count else "Shadow play",ui.open.bind("errand_week" if count else "shadow_play"))
		if archive.theatre.invitation:
			week_button.tooltip_text = "An hour to spare    /    The baggage crew’s shadow play"
	route_pass = ui.button(heading,"Conductor’s pass    ·    %d / 9"%archive.punches.size(),ui.open.bind("route_pass"))
	var strip := HBoxContainer.new()
	ui.sheet.add_child(strip)
	strip.add_theme_constant_override("separation",6)
	for i in entries.size():
		var row: Dictionary = entries[i]
		var tab: Button = ui.button(strip,"Day %d\n$%d"%[row.day,archive.total(i)],select.bind(ui,i))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.focus_entered.connect(select.bind(ui,i))
		tab.tooltip_text = "Passengers to %s, freight to %s"%[ui.s.TOWNS[row.pair[0]],ui.s.TOWNS[row.pair[1]]]
		if row.has("train"): tab.tooltip_text = ui.branch_jobs.TRAINS[row.train]+"    /    "+tab.tooltip_text
		days.append(tab)
	var summary := HBoxContainer.new()
	ui.sheet.add_child(summary)
	title = ui.label(summary,"",20,ui.INK,true)
	paging = ui.label(summary,"",14,ui.RED)
	paging.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paging.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	paging.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scroll.custom_minimum_size = Vector2(928,336)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ui.sheet.add_child(scroll)
	var bar := scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",ui.box("dfc699",5,6))
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		bar.add_theme_stylebox_override(state,ui.box(ui.GREEN if state=="grabber" else ui.RED,5,6))
	bar.changed.connect(update_paging)
	bar.value_changed.connect(update_paging.unbind(1))
	body.add_theme_constant_override("separation",28)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	preview = ui.button(ui.sheet,"",plan.bind(ui),ui.RED)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	swap = ui.button(footer,"",plan.bind(ui,true))
	swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	passenger = ui.button(footer,"",visit.bind(ui))
	passenger.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.s.celebrated:
		for i in 3:
			if ui.s.spares.delivered(i)<2: continue
			press = ui.button(footer,"Local news",ui.browse_papers)
			press.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			break
		notebook = ui.button(footer,"Cab notebook    ·    %d / 9"%(9-archive.leaves.count(0)),ui.open.bind("notebook"))
		notebook.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back = ui.button(footer,"Back to the train    ·    G",ui.close,ui.INK)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func week(ui):
	var entries: Array = ui.s.register.entries
	ui.heading("Errands aboard")
	var combined := 0
	var total := 0
	var trips := []
	for i in entries.size():
		var jobs: Array = entries[i].get("errands",[])
		if jobs.is_empty(): continue
		trips.append(i)
		total += jobs.size()
		if jobs.size()>1: combined += 1
	ui.label(ui.sheet,"%d errand%s    /    %d train%s    /    %d carrying two or more"%[
		total,"" if total==1 else "s",trips.size(),"" if trips.size()==1 else "s",combined],18,ui.RED,true)
	ui.label(ui.sheet,"Choose a day for the full list, fares and delivery notes.",16,ui.INK)
	for i in trips:
		var row: Dictionary = entries[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",16)
		ui.sheet.add_child(line)
		var day: Button = ui.button(line,"Day %d"%row.day,open_day.bind(ui,i))
		day.custom_minimum_size.x = 120
		var jobs: Array = row.errands
		var summary: Label = ui.label(line,"    •    ".join(jobs),16,ui.INK)
		summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		summary.custom_minimum_size.x = 525
		summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		day.tooltip_text = "\n".join(jobs)
		var tally: Label = ui.label(line,str(jobs.size()),20,ui.RED if jobs.size()>1 else ui.GREEN,true)
		tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tally.custom_minimum_size.x = 32
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if ui.s.register.theatre.invitation:
		ui.button(footer,"An hour to spare    /    Shadow play",ui.open.bind("shadow_play"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Back to the register    ·    Esc",ui.open.bind("register"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func open_day(ui, index: int):
	ui.register_tab = index
	ui.open("register")

func update_paging():
	var bar := scroll.get_v_scroll_bar()
	var end := bar.max_value-bar.page
	if end<=0:
		paging.text = ""
	elif bar.value>=end-1:
		paging.text = "↑   Scroll up   ·   Page Up"
	else:
		paging.text = "↓   More below   ·   Scroll or Page Down"

func page_key(key: Key):
	var step := maxi(1,int(scroll.size.y)-42)
	match key:
		KEY_PAGEUP: scroll.scroll_vertical -= step
		KEY_PAGEDOWN: scroll.scroll_vertical += step
		KEY_HOME: scroll.scroll_vertical = 0
		KEY_END: scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func focus_days(index: int):
	for i in days.size():
		var tab: Button = days[i]
		tab.focus_neighbor_left = tab.get_path_to(days[i-1])
		tab.focus_neighbor_right = tab.get_path_to(days[(i+1)%days.size()])
		tab.focus_neighbor_top = tab.get_path_to(back)
		tab.focus_previous = tab.focus_neighbor_top
	days[clampi(index,0,days.size()-1)].grab_focus()

func visit(ui):
	if ui.logbook!=self or traveler<0: return
	ui.seat_return = "register"
	ui.seat_index = traveler
	ui.first_ride = original and ui.s.celebrated
	ui.open("carriage" if shared else "seat")

func ticket(s, day: int):
	# A delivery can complete two stamps. Only the recorded boarding
	# day identifies the passenger who actually rode this train.
	traveler = s.introductions.dates.find(day)
	shared = traveler>=0
	original = false
	if shared:
		passenger.text = "Shared carriage    /    "+s.introductions.names(s,traveler)
	else:
		traveler = s.seats.reunited.find(day)
		if traveler<0:
			traveler = s.seats.days.find(day)
			original = traveler>=0
		if traveler>=0:
			passenger.text = ("Window seat" if original else "Reunion")+"    /    "+s.letters.WRITERS[traveler]
	passenger.visible = traveler>=0

func select(ui, index: int):
	if ui.logbook!=self or chosen==index:
		return
	var s = ui.s
	if chosen>=0:
		days[chosen].add_theme_stylebox_override("normal",ui.box(ui.GREEN,6,11))
	chosen = index
	scroll.scroll_vertical = 0
	var tab: Button = days[chosen]
	tab.add_theme_stylebox_override("normal",ui.box(ui.RED,6,11))
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var row: Dictionary = s.register.entries[index]
	title.text = "Day %d    /    $%d received"%[row.day,s.register.total(index)]
	if row.has("train"):
		title.text += "    /    "+ui.branch_jobs.TRAINS[row.train]
		if s.register.punches.get(row.train)==row.day: title.text += "    ·    First punch"
	var money := VBoxContainer.new()
	money.custom_minimum_size.x = 358
	body.add_child(money)
	var journal := VBoxContainer.new()
	journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(journal)
	for i in 2:
		ui.label(journal,s.TASKS[i]+" to "+s.TOWNS[row.pair[i]],17,ui.GREEN,true)
		ui.label(journal,row.loads[i],16,ui.INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.label(money,"FARES AND BONUSES",14,ui.RED)
	for item in row.charges:
		var line := HBoxContainer.new()
		money.add_child(line)
		var name: Label = ui.label(line,item,16,ui.INK)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui.label(line,"$%d"%row.charges[item] if row.charges[item] else "Donated",16,ui.GREEN,true)
	if row.has("errands"):
		ui.label(journal,"ERRANDS ABOARD    /    %d"%row.errands.size(),14,ui.RED)
		var jobs: Label = ui.label(journal,"    •    ".join(row.errands),16,ui.GREEN,true)
		jobs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.label(journal,"DELIVERY NOTES",14,ui.RED)
	for note in row.notes:
		var text: Label = ui.label(journal,note,16,ui.INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var p: int = row.pair[0]
	var f: int = row.pair[1]
	preview.disabled = not s.available_pair(p,f)
	preview.focus_mode = Control.FOCUS_NONE if preview.disabled else Control.FOCUS_ALL
	preview.text = "Donation fixed    /    Cancel in Town to preview this route" if preview.disabled else "Preview these destinations today    /    +$%d"%s.pair_quote(p,f)
	# Quote the two towns against today's waybills, even on older tabs.
	swap.visible = not s.celebrated and p!=f and s.available_pair(f,p) and s.charter.awards(s,f,p).size()==2
	if swap.visible:
		swap.text = "Preview swap    /    2 stamps    +$%d"%s.pair_quote(f,p)
		swap.tooltip_text = "Passengers to %s, freight to %s"%[s.TOWNS[f],s.TOWNS[p]]
	ticket(s,row.day)
	# Reconnect the active controls whenever the selected day changes.
	var chain: Array[Button] = [tab]
	if not preview.disabled: chain.append(preview)
	if swap.visible: chain.append(swap)
	if passenger.visible: chain.append(passenger)
	if press: chain.append(press)
	if notebook: chain.append(notebook)
	chain.append(route_pass)
	if week_button: chain.append(week_button)
	chain.append(back)
	for i in chain.size():
		var item := chain[i]
		item.focus_next = item.get_path_to(chain[(i+1)%chain.size()])
		item.focus_neighbor_bottom = item.focus_next
		item.focus_previous = item.get_path_to(chain[i-1])
		item.focus_neighbor_top = item.focus_previous

func plan(ui, reverse := false):
	if ui.logbook!=self or (not swap.visible if reverse else preview.disabled):
		return
	var pair: Array = ui.s.register.entries[chosen].pair
	ui.preview_route(pair[1]*3+pair[0] if reverse else pair[0]*3+pair[1])
