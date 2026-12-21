extends "res://departure_map.gd"

# The register owns progress on both sides of the ticket. Only the
# highlighted service and its proposed fares live on this sheet.
var fares := {}
var indexes := {}
var changes := {}
var desk
var action: Button
var fare: Label
var warning: Label
var original := []
var pencil := []
var coach_times := {}
var gap := 0.

static func available(s) -> bool:
	return s.celebrated and s.album.selected<0 and s.district.pledge<0

func show_pass(ui,train := "",key := -1):
	desk = ui
	var s = ui.s
	var book = s.register
	original = s.manifest.duplicate()
	pencil = s.penciled.duplicate()
	var proof = book.proof
	var press_run: bool = proof.press.due(proof,key)
	var circuit = proof.press.copy_61
	var letter: bool = circuit.due(key)
	var room = circuit.room
	var returning: bool = ui.shelf_trip and key in room.return_options()
	var teaching: bool = ui.shelf_trip and key in room.lesson_options()
	var postcard: bool = ui.shelf_trip and key>=0 and key==room.post.today(room,s.day)
	var lending: bool = postcard or teaching or returning or (ui.shelf_trip and room.accepts(key))
	var delivery: bool = not lending and key>=0 and room.today(circuit,s.day)==key
	var next: String = book.homeward()
	var title := "Ride the pass    /    %d of 9 punched"%book.punches.size()
	if next: title = "Second crossings    /    Return %d of 9"%(book.crossings.size()+1)
	if proof.printed: title = "The Printer’s Nine    /    "+ui.branch_jobs.TRAINS[train]
	if press_run: title = "The Traveling Press    /    "+ui.branch_jobs.TRAINS[train]
	if letter: title = "Copy No. 61    /    "+ui.branch_jobs.TRAINS[train]
	if delivery: title = "The Reading Room    /    "+ui.branch_jobs.TRAINS[train]
	if lending: title = "The Traveling Shelf    /    "+ui.branch_jobs.TRAINS[train]
	if returning: title = "One to Keep    /    "+ui.branch_jobs.TRAINS[train]
	if teaching: title = "School by Rail    /    "+ui.branch_jobs.TRAINS[train]
	if postcard: title = "The Picture Post    /    "+ui.branch_jobs.TRAINS[train]
	ui.heading(title)
	var options := {}
	var cargo := {}
	var pass_page := preload("res://route_pass.gd").new()
	for line in book.LINES:
		if proof.printed:
			if line!=train: continue
			if delivery or lending:
				if room.LINES[key]!=line: continue
			elif letter:
				if circuit.TRAINS[key]!=line: continue
			elif proof.lines[key]!=line or (proof.days[key] and not press_run): continue
		elif line!=next and book.punches.has(line): continue
		var keys: Array = pass_page.fares(ui,line)
		if not keys:
			if line=="halt": changes[line] = "bluff_book" if s.bluff_street.count()<5 else "parcels"
			elif line=="flats": changes[line] = "orchard"
			continue
		if proof.printed:
			if key not in keys: continue
			keys = [key]
		fares[line] = keys
		indexes[line] = maxi(0,keys.find(key if line==train else s.reminder()))
		options[line] = true
		cargo[line] = keys[indexes[line]]%3
	if postcard and room.post.days.size()==6:
		ui.copy(room.post.order(s,key))
	elif postcard:
		var cargo_name: String = room.post.CARGO[room.post.picture(room,key%3)]
		ui.copy("Take a pupil home to %s. Send %s to %s."%[s.TOWNS[key/3],cargo_name,s.TOWNS[key%3]])
	elif teaching:
		ui.copy("%s rides to %s. Send %s to %s."%[room.class_for(key/3)[0],s.TOWNS[key/3],room.class_for(key%3)[1],s.TOWNS[key%3]])
	elif returning:
		ui.copy("%s rides to %s to keep “%s”. Return “%s” to %s."%[circuit.READERS[key/3],s.TOWNS[key/3],room.VOLUMES[room.kept(key)][0],room.VOLUMES[room.reverse_fare(key)][0],s.TOWNS[key%3]])
	elif lending:
		ui.copy("%s rides home to %s. Send “%s” to %s."%[circuit.READERS[key/3],s.TOWNS[key/3],room.VOLUMES[key][0],s.TOWNS[key%3]])
	elif delivery:
		var load_name: String = room.LOADS[key/3] if room.days.size()<3 else "fresh papers"
		ui.copy("%s rides to %s. Send %s to %s."%[circuit.READERS[key/3],s.TOWNS[key/3],load_name,s.TOWNS[key%3]])
	elif letter:
		ui.copy("%s rides to %s. Send “%s” to %s for a reply."%[circuit.READERS[key/3],s.TOWNS[key/3],circuit.TITLES[circuit.column(proof,key/3)],s.TOWNS[key%3]])
	elif press_run:
		var index: int = proof.press.dates.size()
		ui.copy("%s rides to %s. Send %s to %s."%[proof.press.RIDER[index],s.TOWNS[key/3],proof.press.LOAD[index],s.TOWNS[key%3]])
	elif proof.printed:
		ui.copy("Run this train with the fares on Edith’s printed sheet.")
	elif next:
		ui.copy("Ride your first journeys in reverse. Use ← → to compare fares.")
	elif options:
		ui.copy("↑ ↓   Choose a train      •      ← →   Compare fares      •      Return   Move to booking")
	else:
		ui.copy("Choose a project to open a missing service.")
	ui.sheet.add_theme_constant_override("separation",7)
	build(ui,options,cargo)
	gap = (ui.game.CAR_OFFSETS[3]-ui.game.CAR_OFFSETS[2])*14./ui.game.path.get_baked_length()
	rows.custom_minimum_size.x = 356
	rows.add_theme_constant_override("separation",5)
	if next:
		ui.label(rows,"From the conductor’s diary",21,ui.INK,true)
		ui.label(rows,"Day %d    /    %s"%[book.punches[next],ui.branch_jobs.TRAINS[next]],16,ui.GREEN)
		var diary = ui.label(rows,"“"+pass_page.NOTES[next]+"”",18,ui.INK,true)
		diary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		diary.custom_minimum_size.y = 158
	if proof.printed:
		ui.label(rows,"The Penny Whistle" if press_run or letter or delivery or lending else "Red Bluff Gazette",23,ui.INK,true)
		ui.label(rows,"L I B R A R Y" if lending else "R E A D I N G    R O O M" if delivery else "L E T T E R S    T O    T H E    E D I T O R" if letter else "P R I N T E D    T I M E T A B L E",16,ui.RED)
		ui.label(rows,s.request(0,key/3),19,ui.GREEN)
		ui.label(rows,s.request(1,key%3),19,ui.GREEN)
		var progress := "%d of 9 trains dispatched"%proof.count()
		if press_run: progress = "Ticket %d of 3"%(proof.press.dates.size()+1)
		if delivery: progress = "Load %d of 3"%(room.days.size()+1) if room.days.size()<3 else "Includes $%d sponsorship"%room.FEE
		if postcard: progress = "Card %d of 6"%(room.post.days.size()+1) if room.post.days.size()<6 else "Includes $%d postal fee"%room.post.fee(s)
		elif teaching: progress = "School train %d of 3"%(room.lessons.size()+1)
		elif returning: progress = "Town %d of 3"%(room.keeps.size()+1)
		elif lending: progress = "Book %d of 6"%(room.shelf.size()+1)
		if letter: progress = "Letter %d of 3"%(circuit.days.size()+1)
		ui.label(rows,progress,17,ui.INK)
	for line in options:
		var choice = ui.button(rows,"%s    /    %s s"%[ui.branch_jobs.TRAINS[line],ui.branch_jobs.TIMES[line]],focus_action)
		add_train(choice,line)
		choice.gui_input.connect(arrows.bind(choice))
		var times := []
		for stop in schedule[line]: times.append(stop[3]-(gap if stop[2]=="Freight" else 0.))
		coach_times[line] = times
	if next:
		var queue: Array = book.first_rides()
		queue.reverse()
		var start: int = book.crossings.size()+1
		ui.label(rows,"Last train home" if start==9 else "Coming up",18,ui.GREEN,true)
		for i in range(start,mini(start+3,9)):
			ui.label(rows,"%d    /    %s"%[i+1,ui.branch_jobs.TRAINS[queue[i]]],16,ui.INK)
	for line in changes:
		var label: String = {"bluff_book":"Bluff Street","parcels":"Return parcels","orchard":"Orchard songbook"}[changes[line]]
		var button = ui.button(rows,ui.branch_jobs.TRAINS[line]+"    /    "+label,ui.open.bind(changes[line]),ui.INK)
		links.append(button)
		button.tooltip_text = pass_page.NEEDS[line]
	if options:
		var panel := VBoxContainer.new()
		add_child(panel)
		chart.reparent(panel)
		var stepper := HBoxContainer.new()
		panel.add_child(stepper)
		for dir in [-1,1]:
			var b = ui.button(stepper,"←" if dir<0 else "→",shift.bind(dir),ui.INK)
			b.custom_minimum_size.x = 56
			if proof.printed: b.hide()
			else: links.append(b)
			if dir<0:
				fare = ui.label(stepper,"",17,ui.INK,true)
				fare.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				fare.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warning = ui.label(panel,"",16,ui.GREEN)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.custom_minimum_size.y = 48
		action = ui.button(panel,"",confirm,ui.RED)
		links.append(action)
	else:
		chart.hide()
		for line in changes: ui.copy(pass_page.NEEDS[line])
	if postcard: ui.button(ui.sheet,"The Picture Post    /    Esc",ui.open.bind("picture_post"),ui.INK)
	elif teaching: ui.button(ui.sheet,"School by Rail    /    Esc",ui.open.bind("rail_school"),ui.INK)
	elif returning: ui.button(ui.sheet,"One to Keep    /    Esc",ui.open.bind("keeps"),ui.INK)
	elif lending: ui.button(ui.sheet,"The Traveling Shelf    /    Esc",ui.open.bind("shelf"),ui.INK)
	elif delivery: ui.button(ui.sheet,"The Reading Room    /    Esc",ui.open.bind("reading_room"),ui.INK)
	elif letter: ui.button(ui.sheet,"Back to the letters    /    Esc",ui.open.bind("copy_61"),ui.INK)
	elif press_run: ui.button(ui.sheet,"Back to the ticket    /    Esc",ui.open.bind("press_run"),ui.INK)
	elif proof.printed: ui.button(ui.sheet,"Back to the timetable    /    Esc",ui.open.bind("proof"),ui.INK)
	else: ui.button(ui.sheet,"Back to the station    /    Esc",ui.close,ui.INK)

func focus_action():
	action.grab_focus()

func arrows(event: InputEvent,b: Button):
	if event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT] and not event.is_command_or_control_pressed() and not event.alt_pressed:
		b.accept_event()
		shift(1 if event.keycode==KEY_RIGHT else -1)

func shift(dir: int):
	indexes[selected] = posmod(indexes[selected]+dir,fares[selected].size())
	refresh()

func preview(train: String):
	super.preview(train)
	refresh()

func refresh():
	var s = desk.s
	var i: int = indexes[selected]
	var key: int = fares[selected][i]
	var pair := [key/3,key%3]
	for j in CALLS[selected].size():
		var town := ["west","east","bend"].find(CALLS[selected][j])
		if town<0: continue
		var cargo: bool = pair[1]==town
		schedule[selected][j][2] = "Freight" if cargo else "Coach"
		schedule[selected][j][3] = coach_times[selected][j]+(gap if cargo else 0.)
	chart.queue_redraw()
	fare.text = "Fare %d of %d    •    +$%d"%[i+1,fares[selected].size(),s.pair_quote(pair[0],pair[1])]
	if s.register.proof.printed: fare.text = "Train fare    •    +$%d"%s.pair_quote(pair[0],pair[1])
	warning.text = "%s coach    /    %s freight"%[s.TOWNS[pair[0]],s.TOWNS[pair[1]]]
	var verb := "Book both"
	if original==pair: verb = "Scenic ride" if s.done==7 else "Fill tender"
	else:
		if s.done&3: verb = "Complete booking"
		if original[0] not in [-1,pair[0]] or original[1] not in [-1,pair[1]]: verb = "Rebook"
		if s.reminder()>=0 and s.reminder()!=key: warning.text += "\nReplaces today’s pencil note."
		elif s.reminder(1)>=0: warning.text += "\nClears tomorrow’s pencil note."
	action.text = verb+"    •    "+desk.branch_jobs.TRAINS[selected]

func confirm():
	var s = desk.s
	if not is_visible_in_tree() or desk.page!="pass_trips" or desk.game.moving or not available(s): return
	if original!=s.manifest or pencil!=s.penciled: return
	var key: int = fares[selected][indexes[selected]]
	if key not in preload("res://route_pass.gd").new().fares(desk,selected): return
	var library: bool = desk.shelf_trip
	if original!=[key/3,key%3]:
		if s.reminder()>=0: s.penciled.clear()
		preload("res://planner.gd").reserve_plan(desk,key,-1,false)
	elif s.done!=7: desk.game.act(2)
	else:
		var room = s.register.proof.press.copy_61.room
		if library and (key in room.return_options() or key in room.lesson_options() or key==room.post.today(room,s.day)): room.dispatch_return = key
		desk.branch_jobs.dispatch(desk,selected)
		room.dispatch_return = -1
		if desk.game.moving: desk.ride_map.toggle_tour()
		return
	desk.resume_pass(selected,key,library)
