extends CanvasLayer

const CREAM = "f8e6bf"
const GREEN = "1c423c"
const INK = "162a2c"
const HONEY = "ffca79"
const RED = "963e27"
var game
var s
const BandTrain = preload("res://band_train.gd")
const ReadyBoard = preload("res://ready_board.gd")
const BookingPreview = preload("res://booking_preview.gd")
var page := ""
var table_stage := 0
var tabletop
var line_plan := preload("res://line_plan.gd").new()
var window_button: Button
var mode_button: Button
var scale_button: Button
var filter_button: Button
var fiddle: AudioStreamPlayer
var listen_button: Button
var notes := preload("res://station_notes.gd").new()
var guide := preload("res://pin_guide.gd").new()
var scale_index := -1
var papers
var local_index := 0
var request_pick := -1
var siding := -1
var yard_focus := 0
var yard_note := ""
var yard_tip := Vector2i(-1,-1)
var scale_focus := -1
var scale_return := ""
var lending_return := "notes"
var opening_return := "notes"
var opening_town := 0
var chair_music
var sunday_cells := []
var visitor_cells := []
var class_leaf := 0
var repair_return := "notes"
var seat_index := -1
var sunday_page := 0
var seat_return := ""
var picnic_return := ""
var picnic_town := -1
var mandolin
var cups
var song_slot := 0
var song_button: Button
const Songbook = preload("res://songbook.gd")
var picnic_focus: Button
var ticket_slot := -1
var ticket_focus: Button
var special_return := "finale"
var mending
var gazette_score
var tale_index := 0
var tale_button: Button
var before_fill := []
var night_picks := [-1,-1,-1]
var flag_return := "town"
var flag_group := 0
var invite_return := ""
var invite_cart := false
var dedication_ticket
var special_focus := 0
var favorite_slot := -1
var first_ride := false
var letter_route := 0
var letter_index := 0
const HomeNote = preload("res://home_note.gd")
var note_return := ""
var notes_from_barrel := false
var tag_index := 0
var tag_return := ""
var waybill_town := 0
var edition := 0
var gazette_focus := 0
var clipping_site := 0
var missed_reader := -1
var stall_town := 0
var catalog_page := 0
var craft_index := 0
var guest_page := 0
var guest_focus: Button
var reader_town := 0
var leaf := 0
var wire_town := 0
var key_feedback: Label
var photo_page := 0
var cover := preload("res://title.gd").new()
var shade := ColorRect.new()
var sheet := VBoxContainer.new()
var actions := []
var day_label: Label
var instruction: Label
const WireVisit = preload("res://wire_visit.gd")
var neighbors_button: Button
var site_button: Button
var progress := ProgressBar.new()
var left: Label
var menu: Button
var views: Button
const FirstRides = preload("res://first_rides.gd")
var chapter := preload("res://town_chapter.gd").new()
var first_button: Button
var first_target := -1
const PassTrips = preload("res://pass_trips.gd")
var shelf_trip := false
var picture_hint := ""
var picture_focus := 0
var post_leaf := 0
var post_reverse := false
var post_flip: Button
var picture_choices := []
var volume := 0
var pass_target := ""
var pass_key := -1
var routes_button: Button
var pass_book
var map_button: Button
var ride_map := preload("res://ride_map.gd").new()
var map_return := ""
var map_focus := 0
var canyon_slot := 0
var review_index := 0
var branch_jobs := preload("res://branch_jobs.gd").new()
const MAPS := ["atlas","atlas_music"]
const DepartureMap = preload("res://departure_map.gd")
const RailwayMap = preload("res://railway_map.gd")
var plan_button: Button
var books_button: Button
var log_button: Button
var sewing
var glazier
var glass_sample := -1
var quilt_sample := -1
var logbook
var register_tab := 0
var cider_pick := -1
var cider_message := ""
var postmark := 0
var round_page := 0
var cab_leaf := 0
var cab_return := ""
var reading_index := false
var planner
var fare_book
var practice
var prior_receipt
var box_part := 0
var school_guest := 0
var guest_leg := 0
var preview_cell := -1
var loading_view: Button
var switch_panel
var halt_job := 0
var tree_index := 0
var field_index := 0
var packing_index := 0
var cask_focus := 0
var pipe_index := 0
var bluff_shop := 0
var drive_button: Button
var west_button: Button
var footer := HBoxContainer.new()
var controls := VBoxContainer.new()
var title_font := SystemFont.new()

func box(color: String, radius := 7, padding := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style

func label(parent, value: String, size: int, color := CREAM, serif := false) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",Color(color))
	if serif:
		node.add_theme_font_override("font",title_font)
	parent.add_child(node)
	return node

func button(parent, value: String, callback: Callable, color := GREEN) -> Button:
	var node := Button.new()
	node.text = value
	node.custom_minimum_size = Vector2(0,44)
	for state in ["normal","pressed","hover","disabled","focus"]:
		var paint = {"normal":color,"pressed":INK,"hover":"34665a","disabled":"2c3938","focus":"00000000"}[state]
		var style := box(paint,6,11)
		if state=="focus":
			style.set_border_width_all(2)
			style.border_color = Color(HONEY)
		node.add_theme_stylebox_override(state,style)
	node.add_theme_color_override("font_color",Color(CREAM))
	node.add_theme_color_override("font_disabled_color",Color("bbc1b3"))
	node.add_theme_font_size_override("font_size",16)
	node.pressed.connect(callback)
	parent.add_child(node)
	return node

func panel(parent, color := INK, padding := 12) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",box(color,9,padding))
	parent.add_child(card)
	return card

func build(station):
	game = station
	s = game.service
	title_font.font_names = PackedStringArray(["Georgia","DejaVu Serif","Times New Roman"])
	title_font.font_weight = 700
	add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,22)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header := HBoxContainer.new()
	controls.add_child(header)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ledger := panel(header,"182e2def",14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",22)
	ledger.add_child(row)
	label(row,"Somewhere Station",23,CREAM,true)
	day_label = label(row,"",17,HONEY)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(space)
	header.add_theme_constant_override("separation",10)
	first_button = button(header,"First rides · Shift A",ride_offers,RED)
	log_button = button(header,"Log · G",open.bind("register"),INK)
	books_button = button(header,"Books · K",open.bind("library"),INK)
	plan_button = button(header,"Plan · R",open.bind("planner"),INK)
	map_button = button(header,"Map · A",toggle_map,INK)
	views = button(header,"Views · V",open.bind("views"),INK)
	menu = button(header,"Menu · Esc",open.bind("menu"),INK)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls.add_child(gap)
	ride_map.build(self,gap)
	var dock := panel(controls,"142425f5",14)
	dock.name = "StationDock"
	var bottom := VBoxContainer.new()
	dock.add_child(bottom)
	bottom.add_theme_constant_override("separation",10)
	var message := HBoxContainer.new()
	bottom.add_child(message)
	instruction = label(message,"",16,CREAM)
	instruction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	instruction.clip_text = true
	site_button = button(message,"",fit_tag)
	site_button.hide()
	left = label(message,"",16,HONEY)
	progress.show_percentage = false
	progress.custom_minimum_size.y = 5
	progress.add_theme_stylebox_override("background",box(GREEN,2,0))
	progress.add_theme_stylebox_override("fill",box(HONEY,2,0))
	bottom.add_child(progress)
	bottom.add_child(footer)
	bottom.add_child(chapter)
	chapter.build(self,header,message)
	footer.add_theme_constant_override("separation",10)
	for i in 5:
		var item := button(footer,"",choose.bind(i),RED if i==3 else GREEN)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size.y = 58
		actions.append(item)
	drive_button = button(footer,"3   Drive",game.drive,RED)
	drive_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.move_child(drive_button,2)
	drive_button.hide()
	neighbors_button = button(footer,"",neighbors_train,RED)
	neighbors_button.hide()
	west_button = button(footer,"6   Red Bluff",open.bind("west"))
	west_button.hide()
	routes_button = button(footer,"Routes\nShift 4",open.bind("departures"))
	routes_button.hide()
	add_child(guide)
	guide.setup(self)
	add_child(cover)
	cover.build(self)
	cover.hide()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("0d131a99")
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := panel(center,CREAM,26)
	paper.custom_minimum_size.x = 570
	paper.add_child(sheet)
	sheet.add_theme_constant_override("separation",11)
	shade.hide()

func ride_offers():
	if s.celebrated and s.register.crossings.size()==9: open("proof")
	elif s.celebrated: resume_pass("",-1)
	else: open("first_rides")

func resume_pass(train: String,key: int,lending := false):
	shelf_trip = lending
	pass_target = train
	pass_key = key
	open("pass_trips")

func resume_first():
	open("first_rides")
	for item in sheet.get_children():
		if item is FirstRides and first_target>=0:
			var train: String = FirstRides.LINES[first_target]
			if item.buttons.has(train): item.buttons[train].grab_focus()

func toggle_map():
	if page in MAPS: close()
	elif page=="":
		if not game.moving: open("atlas")
		elif ride_map.visible:
			ride_map.stop_tour()
			ride_map.hide()
		else: ride_map.open()

func desk_shortcuts(show_desk: bool):
	first_button.visible = show_desk and not game.moving and (PassTrips.available(s) or FirstRides.available(s))
	first_button.text = "Press · Shift A" if s.register.crossings.size()==9 else ("Pass · Shift A" if s.celebrated else "First rides · Shift A")
	log_button.visible = show_desk and not s.register.entries.is_empty() and not game.moving
	books_button.visible = show_desk and s.wire.active()==3 and not game.moving
	plan_button.visible = show_desk and s.day>1 and not game.moving

func update():
	guide.sync()
	day_label.text = "1887   •   Day %d   •   $%d"%[s.day-int(game.moving),s.funds]
	progress.visible = game.moving
	var riding: bool = game.moving
	if not riding:
		ride_map.stop_tour()
		ride_map.hide()
	map_button.visible = s.day>1 or riding
	map_button.text = "Trip · A" if riding else "Map · A"
	left.text = "Main Street    %d / 4"%s.level
	if s.town_lamps and s.level in [2,3]:
		left.text += "    •    Lamps    %d / 3"%(3-s.lamps_left().size())
	var hint := "Choose passengers and freight for the same town to earn a stamp."
	if s.last_report!="":
		hint = s.last_report
	if game.moving:
		hint = "On the line    •    F to ride along    •    Sunset at the depot"
	elif s.done==7:
		var p: int = s.manifest[0]
		var f: int = s.manifest[1]
		hint = "Ready    •    "+"    •    ".join(s.charter.preview(s,p,f))
		if p!=f and s.charter.after(s,p,p,f)==s.charter.PEOPLE and s.charter.after(s,f,p,f)==s.charter.GOODS:
			hint += "    •    Swap towns next trip for 2 stamps"
	elif (s.done&3)==3:
		hint = "Fill the tender    •    W for a close-up of the water crane."
	elif s.done&3:
		hint = "Check the other booking for a stamp or start a second request."
	elif not s.celebrated and s.last_report.begins_with("Two stamps"):
		hint = s.last_report+("    •    Build in Town" if s.ready_to_build() else "")
	elif not s.celebrated and s.charter.waiting():
		var n: int = s.charter.waiting()
		hint = "Town    •    %d open waybill%s    /    "%[n,"" if n==1 else "s"]
		hint += "Build "+s.PROJECTS[s.level] if s.ready_to_build() else "Plan a connection with R"
	elif s.ready_to_build():
		hint = "Ready to build    •    Open Town to add the "+s.PROJECTS[s.level]+"."
	if s.needs_stops() and not game.moving and not (s.done&3) and s.stamps.min()>=3:
		hint = "Shift A    •    Bring home a lamp from "+s.lamps_left()[0]+". The local skips the stop."
	if s.celebrated:
		var fair = s.fair
		left.text = "Valley Fair    %d / 6 guests"%fair.guests.reduce(func(a,b): return a+b)
		if game.moving:
			hint = "On the line    •    F to ride along"
		elif s.done==7:
			hint = "Ready    •    %s    /    %s"%[s.request(0,s.manifest[0]),s.request(1,s.manifest[1])]
		elif (s.done&3)==3:
			hint = "Fill the tender with water before leaving."
		elif s.done&3:
			hint = "Book any destination. Fair guests and shipments travel independently."
		elif fair.ready() and not fair.opened:
			hint = "Everyone is here! Open Town to start the fair."
		elif s.last_report=="" or s.last_report.begins_with("Main Street lamps"):
			hint = "Open Town to plan the valley fair. Start by sending two shipments to one town."
	if s.fair.opened:
		left.text = "North Row    %d / 3    •    Excursions    %d"%[s.district.stage.count(3),s.district.rides]
		if not game.moving:
			if s.district.pledge>=0:
				var job: Array = s.district.job(s.district.pledge)
				hint = "Donating %s    •    "%job[2]+("Ready to depart" if s.done==7 else "Book the other fare to depart")
				var target: int = s.district.assignment()
				if target>=0:
					if s.manifest[1]==target:
						hint = "Ready for the Gazette    •    "+job[2]+"    /    "+s.request(1,target)
					else:
						hint = "Gazette    •    Book %s to %s in Freight."%[s.request(1,target),s.TOWNS[target]]
			elif s.done==7 and s.manifest[0]==s.manifest[1] and fair_recipe(s.manifest[0]):
				hint = "Ready    •    "+s.fair.CIDER[s.manifest[0]][0]+" for Inés    •    Both fares paid"
			elif (s.done&3)==0 and s.district.stage==[0,0,0] and s.fair.recipes==0:
				hint = "Open Town to fund North Row with your earnings."
			elif (s.done&3) in [1,2]:
				var booked: int = s.manifest[0] if s.done&1 else s.manifest[1]
				hint = "Match %s for %s or mix fares."%[s.TOWNS[booked],s.fair.CIDER[booked][0]] if fair_recipe(booked) else "Book a regular fare or open Town to donate space."
	if s.district.stories()==9 and not game.moving and s.district.pledge<0:
		if s.mail_open:
			left.text = "Railway mail    •    %d / 3 replies"%s.replies_count()
			if (s.done&3)==0 and s.last_report.begins_with("New reply"):
				hint = s.last_report
			elif s.mail_town<0:
				hint = "Your freight destination sets the first mail route."
			elif s.carries_mail(s.manifest[0]):
				hint = "Mail aboard    •    $12 included    •    Freight sets the next route."
			else:
				hint = "Book passengers to %s for $12 in postage. The bag can wait."%s.TOWNS[s.mail_town]
		elif (s.done&3)==0:
			hint = "All nine stories are in print. Open Town to build the railway mail desk."
	if s.replies==7 and not game.moving and s.district.pledge<0:
		var inn = s.hotel
		left.text = "Copper Hotel    •    %d / 3 signatures"%inn.signatures()
		if not (s.done&3):
			if inn.rooms==[0,0,0]:
				hint = "Open Town to furnish guest rooms at the Copper Hotel."
			else:
				hint = s.last_report
		elif s.done==7:
			var jobs := []
			for kind in 2:
				var room: int = s.hotel_job(kind,s.manifest[kind])
				if room>=0:
					jobs.append(inn.task(room))
			if not jobs.is_empty():
				hint = "Hotel    •    "+"    /    ".join(jobs)
	if s.hotel.signatures()==3:
		if s.album.selected>=0:
			left.text = "Camera    •    "+s.album.SCENE[s.album.selected]
			if game.moving:
				hint = "The train will pause for your photograph."
		elif not game.moving and not (s.done&3):
			left.text = "Hotel album    •    %d / 3 prints"%s.album.count()
			if s.album.count()==0:
				hint = "Rosa left a camera for you. Look in Town at the Copper Hotel."
	if s.album.count()==3 and not game.moving and s.district.pledge<0 and s.album.selected<0:
		if s.show.funded:
			left.text = "Exhibition    •    %d / 6 routes"%s.show.different()
			var extra: int = s.show_bonus(s.manifest[0],s.manifest[1])
			if extra:
				hint = "Exhibition aboard    •    $%d tour bonus included"%extra
			elif s.done==7:
				hint = "Regular trip    •    "+tour_hint()
			elif not (s.done&3) and s.last_report.begins_with("Tour complete"):
				hint = s.last_report
			else:
				hint = tour_hint()
		elif not (s.done&3):
			hint = "Open the Copper Hotel in Town to fund a traveling exhibition."
	if s.show.finished==63 and not game.moving and s.district.pledge<0 and s.album.selected<0:
		var wire = s.wire
		left.text = "Telegraph    •    %d / 3 lines"%wire.active()
		var bonus: int = s.wire_bonus(s.manifest[0],s.manifest[1])
		if bonus:
			hint = "Through service    •    $%d telegraph bonus included"%bonus
		elif not wire.targets(s.manifest[0],s.manifest[1]).is_empty():
			hint = "Telegraph crew    •    "+("Ready to depart" if s.done==7 else "Book the other fare")
		elif not (s.done&3):
			if wire.KEY in wire.stage:
				hint = "A line is ready to test. Open Plan → Station projects → Telegraph."
			elif not wire.built():
				hint = "Six ribbons! Open Plan → Station projects to bring the telegraph to town."
			elif wire.active()==3:
				hint = "New telegrams    •    Open Books to start a traveling library."
			else:
				hint = "Open Plan for telegraph bookings and Station projects to check each line."
		if s.library.funded:
			var books = s.library
			left.text = "Library    •    %d / 9 readings"%books.count()
			var p: int = s.manifest[0]
			var f: int = s.manifest[1]
			if s.done==7 and books.packed>=0:
				hint = books.TITLES[books.packed]+(" → "+s.TOWNS[f] if books.sends(p,f) else " stays at the depot    •    Shelf full in "+s.TOWNS[f])
			elif books.bonus(p):
				hint = "Reading at "+s.TOWNS[p]+"    •    $%d included"%books.bonus(p)
			elif not (s.done&3):
				if books.packed>=0:
					hint = "Packed    •    "+books.TITLES[books.packed]+"    /    Book freight to an open shelf."
				elif books.count()==9 and s.last_report.begins_with("Reading"):
					hint = "Nine readings    •    Visit the traveling library to see the children’s book."
				elif s.last_report.begins_with("Reading") or s.last_report.begins_with("Library"):
					hint = s.last_report
				else:
					hint = "Books    •    Pack a book or read telegrams from the three towns."
			if s.almanac.funded:
				var total: int = s.almanac.pages.size()
				left.text = "Almanac    •    %d / 9 pages"%total
				if s.print_bonus(p,f):
					hint = s.almanac.caption(p,f)+"    •    $%d included"%s.print_bonus(p,f)
				elif not (s.done&3) and books.packed<0:
					if s.last_report.begins_with("Volume") or "Almanac complete" in s.last_report:
						hint = s.last_report
					elif total==9:
						var key: int = s.almanac.pages[s.day%9]
						hint = "Reprint    •    "+s.TOWNS[key/3]+" → "+s.TOWNS[key%3]+"    /    +$18"
					else:
						hint = "Books    •    Read the almanac or choose Print or Bind in the planner."
	if s.almanac.pages.size()==9 and not game.moving and s.district.pledge<0:
		var plot = s.garden
		if plot.funded:
			left.text = "Garden    •    %d / 6 letters"%plot.history.size()
			var action: String = plot.action(s.manifest[0],s.manifest[1])
			if action!="":
				hint = action+("    •    +$36" if plot.helper>=0 else "")+"    /    Garden"
			elif not (s.done&3):
				if plot.resting:
					hint = "Six letters    •    Press J for Marta’s star club."
				elif plot.helper>=0:
					hint = "Fetch water    •    Freight to "+s.TOWNS[3-plot.seed-plot.helper]+"    /    +$36"
				else:
					hint = "Garden    •    Press J to "+("choose seeds." if plot.seed<0 else "invite a gardener.")
		elif not (s.done&3) and "Almanac complete" not in s.last_report:
			hint = "Seeds in the school copy    •    Press J for the platform garden."
	if s.stars.chart>=0 and s.district.pledge<0 and not game.moving:
		var sky = s.stars
		left.text = "Star club    •    %d / 3 charts"%sky.count()
		var star: int = s.observation(s.manifest[0],s.manifest[1])
		if star>=0:
			hint = "%s    •    %s    /    +$%d"%[sky.TITLES[sky.chart],sky.NAMES[sky.chart][star],sky.reward(star)]
		elif not (s.done&3) and s.garden.resting:
			hint = "Press J for "+("tonight’s class." if sky.count()==3 else "the next star on the chart.")
			if sky.options(s.day).is_empty():
				hint = "Chart complete    •    Press J to choose another sky."
	if s.stars.count()==3 and s.district.pledge<0 and not game.moving:
		var extra: int = s.line_pay(s.manifest[0],s.manifest[1])
		if extra:
			hint = "%s    /    +$%d"%[s.line.task(),extra]
		elif not (s.done&3) and s.line.count()<3:
			hint = "Signal line    •    Press J to "+("choose a site." if s.line.site<0 else s.line.task().to_lower()+".")
	if s.line.count()==3 and s.district.pledge<0 and not game.moving:
		var bonus: int = s.return_pay(s.manifest[0],s.manifest[1])
		if bonus:
			hint = "Returning "+s.lost.ITEMS[s.lost.returned].to_lower()+"    /    +$%d"%bonus
		elif not (s.done&3):
			if s.lost.witness>=0:
				hint = s.lost.ITEMS[s.lost.returned]+"    •    Press J for Lost and found."
			elif s.lost.returned<6:
				hint = "Lost and found    •    Press J to send an inspection train."
			else:
				hint = "All six items home    •    Press J for Valley quilts."
	if s.lost.returned==6 and s.district.pledge<0 and not game.moving:
		var q = s.quilt
		if q.given==3:
			if not (s.done&3):
				hint = "Press J for Stained glass    •    Design a window for Main Street." if s.glassworks.windows.size()<3 or not s.glassworks.draft.is_empty() else "Three windows lit    •    Press J for the Makers’ market."
			elif s.glassworks.pending(s.manifest[0],s.manifest[1])>=0:
				hint = s.glassworks.SHOPS[s.glassworks.shop_index()]+"    •    Stained glass aboard"
			elif s.makers.available(s.manifest[0],s.manifest[1]):
				hint = s.TOWNS[s.manifest[1]]+"    •    "+s.makers.task(s.manifest[0],s.manifest[1])
			elif s.wire_bonus(s.manifest[0],s.manifest[1]):
				hint = "Valley quilts    •    $36 telegraph bonus included."
		elif not q.turns.is_empty():
			left.text = "%s    •    %d / 9 squares"%[q.NAMES[q.given],q.count()]
			if q.gift(s.manifest[0],s.manifest[1]):
				hint = "Deliver quilt    /    +$%d"%q.GIFT
			elif q.scraps(s.manifest[0],s.manifest[1]):
				hint = "A new square for the "+q.PLACES[q.given]
			elif not (s.done&3):
				hint = "Press J to "+("deliver the quilt." if q.ready() else "visit the quilting circle.")
	if s.day==1 and not game.moving:
		if not (s.done&3):
			hint = "Start with Passengers. Choose a town for your first train."
		elif (s.done&3) in [1,2]:
			var other := 1 if s.done&1 else 0
			hint = "Open %s. Choose %s for a stamp or connect two towns."%[s.TASKS[other],s.TOWNS[s.manifest[1-other]]]
	if not game.moving and s.postmarks.mask==511 and s.district.pledge<0 and not (s.done&3):
		var rounds = s.postmarks.rounds
		var letter: int = rounds.current(s.day)
		if letter>=0:
			hint = rounds.TITLES[letter]+"    •    "+("Home again" if rounds.active<0 else ("%d of 3"%rounds.dates[letter].size()))+"    /    O to read"
	if not game.moving and s.letters.draft>=0 and s.district.pledge<0:
		var draft: int = s.letters.draft
		if s.letters.rides(s,s.manifest[0],s.manifest[1]):
			hint = ("Ready" if s.done==7 else "Booked")+"    •    Reply for "+s.letters.WRITERS[draft/2]+" aboard"
		elif not (s.done&3):
			hint = "Reply for "+s.letters.WRITERS[draft/2]+"    •    "+s.TASKS[draft%2]+" to "+s.TOWNS[draft/6]
	if not game.moving and s.introductions.invited>=0 and s.district.pledge<0:
		var guests: String = s.introductions.names(s,s.introductions.invited)
		if s.introductions.rides(s,s.manifest[0],s.manifest[1]):
			hint = "Shared carriage    •    "+guests+" aboard"
		elif not (s.done&3):
			hint = guests+" are waiting    •    R to plan their train"
	if not game.moving and s.fair.flags.commission>=0 and s.district.pledge<0:
		var flag: int = s.fair.flags.commission
		var name_text: String = s.fair.flags.STORIES[flag][0]
		if s.manifest==[flag/6,flag%3]: hint = "Fair bunting    •    "+name_text+" aboard    /    Depart when ready"
		elif not (s.done&3): hint = "Fair bunting    •    %s    /    %s coach and %s freight"%[name_text,s.TOWNS[flag/6],s.TOWNS[flag%3]]
	if not game.moving and not (s.done&3) and s.reminder()>=0:
		var route: int = s.reminder()
		hint = "Penciled in    •    %s passengers, %s freight    /    R to review"%[s.TOWNS[route/3],s.TOWNS[route%3]]
		if s.planned_build():
			hint = "Penciled in    •    "+s.PROJECTS[s.level]+" in Town    /    R to review the train"
		elif s.ready_to_build(): hint += "    •    Build in Town"
	if s.day==2 and not game.moving and not (s.done&3) and s.level==0 and not s.register.entries.is_empty():
		if s.reminder()<0 and s.letters.draft<0 and s.introductions.invited<0 and s.ready_to_build():
			hint = "5   Town    /    Build the freight office for $%d"%s.COSTS[0]
			if s.charter.waiting()==1: hint = "1 open waybill    •    "+hint
			elif s.charter.waiting(): hint = "%d open waybills    •    "%s.charter.waiting()+hint
		hint = "First train    +$%d    •    "%s.register.total(0)+hint
	if not game.moving:
		var invitation := BandTrain.offer(s)
		if invitation>=0:
			hint = BandTrain.hint(s,invitation)
			if invitation in [BandTrain.CONDUCT,BandTrain.GUEST] and game.porch_music.unavailable(game):
				hint = "Silver Bend is open    /    4   Visit the band"
	match game.print_side():
		-1: hint = "Porter’s receipt    •    Space for Rosa’s print    /    U for Torn tags"
		1: hint = "Rosa’s print    •    Space for the receipt    /    U for Torn tags"
	if game.at_concert():
		hint = "The last call    •    Space to replay    /    U for the score"
		if game.muted or not game.porch_music.level: hint += "    •    Music off"
	if game.at_puppy():
		var dog: String = s.juniper.NAMES[s.juniper.namesake()] if s.juniper.pieces() else "the dog"
		hint = "Space to call "+dog+"    •    U for The fifth signature"
	if game.at_theatre():
		var action := "Space to stop" if game.scenery.theatre.tune else "Space to play"
		if game.muted: action = "M to unmute"
		elif not game.porch_music.level: action = "Station music off"
		hint = "Come Home Early    •    "+action+"    /    U for the story"
	if game.reading_issue():
		hint = "The Penny Whistle    •    Click the paper or press U to read"
		var count: int = s.register.proof.press.copy_61.days.size()
		var at: int = game.scenery.penny_whistle.index+1
		if count and not at: hint = "The Penny Whistle    •    U to read    /    Space for letters"
		if at: hint = "Letter %d of %d    •    U to read    /    Click or Space for %s"%[at,count,"the paper" if at==count else "next letter"]
	if game.at_timetable():
		hint = game.timetable.hint(game) if PassTrips.available(s) else "Finish your photograph or donation to use the timetable."
	if game.with_pia():
		hint = "Pia’s Railway    •    Space to replay    /    U for letters"
	if game.visiting_child():
		hint = "Sunday lunch    •    Space to wave again    /    U for The little chair"
	if game.reading_lunch():
		hint = "The sandwich book    •    "+("Click or Space to turn    /    " if game.flats.lunch.recipes>1 else "")+"U for recipes"
		if game.focus.is_equal_approx(game.Flats.Lunch.PLATE):
			hint = s.packing.book.recipe(game.flats.lunch.spread)+("    /    Click or Space for next" if game.flats.lunch.recipes>1 else "")+"    /    U for recipes"
	if at_ortega() and (s.rain.planted or BandTrain.offer(s)!=BandTrain.OPEN_SQUARE):
		hint = ["Ortega home    •    Bring the family and roofing tin to Red Bluff.",
			"Elena set a bucket under the gap. Send roofing tin to Red Bluff.",
			"The tin is here. Bring the Ortega family to Red Bluff.",
			"Elena Ortega    •    “We kept the bucket. Now it holds peaches.”"][game.west_land().home.stage]
		if s.rain.planted:
			hint = "Elena’s "+("sunflowers" if s.rain.planted==1 else "poppies")+"    •    “We saved the other four quarts for the peach tree.”"
			if not s.rain.harvest:
				hint = "Drive both Silver Bend fares    /    2 aboard to pack Elena’s peaches"
				if BandTrain.offer(s)==BandTrain.OPEN_SQUARE: hint = BandTrain.hint(s,BandTrain.OPEN_SQUARE)
	if game.bluff and game.bluff.home and not game.moving:
		if game.bluff.home.tile==0 and game.focus.is_equal_approx(game.Bluff.Ortega.SITE+game.Bluff.Ortega.STEP):
			hint = "Elena’s blue tile    •    “He still leaves room for the dog.”"
		elif game.bluff.home.tile==1 and game.focus.is_equal_approx(game.Bluff.Ortega.SITE+game.Bluff.Ortega.STOVE):
			hint = "Elena’s blue tile    •    “A piece of Tucson sky, right above my stove.”"
	var assignment: int = game.homework_at()
	if assignment>=0:
		hint = s.TOWNS[assignment]+" homework    •    1–3 to visit    /    Return for lessons"
		var class_mail = s.register.proof.press.copy_61.room.post
		if class_mail.prints:
			var page_id: int = game.homework[assignment].sheet_id
			var caption: String = class_mail.PROJECTS[page_id-1][0] if page_id else s.TOWNS[assignment]+" homework"
			hint = caption+"    •    F to turn    /    1–3 to visit    /    Return for lessons"
			if page_id:
				var action := "Space to stop" if game.print_song else "Space for "+str(game.PRINT_TITLES[page_id])
				hint = caption+"    •    "+action+"    /    F to turn    /    1–3    /    Return"
	if game.at_porch():
		var music_action := "Space to stop" if game.paper_porch.tune else "Space for The Last Lamp"
		if game.paper_porch.volumes:
			if game.paper_porch.playing_books: music_action = "R to stop"
			elif not game.paper_porch.tune: music_action = "R for music"
		if game.paper_porch.trio: music_action = "Shift R to stop"
		elif game.paper_porch.marked and game.at_bindings() and not game.paper_porch.ensemble().is_empty():
			music_action = "R for round    /    Shift R for trio"
		if game.muted: music_action = "M to unmute"
		elif not game.porch_music.level: music_action = "Station music off"
		var lead := "The Reading Room"
		if game.paper_porch.loads==7: lead = "Return to step back" if game.porch_page() else "Click paper or Return"
		if game.at_pepper(): lead = "Pepper    /    Return to step back"
		elif game.at_bindings():
			var count: int = game.paper_porch.volumes.size()
			lead = ("1 to read" if count==1 else "1–%d to read"%count)+"    /    Z to step back"
		elif game.paper_porch.volumes and not game.porch_page(): lead = "Z to zoom    /    B for books    /    Return for paper"
		hint = lead+"    •    "+music_action+"    /    U for the ledger"
	if game.at_board() and not game.moving:
		hint = "Cottonwood school    •    "+s.yard.openings.atlas.CHAPTERS[game.cottonwood.board.leaf]+"    /    U for bound maps"
	if game.polka and game.polka.active>=0:
		hint = "West Wall Polka    /    "+game.polka.captions[game.polka.active]+"    •    Space to stop"
	if game.nocturne and game.nocturne.active>=0:
		var phrase: int = game.nocturne.active
		var title: String = "Home together" if phrase==game.nocturne.CODA else s.postmarks.rounds.TITLES[phrase]
		hint = "Post Office Nocturne    /    "+title+"    •    Space to stop"
	if not game.moving and s.done==3 and s.siding.pay(s,s.manifest[1]):
		hint = "Ready track    +$%d included    •    4 to drive or 3 to fill the tender"%s.siding.premium()
	elif not game.moving and s.done==3 and s.Orders.active(s):
		var next: String = s.Orders.upcoming(s,s.manifest[0],s.manifest[1])
		hint = next if next else "4 to drive or 3 to fill the tender"
	elif not game.moving and not (s.done&3) and s.last_report.begins_with("Six cars away!"):
		hint = s.last_report
	if not game.moving and game.focus==game.Bank.CENTER and game.wildflowers:
		hint = "Wildflowers    •    %d / 3 butterflies    /    Pair different colors to attract visitors."%(3-game.wildflowers.pairs.count(-1))
	elif not game.moving and s.done==3 and game.Driving.available(s) and s.level<2 and not s.siding.pay(s,s.manifest[1]):
		hint = "4 to drive    •    Q to scatter "+game.Bank.NAMES[s.manifest[0]].to_lower()+" from the coach    •    3 for the tender"
		var flags: Array = game.Driving.Flags.offers(s,s.manifest) if game.Driving.route(s)=="Depot" else []
		if flags:
			var stops := PackedStringArray()
			for call in flags: stops.append(s.TOWNS[call.town])
			hint = "4 to drive    •    Stop for one extra pickup    /    "+" or ".join(stops)+" stamp"
	if game.cream_cart and not game.moving and game.focus==game.Cart.CENTER:
		var needed := PackedStringArray()
		for town in 3:
			if not (s.churn[0] & (1<<town)): needed.append(s.TOWNS[town]+" "+game.Driving.Cream.STOCK[town])
		hint = "Ice cream cart    /    Drive for "+", ".join(needed)+"    •    Batches %d"%s.churn[1]
	instruction.text = hint
	for i in 3:
		actions[i].disabled = game.moving
		var destination = s.manifest[i] if i<2 else -1
		var task = s.TASKS[i]
		if i==1 and destination<0 and s.siding.open(s) and s.level<4: task += "\nShift 2 · Sidings"
		if i==2:
			task = "Tender full" if s.done&4 else "Fill tender"
			actions[i].disabled = game.moving or bool(s.done&4)
		if destination>=0:
			task += "\n%s  +$%d"%[s.TOWNS[destination],s.fare(i,destination)]
		actions[i].text = str(i+1)+"   "+task
	west_button.visible = not game.moving and s.level>=2
	west_button.text = "6   Red Bluff"
	if west_button.visible:
		if game.Bluff.eligible(s): west_button.text += "\nRun west"
		elif s.bluff_street.latest(s.day)>=0: west_button.text += "\nNew letter"
		elif s.bluff_street.invitation(s)>=0: west_button.text += "\nInvitation"
	var can_drive: bool = not game.moving and game.Driving.available(s)
	drive_button.visible = can_drive and s.done==7
	if drive_button.visible: drive_button.text = "3   Drive\n"+game.Driving.route(s)
	actions[2].visible = not drive_button.visible
	actions[3].disabled = game.moving or (s.done!=7 and not can_drive)
	actions[3].text = "On the line" if game.moving else ("4   Depart   +$%d"%s.quote() if s.done==7 else "4   Depart")
	if can_drive and s.done==3:
		actions[3].text = "4   Drive   +$%d\n"%s.quote()+game.Driving.route(s)
		if instruction.text.begins_with("Fill the tender"):
			instruction.text = "4   Drive the train    •    Water included    /    3   Fill tender for automatic service"
	site_button.hide()
	neighbors_button.hide()
	if not game.moving:
		BandTrain.show_offer(self)
		var square: String = game.FountainVisit.offer(s)
		if square and not neighbors_button.visible:
			neighbors_button.text = "6   "+square
			neighbors_button.show()
		var site := first_tag()
		if meet_ben():
			site_button.text = "Shift V    Help Ben"
			site_button.show()
		elif survey_road():
			site_button.text = "Shift V    Plot road"
			site_button.show()
		elif s.mailbag.recent(s)>=0:
			site_button.text = "Shift V    Read mail"
			site_button.show()
		elif site>=0:
			site_button.text = "Shift V    "+("Mark a stake" if site==0 else "Paint the gate")
			site_button.show()
		else:
			var visitor := WireVisit.latest(s)
			if visitor>=0:
				site_button.text = "Shift V    Visit "+s.letters.WRITERS[visitor]
				site_button.show()
			elif offer_water():
				site_button.text = "Shift V    "+("Resume watering" if s.rain.trail else "Split the rainwater")
				site_button.show()
		if game.PaperRound.offered(s):
			actions[3].disabled = false
			actions[3].text = "4   Paper route"
			var shop: int = s.bluff_street.latest(s.day)
			instruction.text = s.bluff_street.OWNERS[shop]+" opened the shop    /    4   Deliver the morning paper by handcar"
			if site_button.visible: instruction.text = s.bluff_street.SHOPS[shop]+" open    /    4   Paper route"
		if game.Works.first_crossing(s):
			actions[3].disabled = false
			actions[3].text = "4   Test the bridge"
			instruction.text = "4   Drive Red Bluff freight    /    Choose 2 at the creek switch to cross your bridge"
	routes_button.visible = not game.moving and branch_jobs.has_choice(s)
	if routes_button.visible:
		actions[3].text = "4   Local   +$%d\n14 seconds"%s.quote()
	actions[4].text = "5   Town"+("   •   Build" if s.ready_to_build() else "")
	if s.celebrated:
		for i in 3:
			if s.fair.can_build(i,s.funds):
				actions[4].text = "5   Town   •   Build"
		if s.fair.ready() and not s.fair.opened:
			actions[4].text = "5   Town   •   Fair"
	if s.fair.opened:
		actions[4].text = "5   Town   •   North Row"
	if not game.moving and game.Works.available(s): actions[4].text = "5   Town   •   Trestle"
	actions[4].disabled = game.moving
	if game.moving and s.tags.aboard>=0:
		actions[1].disabled = false
		actions[1].text = "2   Freight tag\n"+s.TOWNS[s.tags.aboard/3]
	if game.moving and s.introductions.aboard>=0:
		actions[0].disabled = false
		actions[0].text = "1   Shared carriage"
		instruction.text = s.introductions.names(s,s.introductions.aboard)+"    •    1 to join them"
	elif game.moving and s.seats.aboard>=0:
		var i: int = s.seats.aboard
		actions[0].disabled = false
		actions[0].text = ("1   Reunion\n" if s.seats.reunited[i] else "1   Window seat\n")+s.letters.WRITERS[i]
		instruction.text = "Ride with "+s.letters.WRITERS[i]+"    •    1 to sit together    •    F to ride with the engine"
	elif game.moving and s.picnic.aboard>=0:
		var guest: String = s.letters.WRITERS[s.picnic.host(s.picnic.aboard)]
		actions[0].disabled = false
		actions[0].text = "1   Picnic guest\n"+guest
		instruction.text = "Ride with "+guest+"    •    1 to plan the picnic together"

	chapter.sync()

func play_cups():
	cups = preload("res://tin_cups.gd").new()
	cups.start(self)

func work_switch():
	switch_panel = preload("res://creek_switch.gd").new()
	switch_panel.show_switch(self)

func neighbors_train():
	if game.moving or page!="" or not neighbors_button.is_visible_in_tree(): return
	if BandTrain.offer(s) in [BandTrain.CORRAL,BandTrain.ROAD]:
		BandTrain.depart(self,BandTrain.NEIGHBORS)
	else: game.FountainVisit.go(self)

func choose(index: int):
	if game.moving:
		if index==1 and page=="" and s.tags.aboard>=0:
			read_tag(s.tags.aboard)
		elif index==0 and page=="" and s.introductions.aboard>=0:
			seat_return = ""
			show_carriage(s.introductions.aboard)
		elif index==0 and page=="" and s.seats.aboard>=0:
			visit_seat(s.seats.aboard)
		elif index==0 and page=="" and s.picnic.aboard>=0:
			visit_picnic_guest(s.picnic.aboard)
		return
	match index:
		0: open("passengers")
		1: open("freight")
		2,3:
			var invitation := BandTrain.offer(s) if index==3 else -1
			if invitation in [BandTrain.CONDUCT,BandTrain.GUEST]:
				if game.porch_music.unavailable(game): open("bend")
				else: game.bend_stop.conduct(game)
			elif invitation==BandTrain.TOUR:
				open("guest_music")
			elif invitation in [BandTrain.HARMONICA,BandTrain.FLUTE]:
				BandTrain.depart(self,s.exchange.ROUTES[(invitation-BandTrain.HARMONICA)*2+1])
			elif invitation>=0:
				BandTrain.depart(self,invitation)
			elif index==3 and game.PaperRound.offered(s):
				paper_route()
			elif index==3 and game.Works.first_crossing(s):
				preload("res://planner.gd").reserve_plan(self,game.Bluff.suggest(s,1),-1,false)
				game.drive()
			elif index==3 and s.done==3:
				game.drive()
			elif not actions[index].disabled:
				game.act(index)
		4: open("town")

func set_desk_focus(enabled: bool):
	for item in actions+[drive_button,neighbors_button,west_button,routes_button,menu,views,ride_map.platform,ride_map.engine,ride_map.scenic,first_button,map_button,plan_button,books_button,log_button]:
		item.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE

func close():
	if page=="joint_service": chapter.board.joint.clear()
	chapter.target = -1
	chapter.board.guide.town = -1
	chapter.board.guide.route.clear()
	chapter.board.guide.orders.clear()
	tabletop = null
	if chair_music:
		chair_music.stop()
		chair_music = null
	notes.trains.return_key = -1
	map_return = ""
	papers = null
	before_fill.clear()
	night_picks.fill(-1)
	mending = null
	if gazette_score:
		gazette_score.stop()
		gazette_score = null
	if dedication_ticket: dedication_ticket.stop_phrase()
	dedication_ticket = null
	clear_fiddle()
	guide.reading = false
	set_desk_focus(true)
	page = ""
	sewing = null
	glazier = null
	logbook = null
	pass_book = null
	preview_cell = -1
	fare_book = null
	planner = null
	practice = null
	prior_receipt = null
	shade.hide()
	if game.driver:
		game.driver.update_transfer()
		game.driver.show()
	menu.release_focus()
	game.refresh()

func open(which: String,trade_preview := {}):
	game.put_away_box()
	if game.wagon_visit.car:
		game.wagon_visit.clear()
		game.reset_view()
		game.update_view()
		update()
	if which=="market_days" and page!=which: s.council.markets.testing = false
	if page=="joint_service" and which!=page: chapter.board.joint.clear()
	if s.council.dispatcher.banner: s.council.dispatcher.cancel()
	if which!="siding": chapter.target = -1
	tabletop = null
	if which!="pass_trips": shelf_trip = false
	picture_choices.clear()
	post_flip = null
	if which not in ["picture_post","post_album"] or page not in ["picture_post","post_album"]:
		picture_hint = ""
		picture_focus = 0
	if chair_music:
		chair_music.stop()
		chair_music = null
	if game.timetable: game.timetable.stop(game)
	if game.concert_hint: game.stop_calls()
	if which not in ["errands","planner","fair_train"]: notes.trains.return_key = -1
	if game.scenery.theatre and game.scenery.theatre.tune: game.scenery.theatre.stop(game)
	if game.polka: game.polka.stop(game)
	if game.scenery.counter.song: game.scenery.counter.end_song(game)
	if logbook: register_tab = logbook.chosen
	if which=="register" and page not in ["notebook","cab_index","carriage","seat","papers","route_pass","errand_week","shadow_play"]:
		register_tab = 0
	mending = null
	if gazette_score:
		gazette_score.stop()
		gazette_score = null
	if dedication_ticket: dedication_ticket.stop_phrase()
	dedication_ticket = null
	if which not in ["mending","gazette_score","finale","first_lamp","tales","tale_index","postscripts","home_note"] and not (which=="seat" and seat_return=="tales"):
		before_fill.clear()
		night_picks.fill(-1)
	clear_fiddle()
	set_desk_focus(false)
	# Keep the fare preview across ledger visits without retaining freed controls.
	if planner and page=="planner":
		preview_cell = planner.selected
		if which=="compare":
			fare_book = preload("res://fare_book.gd").new(s,preview_cell)
			fare_book.watch_return = planner.watch_return
	var follow_cart: bool = fare_book!=null and fare_book.watch_return
	if which!="compare": fare_book = null
	planner = null
	if which!="practice":
		prior_receipt = null
	if which not in ["practice","practice_receipt","practice_plan"]:
		practice = null
	sewing = null
	glazier = null
	logbook = null
	pass_book = null
	mandolin = null
	visitor_cells.clear()
	sunday_cells.clear()
	var previous := page
	var returning := (which==map_return and which!="") or (previous=="branch_jobs" and which==branch_jobs.origin) or (previous=="job_ticket" and which==branch_jobs.ticket_origin)
	if which=="atlas" and previous in ["mesa_survey","mesa_line","works_plan"]: returning = true
	map_return = previous if previous in MAPS and which not in MAPS else ""
	var directory
	var proof_cells := []
	var board: PassTrips
	var bunting
	var west_focus: Button
	var reader := 0
	var cab_cells := []
	var song_cells := []
	var tale_cells := []
	var tag_cells := []
	if which not in ["papers","local_news","home_edition"]: papers = null
	page = which
	guide.hide()
	var from_tray := previous in ["parcels","parcel_music"] and which in ["parcels","parcel_music"]
	if not from_tray and which not in ["sunday","keepsake","answer","waybill","postcard","souvenir","blend","pitcher","local_news","gazette","clipping","extra","home_edition"]:
		guide.reading = false
	sheet.add_theme_constant_override("separation",8 if page in ["wire","projects","town","gazette","fair","hotel","album","exhibition"] else 11)
	for child in sheet.get_children():
		sheet.remove_child(child)
		child.queue_free()
	shade.show()
	label(sheet,"S O M E W H E R E     S T A T I O N      /      1 8 8 7",13,RED)
	match page:
		"market_rows": s.council.market.page(self)
		"market_plant": s.council.market.planting(self)
		"market_letters": s.council.market.journal(self)
		"iron_works": s.council.iron.page(self)
		"trial_card": s.council.iron.card(self)
		"work_orders": s.council.orders.page(self)
		"evening_carving": preload("res://evening_carving.gd").page(self)
		"evening_preview": chapter.board.evenings.page(self)
		"freight_links": s.council.orders.Links.page(self)
		"cab_school": s.CabSchool.page(self)
		"feeders": s.CabSchool.Feeder.page(self)
		"order_offer": s.council.orders.details(self)
		"order_crews": chapter.board.order_crews.page(self)
		"exchange": s.council.plans.journal(self)
		"clock_study": preload("res://clock_study.gd").new().begin(self,previous)
		"freight_choices": s.council.plans.choices.page(self)
		"relief": preload("res://relief.gd").new().build(self)
		"spare_bay": chapter.bay_page()
		"bay_survey": preload("res://bay_survey.gd").new().begin(self)
		"freight_school": preload("res://freight_school.gd").new().begin(self)
		"spring_survey": preload("res://spring_survey.gd").new().begin(self)
		"road_survey": chapter.Survey.page(self)
		"clock_delivery": chapter.offer.delivery.page(self)
		"freight_offer": chapter.offer.page(self)
		"sister_quote": preload("res://sister_quote.gd").new().page(self)
		"sister_plan": s.council.plans.sisters.page(self)
		"town_plans": s.council.plans.page(self)
		"freight_contract": s.council.plans.contract(self)
		"spring_album": s.council.outings.cards.album_page(self)
		"spring_cards": s.council.outings.cards.page(self)
		"spring_plan": s.council.outings.plan.page(self)
		"excursions": s.council.outings.page(self)
		"winter": s.council.winter.page(self)
		"snow_train": preload("res://snow_train.gd").page(self)
		"builder_roster": preload("res://builder_roster.gd").new().begin(self)
		"express_trials": s.council.winter.trials.page(self)
		"yard_timetable": preload("res://yard_timetable.gd").new().begin(self,trade_preview)
		"winter_post": preload("res://winter_post.gd").new().begin(self)
		"winter_workshop": preload("res://winter_workshop.gd").new().setup_workshop(self)
		"switch_engine": preload("res://switch_engine.gd").new().show_yard(self)
		"midnight_wire": s.council.midnight.page(self)
		"crew_roster": s.council.mail.riders.roster.page(self)
		"post_riders": s.council.mail.riders.page(self)
		"mail_covers": preload("res://mail_covers.gd").page(self)
		"parcel_routes": s.council.mail.parcels.page(self)
		"builders_train": s.council.Builders.page(self)
		"wire_letter": s.council.midnight.letters.page(self)
		"mail_partners": s.council.mail.Partners.page(self)
		"autumn_mail": s.council.mail.page(self)
		"road_cisterns": s.council.water.wells.page(self)
		"fire_drills": s.council.water.fire_page(self)
		"meter_forecast": s.council.water.meter_page(self)
		"water_trains": s.council.water.page(self)
		"supply_plan": chapter.board.planner.supply.page(self)
		"supply_contract": s.council.Contract.page(self)
		"mesa_survey": chapter.board.planner.survey.page(self)
		"mesa_line": game.mesa_line.page(self)
		"peddler": s.council.peddler.page(self)
		"circuit_tour": s.council.peddler.tour_page(self)
		"trade_circuit": s.council.peddler.circuit_page(self)
		"reunion_train": s.council.tour.reunions.page(self)
		"tour_loads": chapter.board.loads.page(self)
		"tour_routes": chapter.board.dispatch_map.page(self)
		"wagon_school": s.council.shift.school.page(self)
		"founders_shift": s.council.shift.page(self)
		"wagon_deck": s.council.shift.deck.page(self)
		"first_work": s.council.first.page(self)
		"mesa_connections": s.council.connections.page(self)
		"mixed_shift": s.council.markets.mixed.page(self)
		"night_register": s.council.markets.Register.page(self)
		"sunday_book": preload("res://sunday_book.gd").page(self)
		"market_story": game.headgate.toys.page(self)
		"keepsakes": game.headgate.cabinet.page(self)
		"valley_hospital": s.council.markets.hospital.page(self)
		"founders_week": s.council.markets.week.page(self)
		"school_pairs": s.council.markets.pals.page(self)
		"school_routes": s.council.markets.comparison.page(self)
		"market_days": s.council.markets.page(self)
		"brigade_coach": s.council.coach.shuttle.page(self,true)
		"garden_shuttle": s.council.coach.shuttle.page(self)
		"lantern_fair": s.council.coach.fair.page(self)
		"works_evenings": s.council.coach.works.page(self)
		"last_coach": s.council.coach.page(self)
		"garden_letters": s.council.ditch.letters(self)
		"transfer_yard": s.council.yard.page(self)
		"night_gates": s.council.ditch.night.page(self)
		"acequia": s.council.ditch.page(self)
		"keeper": s.council.clocks.Keeper.page(self)
		"town_clocks": s.council.clocks.page(self)
		"road_show": s.council.troupe.road.page(self)
		"troupe": s.council.troupe.page(self)
		"platform_letters": s.council.letters.page(self)
		"past_letters": s.council.letters.archive(self)
		"four_trains": chapter.board.guide.contest.page(self)
		"six_starts": chapter.board.guide.starts_page(self)
		"opening_pair": chapter.board.guide.pair.page(self)
		"project_pair": chapter.board.guide.project_pair(self)
		"home_preview": chapter.board.guide.page(self)
		"sister_schedule": preload("res://sister_schedule.gd").new().page(self)
		"works_bids": chapter.board.bids.page(self)
		"market_forecast": chapter.board.planner.freight.page(self)
		"service_plans","tour_plans": chapter.board.planner.services.page(self)
		"brigade_forecast": preload("res://brigade_forecast.gd").new().begin(self)
		"express_forecast": chapter.board.planner.express.page(self)
		"founding_pairs": chapter.board.planner.pairs.page(self)
		"wire_practice": chapter.board.planner.wire.page(self)
		"yard_practice": preload("res://yard_practice.gd").new().setup(self)
		"town_stories": chapter.board.planner.stories.page(self)
		"special_plans": chapter.board.planner.services.specials(self)
		"works_plan": chapter.board.planner.page(self)
		"invitation_plan": chapter.board.planner.invitations.page(self)
		"delivery_plan": chapter.board.planner.deliveries.page(self)
		"joint_service": chapter.board.joint.page(self)
		"return_tickets": s.council.outings.tickets.page(self)
		"town_special","special_forecast": s.council.outings.Special.page(self,page=="special_forecast")
		"spring_coaches": s.council.outings.coaches(self,s.council,false)
		"coach_forecast": chapter.board.planner.coaches(self)
		"school_forecast": chapter.board.planner.schools.page(self)
		"council": chapter.board.page(self)
		"company_store": preload("res://store_counter.gd").new().build(self,previous)
		"works_ledger": chapter.board.ledger(self)
		"spring_sites": preload("res://spring_sites.gd").new().page(self,trade_preview.town,trade_preview.get("builders",false))
		"works_choice": preload("res://works_choice.gd").new().page(self)
		"works_job": chapter.board.job.page(self)
		"siding":
			heading("Freight office    /    Ready track")
			var ready_board := ReadyBoard.new()
			sheet.add_child(ready_board)
			ready_board.build(self)
		"playbill":
			s.players.page(self)
		"reviews":
			s.players.letters(self)
		"review":
			s.players.review(self)
		"line_plan": line_plan.page(self)
		"proof": s.register.proof.page(self,proof_cells)
		"reading_room": s.register.proof.press.copy_61.room.page(self)
		"pepper": s.register.proof.press.copy_61.room.serial(self)
		"post_album":
			var classroom = s.register.proof.press.copy_61.room
			classroom.post.album(self,classroom)
		"picture_post":
			var room = s.register.proof.press.copy_61.room
			room.post.page(self,room)
		"rail_school": s.register.proof.press.copy_61.room.school_page(self)
		"keeps": s.register.proof.press.copy_61.room.keeps_page(self)
		"shelf": s.register.proof.press.copy_61.room.shelf_page(self)
		"bookplate": s.register.proof.press.copy_61.room.read_page(self)
		"copy_61": s.register.proof.press.copy_61.page(self)
		"press_run": s.register.proof.press.page(self,proof_cells)
		"pass_trips":
			board = PassTrips.new()
			board.show_pass(self,pass_target,pass_key)
		"first_rides": FirstRides.new().show_lines(self)
		"first_change": FirstRides.new().compare(self,first_target)
		"departures": branch_jobs.departures(self)
		"branch_jobs":
			branch_jobs.build(self,previous)
		"job_ticket":
			branch_jobs.ticket(self)
		"atlas","atlas_music":
			RailwayMap.new().build(self,page=="atlas_music")
		"cab_index":
			if previous!="notebook":
				cab_return = previous
			cab_cells = cab_index()
		"basket":
			if previous=="notes": reading_index = false
			s.basket.page(self)
		"basket_note":
			s.basket.note(self)
		"relay":
			if previous not in ["notebook","relay"]: reading_index = false
			cab_leaf = s.relay.PAGE
			s.relay.page(self)
		"pips":
			if previous not in ["notebook","basket"]: reading_index = false
			cab_leaf = s.register.WINDFALL
			apple_pips()
		"notebook":
			if previous not in ["notebook","cab_index","pips","relay"]:
				reading_index = false
				var recent: int = s.register.leaves.find(s.day-1)
				cab_leaf = recent if recent>=0 else maxi(0,s.register.opening(s.day))
			cab_notebook()
		"route_pass":
			pass_book = preload("res://route_pass.gd").new()
			pass_book.build(self,previous=="" and guide.at_pass())
		"paper_bills": s.register.theatre.playbills(self)
		"shadow_play": s.register.theatre.page(self)
		"errand_week":
			preload("res://logbook.gd").week(self)
		"register":
			logbook = preload("res://logbook.gd").new()
			logbook.build(self)
		"practice":
			planner = preload("res://planner.gd").new()
			planner.practice = practice
			var cell := 5 if practice.day==1 else -1
			if prior_receipt:
				var pair: Array = prior_receipt.register.entries[0].pair
				cell = pair[0]*3+pair[1]
			planner.build(self,cell)
		"practice_receipt":
			practice_receipt()
		"practice_plan":
			practice_plan()
		"estimate":
			building_estimate()
		"compare":
			fare_book.build(self)
		"planner","tomorrow":
			planner = preload("res://planner.gd").new()
			if page=="tomorrow":
				planner.first = preview_cell
				planner.forecast = s.next_day(preview_cell)
				planner.build(self,s.reminder(1) if s.manifest==[preview_cell/3,preview_cell%3] else -1)
			else:
				planner.return_page = previous if previous in ["rail_growth","shadow_play","paper_bills","sundays","sunday_guest"] else ""
				planner.watch_return = follow_cart
				if previous=="fair_train":
					planner.return_page = invite_return
					planner.watch_return = invite_cart
				planner.build(self,preview_cell)
		"projects":
			directory = projects()
		"passengers","freight":
			booking(int(page=="freight"))
		"rail_growth": rail_growth()
		"town":
			if s.fair.opened:
				north_row()
			elif s.celebrated:
				fair_board()
			else:
				town()
		"library":
			library_board()
		"makers": market_board()
		"stall": stall_board()
		"catalog": market_catalog()
		"craft": craft_card()
		"glassworks":
			glazier = preload("res://glazier.gd").new()
			glazier.build(self,glass_sample)
			glass_sample = -1
		"quilts":
			sewing = preload("res://sewing.gd").new()
			sewing.build(self,quilt_sample)
			quilt_sample = -1
		"lost":
			if previous!="lost": clue_open = false
			lost_desk()
		"receipts":
			receipts()
		"signals":
			signal_board()
		"stars":
			star_club()
		"charts":
			choose_chart()
		"garden":
			garden_board()
		"flower":
			garden_letter()
		"almanac":
			almanac_board()
		"leaf":
			read_leaf()
		"readers":
			readers()
		"wire":
			wire_board()
		"sounder":
			sounder()
		"exhibition":
			exhibition()
		"routes":
			route_book()
		"album":
			album()
		"print":
			show_print()
		"hotel":
			hotel()
		"guest":
			guest_card()
		"souvenir":
			souvenir()
		"workroom":
			workroom()
		"guestbook":
			guestbook()
		"stay":
			var inn = s.hotel
			heading(inn.GUEST[guest_page]+" the "+inn.TRADE[guest_page])
			copy(inn.ARRIVAL[guest_page])
			if inn.stays[guest_page]>0 or inn.rooms[guest_page]==inn.PACKED:
				copy(inn.DEPARTURE[guest_page])
			if inn.stays[guest_page]>0:
				copy(inn.ENTRY[guest_page])
			var ending: int = inn.last_page(guest_page)
			if ending>=0:
				var place: String = s.TOWNS[ending] if ending<3 else "All three towns"
				label(sheet,"One last page    /    "+place,19,GREEN,true)
				copy("“"+inn.LAST_PAGES[guest_page][ending]+"”")
			button(sheet,"Back to the guestbook",open.bind("guestbook"),INK)
		"postmarks":
			cab_cells = mark_album(previous)
		"round_letters":
			s.postmarks.rounds.index(self)
		"round_letter":
			s.postmarks.rounds.page(self)
		"postcard":
			mark_card()
		"mail":
			mail_desk()
		"gazette":
			gazette()
		"clipping":
			clipping()
		"extra":
			extra_edition()
		"pennant":
			var i: int = guide.selected
			var flags = s.fair.flags
			heading(flags.STORIES[i][0])
			label(sheet,"%s    /    Day %d"%[s.fair.GUESTS[i/6][i/3%2],flags.dates[i]],19,RED,true)
			copy(s.TOWNS[i/6]+" coach    •    "+s.TOWNS[i%3]+" freight")
			copy(flags.STORIES[i][1])
			button(sheet,"Back to the pennants    /    Esc",close,INK)
		"fair_train":
			preload("res://fair_train.gd").build(self)
		"bunting":
			bunting = preload("res://bunting.gd").new()
			bunting.setup(self,previous)
		"fair":
			fair_board()
		"tastings":
			tastings()
		"menus":
			s.supper.catalog(self)
		"supper":
			s.supper.page(self,supper_choice)
		"pitcher":
			pitcher()
		"blend":
			var blend: Array = s.cider.BLENDS[tasting_blend]
			heading(blend[0])
			label(sheet,s.TOWNS[tasting_town]+"    /    "+blend_pair(tasting_blend),19,GREEN,true)
			copy(blend[1])
			if guide.reading: button(sheet,"Back to the window" if guide.at_bottles() else "Back to the stall",close,INK)
			else: button(sheet,"Back to "+s.TOWNS[tasting_town],open.bind("pitcher"),INK)
		"orders":
			if previous!="orders":
				cider_pick = -1
				cider_message = ""
			cider_orders()
		"cider_story":
			cider_story()
		"cider":
			cider_book()
		"festival":
			heading("The valley fair")
			copy("The choir starts up just as the evening train pulls in. Mr. Bell misses his cue. He’s reading the Gazette’s account of his own concert.")
			copy("Inés hands you a mug of cider. Around the square, the people whose names filled your ledger are finally here together.")
			copy("Day %d    •    Three towns    •    Six visiting groups"%s.day)
			button(sheet,"Inés’s cider recipes",open.bind("cider"))
			flag_button()
			button(sheet,"Watch the band",view.bind(game.concert))
			var solo: int = s.seats.choices[6]
			if solo<0:
				button(sheet,"Help the soloist    /    Mr. Bell’s window seat",visit_seat.bind(6))
			else:
				copy(["She turns toward the hotel window. Two bars alone, just as on the train. In the glass she can see you listening.",
					"She plays your wrong note on purpose. When she plays the right one, Mr. Bell has to hide his grin behind his horn."][solo])
				button(sheet,"Encore    /    "+["In the Glass","The Wrong Note"][solo]+("    /    Sound is off" if game.muted else ""),view.bind(game.concert.bind(solo)),GREEN).disabled = game.muted
			button(sheet,"Back to the railway",close,RED)
		"note_index":
			if previous!="home_note": notes_from_barrel = previous=="" and guide.at_bundle()
			tag_cells = HomeNote.index_page(self)
		"tag_album":
			if previous not in ["freight_tag","tag_due","porter_round","note_index"]: tag_index = s.tags.first(s)
			tag_cells = s.tags.album(self)
		"sketchbook":
			s.sketchbook.show_book(self)
		"porter_round":
			heading("The porter’s last round")
			for town in 3:
				label(sheet,s.TOWNS[town],18,GREEN,true)
				copy(s.tags.round_story(town))
			button(sheet,"The traveling sketchbook    /    %d of 3"%s.sketchbook.pages.size(),open.bind("sketchbook"),RED)
			button(sheet,"Back to freight tags    /    Esc",open.bind("tag_album"),INK)
		"tag_due":
			var town := tag_index/3
			var next: int = s.stamps[town]
			heading(s.TOWNS[town]+"    /    "+s.CARGO[town][tag_index%3])
			copy("Earn stamp %d to unlock this shipment. The next request is for "%(tag_index%3)+s.PEOPLE[town][next]+" and "+s.CARGO[town][next].to_lower()+".")
			copy(s.charter.needs(s,town))
			button(sheet,"Preview stamp %d    /    "%(next+1)+s.TOWNS[town],preview_route.bind(s.charter.route(s,town)),RED)
			button(sheet,"Back to freight tags    /    Esc",open.bind("tag_album"),INK)
		"pennant_song": game.driver.pennants.read_story(self)
		"home_note":
			note_return = previous
			HomeNote.show_note(self,seat_index if previous=="seat" else tag_index,previous)
		"freight_tag":
			s.tags.page(self,tag_index)
		"waybill":
			waybill()
		"loan_story":
			s.yard.lending.story(self,guide.selected)
		"signal_report":
			s.yard.repairs.report(self,guide.selected)
		"lending":
			if previous!="lending": lending_return = "yard" if previous=="yard" else "notes"
			s.yard.lending.page(self)
		"class_book":
			s.yard.openings.atlas.book(self)
		"class_map":
			if previous=="notes": opening_return = "notes"
			s.yard.openings.atlas.page(self)
		"openings":
			if previous not in ["openings","class_map"]: opening_return = previous if previous in ["yard",""] else "notes"
			s.yard.openings.page(self)
		"repairs":
			repair_return = "yard" if previous=="yard" else "notes"
			s.yard.repairs.page(self)
		"yard":
			switching_board()
		"requests":
			s.spares.request_board(self)
		"home_edition":
			papers.front(self)
		"papers":
			papers.build(self)
		"local_news":
			s.spares.paper(self)
		"spares":
			s.spares.build(self)
		"scales":
			scale_board()
		"passenger_book","pairs":
			reader = preload("res://passenger_book.gd").build(self,page=="pairs")
			if previous in ["seat","carriage"]: reader = seat_index
		"carriage":
			preload("res://carriage.gd").new().build(self)
		"sunday":
			s.keepsakes.sunday(self)
		"keepsake":
			s.keepsakes.build(self,seat_index)
		"seat":
			window_seat()
		"answer":
			answer()
		"letters":
			letters()
		"favorites":
			favorites()
		"views":
			sheet.add_theme_constant_override("separation",2)
			heading("Around the railway")
			copy("Press H for keyboard framing    •    Arrows, Shift-arrows, + or −")
			var top := HBoxContainer.new()
			sheet.add_child(top)
			button(top,"Whole railway    /    Home",view.bind(game.whole_line),RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(top,"Favorite views    /    7–9",open.bind("favorites")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if game.cream_cart and not game.moving:
				button(top,"Ice cream cart",view.bind(game.cart_view))
			if game.wildflowers and not game.moving:
				button(top,"Wildflowers",view.bind(game.flower_view))
			var cards := HBoxContainer.new()
			sheet.add_child(cards)
			button(cards,"Valley postcard    /    S",view.bind(game.postcard_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(cards,"Ticket counter    /    Shift P",view.bind(game.counter_view)).disabled = game.moving
			var depot := HBoxContainer.new()
			sheet.add_child(depot)
			button(depot,"Depot    /    D    •    Ticket office"+(" and pins" if s.letters.count() else ""),view.bind(game.depot_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var detail := "Station clock"
			if game.focus==game.scenery.platform.FACE: detail = "Stationmaster"
			elif not game.moving and game.focus==game.KEEPER_FOCUS: detail = "Baggage cart"
			button(depot,detail+"    /    C",view.bind(game.clock_view))
			var details := HBoxContainer.new()
			sheet.add_child(details)
			button(details,"Water crane    /    W",view.bind(game.water_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(details,"Tender    /    Shift W",view.bind(game.tender_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(details,"Oil lamp    /    Shift D",view.bind(game.sorting_view))
			var boarding := HBoxContainer.new()
			sheet.add_child(boarding)
			var platform_button := button(boarding,"Boarding platform    /    P",view.bind(game.platform_view))
			platform_button.disabled = game.moving
			platform_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var coach_title: String = ["Coach windows","Front windows","Rear windows"][((game.coach_shot+1)%3)]
			button(boarding,coach_title+"    /    Shift F",view.bind(game.coach_view))
			if game.sister_board and not game.moving:
				button(boarding,"♥    Coach nameboard",view.bind(game.sister_view))
			button(boarding,"Platform lantern    /    Shift C",view.bind(game.wick_view))
			var crew_row := HBoxContainer.new()
			sheet.add_child(crew_row)
			if game.follow:
				var closeup := "Driving wheels" if game.pilot_mode else "No. 7 close-up"
				button(crew_row,("Engine crew" if game.running_gear else closeup)+"    /    N",view.bind(game.cycle_engine)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button(crew_row,("Engineer" if game.fireman_view else "Fireman")+"    /    Shift+N",view.bind(game.switch_crew))
			else:
				button(crew_row,"Ride with the engine    /    F",view.bind(game.engine_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var next_view := "Domes"
			if game.valve_mode: next_view = "Stack"
			elif game.stack_mode: next_view = "Bell"
			elif game.dome_mode and not game.bell_mode: next_view = "Whistle"
			button(crew_row,next_view+"    /    Shift 7",view.bind(game.cycle_domes))
			if game.lamp_mode and not game.link_mode:
				button(crew_row,"Pilot beam",view.bind(game.headlamp_view.bind(true)))
			else:
				button(crew_row,"Headlamp",view.bind(game.headlamp_view))
			var creek := HBoxContainer.new()
			sheet.add_child(creek)
			button(creek,"Creek trestle    /    B",view.bind(game.cycle_bridge)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(creek,"Rail joint    /    Shift 8",view.bind(game.joint_view))
			if game.bend_stop:
				if game.moving: button(creek,"Silver Bend",view.bind(game.bend_view))
				else: button(creek,"Silver Bend    /    Shift B",open.bind("bend"))
			var east := HBoxContainer.new()
			sheet.add_child(east)
			button(east,"East tunnel    /    E",view.bind(game.tunnel_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if game.cottonwood:
				button(east,"Cottonwood",view.bind(game.cottonwood_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if not game.moving: button(east,"East line    /    Shift E",open.bind("east"))
			var lane := HBoxContainer.new()
			sheet.add_child(lane)
			button(lane,"Main Street    /    T",view.bind(game.cycle_street)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var letters: bool = not game.town.visible and not s.spares.replies.is_empty() and game.focus!=game.Replies.FOCUS
			button(lane,"Pinned replies    /    Shift T" if letters else "Goods entrance    /    Shift T",view.bind(game.cycle_goods)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if s.fair.opened:
				button(sheet,"North Row",view.bind(game.row_view))
			var dusk := HBoxContainer.new()
			sheet.add_child(dusk)
			button(dusk,"Daylight    /    L" if game.sunset else "Dusk    /    L",view.bind(game.toggle_dusk)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(dusk,"Town tunes",open.bind("town_tunes")).disabled = game.moving
			button(dusk,"Last Light    /    Shift L",open.bind("last_light")).disabled = game.moving
			button(sheet,"Back",close,INK)
		"guest_music":
			s.exchange.page(self)
		"guest_ticket":
			s.exchange.story(self,guest_leg)
		"table_track":
			tabletop = preload("res://pia_model.gd").new()
			tabletop.build(self,table_stage)
		"window_trains":
			if previous!="window_trains":
				s.birds.pia.coach = -1
				s.birds.pia.missed = false
			s.birds.pia.page(self)
		"bird_case": s.birds.case_page(self)
		"bird_notes": s.birds.notes_page(self)
		"birds":
			if previous!="birds": s.birds.picked = -1
			s.birds.page(self)
		"bend":
			game.bend_stop.timetable(self)
		"chair_music":
			chair_music = preload("res://chair_music.gd").new()
			chair_music.build(self)
		"joinery": s.packing.chair.page(self)
		"sundays": s.sundays.page(self,visitor_cells)
		"sunday_guest": s.sundays.guest(self)
		"sandwich": s.packing.book.page(self)
		"casks":
			s.packing.casks.page(self)
		"packing_story":
			s.packing.story(self)
		"packing":
			s.packing.page(self)
		"field_note":
			s.orchard.field_note(self)
		"crossing":
			s.orchard.crossing(self)
		"orchard":
			s.orchard.page(self)
		"apple":
			s.orchard.story(self)
		"little":
			s.little.page(self)
		"school_book":
			s.little.requests.page(self)
		"school_note":
			s.little.requests.note(self,school_guest)
		"clockwork":
			s.little.chapter(self,box_part)
		"hill_post": s.mailbag.post.page(self)
		"arroyo_letters": s.mailbag.post.letters.page(self)
		"penny": s.mailbag.post.songbook(self)
		"canyon_bag":
			s.mailbag.page(self)
		"trade_order":
			s.mailbag.orders.page(self,canyon_slot)
		"canyon_letter":
			s.mailbag.chapter(self,canyon_slot)
		"flyer": s.seeds.page(self)
		"lamp_gardens": s.seeds.street_page(self)
		"seed_letters": s.seeds.letters(self)
		"harvest": s.seeds.score().page(self)
		"canyon":
			game.Through.mail_page(self)
		"limited_music":
			game.Through.music_page(self)
		"limited":
			game.Through.page(self)
		"reel": s.seeds.reel.page(self)
		"school_music":
			game.porch_music.school_page(self)
		"east":
			heading("The Schoolhouse Run")
			var request: Dictionary = game.East.invitation(s)
			if not game.east:
				copy("The local serves Cottonwood until the corral and schoolhouse are built. The second stamp opens the track across the creek.")
				copy(s.charter.story(s,1))
			else:
				if game.flats:
					copy("Run straight to the school or stop for water at Cider Flats first. Both routes pay the same fare.")
				else:
					copy("Two creek crossings and a stop by the school. Listen for the flute on the way out and the hammered strings over the water.")
				if s.album.selected>=0: copy("Use the local for your timed photograph.")
				elif not game.East.eligible(s): copy("Book passengers or freight for Cottonwood, fill the other car and top up the tender.")
				else:
					var hint := "" if game.flats else " The local pays the same fare."
					if game.flats and not game.porch_music.unavailable(game):
						hint = "\nMusic via Cider Flats    /    "+game.flats.TITLES[game.flats.score(s.manifest)]
					copy("The "+("boxcar" if s.manifest[1]==1 else "coach")+" will stop at the platform."+hint)
				var visitor: int = s.little.requests.pending(s)
				if visitor>=0: copy(s.little.requests.GUESTS[visitor]+" will play along with the Little Limited.")
				var run := HBoxContainer.new()
				sheet.add_child(run)
				var direct = button(run,"Run east    •    26½ seconds"+("    +$%d"%s.quote() if s.done==7 else ""),game.run_east,RED)
				direct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				direct.disabled = not game.East.eligible(s)
				button(run,"Listen to the class",open.bind("school_music"))
				if not game.moving:
					button(run,"Sew shades",game.SewingClass.open.bind(game))
			if request:
				var title: String = "Note from "+request.sender+"    /    "+game.East.PROJECTS[s.stamps[1]]
				button(sheet,title,branch_jobs.choose.bind(self,request),GREEN)
			elif not game.east:
				copy("Use the local for your timed photograph." if s.album.selected>=0 else "Finish today’s train first. Cottonwood will keep your place.")
			if s.stamps[1]==3:
				var fruit := PackedStringArray()
				for tree in s.orchard.picking(s): fruit.append(s.orchard.FRUIT[tree])
				if s.basket.ready(s): copy("Keeper’s basket    /    Bring "+s.orchard.FRUIT[s.basket.request])
				if fruit.size(): copy("This train picks "+ " and ".join(fruit)+".")
				var books := HBoxContainer.new()
				sheet.add_child(books)
				button(books,"Orchard songbook    /    %d of 6"%s.orchard.count(),open.bind("orchard")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if game.flats:
					button(books,"Packing house    /    %d of 3"%s.packing.dates.size(),open.bind("packing"))
				else:
					button(books,"Cider Flats bridge",open.bind("crossing"))
				if s.orchard.count()==6:
					button(sheet,"Run with your harvest tune",game.run_east.bind(true),RED).disabled = not game.East.eligible(s) or game.porch_music.unavailable(game)
					if game.flats:
						var bar := HBoxContainer.new()
						sheet.add_child(bar)
						var ride = button(bar,"Via Cider Flats    •    %.1f seconds"%game.flats.duration,game.run_east.bind(false,true),RED)
						ride.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						ride.disabled = not game.East.eligible(s)
						button(bar,"Visit the water stop",view.bind(game.flats_view))
			var routes := HBoxContainer.new()
			sheet.add_child(routes)
			if game.cottonwood: button(routes,"Visit Cottonwood",view.bind(game.cottonwood_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if game.bluff and game.east: button(routes,"Valley Limited",open.bind("limited")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if s.celebrated and game.bend_stop: button(routes,"Orchard Flyer",open.bind("flyer")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(sheet,"Back",close,INK)
		"town_tunes":
			game.porch_music.towns.page(self)
		"last_light":
			game.porch_music.light.page(self)
		"parcel_music":
			game.porch_music.song_page(self)
		"parcel_reply":
			var sender := guide.selected%5
			var destination := 1+guide.selected/5
			heading("From "+s.TOWNS[destination])
			label(sheet,"%s for %s    •    Day %d"%[s.parcels.GOODS[sender],s.bluff_street.OWNERS[sender],s.parcels.stamp(sender,destination)],18,GREEN,true)
			copy(s.parcels.LETTERS[sender][destination-1])
			copy("The first town each shop supplies keeps a gift. "+s.parcels.supper(s))
			var place := destination if sender in s.parcels.gifts(s.parcels.ledger,destination) else 3-destination
			button(sheet,"Visit the "+s.TOWNS[place]+" table",view.bind(game.bluff_table_view.bind(place)),RED)
			button(sheet,"Back to the sorting tray    /    Esc",close,INK)
		"parcels":
			s.parcels.page(self)
		"halt":
			s.juniper.page(self)
		"badge": s.juniper.badge_page(self)
		"calls","call_book": s.juniper.calls.page(self,previous)
		"tags","tag_book": s.juniper.torn.page(self,previous)
		"halt_note":
			s.juniper.note(self)
		"pipes":
			s.bluff_street.pipes.page(self)
		"pipe_letter":
			s.bluff_street.pipes.letter(self)
		"bluff_book":
			s.bluff_street.book(self)
		"bluff_letter":
			s.bluff_street.note(self,bluff_shop)
		"west":
			heading("The Red Bluff line")
			copy("Marta’s survey crew found a way across the creek. The general store sends goods over the new trestles. The local train still takes the old curve.")
			if s.parcels.total()==10:
				copy("Book a Red Bluff fare for the dock. For Juniper Halt, book both fares to Cottonwood or Silver Bend in any combination.")
			elif s.level<3:
				copy("Book Red Bluff freight. The Copper Hotel will open the line to passenger bookings too.")
			else:
				copy("Book Red Bluff passengers or freight, then fill the tender. Both trains earn the same fares.")
			var street = s.bluff_street
			var offer: int = street.invitation(s)
			var last: int = street.latest(s.day)
			if game.Bluff.eligible(s):
				button(sheet,"Run west    /    26½ seconds    •    +$%d"%s.quote(),game.run_west,RED)
			elif offer>=0:
				west_focus = button(sheet,"Invitation from %s    /    %s"%[street.OWNERS[offer],street.SHOPS[offer]],street.invite.bind(self,offer),RED)
			elif s.album.selected>=0:
				copy("The photographer needs the local route for this plate.")
			elif s.done!=7:
				copy("Finish booking the train to depart.")
			if last>=0:
				var letter := button(sheet,"Read %s’s letter    /    %s"%[street.OWNERS[last],street.SHOPS[last]],street.read.bind(self,last))
				if not game.Bluff.eligible(s) and previous!="job_ticket": west_focus = letter
			var shop: int = s.bluff_street.pending(s)
			var shop_detail: String = "Open the "+s.bluff_street.SHOPS[shop].to_lower() if shop>=0 else "%d of 5 open"%s.bluff_street.count()
			button(sheet,"Bluff Street    /    "+shop_detail,open.bind("bluff_book"))
			if s.bluff_street.count()==5 or s.parcels.total(): button(sheet,s.parcels.caption(s),open.bind("parcels"),RED)
			if s.parcels.total()==10:
				var progress: String = "Picnic   %d of 4"%s.juniper.party() if s.juniper.count()==4 else "%d of 4"%s.juniper.count()
				if s.juniper.party()==4: progress = "Print   %d of 4"%s.juniper.signatures()
				if s.juniper.badge: progress = "Badge   %d of 4"%s.juniper.pieces()
				if s.juniper.pieces()==4: progress = "Torn tags   %d of 4"%s.juniper.torn.total()
				if s.juniper.torn.total()==4: progress = "The last call   %d of 4"%s.juniper.calls.days.size()
				button(sheet,"Juniper Halt    /    "+progress,open.bind("halt"),RED)
			var switches := HBoxContainer.new()
			sheet.add_child(switches)
			button(switches,"Work the creek switch",work_switch).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if s.stamps[2]: button(switches,"Canyon Mail",open.bind("canyon")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if game.east: button(switches,"Valley Limited",open.bind("limited")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var destinations := HBoxContainer.new()
			sheet.add_child(destinations)
			button(destinations,"Visit Red Bluff",view.bind(game.west_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(destinations,"Ortega home",view.bind(game.ortega_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if s.seats.available(s,1):
				if s.seats.choices[1]<0:
					button(destinations,"Sit with Elena",visit_seat.bind(1),RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				else:
					button(destinations,"See Elena’s tile",view.bind(game.ortega_tile_view),RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if s.tags.available(s,1) and s.tags.choices[1]<0:
				button(destinations,"Tin scraps",read_tag.bind(1),RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(destinations,"See the whole railway",view.bind(game.whole_line)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(sheet,"Back to the local train",close,INK)
		"options":
			heading("Settings")
			copy("Auto matches 3D scale to graphics quality. Lower it for smoother trains while keeping the lettering sharp.")
			mode_button = button(sheet,"",game.display.toggle.bind(game))
			window_button = button(sheet,"",game.display.cycle_size.bind(game))
			scale_button = button(sheet,"",game.display.cycle_scale.bind(game))
			var graphics := HBoxContainer.new()
			graphics.add_theme_constant_override("separation",8)
			sheet.add_child(graphics)
			button(graphics,"Graphics    /    "+["Eco","Balanced","Ultra"][game.quality],settings.bind(5)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			filter_button = button(graphics,"",game.display.cycle_filter.bind(game))
			filter_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			filter_button.tooltip_text = "SMAA smooths edges with less memory than MSAA. FXAA softens the picture. Auto follows Graphics."
			game.display.refresh(self)
			button(sheet,"Sound    /    "+("Off" if game.muted else "On"),settings.bind(6))
			button(sheet,"Ambience    /    "+game.ambience.LEVELS[game.ambience.level],settings.bind(7))
			button(sheet,"Station music    /    "+game.porch_music.LEVELS[game.porch_music.level],settings.bind(8))
			button(sheet,"Back",leave_settings,INK)
		"welcome":
			heading("Your first departure")
			copy("You’re the new stationmaster. Bring the three towns together and light Main Street for the dedication.")
			copy("1    Book passengers and freight. Match towns for a stamp or bring the missing half on a later train.")
			copy("2    Choose Drive after booking both cars. Brake when the diamond reaches gold, or let the crew drive.")
			copy("3    Build in Town. Earn three stamps per town and stop in each town once to collect its lamp." if s.town_lamps else "3    Open Town to spend your earnings. Collect three stamps from each town to light Main Street.")
			if cover.visible:
				button(sheet,"Back",cover.return_to_cover,RED)
			else:
				button(sheet,"Open the station",close,RED)
			button(sheet,"Practice two trains",start_practice)
		"duets":
			if previous!="mandolin": song_slot = Songbook.first_duet(s.picnic)
			song_cells = Songbook.build(self)
		"songbook":
			if previous in ["","planner"]: picnic_return = previous
			if previous not in ["mandolin","duets"]:
				song_slot = 0
				for slot in 18:
					if Songbook.status(s,slot)=="Learn":
						song_slot = slot
						break
			song_cells = Songbook.build(self)
		"mandolin":
			mandolin = preload("res://mandolin.gd").new()
			mandolin.build(self,previous in ["songbook","duets"],previous=="duets")
		"picnic_guest":
			picnic_guest()
		"tickets":
			ticket_album()
		"picnic":
			if previous not in ["picnic","picnic_guest","special","tickets","songbook"]:
				picnic_return = previous
			picnic_page()
		"specials":
			if previous not in ["special","picnic"]:
				special_return = previous
				special_focus = seat_index%3 if previous=="carriage" else 0
			specials()
		"tile":
			counter_tile()
		"postscripts":
			s.charter.tales.build_postscripts(self,tale_index)
		"tale_index":
			if previous=="finale": tale_index = s.charter.tales.match_ticket(night_picks,tale_index)
			tale_cells = s.charter.tales.build_index(self)
		"mending":
			mending = preload("res://tile_mending.gd").new()
			mending.build(self)
		"gazette_score":
			gazette_score = preload("res://gazette_score.gd").new()
			gazette_score.build(self)
		"tales":
			s.charter.tales.build(self,tale_index)
		"first_lamp":
			lamp_invitations()
		"finale":
			heading("The first night train")
			dedication_ticket = preload("res://dedication.gd").new()
			dedication_ticket.setup(self)
			sheet.add_child(dedication_ticket)
			if s.charter.tiles==511:
				sheet.add_theme_constant_override("separation",5)
				copy("Nine tiles, nine volunteers. Today the window seat is yours.")
			elif s.charter.tiles:
				copy("The potter has set %d of 9 tiles beneath the ticket window. Invite another guest to light the first lamp."%s.charter.tile_count())
			else:
				dedication_ticket.playbill = copy("")
			var ride := HBoxContainer.new()
			sheet.add_child(ride)
			dedication_ticket.ride = button(ride,"",game.night_train,RED)
			dedication_ticket.ride.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dedication_ticket.program()
			tale_button = button(ride,s.charter.tales.cover(night_picks),browse_tales)
			tale_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(ride,"Index    /    I",open.bind("tale_index"),INK)
			if s.seats.choices.count(-1)<9:
				var name_text: String = "Stationmaster" if s.charter.lamp_guest<0 else s.letters.WRITERS[s.charter.lamp_guest]
				button(sheet,"Light the first lamp    /    "+name_text,open.bind("first_lamp"))
			if s.charter.tiles==511:
				button(sheet,"The stationmaster’s day off    /    16 seconds",game.night_train.bind(s.charter.DAY_OFF))
			if s.celebrated and s.charter.tiles:
				button(sheet,"Visit the ticket counter    /    %d of 9 tiles"%s.charter.tile_count(),view.bind(game.tile_view))
			if s.introductions.dates.count(0)<9:
				button(sheet,"Valley specials",open.bind("specials"))
			button(sheet,"Back to letters" if s.celebrated else "Keep running    /    Chapter II    •    Valley council & fair",leave_dedication)
		"restart":
			heading("Start a new railway?")
			copy("This replaces your active station. A copy of your current save will be kept in station.previous.cfg.")
			button(sheet,"Start over",game.restart,RED)
			button(sheet,"Back",open.bind("menu"))
		"errand_pick":
			notes.trains.picker(self)
		"errands":
			notes.trains.build(self,previous)
		"line_stories": notes.stories.build(self,previous)
		"notes":
			notes.build(self,previous)
		"menu":
			heading("Station ledger")
			copy("Drag to orbit, Shift-drag to pan, scroll or pinch to zoom. Home resets the view. D shows the depot, F follows the train, Shift F cycles coach windows, P shows boarding, T cycles Main Street and the porches, L toggles dusk, X sounds the whistle, M toggles sound and H hides the controls.")
			button(sheet,"Resume",close,RED)
			if not game.moving:
				button(sheet,"Station notes",open.bind("notes"))
			button(sheet,"How to play",open.bind("welcome"))
			button(sheet,"Settings",open.bind("options"))
			button(sheet,"New railway",open.bind("restart"))
			button(sheet,"Save and quit",game.exit_game)
	# Keep keyboard navigation inside the open sheet. Default to Back on restart.
	var choices := []
	for item in sheet.get_children():
		if page=="line_stories" and item is HBoxContainer: choices.append(item.get_child(0))
		if item is RailwayMap or item is DepartureMap or item is BookingPreview or item is ReadyBoard: choices.append_array(item.links)
		if page in ["delivery_plan","order_offer","order_crews","tour_loads","yard_practice","four_trains","clock_delivery","freight_offer","wire_letter","company_store","school_routes","school_forecast","wagon_deck","supply_plan","crew_roster","mesa_connections","mixed_shift","night_register","valley_hospital","founders_week","sunday_book","market_story","founding_pairs","brigade_forecast","express_forecast","keepsakes","first_work","lantern_fair","last_coach","market_days","yard_timetable","winter_post","winter_workshop","switch_engine","market_forecast","service_plans","special_plans","tour_plans","transfer_yard","garden_letters","acequia","joint_service","spring_coaches","coach_forecast","midnight_wire","autumn_mail","meter_forecast","water_trains","wire_practice","works_plan","works_bids","excursions","work_orders","winter","works_ledger","spring_album","spring_cards","spring_plan","six_starts","home_preview","market_rows","road_show","iron_works"] and (item is GridContainer or item is HBoxContainer):
			for cell in item.get_children():
				if cell is Button and not cell.disabled: choices.append(cell)
				if page=="four_trains" and cell is VBoxContainer and cell.get_child(-1) is Button:
					choices.append(cell.get_child(-1))
				if page=="school_forecast" and cell is HBoxContainer:
					for offer in cell.get_children():
						if offer is Button: choices.append(offer)
		if page in ["gazette_score","works_job"] and item is GridContainer: choices.append_array(item.get_children())
		if page in ["town_clocks","council","works_job","mending","gazette_score","town","press_run","table_track","window_trains","birds","bird_case","notes","line_plan","chair_music","sandwich","casks","bunting","halt","paper_bills","shadow_play","errand_week","errands","class_book","class_map","openings","route_pass","departures","basket","options","penny","hill_post","arroyo_letters","packing","crossing","field_note","school_music","bluff_letter","flyer","canyon","canyon_letter","canyon_bag","review","branch_jobs","atlas","atlas_music","school_note","east","bend","guest_music","answer","papers","home_edition","spares","compare","finale","tales","tale_index","postscripts","west","views","town_tunes","scales","yard","picnic","mandolin","planner","tomorrow","carriage","notebook"] and item is HBoxContainer:
			choices.append_array(item.get_children().filter(func(child): return child is Button and not child.disabled))
		if item is Button and not item.disabled:
			choices.append(item)
	for i in choices.size():
		var item: Button = choices[i]
		item.focus_previous = item.get_path_to(choices[i-1])
		item.focus_next = item.get_path_to(choices[(i+1)%choices.size()])
		item.focus_neighbor_top = item.focus_previous
		item.focus_neighbor_bottom = item.focus_next
	if page in ["clock_delivery","freight_offer"]:
		# Godot offers Return to the focused control before _unhandled_input.
		# Keep the visible departure action focused after changing routes.
		for item in choices:
			if item.text.begins_with("Return    "):
				item.grab_focus()
				return
	if sheet.get_child(-1) is BookingPreview: sheet.get_child(-1).link_rows()
	if page in MAPS:
		for i in choices.size():
			choices[i].focus_entered.connect(func(): map_focus = i)
		choices[mini(map_focus,choices.size()-1) if returning else 0].grab_focus()
		return
	if page=="wagon_deck":
		var board_view = sheet.get_node("WagonBoard")
		choices[0].focus_previous = choices[0].get_path_to(board_view)
		choices[-1].focus_next = choices[-1].get_path_to(board_view)
		board_view.focus_next = board_view.get_path_to(choices[0])
		board_view.focus_previous = board_view.get_path_to(choices[-1])
		board_view.grab_focus()
	elif page in ["mesa_connections","mixed_shift","night_register","sunday_book","valley_hospital","founders_week","market_days","council"] and sheet.find_child("NextChapter",true,false):
		sheet.find_child("NextChapter",true,false).grab_focus()
	elif page=="first_work" and sheet.find_child("FirstDeparture",true,false):
		sheet.find_child("FirstDeparture",true,false).grab_focus()
	elif page=="market_days" and sheet.find_child("MarketHint",true,false):
		sheet.find_child("MarketHint",true,false).grab_focus()
	elif page=="spring_album":
		sheet.find_child("AlbumTab",true,false).grab_focus()
	elif page=="spring_cards" and sheet.find_child("CardsBack",true,false):
		sheet.find_child("CardsBack",true,false).grab_focus()
	elif page=="spring_plan" and sheet.find_child("SpringFocus",true,false):
		sheet.find_child("SpringFocus",true,false).grab_focus()
	elif page=="lantern_fair" and sheet.find_child("FairHint",true,false):
		sheet.find_child("FairHint",true,false).grab_focus()
	elif page=="last_coach" and sheet.find_child("CoachHint",true,false):
		sheet.find_child("CoachHint",true,false).grab_focus()
	elif page=="autumn_mail" and s.council.mail.hint>=0 and s.council.mail.job>=0:
		sheet.find_child("MailHint",true,false).grab_focus()
	elif page=="acequia" and s.council.ditch.job>=0 and s.council.ditch.source>=0:
		sheet.find_child("TransferFocus",true,false).grab_focus()
	elif page=="water_trains" and s.council.water.source>=0:
		sheet.find_child("TransferFocus",true,false).grab_focus()
	elif page=="line_stories":
		notes.stories.focus(self,choices)
	elif bunting:
		bunting.focus(choices)
	elif previous=="bunting" and page in ["town","fair","festival"]:
		for choice in choices:
			if choice.text.begins_with("Fair bunting"): choice.grab_focus()
	elif west_focus:
		west_focus.grab_focus()
	elif previous=="line_plan" and sheet.get_child(-1) is BookingPreview:
		sheet.get_child(-1).picks[line_plan.row_index].grab_focus()
	elif page=="council" and sheet.find_child("HomeDeparture",true,false):
		sheet.find_child("HomeDeparture",true,false).grab_focus()
	elif page=="council" and previous=="home_preview" and s.council.home<0 and chapter.board.guide.town>=0:
		choices[chapter.board.guide.town].grab_focus()
	elif page=="reading_room":
		var room = s.register.proof.press.copy_61.room
		choices[room.host if choices.size()==4 and room.host>=0 else 0].grab_focus()
	elif page=="copy_61":
		var circuit = s.register.proof.press.copy_61
		choices[circuit.route if choices.size()==7 and circuit.route>=0 else 0].grab_focus()
	elif page=="press_run":
		var press = s.register.proof.press
		if not proof_cells: choices[0].grab_focus()
		elif press.solved:
			var train = proof_cells[press.selected]
			train.focus_next = train.get_path_to(choices[0])
			train.focus_neighbor_bottom = train.focus_next
			choices[0].focus_previous = choices[0].get_path_to(train)
			choices[0].focus_neighbor_top = choices[0].focus_previous
			train.grab_focus()
		else:
			focus_grid(proof_cells,choices)
			proof_cells[press.selected].grab_focus()
	elif page=="proof":
		focus_grid(proof_cells,choices)
		proof_cells[s.register.proof.selected].grab_focus()
	elif page=="pass_trips":
		if board.buttons.has(pass_target):
			board.buttons[pass_target].grab_focus()
			board.action.grab_focus()
		else: choices[0].grab_focus()
	elif page=="line_plan":
		var tabs := choices.size()-2
		for i in tabs:
			var choice: Button = choices[i]
			choice.focus_neighbor_left = choice.get_path_to(choices[posmod(i-1,tabs)])
			choice.focus_neighbor_right = choice.get_path_to(choices[(i+1)%tabs])
			choice.focus_neighbor_bottom = choice.get_path_to(line_plan.entry_action)
			if choice.text.begins_with(str(1+line_plan.town)):
				line_plan.entry_action.focus_neighbor_top = line_plan.entry_action.get_path_to(choice)
				choice.grab_focus()
	elif page=="table_track": tabletop.run.grab_focus()
	elif page=="window_trains":
		choices[4 if s.birds.pia.days.size()==4 else maxi(0,s.birds.pia.coach)].grab_focus()
	elif page=="bird_case":
		choices[0 if s.birds.packed() else s.birds.pin].grab_focus()
	elif page=="birds":
		var target: Button = choices[0]
		for b in choices:
			if b.text.begins_with("Ride    ") or b.text.begins_with("Fill tender") or "Hang the birds" in b.text or b.text.begins_with(str(1+s.birds.picked)+"    "): target = b
		target.grab_focus()
	elif page=="sundays":
		focus_grid(visitor_cells,choices)
		visitor_cells[s.sundays.invited if s.sundays.invited>=0 else s.sundays.selected].grab_focus()
	elif page=="sandwich" and s.packing.book.dates.size()<3:
		choices[3 if s.packing.book.solved() and s.album.selected<0 and s.district.pledge<0 else s.packing.book.focus].grab_focus()
	elif page=="casks" and s.packing.casks.dates.size()<3:
		if previous!="casks": cask_focus = 0
		choices[5 if s.packing.casks.balanced() and s.album.selected<0 and s.district.pledge<0 else cask_focus].grab_focus()
	elif page=="branch_jobs":
		choices[branch_jobs.focus].grab_focus()
	elif page=="job_ticket" and s.done==7 and s.manifest==[branch_jobs.selected.key/3,branch_jobs.selected.key%3]:
		choices[-1].grab_focus()
	elif page in ["tag_album","note_index"]:
		focus_grid(tag_cells,choices)
		if previous=="porter_round": choices[0].grab_focus()
		elif previous=="note_index": choices[int(s.tags.finished(s))].grab_focus()
		else: tag_cells[tag_index%3*3+tag_index/3].grab_focus()
	elif page=="tale_index":
		s.charter.tales.focus_index(tale_cells,choices,tale_index)
	elif page=="postscripts":
		var tales = s.charter.tales
		var row: int = tales.issues(tales.TALES[tale_index][2]).find(tale_index)
		var writer: int = tales.TALES[tale_index][2]
		var parcel: bool = s.charter.can_mend(s,writer) or (s.celebrated and not tales.postscript(s,writer).is_empty())
		choices[0 if parcel and previous in ["mending","tales"] else row+int(parcel)].grab_focus()
	elif page=="round_letters":
		choices[round_page if previous=="round_letter" else maxi(0,s.postmarks.rounds.active)].grab_focus()
	elif page=="postmarks":
		focus_grid(cab_cells,choices)
		cab_cells[postmark].grab_focus()
	elif page in ["songbook","duets"]:
		Songbook.focus(song_cells,choices,song_slot)
	elif page=="picnic" and previous=="songbook":
		song_button.grab_focus()
	elif page=="cab_index":
		focus_grid(cab_cells,choices)
		var suggested: int = s.register.suggestion(s)
		cab_cells[cab_leaf if previous=="notebook" else maxi(0,suggested)].grab_focus()
	elif sewing and not sewing.cells.is_empty():
		focus_grid(sewing.cells,choices)
	elif glazier and not glazier.cells.is_empty():
		focus_grid(glazier.cells,choices)
	elif previous=="home_note" and page in ["seat","freight_tag"]:
		choices[-2].grab_focus()
	elif page=="seat" and game.moving and s.seats.choices[seat_index]>=0:
		choices[-1].grab_focus()
	elif page in ["answer","waybill"] and previous=="freight_tag":
		for choice in choices:
			if choice.text.begins_with("Freight tag"): choice.grab_focus()
	elif page=="class_book":
		choices[class_leaf].grab_focus()
	elif page=="class_map" and previous=="class_book":
		choices[-2].grab_focus()
	elif page=="class_map" and not s.yard.openings.atlas.sealed:
		for i in 6:
			var cell: Button = sunday_cells[i]
			var across: Button = sunday_cells[(i+3)%6]
			cell.focus_neighbor_left = cell.get_path_to(across)
			cell.focus_neighbor_right = cell.get_path_to(across)
			if i%3>0: cell.focus_neighbor_top = cell.get_path_to(sunday_cells[i-1])
			if i%3<2: cell.focus_neighbor_bottom = cell.get_path_to(sunday_cells[i+1])
			else: cell.focus_neighbor_bottom = cell.get_path_to(choices[6])
		sunday_cells[0].grab_focus()
	elif page=="openings":
		if previous=="class_map": choices.filter(func(b): return b.text.begins_with("Sunday atlas"))[0].grab_focus()
		else: choices[opening_town].grab_focus()
	elif page=="yard" and previous=="openings":
		for choice in choices:
			if choice.text.begins_with("Opening days"): choice.grab_focus()
	elif page=="yard" and previous=="lending":
		for choice in choices:
			if choice.text.begins_with("Lending shelf"): choice.grab_focus()
	elif page=="yard" and previous=="repairs":
		for choice in choices:
			if choice.text.begins_with("Switch crew"): choice.grab_focus()
	elif page=="yard" and s.yard.tracks!=s.yard.GOAL:
		choices[yard_focus].grab_focus()
	elif page in ["yard","scales"] and previous=="projection":
		for choice in choices:
			if choice.text.begins_with("Lantern show"):
				choice.grab_focus()
				break
	elif page=="menus" and previous=="supper":
		choices[supper_choice].grab_focus()
	elif page=="tastings" and previous in ["menus","supper"]:
		choices[3].grab_focus()
	elif page=="tastings" and previous=="pitcher":
		choices[tasting_town].grab_focus()
	elif page=="pitcher" and guide.reading and s.cider.first[tasting_town]==s.cider.CLOSED:
		choices[tasting_blend%3].grab_focus()
	elif page=="pitcher" and previous=="blend":
		for choice in choices:
			if choice.text.begins_with(s.cider.BLENDS[tasting_blend][0]):
				choice.grab_focus()
				break
	elif page=="cider" and previous=="orders":
		choices[0].grab_focus()
	elif page=="spares" and previous=="requests":
		if request_pick>=0:
			choices[request_pick].grab_focus()
			request_pick = -1
		else:
			for choice in choices:
				if choice.text.begins_with("More requests"):
					choice.grab_focus()
					break
	elif page=="scales" and previous in ["spares","yard"]:
		for choice in choices:
			if choice.text.begins_with("Second uses" if previous=="spares" else "Switching yard"):
				choice.grab_focus()
				break
	elif page=="scales" and scale_focus>=0:
		choices[scale_focus].grab_focus()
		scale_focus = -1
	elif page=="views" and previous=="favorites":
		choices[1].grab_focus()
	elif page=="favorites" and favorite_slot>=0:
		choices[favorite_slot].grab_focus()
		favorite_slot = -1
	elif page=="tickets" and ticket_focus:
		ticket_focus.grab_focus()
	elif page=="picnic" and previous=="tickets":
		ticket_focus.grab_focus()
	elif page=="picnic" and previous=="special":
		choices[3].grab_focus()
	elif page=="picnic_guest" and previous=="mandolin":
		choices[0].grab_focus()
	elif page=="picnic" and previous=="picnic_guest" and picnic_focus:
		picnic_focus.grab_focus()
	elif page=="catalog" and previous=="craft":
		choices[craft_index%6].grab_focus()
	elif page=="makers" and previous=="stall":
		choices[stall_town].grab_focus()
	elif page in ["errands","errand_pick"]:
		notes.trains.focus(self,choices)
	elif page=="notes" and previous=="line_stories":
		for choice in choices:
			if choice.text.begins_with("Along the line"): choice.grab_focus()
	elif page=="notes" and previous=="errands":
		for choice in choices:
			if choice.text.begins_with("Errands by train"): choice.grab_focus()
	elif page=="menu" and previous=="options":
		for choice in choices:
			if choice.text=="Settings": choice.grab_focus()
	elif page=="menu" and previous=="notes":
		choices[1].grab_focus()
	elif page=="home_edition":
		for choice in choices:
			choice.gui_input.connect(papers.proof_key.bind(self,choice))
		choices[1].grab_focus()
	elif page=="papers":
		choices[papers.selected%papers.PER_PAGE].grab_focus()
	elif page=="route_pass":
		focus_grid(pass_book.cells,choices)
		var train = s.register.entries[register_tab].get("train","local") if previous=="register" else "local"
		pass_book.cells[s.register.LINES.find(train)].grab_focus()
	elif page=="shadow_play" and s.register.theatre.dates.size()==6:
		choices[0 if previous=="paper_bills" else 1].grab_focus()
	elif page=="tags" and s.juniper.torn.guess>=0:
		choices[s.juniper.torn.guess].grab_focus()
	elif page=="badge" and previous=="job_ticket":
		for choice in choices:
			if choice.text.begins_with(branch_jobs.selected.sender+"    /"): choice.grab_focus()
	elif page=="errand_week" and previous=="shadow_play":
		choices[-2].grab_focus()
	elif page=="register":
		logbook.focus_days(register_tab)
		if previous=="route_pass": logbook.route_pass.grab_focus()
		if previous=="papers": logbook.press.grab_focus()
		if previous in ["notebook","cab_index"]: logbook.notebook.grab_focus()
	elif page in ["passenger_book","pairs"]:
		choices[reader].grab_focus()
	elif page=="compare":
		choices[fare_book.focus].grab_focus()
	elif page in ["planner","practice","tomorrow"]:
		planner.focus_grid(choices)
	elif page=="practice_receipt" and previous=="practice_plan":
		choices[-1].grab_focus()
	elif page=="welcome" and previous in ["practice","practice_receipt"]:
		choices[-1].grab_focus()
	elif directory:
		directory.link_focus(choices[-1],previous)
	elif page=="post_album":
		post_flip.grab_focus()
	elif page=="picture_post" and picture_choices:
		picture_choices[picture_focus].grab_focus()
	elif page=="gazette_score":
		gazette_score.link(choices)
	elif page=="first_lamp":
		var selected: int = s.charter.lamp_guest
		var lamp_index: int = 0 if selected<0 else selected+1-s.seats.choices.slice(0,selected).count(-1)
		choices[lamp_index].grab_focus()
	elif page=="finale" and previous=="first_lamp":
		choices[3].grab_focus()
	elif page=="finale" and previous=="tale_index":
		choices[2].grab_focus()
	elif page=="finale" and previous=="tales":
		tale_button.grab_focus()
	elif page=="specials":
		choices[3 if previous=="picnic" else special_focus].grab_focus()
	elif page=="gazette":
		if previous=="clipping":
			gazette_focus = clipping_site
		choices[gazette_focus].grab_focus()
	elif page=="clipping" and missed_reader>=0:
		choices[(missed_reader+1)%3].grab_focus()
	elif page=="school_book" and previous=="school_note":
		choices[school_guest].grab_focus()
	elif page=="hotel" and previous=="guest":
		guest_focus.grab_focus()
	elif not choices.is_empty():
		choices[-1 if page in ["restart","estimate","freight_contract","supply_plan","keeper"] else 0].grab_focus()


func focus_grid(cells: Array, choices: Array):
	for i in 9:
		var tile: Button = cells[i]
		tile.focus_neighbor_left = tile.get_path_to(cells[i-1] if i%3 else tile)
		tile.focus_neighbor_right = tile.get_path_to(cells[i+1] if i%3!=2 else tile)
		tile.focus_neighbor_top = tile.get_path_to(cells[i-3] if i>=3 else choices[-1])
		tile.focus_neighbor_bottom = tile.get_path_to(cells[i+3] if i<6 else choices[0])
		tile.focus_next = tile.get_path_to(choices[0])
		tile.focus_previous = tile.get_path_to(choices[-1])
	choices[0].focus_previous = choices[0].get_path_to(cells[0])
	choices[0].focus_neighbor_top = choices[0].focus_previous
	choices[-1].focus_next = choices[-1].get_path_to(cells[0])
	choices[-1].focus_neighbor_bottom = choices[-1].focus_next
	cells[0].grab_focus()

func start_practice():
	practice = preload("res://service.gd").new()
	open("practice")

func practice_trip(key: int):
	if practice.book_pair(floori(key/3.0),key%3) and practice.serve(2):
		practice.dispatch()
		game.play_effect(preload("res://audio/clack.wav"))
		open("practice" if practice.day==2 else "practice_receipt")

func change_second_train():
	if page!="practice_receipt":
		return
	# Replay just the first booking on a fresh practice railway so the
	# market, requests and register agree even after repeated comparisons.
	prior_receipt = practice
	var first: Array = practice.register.entries[1].pair
	practice = preload("res://service.gd").new()
	practice_trip(first[0]*3+first[1])

func practice_receipt():
	sheet.add_theme_constant_override("separation",7)
	heading("Practice register")
	var count: int = practice.stamps.reduce(func(a,b): return a+b,0)
	label(sheet,"$%d earned    •    %d %s"%[practice.funds,count,"stamp" if count==1 else "stamps"],20,GREEN,true)
	var receipt := preload("res://practice.gd").new()
	receipt.setup(self)
	sheet.add_child(receipt)
	if practice.charter.waiting():
		copy("Each town keeps its delivery. Send the missing half on a later train to earn the stamp.")
	elif practice.stamps.count(1)==2 and practice.register.entries[1].pair[0]!=practice.register.entries[1].pair[1]:
		copy("Two stamps on the second train! Each town got the half it was waiting for.")
	else:
		copy("Each matching pair earned a stamp. Try splitting the first load and swapping towns on the second train.")
	copy("Practice leaves your railway unchanged. On your first day, earn $%d and open Town to build the freight office."%practice.COSTS[0])
	button(sheet,"Back to guide",open.bind("welcome"),RED)
	button(sheet,"Change train 2",change_second_train)
	button(sheet,"Try again",start_practice)
	if fresh_departure():
		button(sheet,"Review these trips for your railway",open.bind("practice_plan"),INK)

func fresh_departure() -> bool:
	return s.day==1 and s.level==0 and s.done==0 and not game.moving and not game.unreadable and not game.recovered

func practice_plan():
	var trips: Array = practice.register.entries
	var first: Array = trips[1].pair
	var next: Array = trips[0].pair
	var today: int = first[0]*3+first[1]
	var tomorrow: int = next[0]*3+next[1]
	var future = s.next_day(today)
	sheet.add_theme_constant_override("separation",8)
	heading("Your first two trains")
	copy("Book both fares for day one and leave a note for day two. You’ll still fill the tender and send each train yourself.")
	for i in 2:
		var entry: Dictionary = trips[1-i]
		var pair: Array = entry.pair
		label(sheet,"Day %d    •    %s passengers    /    %s freight"%[i+1,s.TOWNS[pair[0]],s.TOWNS[pair[1]]],18,GREEN,true)
		label(sheet,"%s    •    %s    +$%d"%[entry.loads[0],entry.loads[1],practice.register.total(1-i)],16,INK)
	var balance: int = future.funds+future.pair_quote(next[0],next[1])
	label(sheet,"After both trips    /    $%d without building"%balance,18,RED,true)
	if future.improve():
		var second: int = future.pair_quote(next[0],next[1])
		copy("Build the freight office in Town after the first trip for $%d. Day two then pays $%d, leaving $%d. A reminder won’t spend your money."%[s.COSTS[0],second,future.funds+second])
	copy("Changing either destination today erases the note. Practice earnings and stamps stay here.")
	button(sheet,"Back to practice    /    Esc",open.bind("practice_receipt"),INK)
	button(sheet,"Book day one    •    Pencil in day two",adopt_trips.bind(today,tomorrow,false),RED)
	if future.level==1:
		button(sheet,"Book day one    •    Pencil in day two and the office",adopt_trips.bind(today,tomorrow,true))

func adopt_trips(today: int, tomorrow: int, office: bool):
	if page!="practice_plan" or not fresh_departure(): return
	if cover.visible: cover.enter_station()
	preload("res://planner.gd").reserve_plan(self,today,tomorrow,office)

func heading(value: String):
	label(sheet,value,29,INK,true)

func copy(value: String):
	var body := label(sheet,value,17,INK)
	body.custom_minimum_size.x = 515
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return body

func fair_recipe(town: int) -> bool:
	return s.district.pledge<0 and s.fair.wants_recipe(town)

func booking(kind: int):
	heading("Ticket office" if kind==0 else "Freight manifest")
	if (not s.celebrated and s.level<4) or (s.celebrated and s.district.pledge<0 and s.album.selected<0):
		var preview := BookingPreview.new()
		sheet.add_child(preview)
		preview.build(self,kind)
		return
	var other: int = s.manifest[1-kind]
	copy(booking_prompt(kind,other))
	for i in 3:
		var name_text: String = s.TOWNS[i]
		var line := "%s     •     %s     +$%d"%[name_text,s.request(kind,i),s.fare(kind,i)]
		if s.district.matches(kind,i):
			button(sheet,name_text+"    •    "+s.request(kind,i)+"    /    Free",close,RED)
			label(sheet,"    Donated booking. Cancel in Town to restore a paid fare.",14,INK)
			continue
		if s.celebrated:
			var caption := booking_caption(kind,i,other)
			button(sheet,line,reserve.bind(kind,i),RED if caption[1] else GREEN)
			label(sheet,"    "+caption[0],14,INK)
			continue
		var p := i if kind==0 else other
		var f := i if kind==1 else other
		var wins: Array = s.charter.awards(s,p,f)
		var caption: String = s.charter.needs(s,i)
		if other>=0:
			caption = "    •    ".join(s.charter.preview(s,p,f))
		elif wins.size():
			caption = "Completes this request    •    +1 stamp"
		elif s.charter.held[i]:
			caption = "Regular fare    •    "+caption
		button(sheet,line,reserve.bind(kind,i),RED if name_text in wins else GREEN)
		label(sheet,"    %d / 3    •    %s"%[mini(s.stamps[i],3),caption],14,INK)
	if kind==1 and s.scales.next(s)>=0:
		button(sheet,"Freight scales    /    Y    •    %d of 9 labels"%s.scales.count(),open_scales)
	if kind==1 and s.siding.open(s): button(sheet,"Pull a car    /    2    •    Ready track",open.bind("siding"),RED)
	loading_view = button(sheet,loading_caption(),toggle_loading,INK)
	button(sheet,"Back",close,INK)

func booking_prompt(kind: int, other: int) -> String:
	if s.almanac.funded and s.district.pledge<0:
		if other<0:
			return ("The writers ride with passengers. The woodcuts go by freight. Open Plan to compare pairings.")
		else:
			return ("A printing bonus counts toward the whole trip. You can change either booking until departure.")
	elif s.show.funded and s.district.pledge<0:
		return (tour_hint()+" Other bookings keep your place on the tour.")
	elif kind==1 and s.district.assignment()>=0:
		return ("Take the marked shipment to print a Gazette story. Any other load still earns its fare and the outing counts.")
	elif s.mail_open and s.district.pledge<0:
		if s.mail_town<0 or s.carries_mail(s.manifest[0]):
			return ("Your freight destination sets the next mail route. Send passengers there on a later train for $12 extra.")
		else:
			return ("Send passengers to %s for $12 in postage. Other trips leave the bag at the depot."%s.TOWNS[s.mail_town])
	elif s.fair.opened:
		return ("Choose a regular fare here. Open Town to substitute a free booking for North Row.")
	elif s.celebrated:
		return ("Bring guests once their venue is built. Any freight can ride along." if kind==0 else "Send two loads per town, then build in Town. Any passengers can ride along.")
	else:
		return ("Each request needs passengers and freight. Bring them together or on separate trains." if other<0 else "The notes show what this booking will do with your ticket for "+s.TOWNS[other]+".")

func booking_caption(kind: int, i: int, other: int) -> Array:
	var story: bool = kind==1 and s.district.assignment()==i
	var special: bool = (kind==0 and s.carries_mail(i)) or story or s.fair.booking(kind,i)!="" or (other==i and fair_recipe(i))
	var room: int = s.hotel_job(kind,i)
	var extra: int = s.show_bonus(i,other) if kind==0 else s.show_bonus(other,i)
	var target: bool = s.district.pledge<0 and s.show.next_town(kind)==i
	var note := "Regular fare"
	if s.district.pledge>=0 and s.district.job(s.district.pledge)[0]==kind:
		note = "Replaces the donated booking"
	elif story:
		note = "Gazette story    /    "+s.TOWNS[s.manifest[0]]+" edition"
	elif fair_recipe(i):
		note = ("Makes " if i==other else "Match both fares for ")+s.fair.CIDER[i][0]
		if kind==1 and s.district.printed[i]==7:
			note += "    •    $4 Gazette bonus"
	elif kind==1 and s.district.printed[i]==7:
		note = "Includes the $4 Gazette bonus"
	elif special and not (kind==0 and s.carries_mail(i)):
		note = "%s    /    %s %d of 2"%[s.fair.VENUES[i],"Guests" if kind==0 else "Supplies",1+(s.fair.guests[i] if kind==0 else s.fair.loads[i])]
	elif kind==0 and not s.fair.built[i]:
		note = "Regular fare    /    Build the %s to invite guests"%s.fair.VENUES[i]
	if kind==0 and s.carries_mail(i):
		note = "Includes $12 in postage"+("    •    "+note if fair_recipe(i) else "")
	if room>=0:
		note = s.hotel.task(room)+("    •    "+note if note!="Regular fare" else "")
	if extra:
		note = "Tour +$%d    •    "%extra+note
	elif target:
		note = "Tour stop    •    "+note
	if s.district.pledge<0 and s.library.funded:
		if kind==0 and s.library.bonus(i):
			note = "Reading    /    "+s.library.TITLES[s.library.held[i]]+"    •    $%d included"%s.library.bonus(i)
		elif kind==1 and s.library.packed>=0:
			note = "Send "+s.library.TITLES[s.library.packed] if s.library.sends(other,i) else "Shelf full    •    Match passengers to swap books"
	if s.almanac.funded and s.district.pledge<0:
		var print_pay: int = s.print_bonus(i,other) if kind==0 else s.print_bonus(other,i)
		if print_pay:
			note = "Almanac    /    "+(s.almanac.AUTHORS[i] if kind==0 else s.almanac.CUTS[i])+"    •    Trip +$%d"%print_pay
	if s.garden.funded and s.district.pledge<0:
		var plant: String = s.garden.action(i,-1) if kind==0 else s.garden.action(-1,i)
		if plant!="":
			note = "Garden    /    "+plant+("    •    Trip +$36" if s.garden.helper>=0 else "")
	var ending: String = s.guestbook_preview(i,other) if kind==0 else s.guestbook_preview(other,i)
	if ending!="":
		note = ending if note=="Regular fare" else ending+"    •    "+note
	return [note,special or room>=0 or extra>0 or target]

func open_scales():
	var i: int = s.scales.next(s,-1,true)
	if i<0:
		i = s.scales.next(s)
	if i<0 or game.moving:
		return
	scale_index = i
	scale_return = page
	open("scales")

func leave_scales():
	if scale_return=="freight":
		open("freight")
	else:
		close()

func next_slip(i: int):
	scale_index = i
	open("scales")

func shift_package(j: int):
	if page!="scales" or not s.scales.move(s,scale_index,j):
		return
	if s.scales.balanced(scale_index):
		game.street.mark_crates(s)
		game.play_effect(preload("res://audio/bell.wav"))
	else:
		scale_focus = j
		game.play_effect(preload("res://audio/clack.wav"))
	open("scales")
	game.store_progress()

func compare_request(i: int, pick: int):
	request_pick = pick
	spare_slip(i)

func fold_paper(key: int):
	if page=="local_news" and s.spares.fold(key):
		game.store_progress()
		open("local_news")

func home_edition():
	if not s.spares.ready_to_print(): return
	papers = preload("res://paper_index.gd").new(s.spares,s.day-1)
	papers.preview(self)

func browse_papers():
	if page!="register": return
	papers = preload("res://paper_index.gd").new(s.spares,s.register.entries[logbook.chosen].day)
	open("papers")

func open_paper():
	read_pair(s.spares.edition)

func read_pair(key: int):
	if key<0: return
	scale_return = ""
	scale_index = key/10
	read_local(s.spares.neighbors(scale_index).find(key%10))

func read_local(index: int):
	local_index = index
	if papers: papers.locate(10*scale_index+s.spares.neighbors(scale_index)[index])
	open("local_news")

func spare_slip(i: int):
	scale_index = i
	open("spares")

func pack_spare(pick: int):
	if page=="spares" and s.spares.pack(s,scale_index,pick):
		game.store_progress()
		open("spares")

func scale_board():
	var scales = s.scales
	var i := scale_index
	var loads: Array = scales.POUNDS[i]
	var ends: Vector2i = scales.weights(i)
	var complete := ends.x==ends.y
	sheet.add_theme_constant_override("separation",8)
	heading("Freight scales    /    %d of 9 labels"%scales.count())
	label(sheet,s.TOWNS[i/3]+"    •    "+s.CARGO[i/3][i%3]+"    /    %d lb per end"%((ends.x+ends.y)/2),18,GREEN,true)
	var car := preload("res://scale_car.gd").new(self,i)
	sheet.add_child(car)
	if complete:
		var card := panel(sheet,"fff1d4",12)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",14)
		card.add_child(row)
		var mark := TextureRect.new()
		var cut := AtlasTexture.new()
		cut.atlas = game.Model.Labels.PRINT
		cut.region = Rect2(256*(i/3),256*(i%3),256,256)
		cut.filter_clip = true
		mark.texture = cut
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.custom_minimum_size = Vector2(100,100)
		row.add_child(mark)
		var details := VBoxContainer.new()
		details.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(details)
		label(details,"Balanced    •    Label on the porch",19,RED,true)
		var note := label(details,scales.NOTES[i],17,INK)
		note.custom_minimum_size.x = 395
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		copy("Point or tab to a package to check the weight. Click or press Return to move it. Balance the car to earn a label.")
		var row := HBoxContainer.new()
		sheet.add_child(row)
		car.caption = label(sheet,"",16,INK)
		for j in loads.size():
			var rear: bool = bool(scales.rear[i]&(1<<j))
			var item := button(row,"%d   /   %d lb\n%s"%[j+1,loads[j],"Rear" if rear else "Front"],shift_package.bind(j),RED if ends[int(rear)]>ends[int(not rear)] else GREEN)
			item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			car.attach(item,j)
	var next: int = scales.next(s,i)
	if next>=0 and next!=i:
		var links = sheet
		if complete and s.celebrated:
			links = HBoxContainer.new()
			sheet.add_child(links)
		button(links,"Next shipment    /    "+s.CARGO[next/3][next%3],next_slip.bind(next)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if links!=sheet:
			button(links,"Second uses    /    %d of 9"%(9-s.spares.dates.count(0)),spare_slip.bind(i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif not s.celebrated and scales.count()<9:
		copy("Send freight for another charter request to unlock its weigh slip.")
	if scales.count()==9:
		var progress: String = "%d of 9 lists"%(9-s.yard.best.count(0)) if 0 in s.yard.best else "%d extras cleared"%s.yard.cleared
		if s.yard.index in [s.yard.TOUR,s.yard.RELAY,s.yard.SHORT,s.yard.LONG_LOAD]: progress = s.yard.title()
		button(sheet,"Switching yard    /    "+progress,open_yard)
	if scales.count():
		if s.yard.shows:
			var visits := HBoxContainer.new()
			sheet.add_child(visits)
			button(visits,"Visit the crates",view.bind(game.crate_view),RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(visits,"Lantern show    /    %d of 6"%mini(6,s.yard.shows),project_slides).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			button(sheet,"Visit the crates    /    Freight office",view.bind(game.crate_view),RED)
	button(sheet,"Back to freight" if scale_return=="freight" else "Back to the train",leave_scales,INK)

func loading_caption() -> String:
	if game.platform_mode:
		return "Return to layout    /    P"
	return "Boarding platform    /    P" if game.loading[int(page=="freight")].finished else "Watch loading    /    P"

func toggle_loading():
	if page not in ["passengers","freight"]:
		return
	if game.platform_mode:
		game.reset_view()
	else:
		game.platform_view(int(page=="freight"))
	game.update_view()
	loading_view.text = loading_caption()

func reserve(kind: int, destination: int, track := -1):
	if not game.moving and s.select(kind,destination):
		if kind==1 and track>=0 and s.siding.end(track)==destination: s.siding.booked = track
		game.loading[kind].begin()
		game.play_effect(preload("res://audio/clack.wav"))
		close()
		game.store_progress()

func projects():
	var directory
	heading("Station projects    /    $%d"%s.funds)
	if not s.celebrated:
		copy("Each request needs passengers and freight. Deliver both on one train or finish the connection on another day.")
		button(sheet,"Main Street    /    %d of 4 built"%s.level,open.bind("town"),RED)
		waybill_button()
		letter_button()
	elif not s.fair.opened:
		copy("Send supplies, build each venue and bring the guests. Passengers and freight can visit different towns.")
		button(sheet,"Valley fair    /    %d of 3 venues"%s.fair.built.count(true),open.bind("town"),RED)
	else:
		label(sheet,"Projects in red need work. Press J from a ledger to return here.",16,INK)
		directory = preload("res://directory.gd").new()
		sheet.add_child(directory)
		directory.build(self)
	button(sheet,"Back to the planner    ·    R",open.bind("planner"),INK)
	return directory

func building_estimate():
	var future = s.next_day(preview_cell)
	var level: int = s.level
	var cost: int = s.COSTS[level]
	var p := preview_cell/3
	var f := preview_cell%3
	heading("%s    /    $%d"%[s.PROJECTS[level],cost])
	copy(s.PROJECT_NOTES[level])
	label(sheet,"Today    $%d     •     After the trip    $%d"%[s.funds,future.funds],18,GREEN,true)
	copy("%s passengers and %s freight earn $%d."%[s.TOWNS[p],s.TOWNS[f],future.funds-s.funds])
	if level:
		copy(s.BUILD_RULES[level])
		for town in 3:
			var count: int = s.stamps[town]
			var caption := "%s    /    %d → %d"%[s.TOWNS[town],count,future.stamps[town]]
			if count>=3:
				label(sheet,caption+"    •    Ready",17,GREEN)
			elif future.stamps[town]>count:
				label(sheet,caption+"    •    Stamp on this train",17,GREEN,true)
			else:
				# Keep the unrelated fare when half the waybill is in town.
				var row: int = p if s.charter.held[town]==s.charter.PEOPLE else town
				var column: int = f if s.charter.held[town]==s.charter.GOODS else town
				button(sheet,caption+"    •    Preview a stamp",estimate_route.bind(row*3+column))
	if s.ready_to_build():
		var balance: int = future.funds-cost+4
		copy("Open now to earn $%d on this trip and finish with $%d."%[future.funds-s.funds+4,balance] if level<3 else "Lighting Main Street opens the dedication. Your tickets stay as they are.")
		button(sheet,"Build %s now    /    $%d"%[s.PROJECTS[level],cost],build_from_estimate.bind(level),RED)
	elif future.ready_to_build():
		copy("Ready after this train. Build then and keep $%d."%[future.funds-cost])
	elif future.funds<cost:
		copy("You’ll still need $%d after this trip."%[cost-future.funds])
	elif s.needs_stops():
		copy("Collect remaining stamps and stop for lamps in "+", ".join(s.lamps_left())+".")
	else:
		copy("The fares cover the cost. Collect the remaining stamps to open.")
	button(sheet,"Back to fares    /    Esc",open.bind("planner"),INK)

func estimate_route(key: int):
	if page!="estimate": return
	preview_cell = key
	open("planner")

func build_from_estimate(level: int):
	if page!="estimate" or game.moving or s.level!=level or not s.ready_to_build(): return
	var key := preview_cell
	construct()
	if level<3:
		preview_cell = key
		open("planner")

func paper_route():
	if game.rounds or game.moving or not game.bluff or not s.bluff_street.count(): return
	game.rounds = game.PaperRound.new()
	game.rounds.start(game)

func build_trestle():
	if game.works or game.moving or not game.Works.available(s): return
	game.works = game.Works.new()
	game.works.start(game)

func town():
	sheet.add_theme_constant_override("separation",6)
	heading("Main Street    /    $%d"%s.funds)
	for i in 3:
		var count := mini(s.stamps[i],3)
		var caption := "%s     •     %d / 3 stamps"%[s.TOWNS[i],count]
		if s.town_lamps and s.level<4:
			caption += "     •     Lamp home" if s.lamp_mask() & (1<<i) else "     •     Lamp in town"
		label(sheet,caption,18,GREEN,true)
		if s.Orders.active(s) and count<3:
			if s.charter.held[i]:
				copy("Store order    /    "+s.Orders.caption(s,i))
			else:
				copy(s.Orders.LETTERS[i][count])
		elif s.charter.held[i]:
			copy(s.charter.needs(s,i))
		else:
			copy(s.LETTERS[i][count-1] if count else "Bring passengers and freight to start this route.")
	if s.level<4:
		var cost: int = s.COSTS[s.level]
		var project: String = s.PROJECTS[s.level]
		if s.ready_to_build():
			copy(s.PROJECT_NOTES[s.level])
			copy("After building    •    $%d left in the till."%(s.funds-cost))
			button(sheet,"Build %s    /    $%d"%[project,cost],construct,RED)
			if game.Works.available(s):
				button(sheet,"Raise the trestle    /    "+("Office + " if s.level==0 else "")+"store    •    $%d"%game.Works.cost(s),build_trestle)
		else:
			var needs := []
			if cost>s.funds: needs.append("$%d more"%(cost-s.funds))
			if s.project_need(): needs.append(s.project_need())
			if s.needs_stops():
				var n: int = s.lamps_left().size()
				needs.append("%d town lamp%s"%[n,"" if n==1 else "s"])
			label(sheet,"%s    /    $%d    •    %s"%[project,cost," and ".join(needs)],18,GREEN,true)
			copy(s.PROJECT_NOTES[s.level])
			var key: int = s.project_train()
			var earned: int = s.charter.awards(s,key/3,key%3).size()
			var offer := "Preview train    /    +$%d"%s.pair_quote(key/3,key%3)
			if earned: offer += "    •    %d stamp%s"%[earned,"" if earned==1 else "s"]
			if s.needs_stops() and s.stamps.min()>=3:
				button(sheet,"Collect town lamps    /    First rides",ride_offers,RED)
			else:
				button(sheet,offer,preview_route.bind(key),RED)
	else:
		copy("The railway is complete. Keep running trains for the valley.")
	waybill_button()
	letter_button()
	var row := HBoxContainer.new()
	sheet.add_child(row)
	button(row,"Railway growth",open.bind("rail_growth")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(row,"Back",close,INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func rail_growth():
	heading("Railway growth    /    $%d"%s.funds)
	sheet.add_theme_constant_override("separation",4)
	sheet.add_child(preload("res://west_survey.gd").new(game))
	copy("A town stamps its waybill when both passengers and freight arrive. They can take separate trains.")
	var results := [
		"Sort waybills and earn $4 more per train.",
		"Open the western trestles to Red Bluff freight.",
		"Take passengers to Red Bluff over the trestles too.",
		"Stop in each town for a lamp. Light all three and the depot lamp." if s.town_lamps else "Light Main Street for the first night train."
	]
	for i in 4:
		var status := "Open"
		if i>=s.level:
			status = "$%d"%s.COSTS[i]
			if i: status += "    /    "+s.BUILD_RULES[i]
			if i==s.level and s.ready_to_build(): status = "Ready    /    "+status
		label(sheet,"%s    •    %s"%[s.PROJECTS[i],status],17,RED if i==s.level else GREEN,true)
		label(sheet,results[i],16,INK)
	if s.level<2:
		copy("The dashed line opens with the store. You can still run the local.")
		if not s.ready_to_build():
			button(sheet,"Preview next train    /    %s"%s.PROJECTS[s.level],preview_route.bind(s.project_train()),RED)
	elif game.Bluff.eligible(s):
		copy("Your train can take the western trestles. The local and the west line pay the same fare.")
		button(sheet,"See westbound departure",open.bind("west"),RED)
	else:
		copy("Preview coach / freight below. Book and fill the tender, then press 6 for Red Bluff or 4 for the local.")
		var offered := []
		for kind in [1,0]:
			var key: int = game.Bluff.suggest(s,kind)
			if key<0 or key in offered: continue
			offered.append(key)
			var stamps: int = s.charter.awards(s,key/3,key%3).size()
			var title := "%s / %s    •    +$%d    /    %d stamp%s"%[s.TOWNS[key/3],s.TOWNS[key%3],s.pair_quote(key/3,key%3),stamps,"" if stamps==1 else "s"]
			button(sheet,title,preview_route.bind(key),RED)
	button(sheet,"Back to Main Street    /    Esc",open.bind("town"),INK)

func letter_button():
	var outstanding: int = s.stamps.reduce(func(a,b): return a+mini(b,3),0)-s.letters.count()
	var status := ""
	if s.letters.draft>=0:
		status = "    /    Reply for "+s.letters.WRITERS[s.letters.draft/2]
	elif outstanding:
		status = "    /    %d to answer"%outstanding
	button(sheet,"Letters from the valley"+status,open_letters)

func open_letters():
	if s.letters.draft>=0:
		letter_route = s.letters.draft/6
	elif not s.stamps[letter_route]:
		for town in 3:
			if s.stamps[town]:
				letter_route = town
				break
	open("letters")

func read_letter(i: int):
	game.desk_sound(game.UNFOLD)
	letter_index = i
	letter_route = i/3
	open("answer")

func reply(kind: int):
	if kind<0:
		s.letters.draft = -1
	elif not s.letters.write(s,letter_index,kind):
		return
	game.store_progress()
	open("answer")

func answer():
	var mail = s.letters
	var i := letter_index
	var date: int = s.charter.dates[i]
	var town: String = s.TOWNS[i/3]
	sheet.add_theme_constant_override("separation",8)
	heading("A letter from "+mail.WRITERS[i])
	var card := panel(sheet,"fff1d4",15)
	var body := HBoxContainer.new()
	card.add_child(body)
	body.add_theme_constant_override("separation",20)
	var print_image := TextureRect.new()
	var photo := AtlasTexture.new()
	photo.atlas = preload("res://art/letters.png")
	photo.region = Rect2(i%3*256,i/3*216,256,216)
	photo.filter_clip = true
	print_image.texture = photo
	print_image.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	body.add_child(print_image)
	var words := VBoxContainer.new()
	body.add_child(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",8)
	label(words,town+("    /    Day %d"%absi(date) if date else "    /    1887"),18,RED,true)
	var note := label(words,"“"+mail.QUESTIONS[i]+"”",18,INK)
	note.custom_minimum_size.x = 388
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(words,("Connecting train    •    " if date<0 else "")+s.CARGO[i/3][i%3],15,GREEN,true)
	if mail.dates[i]:
		var day: int = mail.dates[i]
		label(sheet,"Day %d    /    "%absi(day)+mail.CHOICES[i][int(day<0)],17,GREEN,true)
		copy(mail.outcome(i))
		if not guide.reading:
			button(sheet,"Visit the pin case    /    %d of 9 at the ticket window"%mail.count(),view.bind(game.pin_view.bind(i)),RED)
	elif mail.draft<0:
		copy("Choose a reply. It travels free with the next matching booking to "+town+". You can change it before departure.")
		for kind in 2:
			button(sheet,mail.CHOICES[i][kind]+"    /    "+s.TASKS[kind],reply.bind(kind),GREEN if kind==0 else RED)
	elif mail.draft/2==i:
		var kind: int = mail.draft%2
		label(sheet,"Your reply    /    "+mail.CHOICES[i][kind],18,GREEN,true)
		if s.district.pledge>=0:
			copy("Your reply waits until the donated trip is done.")
		else:
			copy("Send "+s.TASKS[kind].to_lower()+" to "+town+". Other trips leave the letter here.")
			button(sheet,"Preview train    /    "+s.TASKS[kind]+" to "+town,preview_route.bind(mail.route(s)),RED)
		button(sheet,"Take back the reply",reply.bind(-1))
	else:
		copy("The conductor has room for one reply on each train.")
		button(sheet,"Read the waiting reply    /    "+mail.WRITERS[mail.draft/2],read_letter.bind(mail.draft/2))
	if guide.reading:
		button(sheet,"Back to the pin case",close,INK)
	else:
		var visits := HBoxContainer.new()
		sheet.add_child(visits)
		seat_button(i,visits)
		button(visits,"Freight tag",read_tag.bind(i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button(sheet,"Back to letters",open.bind("letters"),INK)

func open_passenger_book():
	if page=="planner" and s.celebrated:
		open("passenger_book" if 0 in s.seats.reunited else "pairs")

func book_pair_story(i: int):
	first_ride = false
	seat_return = "pairs"
	show_carriage(i)

func note_cell(i: int):
	if page!="note_index": return
	tag_index = i
	match HomeNote.action(s,i):
		HomeNote.Action.READ:
			game.desk_sound(game.LEAF)
			open("home_note")
		HomeNote.Action.SEAT: visit_seat(i)
		HomeNote.Action.TAG: read_tag(i)
		HomeNote.Action.TRAIN: preview_route(s.charter.route(s,i/3))

func tag_cell(i: int):
	if page!="tag_album": return
	tag_index = i
	if s.tags.available(s,i): read_tag(i)
	elif i%3>s.stamps[i/3]: open("tag_due")
	else: preview_route(s.charter.route(s,i/3))

func read_tag(i: int):
	if not s.tags.available(s,i): return
	game.desk_sound(game.TAG)
	tag_index = i
	tag_return = "boxcar" if page=="" and not game.moving and guide.at_marks() else page
	if page=="" and not game.moving and guide.at_copy(): tag_return = "depot_copy"
	open("freight_tag")

func leave_note():
	if note_return=="": close()
	else: open(note_return)

func home_note_button(i: int):
	if HomeNote.ready(s,i):
		button(sheet,"A note from "+s.letters.WRITERS[i],open.bind("home_note"),RED)

func first_tag() -> int:
	if s.day!=2 or game.moving: return -1
	match BandTrain.offer(s):
		BandTrain.CORRAL: return 0 if s.tags.choices[0]<0 else -1
		BandTrain.ROAD: return 3 if s.tags.choices[3]<0 else -1
	return -1

func at_ortega() -> bool:
	return not game.moving and game.west_land()!=null and game.west_land().home!=null and game.focus.is_equal_approx(game.Bluff.Ortega.CENTER)

func offer_water() -> bool:
	return s.stamps[0]>=2 and not s.rain.planted and (at_ortega() or (game.homestead and not s.done))

func water_porch():
	if page!="" or game.moving or game.site_work or not game.west_land() or s.stamps[0]<2 or s.rain.planted: return
	game.site_work = game.RainVisit.new()
	game.site_work.begin(game,1)

func survey_road() -> bool:
	return s.day==2 and s.tags.choices[0]>=0 and s.stamps[0]>0 and s.seats.choices[0]<0 and BandTrain.offer(s)==BandTrain.CORRAL

func meet_ben() -> bool:
	return s.day==2 and s.tags.choices[3]>=0 and s.stamps[1]>0 and BandTrain.offer(s)==BandTrain.ROAD and s.seats.choices[3]<0

func fit_tag():
	var i := first_tag()
	if page!="" or game.site_work: return
	if meet_ben():
		game.site_work = game.RanchVisit.new()
		i = 3
	elif survey_road():
		game.site_work = game.SurveyVisit.new()
		i = 0
	elif s.mailbag.recent(s)>=0:
		s.mailbag.read(self,s.mailbag.recent(s))
		return
	elif i<0:
		i = WireVisit.latest(s)
		if i<0:
			if offer_water(): water_porch()
			return
		game.site_work = WireVisit.new()
	else: game.site_work = game.SiteWork.new()
	game.site_work.begin(game,i)

func mark_tag(pick: int):
	if page!="freight_tag" or not s.tags.choose(s,tag_index,pick): return
	if tag_index==0 and (game.survey or game.bluff): game.SiteWork.install(game,0)
	if tag_index==3 and game.cottonwood and game.cottonwood.stage>0: game.SiteWork.install(game,3)
	if tag_index==7 and game.bend_stop: game.bend_stop.paint_pool(pick)
	if tag_index==4 and game.cottonwood: game.cottonwood.settle(s,game.evening)
	if tag_index==1 and game.bluff: game.bluff.settle_home(s,game.evening)
	game.desk_sound(game.CHECK_MARK if pick==0 else game.LOOP_MARK)
	open("freight_tag")
	game.store_progress()

func pack_page(town: int):
	if page!="sketchbook" or not s.sketchbook.pack(s,town): return
	game.desk_sound(game.LEAF)
	game.store_progress()
	open("sketchbook")

func leave_tag():
	if tag_return in ["","boxcar","depot_copy"]: close()
	else: open(tag_return)

func seat_button(i: int, parent = null):
	var extra := ""
	if s.seats.reunited[i]:
		extra = "    •    Reunion on Day %d"%s.seats.reunited[i]
	elif s.seats.choices[i]>=0:
		extra = "    •    Plan reunion" if s.celebrated else "    •    Revisit"
	button(parent if parent else sheet,"Window seat    /    "+s.letters.WRITERS[i]+extra,visit_seat.bind(i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func visit_seat(i: int):
	if not s.seats.available(s,i):
		return
	first_ride = false
	seat_index = i
	seat_return = page
	open("seat")

func leave_seat():
	if seat_return=="":
		close()
	else:
		open(seat_return)

func share_seat(pick: int):
	if page!="seat" or not s.seats.choose(s,seat_index,pick):
		return
	if seat_index==4 and game.cottonwood: game.cottonwood.settle(s,game.evening)
	if seat_index==1 and game.bluff: game.bluff.settle_home(s,game.evening)
	game.play_effect(preload("res://audio/clack.wav"))
	open("seat")
	game.store_progress()

func switch_ride():
	first_ride = not first_ride
	open("seat")

func next_reunion(i: int):
	if seat_return=="answer":
		letter_index = i
		letter_route = i/3
	first_ride = false
	seat_index = i
	open("seat")

func show_carriage(i: int):
	if i not in range(9) or 0 in s.seats.reunited: return
	seat_index = i
	if seat_return=="answer":
		letter_index = i
		letter_route = i/3
	open("carriage")

func invite_pair(i: int):
	if page=="carriage" and not game.moving and s.introductions.invite(s,i):
		game.store_progress()
		open("carriage")

func window_seat():
	var i := seat_index
	var book = s.seats
	var story: Array = book.STORIES[i]
	var pick: int = book.choices[i]
	var ticket: bool = s.celebrated and pick>=0 and not first_ride and seat_return not in ["tales","festival"]
	var date: int = book.reunited[i]
	heading(("Reunion with " if ticket and date else "A seat beside ")+s.letters.WRITERS[i])
	var card := panel(sheet,"fff1d4",14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",20)
	card.add_child(row)
	row.add_child(preload("res://reunion_card.gd").new(self,i) if ticket else preload("res://coach_window.gd").new(self,i))
	var column := VBoxContainer.new()
	row.add_child(column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",10)
	var town: String = s.TOWNS[i/3]
	var day: int = date if ticket and date else book.days[i]
	label(column,town+("    /    Day %d"%day if day else "    /    1887"),19,RED,true)
	var reunion: Array = book.REUNIONS[i]
	var message: String = reunion[pick+1] if ticket and date else "“"+story[0]+"”"
	var note := label(column,message,18,INK)
	note.custom_minimum_size.x = 386
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(column,reunion[0]+"    •    "+s.TOWNS[i%3]+" freight" if ticket and date else book.baggage(s,i),15,GREEN,true)
	if ticket and date:
		label(sheet,"On your first ride    /    "+story[1][pick],17,GREEN,true)
		button(sheet,"Remember the first ride",switch_ride)
		if not game.moving:
			sheet.add_theme_constant_override("separation",6)
			button(sheet,"Read the reply" if s.keepsakes.dates[i] else "Pass it on    /    "+reunion[0],open.bind("keepsake"))
		if not game.moving and book.reunited.count(0)==0:
			var other := (i+1)%9
			sheet.add_theme_constant_override("separation",6)
			button(sheet,"Shared carriage    /    "+s.introductions.names(s,i),show_carriage.bind(i))
			button(sheet,"Next keepsake    /    "+s.letters.WRITERS[other],next_reunion.bind(other),RED)
		elif not game.moving:
			for step in range(1,9):
				var other := (i+step)%9
				if not book.reunited[other] and book.available(s,other):
					button(sheet,"Next reunion    /    "+s.letters.WRITERS[other],next_reunion.bind(other),RED)
					break
	elif pick<0:
		copy("Choose a moment to remember. You can also come back later.")
		for n in 2:
			button(sheet,story[1][n],share_seat.bind(n),GREEN if n==0 else RED)
	else:
		label(sheet,story[1][pick],19,GREEN,true)
		copy(book.outcome(i))
		if i==1 and (game.moving or not game.bluff):
			label(sheet,"Visit the tile on the Red Bluff line    /    6 at the station" if game.bluff else "Open the General Store to visit Elena’s home.",16,GREEN,true)
		if first_ride:
			button(sheet,"Return to the reunion" if date else "Plan a reunion",switch_ride)
		elif ticket:
			if s.district.pledge>=0:
				copy("Finish the donated trip before inviting a passenger back.")
			else:
				button(sheet,"Preview reunion    /    "+town+" passengers    •    "+s.TOWNS[i%3]+" freight",preview_route.bind(i),RED)
	if i==1 and pick>=0 and game.bluff and not game.moving and not ticket:
		button(sheet,"See Elena’s tile",view.bind(game.ortega_tile_view),RED)
	if not ticket: home_note_button(i)
	var back := "Back to the train"
	if seat_return=="west":
		back = "Back to Red Bluff"
	elif seat_return=="answer":
		back = "Back to the letter"
	elif seat_return=="note_index":
		back = "Back to passenger notes"
	elif seat_return=="passenger_book":
		back = "Back to the passenger book"
	elif seat_return=="register":
		back = "Back to the register"
	elif seat_return=="festival":
		back = "Back to the fair"
	elif seat_return=="tales":
		back = "Back to the tale"
	elif seat_return=="waybill":
		back = "Back to the waybill"
	button(sheet,back+"    /    Esc",leave_seat,INK)

func letters():
	sheet.add_theme_constant_override("separation",7)
	heading("Letters from "+s.TOWNS[letter_route]+"    /    %d of 9 answered"%s.letters.count())
	for i in 3:
		var received: bool = s.stamps[letter_route]>i
		var title := "No. %d     /     %s"%[i+1,s.PEOPLE[letter_route][i]]
		var index := letter_route*3+i
		if received:
			var status := "Read" if s.letters.dates[index] else ("Waiting" if s.letters.draft>=0 and s.letters.draft/2==index else "Answer")
			button(sheet,title+"    •    "+status,read_letter.bind(index),GREEN if s.letters.dates[index] else RED)
		else:
			label(sheet,title,18,GREEN,true)
		if received:
			copy(s.LETTERS[letter_route][i])
		elif s.stamps[letter_route]==i:
			copy(s.charter.story(s,letter_route) if s.charter.held[letter_route] else "Send %s with this group to earn the next stamp."%s.CARGO[letter_route][i].to_lower())
		else:
			copy("Awaiting earlier deliveries.")
	button(sheet,"Next town    /    "+s.TOWNS[(letter_route+1)%3],next_route)
	if s.celebrated:
		button(sheet,"Dedication ticket    /    The first night train",open.bind("finale"),RED)
	button(sheet,"Back to Main Street",open.bind("town"),INK)

func next_route():
	letter_route = (letter_route+1)%3
	open("letters")

func construct():
	close()
	game.act(4)
	if s.level==4:
		game.sunset = true
		game.evening = 1
		game.lighting()
		open("finale")

func counter_tile():
	var i: int = guide.selected
	var guest: String = s.letters.WRITERS[i]
	var pick: int = s.seats.choices[i]
	var painted: bool = (s.charter.tiles & (1<<i))!=0
	heading(guest+"    /    "+s.TOWNS[i/3])
	var card := panel(sheet,"fff1d4",16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	card.add_child(row)
	var art := AtlasTexture.new()
	art.atlas = game.Tiles.ART
	var cell := Vector2(i,pick) if painted else Vector2(9,0)
	var width := art.atlas.get_width()/10.
	art.region = Rect2(cell*width,Vector2.ONE*width)
	var picture := TextureRect.new()
	picture.texture = art
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(128,128)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text)
	label(text,"Tile %d of 9    /    "%(i+1)+("First light" if painted else "Reserved"),17,RED,true)
	var story: Array = s.seats.STORIES[i]
	var quote := label(text,s.charter.FIRST_LIGHT[i][pick] if painted else "“"+story[0]+"”",18,INK)
	quote.custom_minimum_size.x = 345
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if pick<0:
		copy("Choose a memory from the first ride. It will shape the tile when you light the lamp together.")
		for n in 2:
			button(sheet,story[1][n],choose_tile.bind(i,n))
	else:
		label(sheet,"At the window    /    "+story[1][pick],17,GREEN,true)
		copy(s.seats.outcome(i))
		button(sheet,("Invite again    /    " if painted else "Invite ")+guest+"    /    Dedication ticket",invite_guest.bind(i),RED)
	button(sheet,"Back to the counter    /    Esc",close,INK)

func choose_tile(i: int, pick: int):
	if page!="tile" or guide.selected!=i or not s.seats.choose(s,i,pick): return
	if i==1 and game.bluff: game.bluff.settle_home(s,game.evening)
	game.play_effect(preload("res://audio/clack.wav"))
	open("tile")
	game.store_progress()

func browse_tales():
	var n: int = s.charter.tales.number(night_picks)
	read_tale(n if n>=0 else tale_index)

func show_postscripts(n := -1):
	if n>=0: tale_index = n
	open("postscripts")
	game.desk_sound(game.UNFOLD if s.charter.tales.postscript(s,s.charter.tales.TALES[tale_index][2]) else game.LEAF)

func read_tale(n: int):
	var current := get_viewport().gui_get_focus_owner()
	var keep: String = current.text if page=="tales" and current is Button else ""
	game.desk_sound(game.LEAF,0.96 if n<tale_index else 1.0)
	tale_index = n
	open("tales")
	for row in sheet.get_children():
		if row is HBoxContainer:
			for link in row.get_children():
				if link.text==keep:
					link.grab_focus()
					return

func choose_trio(n: int):
	before_fill.clear()
	night_picks = s.charter.tales.guests(n)
	open("finale")
	tale_button.get_node(tale_button.focus_previous).grab_focus()

func lamp_invitations():
	sheet.add_theme_constant_override("separation",3)
	heading("Who lights the first lamp?")
	copy("Finish a ride with a guest to set a tile at the ticket counter. Each design recalls your first ride together.")
	button(sheet,"Stationmaster    /    All aboard for home",invite_guest.bind(-1),INK)
	for i in 9:
		var pick: int = s.seats.choices[i]
		if pick<0: continue
		var guest: String = s.letters.WRITERS[i]
		var prompt: String = s.seats.STORIES[i][1][pick]
		if s.charter.tiles & (1<<i): prompt += "    ✓"
		button(sheet,guest+"    /    "+prompt,invite_guest.bind(i),RED if i==s.charter.lamp_guest else GREEN)
	button(sheet,"Back to the ticket    /    Esc",open.bind("finale"),INK)

func invite_guest(i: int):
	if page not in ["first_lamp","tile"] or not s.charter.invite(s,i): return
	open("finale")
	game.store_progress()

func leave_dedication():
	if s.celebrated:
		open("letters")
	else:
		acknowledge()

func acknowledge():
	s.celebrated = true
	close()
	game.store_progress()

func leave_settings():
	if cover.visible: cover.return_to_cover()
	else: open("menu")

func settings(index: int):
	match index:
		5: game.act(5)
		6: game.toggle_sound()
		7: game.cycle_ambience()
		8: game.porch_music.cycle(game)
	var prefix: String = ["Graphics","Sound","Ambience","Station music"][index-5]
	var values := [["Eco","Balanced","Ultra"][game.quality],"Off" if game.muted else "On",game.ambience.LEVELS[game.ambience.level],game.porch_music.LEVELS[game.porch_music.level]]
	for node in sheet.find_children("*","Button",true,false):
		if node.text.begins_with(prefix):
			node.text = prefix+"    /    "+values[index-5]
			node.grab_focus()
			break

func flag_button():
	button(sheet,"Fair bunting    /    %d of 18 pennants"%s.fair.flags.count(),open.bind("bunting"))

func fair_board():
	var fair = s.fair
	heading("Valley fair    /    $%d"%s.funds)
	if not fair.ready():
		copy("Send two shipments to a town, build its venue, then bring two groups by passenger train. Mix destinations to do both on one trip.")
	for i in 3:
		var title: String = s.TOWNS[i]+"    /    "+fair.VENUES[i]
		if fair.built[i]:
			label(sheet,title+"    •    Guests %d/2"%fair.guests[i],17,GREEN,true)
			copy(fair.NEWS[i][fair.guests[i]-1] if fair.guests[i] else fair.PERKS[i])
		else:
			var line := "%s    •    Freight %d/2    •    $%d"%[title,fair.loads[i],fair.PRICE]
			button(sheet,line,build_venue.bind(i),RED).disabled = not fair.can_build(i,s.funds)
			if s.manifest[0]==i and fair.can_build(i,s.funds):
				copy("Building now switches this ticket to "+fair.GUESTS[i][0]+".")
			else:
				copy(fair.PERKS[i])
	if fair.opened:
		button(sheet,"Inés’s cider recipes",open.bind("cider"))
	if fair.ready():
		button(sheet,"Revisit the fair" if fair.opened else "Open the fair",festival,RED)
	flag_button()
	letter_button()
	button(sheet,"Back",close,INK)

func build_venue(i: int):
	if s.build_venue(i):
		if i==2 and game.scenery.crane.level==1.: game.scenery.crane.start()
		game.build_shop(4)
		game.play_effect(preload("res://audio/bell.wav"))
		close()
		game.store_progress()

func cider_story():
	var c = s.cider
	var index: int = guide.selected
	heading(c.ORDERS[index][0])
	label(sheet,"Inés’s shipping labels    /    Order %d"%(index+1),19,GREEN,true)
	for i in 3:
		var town: int = c.ROUTES[index][i]
		label(sheet,"%s from %s    →    %s"%[c.FLAVORS[i],s.TOWNS[i],s.TOWNS[town]],18,["993822","19664f","32558d"][town],true)
	copy(c.ORDERS[index][2])
	button(sheet,"Back to the cider stall",close,INK)

func cider_book():
	heading("Inés’s cider recipes")
	if s.fair.recipes==7:
		copy("The coppersmith has fitted a tap to the new urn. Inés keeps the cider warm for the last train home.")
	else:
		copy("Send both paid bookings to the same town to earn its mug. Collect all three for a copper urn. Donations do not earn mugs.")
	for town in 3:
		var recipe: Array = s.fair.CIDER[town]
		label(sheet,s.TOWNS[town]+"    /    "+recipe[0],18,GREEN,true)
		if s.fair.wants_recipe(town):
			copy(recipe[1]+"    •    "+recipe[2])
		else:
			copy(recipe[3])
	if s.fair.recipes==7:
		button(sheet,"Cider orders    /    %d of 6 filled"%s.cider.filled(),open.bind("orders"))
	button(sheet,"Visit the cider stall",view.bind(game.cider_view),RED)
	button(sheet,"Back to the fair",open.bind("fair"),INK)

func festival():
	s.fair.opened = true
	game.sunset = true
	game.evening = 1
	game.lighting()
	game.street_view()
	if not game.muted:
		game.start_waltz()
	open("festival")
	game.store_progress()

func north_row():
	var d = s.district
	heading("North Row    /    $%d"%s.funds)
	if s.replies==7:
		button(sheet,"Copper Hotel    /    %d of 3 signatures"%s.hotel.signatures(),open.bind("hotel"))
	if d.stories()==9:
		button(sheet,"Railway mail    /    "+("%d of 3 replies"%s.replies_count() if s.mail_open else "Build a mail desk"),open.bind("mail"))
	else:
		copy("Fund a site, then donate two bookings on separate trains. A donation replaces one fare. The other still pays." if d.stage.count(3)<3 else "Sponsor an outing or choose a trip for the Gazette.")
	for i in 3:
		var site: String = d.NAMES[i]
		if d.stage[i]==0:
			button(sheet,"Fund %s    /    $%d"%[site,d.COST[i]],fund.bind(i)).disabled = s.funds<d.COST[i]
			copy(d.LETTER[i])
		else:
			var job: Array = d.job(i)
			var name_text: String = s.TOWNS[job[1]]
			var task := "Excursion" if d.stage[i]==3 else "Request %d / 2"%d.stage[i]
			if d.pledge==i:
				button(sheet,"Cancel donation    /    "+site,cancel_donation,INK)
			else:
				var prefix := "Donate" if d.pledge<0 else "Switch to"
				button(sheet,"%s    /    %s    •    %s"%[prefix,site,task],donate.bind(i),RED)
			copy("%s    •    %s to %s"%[job[2],s.TASKS[job[0]],name_text])
	if d.publishing():
		button(sheet,"Gazette    /    %d of 9 stories"%d.stories(),open.bind("gazette"))
	button(sheet,"Visit North Row",visit_row)
	button(sheet,"Valley fair and letters",open.bind("fair"))
	button(sheet,"Back",close,INK)

func hotel():
	sheet.add_theme_constant_override("separation",6)
	var inn = s.hotel
	heading("Copper Hotel    /    $%d"%s.funds)
	if s.album.count()==3:
		button(sheet,"Traveling exhibition    /    "+("%d of 6 routes"%s.show.different() if s.show.funded else "Build a gallery"),open.bind("exhibition"))
	else:
		copy("Furnish a room once. Bring a guest, deliver a parcel, then take them home for $18 extra. Use paid fares on separate days. You can help two guests on one trip.")
	for i in 3:
		var title := "%s    /    %s"%[s.TOWNS[i],inn.traveler(i)]
		if inn.rooms[i]==inn.CLOSED:
			button(sheet,"Furnish    /    %s    •    $%d"%[title,inn.COST[i]],furnish.bind(i)).disabled = s.funds<inn.COST[i]
		else:
			var freight: bool = inn.rooms[i]==inn.VISITING
			var target: String = s.TOWNS[inn.shipment(i) if freight else i]
			var line := "%s    •    %s to %s"%[inn.task(i),"Freight" if freight else "Passengers",target]
			if inn.making[i]>=0: line = "Send "+inn.WORKS[inn.making[i]][0]+"    •    Choose freight"
			var entry := button(sheet,title+"    ›\n"+line,meet_guest.bind(i))
			if i==guest_page:
				guest_focus = entry
	if s.district.pledge>=0:
		copy("Hotel stays pause during donated trips.")
	if inn.signatures()==3:
		button(sheet,"Rosa’s camera    /    %d of 3 prints"%s.album.count(),open.bind("album"),RED)
	button(sheet,"Read the guestbook    /    %d of 3"%inn.signatures(),open.bind("guestbook"))
	button(sheet,"Visit the balcony",view.bind(game.hotel_view))
	button(sheet,"Back to North Row",open.bind("town"),INK)

func meet_guest(room: int):
	guest_page = room
	open("guest")

func guest_card():
	var inn = s.hotel
	var room := guest_page
	heading(inn.traveler(room))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",22)
	sheet.add_child(row)
	var photo := TextureRect.new()
	var print_atlas := AtlasTexture.new()
	print_atlas.atlas = preload("res://art/guests.png")
	print_atlas.region = Rect2(room*320,0,320,420)
	print_atlas.filter_clip = true
	photo.texture = print_atlas
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.custom_minimum_size = Vector2(240,315)
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel(row,"70432a",5).add_child(photo)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",14)
	row.add_child(column)
	var count: int = inn.stays[room]
	label(column,"%s    /    %d %s"%[s.TOWNS[room],count,"stay" if count==1 else "stays"],17,RED,true)
	var note := label(column,"“"+inn.letter(room)+"”",18,INK)
	note.custom_minimum_size.x = 345
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(column,inn.task(room),18,GREEN,true)
	if count>0:
		var caption := "Workroom    /    %d of 3 pieces"%inn.finished(room)
		if inn.making[room]>=0: caption = "Workroom    /    Send "+inn.WORKS[inn.making[room]][0]
		button(sheet,caption,open.bind("workroom"))
	var key: int = s.hotel_preview(room)
	if key>=0:
		var p := floori(key/3.0)
		var f := key%3
		label(column,"Passengers to "+s.TOWNS[p]+"\nFreight to "+s.TOWNS[f],16,INK)
		var other: int = s.hotel_job(0,p) if inn.rooms[room]==inn.VISITING else s.hotel_job(1,f)
		if other>=0:
			label(column,"Also    /    "+inn.task(other),16,GREEN)
		button(sheet,"Preview this trip    /    +$%d"%s.pair_quote(p,f),preview_route.bind(key),RED)
	else:
		copy("Hotel stays pause during donated trips. Cancel the donation in Town to plan this trip.")
	button(sheet,"Back to the hotel",open.bind("hotel"),INK)

func clear_fiddle():
	if fiddle:
		fiddle.stop()
		fiddle.queue_free()
		fiddle = null
		listen_button = null

func fiddle_caption():
	if not fiddle: return
	if game.muted:
		fiddle.stop()
		listen_button.text = "Unmute    /    M"
	else:
		var part: String = ["River drone","Orchard strings","Bandstand horn"][s.hotel.homes[guide.selected]]
		listen_button.text = ("Stop" if fiddle.playing else "Listen")+"    /    L    •    "+part+"    •    M to mute"

func play_fiddle():
	if not fiddle: return
	if game.muted: game.toggle_sound()
	elif fiddle.playing: fiddle.stop()
	else:
		game.chime.silence()
		game.band.stop()
		fiddle.play()
	fiddle_caption()

func souvenir():
	var inn = s.hotel
	var item: int = guide.selected
	var town: int = inn.homes[item]
	heading(inn.WORKS[item][0])
	var print_atlas := AtlasTexture.new()
	print_atlas.atlas = game.Model.Keepsakes.PRINT
	print_atlas.region = Rect2(256*(item%3),112*(item/3),256,112)
	print_atlas.filter_clip = true
	var picture := TextureRect.new()
	picture.texture = print_atlas
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 154
	sheet.add_child(picture)
	copy(inn.WORKS[item][1])
	label(sheet,"A letter from %s to %s"%[s.TOWNS[town],inn.GUEST[item/3]],19,GREEN,true)
	copy("“"+inn.THANKS[item][town]+"”")
	if item/3==1:
		fiddle = AudioStreamPlayer.new()
		fiddle.stream = load("res://audio/fiddle_%d_%d.ogg"%[item%3,town])
		fiddle.volume_db = -4.
		fiddle.finished.connect(fiddle_caption)
		add_child(fiddle)
		listen_button = button(sheet,"",play_fiddle,RED)
		fiddle_caption()
	button(sheet,"Back to the balcony",close,INK)

func workroom():
	var inn = s.hotel
	var room := guest_page
	var item: int = inn.making[room]
	var supply: int = inn.shipment(room)
	heading("%s’s workroom    /    %d of 3"%[inn.GUEST[room],inn.finished(room)])
	if item>=0:
		label(sheet,inn.WORKS[item][0],20,GREEN,true)
		copy(inn.WORKS[item][1])
		copy("Take %s home to %s. The freight stop on that train keeps the original. Choose a town to preview the trip."%[inn.GUEST[room],s.TOWNS[room]])
		if inn.finished(room)==2:
			copy("The town with the most originals inspires the last guestbook page. Send one to each and all three towns share it.")
		for f in 3:
			var ending: String = s.guestbook_preview(room,f)
			var place: String = "Send to "+s.TOWNS[f]
			if ending!="": place += "    /    "+ending
			button(sheet,place,preview_route.bind(3*room+f)).disabled = s.district.pledge>=0
	else:
		if inn.finished(room)<3:
			copy("On a return visit, send %s via %s. The passengers on that train bring a story. Choose new passengers for each piece."%[inn.PARCEL[room].to_lower(),s.TOWNS[supply]])
		for p in 3:
			var i := 3*room+p
			var home: int = inn.homes[i]
			if home>=0:
				label(sheet,inn.WORKS[i][0]+"    /    "+s.TOWNS[home],18,GREEN,true)
				copy(inn.WORKS[i][1]+" "+inn.HOMES[room][home])
			else:
				var title: String = inn.WORKS[i][0]+"    /    "+s.TOWNS[p]+" passengers"
				if inn.rooms[room]==inn.VISITING:
					button(sheet,title,preview_route.bind(3*p+supply)).disabled = s.district.pledge>=0
				else: label(sheet,title,17,INK)
		if inn.finished(room)<3 and inn.rooms[room]!=inn.VISITING and s.district.pledge<0:
			var action := "Welcome " if inn.rooms[room]==inn.READY else "Take home    /    "
			button(sheet,action+inn.GUEST[room],preview_route.bind(s.hotel_preview(room)),RED)
	if s.district.pledge>=0: copy("Hotel work waits during donations.")
	if inn.finished(room): button(sheet,"See the balcony pictures",view.bind(game.keepsake_view.bind(room)),RED)
	button(sheet,"Back to "+inn.GUEST[room],open.bind("guest"),INK)

func watch_return():
	preview_route(s.lost.route())
	planner.watch_return = true

func preview_route(key: int):
	preview_cell = key
	open("planner")

func furnish(room: int):
	if s.furnish(room):
		game.build_shop(4)
		game.play_effect(preload("res://audio/bell.wav"))
		open("hotel")
		game.store_progress()

func guestbook():
	var inn = s.hotel
	heading("The hotel guestbook")
	if inn.signatures()==3:
		copy("The night crew hangs Rosa’s photograph over Nell’s quilt. Upstairs, the girl with the mended fiddle plays them a waltz.")
	for i in 3:
		var count := "%d stays"%inn.stays[i] if inn.stays[i]!=1 else "1 stay"
		if inn.stays[i]>0 or inn.rooms[i] in [inn.VISITING,inn.PACKED]:
			var action := "Read story" if inn.last_page(i)<0 else "Story & last page"
			button(sheet,"%s    /    %s    •    %s"%[inn.GUEST[i],count,action],read_stay.bind(i))
		else:
			label(sheet,inn.GUEST[i],18,GREEN,true)
		if inn.stays[i]>0:
			copy(inn.ENTRY[i])
		elif inn.rooms[i]==inn.PACKED:
			copy(inn.DEPARTURE[i])
		elif inn.rooms[i]==inn.VISITING:
			copy(inn.ARRIVAL[i])
		else:
			copy("A blank page awaits the first visit from "+s.TOWNS[i]+".")
	button(sheet,"Back to the hotel",open.bind("hotel"),INK)

func read_stay(room: int):
	guest_page = room
	open("stay")

func mail_desk():
	heading("Railway mail    /    $%d"%s.funds)
	copy("Freight brings back a mailbag for the same town. Send paying passengers there on a later train for $12 extra. Their train brings back the next bag from its freight stop.")
	if not s.mail_open:
		copy("Edith’s readers want to write back. A sorting desk will fit under the depot awning, beside the ticket window.")
		button(sheet,"Build the mail desk    /    $%d"%s.MAIL_COST,build_mail,RED).disabled = s.funds<s.MAIL_COST
	else:
		copy("Donated trips leave the bag at the depot. There’s no deadline.")
		label(sheet,"Waiting for the first shipment" if s.mail_town<0 else "Next bag    /    "+s.TOWNS[s.mail_town],18,RED)
		for i in 3:
			if s.replies & (1<<i):
				copy(s.TOWNS[i]+"    •    "+s.REPLIES[i])
			else:
				label(sheet,s.TOWNS[i]+"    /    Awaiting a delivery",16,INK)
		if s.replies==7:
			button(sheet,"Postmark album    /    %d of 9"%s.postmarks.count(),open.bind("postmarks"),RED)
		button(sheet,"Visit the mail desk",view.bind(game.mail_view))
	button(sheet,"Back to North Row",open.bind("town"),INK)

func build_mail():
	if s.open_mail():
		game.scenery.show_mail(0)
		game.play_effect(preload("res://audio/bell.wav"))
		game.store_progress()
		open("mail")

func gazette():
	var d = s.district
	var c = d.clippings
	var town: String = s.TOWNS[edition]
	heading(town+" Gazette")
	if d.printed[edition]==7:
		label(sheet,"Freight to "+town+" earns $4 extra.",16,RED)
	else:
		copy("Give a group free passage to "+town+" and book the listed freight. Three stories earn $4 more per shipment here.")
	for i in 3:
		if d.published(i,edition):
			var index := edition*3+i
			var verb := "Reply" if c.delivered(index) else "Clip"
			button(sheet,verb+"    /    "+c.HEADLINES[index],read_clipping.bind(i))
		else:
			button(sheet,"Book    /    "+d.OUTINGS[i],donate.bind(i,edition),RED)
			copy("%s to %s"%[d.LOADS[i][edition],s.TOWNS[d.shipment(i,edition)]])
	gazette_focus = 3
	if c.count()==9:
		button(sheet,"Extra edition    /    The waiting room",open.bind("extra"),RED)
	else:
		var next: int = c.next_story(d,edition)
		var hint := "Print another story"
		if next>=0:
			hint = "Clip a story in "+s.TOWNS[next/3]
			if next/3==edition:
				gazette_focus = next%3
		if gazette_focus==3:
			gazette_focus = 4 # Next edition if all three stories here have replies.
			for i in 3:
				if not d.published(i,edition):
					gazette_focus = i
					break
		if d.stories()>0:
			label(sheet,hint+"    /    %d of 9 replies"%c.count(),16,RED)
	button(sheet,"Visit the newsstand",view.bind(game.press_view))
	button(sheet,"Next edition    /    "+s.TOWNS[(edition+1)%3],next_edition)
	if guide.reading: button(sheet,"Back to the stand    /    Esc",close,INK)
	else: button(sheet,"Back to North Row",open.bind("town"),INK)

func read_clipping(site: int):
	clipping_site = site
	missed_reader = -1
	open("clipping")

func send_clipping(reader: int):
	var c = s.district.clippings
	if c.send(s.district,edition*3+clipping_site,reader):
		game.store_progress()
		missed_reader = -1
	else:
		missed_reader = reader
	open("clipping")

func clipping():
	var d = s.district
	var c = d.clippings
	var index := edition*3+clipping_site
	heading(c.HEADLINES[index])
	label(sheet,s.TOWNS[edition]+" Gazette    /    "+d.OUTINGS[clipping_site],16,RED)
	copy(d.NOTES[clipping_site][edition])
	sheet.add_child(HSeparator.new())
	if c.delivered(index):
		var reader: int = c.OWNER[index]
		label(sheet,c.BYLINES[reader]+"    /    %d of 9 replies"%c.count(),18,GREEN,true)
		copy("“"+c.REPLIES[index]+"”")
		if c.count()==9:
			button(sheet,"Read the extra edition",open.bind("extra"),RED)
	else:
		label(sheet,"Who asked for this clipping?",19,GREEN,true)
		for i in 3:
			button(sheet,c.READERS[i]+"    /    "+c.REQUESTS[index][i],send_clipping.bind(i))
		if missed_reader>=0:
			copy(c.READERS[missed_reader]+" asked for a different story. Try another reader.")
		else:
			copy("Match the story to a request. Nine replies unlock Edith’s extra edition.")
	if guide.reading: button(sheet,"Back to the stand    /    Esc",close,INK)
	else: button(sheet,"Back to "+s.TOWNS[edition]+" Gazette",open.bind("gazette"),INK)

func extra_edition():
	heading("The waiting room")
	label(sheet,"THE VALLEY GAZETTE     /     EXTRA     /     1887",16,RED)
	sheet.add_child(preload("res://woodcut.gd").new(3))
	copy("At six this evening a stranger missed the train. At seven he was still here, reading a red cloth book that Edith had left on the bench.")
	copy("Nine stories on the left, nine letters on the right. He turned back to the first page and took a pencil from his pocket.")
	copy("“There’s room at the bottom,” he said. “May I write to Nell?”")
	if guide.reading: button(sheet,"Back to the stand    /    Esc",close,INK)
	else: button(sheet,"Back to the Gazette",open.bind("gazette"),INK)

func next_edition():
	edition = (edition+1)%3
	open("gazette")

func fund(site: int):
	if s.fund(site):
		game.build_shop(4)
		game.play_effect(preload("res://audio/bell.wav"))
		open("town")
		game.store_progress()

func donate(site: int, destination := -1):
	if s.donate(site,destination):
		if s.district.publishing():
			edition = s.manifest[0]
		game.loading[s.district.job(site)[0]].begin()
		close()
		game.store_progress()

func cancel_donation():
	s.district.cancel()
	close()
	game.store_progress()

func visit_row():
	view(game.row_view)

func favorites():
	var book = game.view_book
	heading("Favorite views")
	copy("Save this angle to a number. Press 7, 8 or 9 on the railway to return, even with the controls hidden.")
	label(sheet,"Here now    /    "+book.caption(book.snapshot(game)),18,RED,true)
	for i in 3:
		var slot: Array = book.slots[i]
		var number := str(7+i)
		if slot.is_empty():
			button(sheet,"Save here    /    "+number,save_view.bind(i))
		elif book.wait_for_depot(i,game):
			label(sheet,number+"    /    "+book.caption(slot)+"    •    At the depot",17,GREEN)
			button(sheet,"Replace    /    "+number,save_view.bind(i))
		else:
			button(sheet,"Return    /    "+number+"    •    "+book.caption(slot),recall_view.bind(i),RED)
			button(sheet,"Replace    /    "+number,save_view.bind(i))
	button(sheet,"Back to Views    /    Esc",open.bind("views"),INK)

func save_view(slot: int):
	var book = game.view_book
	book.slots[slot] = book.snapshot(game)
	favorite_slot = 0
	for i in slot:
		favorite_slot += 1 if book.slots[i].is_empty() or book.wait_for_depot(i,game) else 2
	open("favorites")
	game.save_options()
	game.play_effect(preload("res://audio/clack.wav"))

func recall_view(slot: int):
	close()
	game.view_book.recall(slot,game)

func view(change: Callable):
	close()
	change.call()
	game.update_view()

func album():
	var book = s.album
	heading("The Copper Hotel album")
	if book.count()==3:
		copy("Nell binds your prints in a piece of her quilt. As the girl plays Julián’s tune, Rosa passes the album down the table. For once, the night crew gets to watch the train go by.")
		var binding := Control.new()
		binding.custom_minimum_size = Vector2(512,22)
		binding.draw.connect(quilt.bind(binding))
		sheet.add_child(binding)
		var strip := HBoxContainer.new()
		sheet.add_child(strip)
		for i in 3:
			mount(strip,i,Vector2(166,94))
		button(sheet,"Traveling exhibition",open.bind("exhibition"))
		button(sheet,"Play the valley waltz" if not game.muted else "Waltz    /    Sound is off",game.start_waltz,RED).disabled = game.muted
	else:
		copy("Rosa leaves you her camera. Choose a scene, then dispatch any train. It will pause for you to frame the picture. Each trip carries one glass plate.")
	for i in 3:
		var taken: bool = book.plates[i]!=""
		var title: String = book.SCENE[i]+("    /    See print" if taken else "    /    Plan photograph")
		button(sheet,title,select_plate.bind(i))
	if book.selected>=0:
		button(sheet,"Cancel next shot    /    "+book.SCENE[book.selected],plan.bind(-1),RED)
	button(sheet,"Back to the hotel",open.bind("hotel"),INK)

func select_plate(i: int):
	if s.album.plates[i]=="":
		plan(i)
	else:
		photo_page = i
		open("print")

func plan(i: int):
	if s.plan_photo(i):
		close()
		game.store_progress()

func mount(parent, i: int, size: Vector2):
	var picture := TextureRect.new()
	picture.texture = ImageTexture.create_from_image(s.album.photo(i))
	picture.custom_minimum_size = size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tone := ShaderMaterial.new()
	tone.shader = preload("res://print.gdshader")
	picture.material = tone
	parent.add_child(picture)

func show_print():
	heading(s.album.SCENE[photo_page])
	mount(sheet,photo_page,Vector2(512,288))
	copy(s.album.NOTES[photo_page])
	button(sheet,"Back to the album",open.bind("album"))
	button(sheet,"Retake next trip    /    Keep this print until then",plan.bind(photo_page),INK)

func quilt(binding: Control):
	# Flying geese pieced from the guests’ three coat colors.
	var step := binding.size.x/24.0
	var cloth := [Color("763548"),Color("33576a"),Color("497953")]
	binding.draw_rect(Rect2(Vector2.ZERO,binding.size),Color("cb964f"))
	for j in 24:
		var x := step*j
		var point := 18.0 if j%2 else 4.0
		var base := 22.0-point
		binding.draw_colored_polygon(PackedVector2Array([Vector2(x,base),Vector2(x+step*0.5,point),Vector2(x+step,base)]),cloth[j%3])
	for y in [2,20]:
		binding.draw_dashed_line(Vector2(0,y),Vector2(binding.size.x,y),Color(CREAM),1,4)

func tour_hint() -> String:
	if s.show.leg==0:
		return "Choose two different towns to start a tour."
	return "Passengers to %s    •    Freight to %s."%[s.TOWNS[s.show.next_town(0)],s.TOWNS[s.show.next_town(1)]]

func exhibition():
	var tour = s.show
	heading("Traveling exhibition    /    $%d"%s.funds)
	if not tour.funded:
		copy("Rosa wants to take your photographs on the road. Build a gallery beside the hotel and each town will send a print back to hang under its lamps.")
		copy("Take paying passengers to the first show and send the plates ahead by freight. Visit all three towns and return the plates to the start.")
		button(sheet,"Build the gallery    /    $%d"%tour.COST,build_gallery,RED).disabled = s.funds<tour.COST
	else:
		copy("Each train takes passengers to a show and sends the plates to the next town by freight. Use paid fares. Other trips leave your route unchanged.")
		label(sheet,"Tour %d    /    %d of 3 stops"%[tour.circuits+1,tour.leg],19,GREEN,true)
		copy(tour_hint() if s.district.pledge<0 else "Donated trips pause the tour. Finish or cancel the donation to resume.")
		for i in 3:
			if tour.mounted() & (1<<i):
				copy(s.TOWNS[i]+"    •    "+tour.NOTES[i])
		button(sheet,"Visit the gallery",view.bind(game.gallery_view),RED)
		button(sheet,"Route book    /    %d of 6 routes"%tour.different(),open.bind("routes"))
		button(sheet,"Back to the train",close,INK)
	button(sheet,"Back to the hotel",open.bind("hotel"),INK)

func route_book():
	var tour = s.show
	heading("The route book")
	copy("Choose the first pair to set the route. Earn $20 at each of the first two stops. The last pays $75 and a ribbon on a new route or $45 on a repeat.")
	for i in tour.ROUTES.size():
		var order: Array = tour.ROUTES[i]
		var mark := "Done" if tour.finished & (1<<i) else "Open"
		if tour.route==i:
			mark = "On tour"
		copy("%s    •    %s → %s → %s"%[mark,s.TOWNS[order[0]],s.TOWNS[order[1]],s.TOWNS[order[2]]])
	if tour.different()==6:
		copy("Six ribbons hang beneath the prints. “I thought I knew this valley,” she says. “Then we went the other way.”")
		button(sheet,"Telegraph    /    Connect the valley",open.bind("wire"),RED)
	button(sheet,"Back to the exhibition",open.bind("exhibition"),INK)

func build_gallery():
	if s.open_gallery():
		game.build_shop(4)
		game.play_effect(preload("res://audio/bell.wav"))
		open("exhibition")
		game.store_progress()

func wire_board():
	var wire = s.wire
	heading("Railway telegraph    /    $%d"%s.funds)
	if wire.active()==3:
		copy("The last lamp comes on. A little after midnight the sounder wakes you. Three towns, one word each. GOOD. NIGHT. SOMEWHERE.")
	else:
		copy("Fund a line, send equipment by freight, tap the call sign and bring the operator by train. Use paid fares. A working line adds $24 when both fares go there.")
	for i in 3:
		var town: String = s.TOWNS[i]
		match wire.stage[i]:
			wire.CLOSED:
				button(sheet,"Connect "+town+"    /    $%d"%wire.COST,build_line.bind(i)).disabled = s.funds<wire.COST
			wire.FREIGHT:
				copy("Freight to "+town+"    •    Send "+wire.GEAR[i]+".")
			wire.KEY:
				button(sheet,"Test the line    /    "+town,begin_call.bind(i),RED)
			wire.PASSENGER:
				copy("Passengers to "+town+"    •    Bring "+wire.OPERATOR[i]+" to the key.")
			wire.LIVE:
				label(sheet,town+"    /    On the wire"+("    •    Quilt bonus +$12" if i<s.quilt.given else ""),17,GREEN,true)
				copy(wire.MESSAGE[i])
	if wire.built():
		button(sheet,"Visit the telegraph office",view.bind(game.wire_view))
		if wire.active()==3:
			button(sheet,"Follow the wires",view.bind(game.pole_view))
	button(sheet,"Plan a trip",open.bind("planner"))
	button(sheet,"Back to the train",close,INK)

func build_line(i: int):
	var first: bool = not s.wire.built()
	if s.fund_line(i):
		if first:
			game.build_shop(4)
		game.play_effect(preload("res://audio/bell.wav"))
		open("wire")
		game.store_progress()

func begin_call(i: int):
	wire_town = i
	open("sounder")

func sounder():
	var wire = s.wire
	heading("Call "+s.TOWNS[wire_town])
	copy("Copy the signal below. Use the buttons or the period and minus keys. Take as long as you like.")
	label(sheet,"Call sign      "+wire.marked(wire.CALL[wire_town]),23,GREEN,true)
	key_feedback = label(sheet,"",18,INK)
	key_display(false)
	button(sheet,"Short tap    /    ·",send_mark.bind("."))
	button(sheet,"Long tap    /    —",send_mark.bind("-"))
	button(sheet,"Back to the telegraph",open.bind("wire"),INK)

func key_display(missed: bool):
	var wire = s.wire
	var code: String = wire.typed[wire_town]
	key_feedback.text = "Sent    "+(wire.marked(code) if code!="" else "…")
	if missed:
		key_feedback.text += "     Try that tap again."

func send_mark(mark: String):
	if page!="sounder":
		return
	var wire = s.wire
	if not wire.tap(wire_town,mark):
		key_display(true)
		return
	game.play_effect(preload("res://audio/dot.wav") if mark=="." else preload("res://audio/dash.wav"))
	if wire.stage[wire_town]==wire.PASSENGER:
		open("wire")
	else:
		key_display(false)
	game.store_progress()

func library_board():
	var books = s.library
	sheet.add_theme_constant_override("separation",6)
	heading("Traveling library    /    %d of 9"%books.count())
	if not books.funded:
		copy("Three telegrams arrive before breakfast. The school wants a star chart, the clinic wants a songbook and Edith asks if the trees in the orchard have names.")
		copy("Edith has an idea. Build a lending desk under the telegraph key and let the books travel by train.")
		button(sheet,"Build the lending desk    /    $%d"%books.COST,build_library,RED).disabled = s.funds<books.COST
		copy("Station funds    /    $%d"%s.funds)
	else:
		if books.count()==9:
			sheet.add_theme_constant_override("separation",4)
			copy("The children bound your telegrams into a fourth book. They’ve written your name on the first page.")
			button(sheet,"Children’s almanac    /    "+("%d of 9 pages"%s.almanac.pages.size() if s.almanac.funded else "A note from Edith"),open.bind("almanac"),RED)
		else:
			copy("Pack one book for freight. Each town holds one. Return it with paid passengers on a later train. Match fares to swap books.")
		if s.district.pledge>=0:
			copy("Donated trips pause both readings and book deliveries.")
		else:
			copy("First reading +$30    •    Repeat +$12    •    Full shelf? Books wait.")
		for i in 3:
			var town: int = books.held.find(i)
			var title: String = books.TITLES[i]
			var visits := []
			for t in 3:
				if not books.read_before(t,i):
					visits.append(s.TOWNS[t])
			if town>=0:
				button(sheet,title+"    /    Passengers to "+s.TOWNS[town],plan_reading.bind(town))
			elif books.packed==i:
				button(sheet,"Unpack "+title+"    /    On the cart",pack_book.bind(-1),RED)
			else:
				button(sheet,"Pack "+title,pack_book.bind(i))
			label(sheet,"    "+("Still to visit    •    "+", ".join(visits) if visits else "Read in all three towns"),14,INK)
		button(sheet,"Plan a trip",open.bind("planner"),RED)
		button(sheet,"Readers’ telegrams",open.bind("readers"))
		button(sheet,"Visit the lending desk",view.bind(game.library_view))
	button(sheet,"Back to the train",close,INK)

func plan_reading(town: int):
	open("planner")
	# Prefer a same-town exchange. Keep a reserved freight booking intact.
	var key: int = town*3+(s.manifest[1] if s.manifest[1]>=0 else town)
	if planner.cells.has(key):
		planner.cells[key].grab_focus()

func build_library():
	if s.fund_library():
		game.build_shop(4)
		game.play_effect(preload("res://audio/bell.wav"))
		open("library")
		game.store_progress()

func pack_book(book: int):
	if s.library.pack(book):
		game.play_effect(preload("res://audio/clack.wav"))
		open("library")
		game.store_progress()

func readers():
	var books = s.library
	heading("Telegrams from "+s.TOWNS[reader_town])
	for i in 3:
		label(sheet,books.TITLES[i],18,GREEN,true)
		copy(books.NOTES[reader_town][i] if books.read_before(reader_town,i) else "Waiting for a reading.")
	button(sheet,"Next town    /    "+s.TOWNS[(reader_town+1)%3],next_readers)
	button(sheet,"Back to the library",open.bind("library"),INK)

func next_readers():
	reader_town = (reader_town+1)%3
	open("readers")

func almanac_board():
	var book = s.almanac
	var n: int = book.pages.size()
	sheet.add_theme_constant_override("separation",7)
	heading("Children’s almanac")
	if not book.funded:
		copy("“The children have ruled nine fresh pages. Could we print three little volumes? One for the school, one for the clinic and one to read on the train.”   — Edith")
		copy("Passenger trains carry young writers. Freight carries the woodcuts. Pair them to choose the stories in each volume.")
		copy("Station funds    /    $%d"%s.funds)
		button(sheet,"Buy paper and ink    /    $%d"%book.COST,buy_ink,RED).disabled = s.funds<book.COST
	elif n==9:
		button(sheet,"Platform garden    /    "+("%d of 6 letters"%s.garden.history.size() if s.garden.funded else "Seeds from Ada"),open.bind("garden"),RED)
		copy("The school copy is already dog-eared. The clinic copy has a little flour on it. In the coach, someone has underlined a line on every page.")
		copy("“For the stationmaster, who gave us all a way to meet.”   — Luz, Ada and Ben")
		var key: int = book.pages[s.day%9]
		copy("Today’s reprint    /    +$18\nPassengers to %s    •    Freight to %s"%[s.TOWNS[key/3],s.TOWNS[key%3]])
	else:
		copy("Volume %d    /    %d of 3 pages    •    %d of 9 in all"%[book.volumes()+1,n%3,n])
		copy("Use each writer and woodcut once per volume. Never repeat a pairing. Plan marks trips that leave room to finish all three volumes.")
		var roster := GridContainer.new()
		sheet.add_child(roster)
		roster.columns = 3
		roster.add_theme_constant_override("h_separation",21)
		for title in ["Town","Passengers","Freight"]:
			label(roster,title,16,INK,true)
		for i in 3:
			label(roster,s.TOWNS[i],16,INK)
			for kind in 2:
				var entry: String = book.AUTHORS[i] if kind==0 else book.CUTS[i]
				var used := false
				for j in range(n-n%3,n):
					var key: int = book.pages[j]
					if (key/3 if kind==0 else key%3)==i:
						entry += "   ·   p. %d"%(j%3+1)
						used = true
				label(roster,entry,16,RED if used else GREEN)
		copy("Print +$28    •    Bind the third page +$55")
	if book.funded:
		if s.district.pledge>=0:
			copy("The press waits during donated trips.")
		button(sheet,"Plan a trip",open.bind("planner"),RED)
		if n:
			button(sheet,"Read the latest page",show_leaf.bind(n-1))
			if n>1:
				button(sheet,"Read from the beginning",show_leaf.bind(0))
		if book.volumes():
			button(sheet,"Visit the bound copies",view.bind(game.library_view))
	button(sheet,"Back to the library",open.bind("library"),INK)

func buy_ink():
	if s.fund_almanac():
		game.play_effect(preload("res://audio/bell.wav"))
		open("almanac")
		game.store_progress()

func show_leaf(index: int):
	leaf = index
	open("leaf")

func read_leaf():
	var book = s.almanac
	var key: int = book.pages[leaf]
	var p := key/3
	var f := key%3
	heading(book.CUTS[f])
	label(sheet,"Volume %d    •    Page %d    /    %s of %s"%[1+leaf/3,1+leaf%3,book.AUTHORS[p],s.TOWNS[p]],16,GREEN,true)
	sheet.add_child(preload("res://woodcut.gd").new(f))
	copy(book.STORIES[p][f])
	label(sheet,"Woodcut from "+s.TOWNS[f],15,RED)
	if book.pages.size()>1:
		button(sheet,"Next page" if leaf+1<book.pages.size() else "First page",show_leaf.bind((leaf+1)%book.pages.size()))
	button(sheet,"Back to the almanac",open.bind("almanac"),INK)

var flower_page := 0

func garden_board():
	var plot = s.garden
	sheet.add_theme_constant_override("separation",7)
	heading("Platform garden")
	if not plot.funded:
		copy("“We found seeds pressed between the pages of the school copy. Could we put three clay pots beside the water tower?”   — Ada")
		copy("Send freight for seeds, take a young gardener from another town and fetch water from the third. Each step takes one train.")
		copy("Station funds    /    $%d"%s.funds)
		button(sheet,"Buy three pots    /    $%d"%plot.COST,buy_pots,RED).disabled = s.funds<plot.COST
	else:
		copy("%d of 6 letters    •    Water a pot to earn $%d"%[plot.history.size(),plot.BONUS])
		if plot.resting:
			copy("The children have tucked six letters into the school copy. The last envelope has a seed in it for the next station down the line.")
			copy("Keep these flowers or start another planting. Each pot stays in bloom until its replacement flowers.")
			button(sheet,"Plant again",replant,RED)
		else:
			var tending: bool = plot.seed>=0 and plot.helper<0
			if plot.helper>=0:
				copy("The last town sends water. Visit by freight to see the first petals of the "+plot.BLOOMS[plot.seed*3+plot.helper].to_lower()+".")
			elif tending:
				copy("Bring a gardener by passenger train. Each child grows a different color of "+plot.SEEDS[plot.seed].to_lower()+".")
			else:
				copy("Bring seeds by freight. Fill all three pots, then try the other gardener for each flower. Your old blooms stay until the new ones open.")
			if s.district.pledge>=0:
				copy("The garden waits during donated trips.")
			else:
				for i in 3:
					var action: String = plot.action(i,i)
					if action=="":
						continue
					var job: String = plot.BLOOMS[plot.seed*3+i]+" with "+plot.HELPERS[i] if tending else ("Water" if plot.helper>=0 else action)
					button(sheet,job+"    /    "+s.TASKS[int(not tending)]+" to "+s.TOWNS[i],plan_garden.bind(i,tending),RED)
		if plot.history.size():
			button(sheet,"Garden letters",show_flower.bind(plot.history.size()-1))
		if plot.history.size()==6:
			button(sheet,"Marta’s star club",open.bind("stars"))
		button(sheet,"Visit the pots",view.bind(game.garden_view))
	button(sheet,"Back to the almanac",open.bind("almanac"),INK)

func buy_pots():
	if s.fund_garden():
		game.grow_garden()
		game.play_effect(preload("res://audio/bell.wav"))
		open("garden")
		game.store_progress()

func replant():
	if s.garden.resting:
		s.garden.resting = false
		open("garden")
		game.store_progress()

func plan_garden(town: int, tending: bool):
	var best := -1
	for i in 3:
		var other: int = s.manifest[int(tending)]
		if other>=0 and i!=other:
			continue
		var p := town if tending else i
		var f := i if tending else town
		var pay: int = s.pair_quote(p,f)
		if pay>best:
			preview_cell = p*3+f
			best = pay
	open("planner")

func show_flower(index: int):
	flower_page = index
	open("flower")

func garden_letter():
	var plot = s.garden
	var key: int = plot.history[flower_page]
	heading(plot.BLOOMS[key])
	copy("Letter %d of %d    •    %s seeds, %s water"%[flower_page+1,plot.history.size(),s.TOWNS[key/3],s.TOWNS[3-key/3-key%3]])
	copy(plot.LETTERS[key])
	if plot.history.size()>1:
		button(sheet,"Next letter",show_flower.bind((flower_page+1)%plot.history.size()),RED)
	button(sheet,"Back to the garden",open.bind("garden"),INK)

func choose_chart():
	var sky = s.stars
	heading("Marta’s star club")
	copy("“The children know the flowers by daylight. Now they want to learn the stars. Can your last train bring us observers and supplies?”   — Marta")
	copy("Trace a chart from the middle out. Each circled star needs one passenger and freight pair. You can switch charts at any time.")
	for i in 3:
		var status := "Complete" if sky.marks[i]==sky.full(i) else ("In progress" if sky.marks[i] else "%d stars"%sky.NAMES[i].size())
		button(sheet,sky.TITLES[i]+"    /    "+status,select_chart.bind(i),GREEN if sky.marks[i]==sky.full(i) else RED)
	button(sheet,"Station projects",open.bind("projects"),INK)

func select_chart(i: int):
	s.stars.chart = i
	game.store_progress()
	open("stars")

func star_club():
	var sky = s.stars
	var i: int = sky.chart
	if i<0:
		choose_chart()
		return
	sheet.add_theme_constant_override("separation",6)
	heading("%s    /    %d of 3 charts"%[sky.TITLES[i],sky.count()])
	var plate := preload("res://star_map.gd").new()
	plate.setup(sky,s.day,s.district.pledge>=0)
	plate.picked.connect(func(index): preview_route(sky.ROUTES[i][index]))
	sheet.add_child(plate)
	if sky.marks[i]==sky.full(i):
		copy(sky.STORIES[i])
	else:
		copy("Choose a circled star to preview its train. Earn $22 per observation or $80 for the last star on a chart.")
	if s.district.pledge>=0:
		copy("The club waits during donated trips.")
	else:
		for index in sky.options(s.day):
			var key: int = sky.ROUTES[i][index]
			var name_text: String = sky.NAMES[i][index]
			if sky.count()==3:
				name_text = "Night class    /    "+name_text
			button(sheet,"%s    •    %s passengers, %s freight"%[name_text,s.TOWNS[key/3],s.TOWNS[key%3]],preview_route.bind(key),RED)
	if sky.count():
		button(sheet,"Visit the lanterns    /    %d of 3"%sky.count(),view.bind(game.lantern_view))
	if sky.count()==3:
		button(sheet,"Signal line    /    Three sites",open.bind("signals"))
	button(sheet,"Choose a chart",open.bind("charts"))
	button(sheet,"Station projects",open.bind("projects"),INK)

func waybill_button():
	if s.day==1:
		return
	var waiting: int = s.charter.waiting()
	var first := 0
	for i in 3:
		if s.charter.held[i] or (not waiting and s.stamps[i]<3):
			first = i
			break
	button(sheet,"Waybills    /    %d waiting"%waiting,read_waybill.bind(first),RED if waiting and page!="town" else GREEN)

func read_waybill(town_index: int):
	waybill_town = town_index
	open("waybill")

func waybill():
	var i := waybill_town
	var ledger = s.charter
	heading("Waybills    /    %d of 3 stamps"%mini(s.stamps[i],3))
	var slip := preload("res://waybill.gd").new()
	slip.setup(self,i)
	sheet.add_child(slip)
	copy(ledger.story(s,i))
	var key: int = ledger.route(s,i)
	if key>=0:
		var p := floori(key/3.0)
		var f := key%3
		var count: int = ledger.awards(s,p,f).size()
		var route := "Passengers to %s    •    Freight to %s"%[s.TOWNS[p],s.TOWNS[f]]
		if count==2:
			route = "%s → %s    •    %s → %s"%[s.PEOPLE[p][s.stamps[p]],s.TOWNS[p],s.CARGO[f][s.stamps[f]],s.TOWNS[f]]
		label(sheet,route,16 if count==2 else 17,GREEN,count!=2)
		button(sheet,"Preview connection    /    %d %s    •    +$%d"%[count,"stamp" if count==1 else "stamps",s.pair_quote(p,f)],preview_route.bind(key),RED)
	if guide.reading:
		button(sheet,"Back to the pin case",close,INK)
		return
	if ledger.held[i]==ledger.PEOPLE:
		seat_button(i*3+s.stamps[i])
	elif ledger.held[i]==ledger.GOODS:
		button(sheet,"Freight tag    /    "+s.CARGO[i][s.stamps[i]],read_tag.bind(i*3+s.stamps[i]))
	button(sheet,"Next town    /    "+s.TOWNS[(i+1)%3],read_waybill.bind((i+1)%3))
	button(sheet,"Back to Main Street",open.bind("town"),INK)

func start_signal(i: int):
	if s.line.commission(s,i):
		game.store_progress()
		open("signals")

func signal_board():
	var line = s.line
	sheet.add_theme_constant_override("separation",7)
	heading("Signal line    /    %d of 3    •    $%d"%[line.count(),s.funds])
	if line.site<0 and line.count()<3:
		copy("“From the school roof we can see three bends in the line. Could we put up a signal at each one?”   — Ben")
		copy("Choose a site. Three trains will bring the mast, blade and lamp. Each freight town sends the next crew.")
		for i in 3:
			if not line.built[i]:
				button(sheet,"Start "+line.SITES[i]+"    /    $%d"%line.COST,start_signal.bind(i),RED).disabled = s.funds<line.COST
	elif line.site>=0:
		label(sheet,"%s    •    %d / 3    •    %s"%[line.SITES[line.site],line.leg+1,line.task()],19,GREEN,true)
		copy("Pick a crew. Its town will receive the last load of the circuit." if line.leg==0 else "The freight has arrived. Take the next crew from its town and bring the circuit back to "+s.TOWNS[line.first]+".")
	else:
		copy("The line is open. Each morning a different crew can inspect the signals. Watch the arm dip to clear the train and rise behind the engine.")
	if s.district.pledge>=0:
		copy("Signal crews wait during donated trips.")
	else:
		for key in line.routes(s.day):
			var p: int = key/3
			var f: int = key%3
			button(sheet,"%s passengers    •    %s freight    /    +$%d"%[s.TOWNS[p],s.TOWNS[f],s.line_pay(p,f)],preview_route.bind(key),RED)
	for i in 3:
		if line.built[i]:
			copy(line.LETTERS[i])
			button(sheet,"Watch "+line.SITES[i],view.bind(game.signal_view.bind(i)))
	button(sheet,"Station projects",open.bind("projects"),INK)

var clue_open := false
var memory := 0

func check_claim(town: int):
	clue_open = not s.lost.identify(town)
	if not clue_open:
		game.store_progress()
	open("lost")

func read_receipt(index: int):
	memory = index
	open("receipts")

func property_tag(i: int, caption: String):
	var card := panel(sheet,"ffedcc",12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	card.add_child(row)
	var picture := TextureRect.new()
	var art := AtlasTexture.new()
	art.atlas = preload("res://art/property.svg")
	art.region = Rect2(i*240,0,240,240)
	art.filter_clip = true
	picture.texture = art
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(132,132)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	label(words,"No. %03d    /    "%(i+1)+s.lost.ITEMS[i],20,RED,true)
	label(words,caption,16,GREEN,true)
	var clue := label(words,s.lost.CLUES[i],17,INK)
	clue.custom_minimum_size.x = 402
	clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func receipts():
	var found = s.lost
	heading("Back home    /    %d of %d"%[memory+1,found.returned])
	property_tag(memory,"Returned to "+found.NAMES[memory])
	copy(found.STORIES[memory])
	if found.returned>1:
		var next: int = (memory+1)%found.returned
		button(sheet,"Next note    /    "+found.ITEMS[next],read_receipt.bind(next),RED)
	button(sheet,"Back to lost and found",open.bind("lost"),INK)

func lost_desk():
	var found = s.lost
	var i: int = found.returned
	heading("Lost and found    /    %d of 6 returned"%i)
	if found.witness<0:
		if i<6:
			copy("“When we stop to trim a lamp, we ask what folks have left behind. Could you keep a shelf free at the depot?”   — Ben")
			copy("Send today’s inspection train to collect a misplaced item. Find its owner and send it home. There’s no time limit.")
		else:
			copy("Ben takes the last tag off the shelf. Six thank-you notes now hang in its place. The towns have raised the inspection fare from $32 to $40.")
		if s.district.pledge<0:
			var key: int = s.line.routes(s.day)[0]
			button(sheet,"Preview inspection    /    +$%d"%s.line_pay(key/3,key%3),preview_route.bind(key),RED)
		else:
			copy("Inspections resume after the donated trip.")
	else:
		property_tag(i,"Found by the "+s.TOWNS[found.witness]+" crew")
		if not found.matched:
			copy(found.HINTS[i] if clue_open else "Which claim fits the evidence? You can try again for free.")
			for town in 3:
				button(sheet,found.CLAIMS[i][town],check_claim.bind(town))
		else:
			var owner: int = found.OWNERS[i]
			copy("It belongs to "+found.NAMES[i]+". Take the witness home to "+s.TOWNS[found.witness]+" by coach and send the parcel to "+s.TOWNS[owner]+" by freight.")
			if s.district.pledge>=0:
				copy("The parcel waits during a donated trip.")
			else:
				button(sheet,"Preview return    /    +$%d"%found.reward(),preview_route.bind(found.route()),RED)
				if s.manifest[1]<0:
					button(sheet,"Watch loading    /    Follow the cart when booked",watch_return)
	if i:
		button(sheet,"Thank-you notes    /    "+found.ITEMS[i-1],read_receipt.bind(i-1))
	button(sheet,"Station projects",open.bind("projects"),INK)

func specials():
	var book = s.introductions
	sheet.add_theme_constant_override("separation",7)
	heading("Valley specials")
	sheet.add_child(preload("res://special_ticket.gd").new(self))
	if book.punched!=7:
		copy("Bring three pairs together for each ride. Stay to the end for a punch. The day and your bookings stay the same.")
	for ride in 3:
		var host: int = book.missing(ride)
		var title: String = book.RIDES[ride]
		if host>=0:
			button(sheet,"Meet    /    "+book.names(s,host),meet_for_special.bind(host))
			copy(title+"    •    Waiting for a shared carriage")
		else:
			var status := "Replay" if book.punched & (1<<ride) else "Ride"
			button(sheet,status+"    /    "+title+"    ·    16 seconds",ride_special.bind(ride),RED)
			copy(["Sunset at the pass","A circuit by lamplight","First light on the valley"][ride]+"    •    "+("Punched" if status=="Replay" else "Admit one"))
	if book.punched==7:
		label(sheet,"Three punches    /    A note from the crew",18,GREEN,true)
		copy("“We saved you the seat on the left. It’s the one where you can see the station twice on the curve.”")
		button(sheet,"Crew picnic    /    I",open.bind("picnic"))
	button(sheet,"Back to the "+("carriage" if special_return=="carriage" else "ticket"),open.bind(special_return),INK)

func meet_for_special(i: int):
	seat_return = "answer"
	show_carriage(i)

func ride_special(ride: int):
	special_focus = ride
	game.night_train(ride)

func begin_picnic():
	if page=="picnic" and s.picnic.begin(s):
		game.store_progress()
		game.play_effect(preload("res://audio/clack.wav"))
		open("picnic")

func leave_picnic():
	if picnic_return=="":
		close()
	else:
		open(picnic_return)

func mark_ticket(slot: int):
	if page!="tickets" or not s.picnic.mark(slot): return
	ticket_slot = slot
	game.store_progress()
	open("tickets")

func ticket_album():
	sheet.add_theme_constant_override("separation",6)
	var trip = s.picnic
	ticket_focus = null
	heading("Homeward tickets    /    %d of 6"%trip.collected())
	copy(trip.advice(s) if trip.target>=0 else "Mark a missing ticket for route and voting hints. The last guest picks the stop. Two votes decide the tune.")
	for town in 3:
		label(sheet,trip.PLACES[town],18,RED,true)
		for tune in 2:
			var slot := town*2+tune
			var title: String = trip.TUNES[tune]
			if trip.tickets[slot].is_empty():
				var marked: bool = slot==trip.target
				var pin := button(sheet,("Unmark" if marked else "Mark")+"    /    "+title,mark_ticket.bind(slot),RED if marked else INK)
				if slot==ticket_slot: ticket_focus = pin
			else:
				var play := button(sheet,"Ride    /    %s    •    Picnic %d"%[title,trip.tickets[slot][0]],game.night_train.bind(trip.HOMEWARD,slot))
				if slot==ticket_slot: ticket_focus = play
	button(sheet,"Back to the picnic    /    Esc",open.bind("picnic"),INK)

func picnic_page():
	picnic_focus = null
	var trip = s.picnic
	sheet.add_theme_constant_override("separation",4)
	heading("Crew picnic    /    No. %d"%trip.number())
	var complete: bool = trip.finished()
	var ready: bool = trip.dates.is_empty()
	if complete:
		var last: int = trip.dates.find(trip.dates.max())
		sheet.add_child(preload("res://picnic_print.gd").new(last))
		label(sheet,trip.PLACES[last],20,RED,true)
		copy(trip.ENDINGS[last] if trip.encore()=="" else trip.encore())
	else:
		copy("Bring one guest from each town. Their first rides decide where to send freight. The last guest picks the picnic spot.")
		if s.district.pledge>=0:
			copy("Finish the donation first. Your guests will wait.")
		else:
			copy(trip.advice(s) if trip.target>=0 else "Any order works. Press I at the depot to return.")
	for town in 3:
		var i: int = trip.host(town)
		var name_text: String = s.letters.WRITERS[i]
		var dest: int = trip.freight(s,town)
		if not ready and trip.dates[town]:
			label(sheet,"%s    /    Day %d    •    %s"%[name_text,trip.dates[town],trip.gift(s,town)],17,GREEN,true)
			var vote: int = trip.votes[town]
			var plan: String = "Plan a game or song" if vote<0 else trip.PLANS[i][vote][0]
			var sit := button(sheet,"Sit with "+name_text+"    /    "+plan,visit_picnic_guest.bind(town))
			if town==picnic_town: picnic_focus = sit
		else:
			label(sheet,name_text+"    /    "+trip.gift(s,town)+"    •    "+trip.PLACES[town],17,GREEN,true)
			var route: String = s.TOWNS[town]+" passengers    •    "+s.TOWNS[dest]+" freight"
			if ready or s.district.pledge>=0:
				copy(route)
			else:
				button(sheet,"Preview    /    "+route,preview_route.bind(town*3+dest),RED)
	if trip.encore()!="":
		var score: String = trip.TUNES[int(trip.votes.count(1)>=2)]
		button(sheet,"Homeward special    /    "+score,game.night_train.bind(trip.HOMEWARD))
	if ready or complete:
		button(sheet,"Invite the next three" if complete else "Invite the crew",begin_picnic,RED)
	if trip.visits.max()>0:
		var row := HBoxContainer.new()
		sheet.add_child(row)
		var coach := button(row,"View painted coach    /    %d of 3"%(3-trip.visits.count(0)),view.bind(game.painted_view))
		ticket_focus = button(row,"Ticket album    /    %d of 6"%trip.collected(),open.bind("tickets"))
		coach.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ticket_focus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if complete and trip.target>=0:
			label(sheet,trip.advice(s),15,RED)
		else:
			label(sheet,"Picnics    /    Red Bluff  %d    •    Cottonwood  %d    •    Silver Bend  %d"%trip.visits,15,RED)
	var back: String = {"planner":"planner","specials":"specials"}.get(picnic_return,"train")
	var footer := HBoxContainer.new()
	sheet.add_child(footer)
	song_button = button(footer,"Songbook    /    Shift I",open.bind("songbook"))
	song_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(footer,"Back to the "+back+"    /    Esc",leave_picnic,INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func project_slides():
	if game.projection or not s.yard.shows or page not in ["scales","yard"]: return
	game.projection = preload("res://projection.gd").new()
	game.projection.begin(self)

func open_yard(note := ""):
	yard_tip = Vector2i(-1,-1)
	siding = -1
	yard_note = note
	yard_focus = 0
	open("yard")

# A rising major triad identifies the three tracks even when the
# destination is picked from the keyboard with the hint hidden.
const SIDING_PITCH := [0.88,1.10,1.32]

func pick_siding(i: int):
	var yard = s.yard
	if page!="yard" or yard.tracks==yard.GOAL or i not in range(3): return
	yard_note = ""
	yard_focus = i
	if siding>=0 or i!=yard_tip.x:
		yard_tip = Vector2i(-1,-1)
	else:
		yard_focus = yard_tip.y
		yard_note = "Set the car on track %d    •    Return or %d"%[yard_focus+1,yard_focus+1]
	if siding==i:
		siding = -1
	elif siding<0:
		if yard.tracks[i].is_empty():
			yard_note = "Choose a track with a car on it."
		else:
			siding = i
			game.desk_sound(game.LIFT,SIDING_PITCH[i])
	elif yard.move(siding,i):
		siding = -1
		if yard.tracks==yard.GOAL:
			game.street.display_train(yard)
			game.play_effect(preload("res://audio/bell.wav"))
		else:
			game.desk_sound(game.SET_DOWN,SIDING_PITCH[i])
		open("yard")
		game.store_progress()
		return
	elif yard.width(yard.tracks,siding,yard.coupled())==2:
		yard_note = "Both cars move together. Choose a track with two open spaces."
	elif i==yard.short_track():
		yard_note = "Only two cars fit beside the crates. Choose another track."
	elif yard.index==yard.RELAY and yard.relays%3 not in [siding,i]:
		yard_note = "Use track %d on every move. Try Show a move."%(yard.relays%3+1)
		siding = -1
	elif yard.index==yard.TOUR and yard.tracks[i].length()<3:
		yard_note = "Leave the lantern car for last. Try Show a move."
		siding = -1
	else:
		yard_note = "That track is full. Choose another or select the first track again."
	open("yard")

func yard_help():
	if s.yard.tracks==s.yard.GOAL: return
	if yard_tip.x>=0:
		yard_tip = Vector2i(-1,-1)
		yard_note = ""
		if siding>=0: yard_focus = siding
		open("yard")
		return
	var move: Vector3i = s.yard.hint()
	siding = -1
	yard_tip = Vector2i(move.x,move.y)
	yard_focus = move.x
	yard_note = "Try track %d to track %d. You can finish in %d move%s."%[move.x+1,move.y+1,move.z,"" if move.z==1 else "s"]
	open("yard")

func yard_undo():
	if s.yard.undo():
		game.desk_sound(game.ROLL_BACK)
		open_yard()
		game.store_progress()

func yard_redo():
	if s.yard.redo():
		var track: int = s.yard.undo_stack.back().x
		game.desk_sound(game.SET_DOWN,SIDING_PITCH[track])
		open_yard()
		game.store_progress()

func yard_list(i: int):
	var resumed: bool = s.yard.parked.has(i)
	s.yard.start(i)
	open_yard("Resumed    •    Choose a track to keep sorting." if resumed else "")
	game.store_progress()

func switching_board():
	var yard = s.yard
	var n: int = yard.index
	sheet.add_theme_constant_override("separation",7)
	heading("Switching yard    /    "+yard.title())
	var extra: bool = n==yard.EXTRA
	var tour: bool = n==yard.TOUR
	var relay: bool = n==yard.RELAY
	var limited: int = yard.short_track()
	var pair: int = yard.coupled()
	if pair>=0:
		label(sheet,"%s    •    Moves %d    •    Shortest %d"%[yard.LOADS[pair],yard.moves,yard.minimum_moves()],17,GREEN,true)
	elif limited>=0:
		label(sheet,"%s (%d)    •    Moves %d    •    Shortest %d"%[s.TOWNS[limited],limited+1,yard.moves,yard.minimum_moves()],17,GREEN,true)
	elif relay:
		var lead: int = yard.relay_number()%3
		label(sheet,"Via %s (%d)    •    Moves %d    •    Shortest %d"%[s.TOWNS[lead],lead+1,yard.moves,yard.minimum_moves()],17,GREEN,true)
	elif tour:
		var route: Vector2i = yard.LEGS[yard.leg()]
		label(sheet,"Last car    /    %s (%d) to %s (%d)"%[s.TOWNS[route.x],route.x+1,s.TOWNS[route.y],route.y+1],18,GREEN,true)
	elif extra:
		label(sheet,"Moves  %d    •    Shortest  %d    •    Cleared  %d    •    Perfect  %d"%[yard.moves,yard.minimum_moves(),yard.cleared,yard.perfect],17,GREEN,true)
	else:
		var record: String = "Best  %d"%yard.best[n] if yard.best[n] else "First run"
		label(sheet,"List %d of 9    •    Moves  %d    •    %s"%[n+1,yard.moves,record],17,GREEN,true)
	var done: bool = yard.tracks==yard.GOAL
	if not done and pair>=0:
		copy("The two %s cars share a load. Move them together to two open spaces. Sort all six cars by town."%yard.TOWNS[pair])
	elif not done and limited>=0:
		copy("Crates fill the end of track %d. Only two cars fit there. Use all three switches to sort the cars by town."%(limited+1))
	elif not done and relay:
		copy("One switch is under repair. Every move must start or end on track %d. Sort the cars by town."%(yard.relays%3+1))
	elif not done and tour:
		var leg: Vector2i = yard.LEGS[yard.leg()]
		copy("Sort the cars. Finish by moving a %s car from track %d to track %d.\nMoves %d    /    Shortest %d"%[yard.TOWNS[leg.y],leg.x+1,leg.y+1,yard.moves,yard.minimum_moves()])
	elif not done and extra and (yard.cleared<6 or not yard.perfect):
		copy("The crew paints the toy cars after extras 1, 3 and 6. Finish any extra in the fewest moves to earn brass trim for the engine.")
	elif not done:
		copy("Match each car’s letter to its town. Choose a track to lift the rightmost car, then another to set it down. Three cars fit on a track.")
	sheet.add_child(preload("res://siding_card.gd").new(self,siding))
	if done:
		var perfect: bool = yard.moves==yard.minimum_moves()
		label(sheet,"All three tracks ready"+("    •    Fewest possible moves" if perfect else ""),18,GREEN,true)
		copy(yard.receipt())
		if pair>=0:
			button(sheet,"Next long load    /    "+yard.LOADS[yard.loads%3],yard_list.bind(yard.LONG_LOAD),RED)
			var visits := HBoxContainer.new()
			sheet.add_child(visits)
			button(visits,yard.openings.title(),yard.openings.read.bind(self,pair)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(visits,"Short siding",yard_list.bind(yard.SHORT)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif limited>=0:
			button(sheet,"Next short siding    /    "+s.TOWNS[yard.short_runs%3],yard_list.bind(yard.SHORT),RED)
			var shelf := HBoxContainer.new()
			sheet.add_child(shelf)
			button(shelf,yard.lending.title(),open.bind("lending")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if yard.short_runs>=6:
				button(shelf,"Long loads",yard_list.bind(yard.LONG_LOAD)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(shelf,"Relay yard",yard_list.bind(yard.RELAY)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif relay:
			button(sheet,"Next relay    /    Via "+s.TOWNS[yard.relays%3],yard_list.bind(yard.RELAY),RED)
			var crew := HBoxContainer.new()
			sheet.add_child(crew)
			button(crew,yard.repairs.title(),open.bind("repairs")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if yard.relays>=6:
				button(crew,"Short siding",yard_list.bind(yard.SHORT)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(crew,"Lantern tour",yard_list.bind(yard.TOUR)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif tour:
			button(sheet,"Next stop    /    "+s.TOWNS[yard.LEGS[yard.shows%6].y] if yard.shows%6 else "Start another tour    /    New layouts",yard_list.bind(yard.TOUR),RED)
			var visits := HBoxContainer.new()
			sheet.add_child(visits)
			button(visits,"Lantern show    /    Depot",project_slides).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if yard.shows>=6:
				button(visits,"Relay yard",yard_list.bind(yard.RELAY)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(visits,"Return to extra work",yard_list.bind(yard.EXTRA)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif extra:
			var options := HBoxContainer.new()
			sheet.add_child(options)
			button(options,"Next extra    /    No. %d"%(yard.cleared+1),yard_list.bind(yard.EXTRA),RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if yard.cleared>=6:
				button(options,"Lantern tour    /    Stop %d"%(yard.shows%6+1),yard_list.bind(yard.TOUR)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(sheet,"Return to the nine lists",yard_list.bind(0))
		else:
			button(sheet,"Next list    /    "+yard.TITLES[(n+1)%9],yard_list.bind((n+1)%9),RED)
			var replay := HBoxContainer.new()
			sheet.add_child(replay)
			button(replay,"Run this list again",yard_list.bind(n)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if 0 not in yard.best:
				button(replay,"Extra work    /    No. %d"%(yard.cleared+1),yard_list.bind(yard.EXTRA)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cars: int = (9-yard.best.count(0))/3
		var gift: String = ["Wooden engine","Red Bluff car","Cottonwood car","Silver Bend car"][cars]
		if pair>=0:
			gift = ("Brass straps    /    " if yard.loads in range(4,7) else "")+yard.LOADS[pair] if yard.loads<=6 else "All three loads"
		elif relay or limited>=0:
			gift = ["Mesa","Orchard","River","Gilded mesa","Gilded orchard","Gilded river"][yard.relays-1] if yard.relays<=6 else "Painted valley"
		elif tour:
			gift = "First show" if yard.shows==1 else "%d shows delivered"%yard.shows
		elif extra:
			gift = "Brass trim" if perfect and yard.perfect==1 else "Painted cars"
			if yard.cleared in [1,3,6]:
				gift = {1:"Compass rose",3:"Orchard fence",6:"Band notes"}[yard.cleared]
				if perfect and yard.perfect==1: gift += " and brass trim"
		button(sheet,"Visit the toy train    /    "+gift,view.bind(game.toy_view))
	else:
		var row := HBoxContainer.new()
		sheet.add_child(row)
		for i in 3:
			var item := button(row,"%d    /    %s"%[i+1,s.TOWNS[i]],pick_siding.bind(i),RED if i==siding else GREEN)
			item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line: String = "Choose a track    •    1, 2 or 3" if siding<0 else "From "+s.TOWNS[siding]+"    •    Choose a destination or select again to cancel."
		label(sheet,yard_note if yard_note!="" else line,16,RED)
		var tools := HBoxContainer.new()
		sheet.add_child(tools)
		button(tools,"Undo",yard_undo).disabled = yard.undo_stack.is_empty()
		button(tools,"Redo",yard_redo).disabled = yard.redo_stack.is_empty()
		button(tools,"Hide hint   H" if yard_tip.x>=0 else "Show a move   H",yard_help)
		button(tools,"Reset list",yard_list.bind(n))
		if pair>=0:
			button(tools,"Short siding",yard_list.bind(yard.SHORT))
		elif limited>=0:
			if yard.short_runs>=6:
				button(tools,"Long loads",yard_list.bind(yard.LONG_LOAD))
			button(tools,"Relay yard",yard_list.bind(yard.RELAY))
		elif relay:
			if yard.relays>=6:
				button(tools,"Short siding",yard_list.bind(yard.SHORT))
			button(tools,"Lantern tour",yard_list.bind(yard.TOUR))
		elif tour:
			if yard.shows>=6:
				button(tools,"Relay yard",yard_list.bind(yard.RELAY))
			button(tools,"Extra work",yard_list.bind(yard.EXTRA))
		elif extra:
			if yard.cleared>=6:
				button(tools,"Lantern tour",yard_list.bind(yard.TOUR))
			button(tools,"Nine lists",yard_list.bind(0))
		elif yard.best[n]:
			button(tools,"Next list",yard_list.bind((n+1)%9))
			if 0 not in yard.best:
				button(tools,"Extra work",yard_list.bind(yard.EXTRA))
		for item in tools.get_children():
			item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(sheet,"Back to freight scales    /    Esc",open.bind("scales"),INK)

func visit_picnic_guest(town: int):
	picnic_town = town
	open("picnic_guest")

func leave_picnic_guest():
	if game.moving: close()
	else: open("picnic")

func picnic_vote(pick: int):
	if page=="picnic_guest" and s.picnic.vote(picnic_town,pick):
		game.store_progress()
		game.play_effect(preload("res://audio/clack.wav"))
		open("picnic_guest")

func picnic_guest():
	var trip = s.picnic
	var town := picnic_town
	var i: int = trip.host(town)
	var vote: int = trip.votes[town]
	heading("A seat beside "+s.letters.WRITERS[i])
	sheet.add_child(preload("res://picnic_print.gd").new(town))
	label(sheet,"Day %d    •    %s    /    %s"%[trip.dates[town],s.TOWNS[town],trip.gift(s,town)],18,GREEN,true)
	copy(trip.MOMENTS[i][s.seats.choices[i]])
	if trip.target>=0: label(sheet,trip.advice(s),16,RED,true)
	if vote<0:
		copy("What shall we do after supper? Each guest gets one vote. Two decide between games and music.")
		for pick in 2:
			button(sheet,("Game" if pick==0 else "Music")+"    /    "+trip.PLANS[i][pick][0],picnic_vote.bind(pick),GREEN if pick==0 else RED)
	else:
		label(sheet,trip.PLANS[i][vote][0],18,RED,true)
		copy(trip.PLANS[i][vote][1])
		button(sheet,"Play the mandolin    /    %d of 18 learned"%trip.learned(),open.bind("mandolin"),RED)
	label(sheet,"Games  %d    •    Music  %d    •    Still to ask  %d"%[trip.votes.count(0),trip.votes.count(1),trip.votes.count(-1)],16,GREEN,true)
	if trip.encore()!="":
		copy(trip.encore())
	button(sheet,"Back to the train    /    Esc" if game.moving else "Back to the picnic    /    Esc",leave_picnic_guest,INK)

func begin_market():
	if page=="makers" and s.makers.begin(s):
		game.store_progress()
		open("makers")

func visit_stall(town: int):
	stall_town = town
	open("stall")

func market_board():
	var m = s.makers
	sheet.add_theme_constant_override("separation",6)
	heading("Makers’ market")
	if m.number:
		label(sheet,"%s    •    %d of 3 stalls open"%[m.FAIRS[m.theme()],m.opened()],18,GREEN,true)
		for town in 3:
			var order: Array = m.orders[town]
			var item: String = "Choose a material" if not order else m.CRAFTS[m.piece(town,order[0])][0]
			var stage: String = ["","1 of 2","Ready","Open"][order.size()]
			button(sheet,s.TOWNS[town]+"    /    "+item+"    "+stage,visit_stall.bind(town))
	else:
		sheet.add_child(preload("res://picnic_print.gd").new(1))
		copy("Under the new windows, three makers unfold their tables. Each needs a parcel from both neighboring towns. The first parcel decides what they make.")
	if not m.number or m.opened()==3:
		copy("Rent all three tables for $%d. Each stall earns $%d when it opens. You have $%d."%[m.FEE,m.SALE,s.funds])
		button(sheet,"Open market    /    "+m.FAIRS[m.number%3],begin_market,RED).disabled = s.funds<m.FEE
	else:
		copy("Choose a workshop. You can supply the three towns in any order.")
	if m.count():
		button(sheet,"Catalog    /    %d of 18 pieces"%m.count(),show_catalog.bind(m.theme()))
		if game.street.pottery:
			button(sheet,"Visit the pottery    /    One gold mark per piece",view.bind(game.pottery_view))
	button(sheet,"Back to projects    /    J",open.bind("projects"),INK)

func stall_board():
	var m = s.makers
	var town := stall_town
	var order: Array = m.orders[town]
	heading(s.TOWNS[town]+"    /    "+m.FAIRS[m.theme()])
	sheet.add_child(preload("res://picnic_print.gd").new(town))
	if order:
		var craft: Array = m.CRAFTS[m.piece(town,order[0])]
		label(sheet,craft[0]+"    •    "+["","One parcel in","Ready to sell","Stall open"][order.size()],18,GREEN,true)
		if order.size()==3: copy(craft[1])
	if order.size()<3:
		if s.district.pledge>=0:
			copy("Finish the donation first. The stall will keep your place.")
		elif order.size()==2:
			copy("Send the buyers and their goods home together to open the stall.")
		else:
			copy("Send a passenger to each supplier with freight bound for "+s.TOWNS[town]+". The first material sets the design.")
		for p in 3:
			if not m.available(p,town): continue
			var cargo: String = m.task(p,town) if p==town else m.GOODS[m.theme()][p]
			if not order:
				var index: int = m.piece(town,p)
				cargo += "   →   "+m.CRAFTS[index][0]+("   ✓" if m.catalog&(1<<index) else "")
			button(sheet,"Preview    /    "+s.TOWNS[p]+"    /    "+cargo,preview_route.bind(p*3+town),RED).disabled = s.district.pledge>=0
	button(sheet,"Back to the market    /    Esc",open.bind("makers"),INK)

func show_catalog(theme: int):
	catalog_page = theme
	open("catalog")

func market_catalog():
	var m = s.makers
	sheet.add_theme_constant_override("separation",5)
	heading("Catalog    /    "+m.FAIRS[catalog_page])
	copy("Choose a piece to see its route. A check marks a story you can read again.")
	for town in 3:
		label(sheet,s.TOWNS[town],17,GREEN,true)
		for j in 2:
			var i := catalog_page*6+town*2+j
			var material: String = m.GOODS[catalog_page][m.supplier(i)]
			var sold: bool = (m.catalog&(1<<i))!=0
			var caption: String = ("✓    " if sold else "")+m.CRAFTS[i][0]+"    /    "+material+" first"
			button(sheet,caption,read_craft.bind(i),GREEN if sold else INK)
	button(sheet,"Next page    /    "+m.FAIRS[(catalog_page+1)%3],show_catalog.bind((catalog_page+1)%3),RED)
	button(sheet,"Back to the market    /    Esc",open.bind("makers"),INK)

func read_craft(index: int):
	craft_index = index
	open("craft")

func craft_card():
	var m = s.makers
	var town := craft_index%6/2
	var goods: Array = m.GOODS[catalog_page]
	heading(m.CRAFTS[craft_index][0])
	sheet.add_child(preload("res://picnic_print.gd").new(town))
	label(sheet,s.TOWNS[town]+"    /    "+m.FAIRS[catalog_page],18,GREEN,true)
	if m.catalog&(1<<craft_index):
		copy(m.CRAFTS[craft_index][1])
	else:
		copy("Open the stall with this piece to hear who takes it home.")
	for leg in 2:
		var p: int = m.supplier(craft_index^leg)
		label(sheet,"%d    /    %s from %s"%[leg+1,goods[p],s.TOWNS[p]],17,GREEN,true)
	var route: int = m.next_route(craft_index)
	if route>=0:
		if s.district.pledge>=0:
			copy("Finish the donation before sending another market train.")
		else:
			button(sheet,"Preview    /    "+m.task(route/3,town),preview_route.bind(route),RED)
	elif m.theme()!=catalog_page:
		copy("This design returns with the market for “%s”."%m.FAIRS[catalog_page])
	elif m.orders[town].size()==3:
		copy("This stall is open. Its next design will begin at the next market.")
	else:
		var current: int = m.piece(town,m.orders[town][0])
		copy("The first parcel set this workshop’s design for today’s market.")
		button(sheet,"See current design    /    "+m.CRAFTS[current][0],read_craft.bind(current))
	button(sheet,"Back to the catalog    /    Esc",open.bind("catalog"),INK)

func turn_leaf(delta: int):
	cab_leaf = posmod(cab_leaf+delta,9)
	open("notebook")
	sheet.get_node("LeafTabs").get_child(0 if delta<0 else 1).grab_focus()

func cab_notebook():
	var archive = s.register
	var story: Array = archive.LEAVES[cab_leaf]
	var date: int = archive.leaves[cab_leaf]
	var underway: bool = archive.opening(s.day)==cab_leaf
	heading("Cab notebook    /    %d of 9"%(cab_leaf+1))
	var tabs := HBoxContainer.new()
	tabs.name = "LeafTabs"
	sheet.add_child(tabs)
	for delta in [-1,1]:
		button(tabs,"Previous page" if delta<0 else "Next page",turn_leaf.bind(delta)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not reading_index:
		button(tabs,"Cab index",show_cab_index).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(sheet,story[0],23,RED,true)
	var p := cab_leaf/3
	var f := cab_leaf%3
	if date or underway:
		label(sheet,"FIREMAN    /    DAY %d"%((date if date else s.day)-1),14,GREEN)
		copy(story[1])
	else:
		copy("Take passengers to %s and freight to %s. The fireman will start this page."%[s.TOWNS[p],s.TOWNS[f]])
	if date:
		label(sheet,"ENGINEER    /    DAY %d"%date,14,GREEN)
		copy(story[2])
		if cab_leaf==s.relay.PAGE:
			button(sheet,"Tender stars    /    %d of 3"%s.relay.days.size(),open.bind("relay"))
		if cab_leaf==archive.WINDFALL:
			button(sheet,"Two apple pips    /    %d of 2 sprouted"%(2-archive.pips.count(0)),open.bind("pips"))
		if not archive.leaves.has(0):
			copy("Inside the back cover, in two hands — “For the keeper who always left us a light.”")
	else:
		copy("On the very next train, %s. You can start again any time."%("repeat both destinations" if p==f else "swap the destinations"))
		var key := f*3+p if underway else cab_leaf
		var action := "Preview the reply" if underway else "Preview the first trip"
		if s.available_pair(key/3,key%3):
			button(sheet,action+"    /    "+s.TOWNS[key/3]+"  ·  "+s.TOWNS[key%3],preview_route.bind(key),RED)
		else:
			copy("A donation fixes another destination. Deliver it or cancel it in Town first.")
	button(sheet,"Back to the index" if reading_index else "Back to the register",leave_notebook,INK)

func apple_pips():
	var book = s.register
	heading("Windfall    /    Two apple pips")
	copy("The crew planted one pip each by the water crane. Carry the helpers and supplies on the same train. Either pot can sprout first.")
	var tasks := ["The orchard keeper needs a coil of copper for a drip tube.","The tinsmith needs a sack of straw to shade the roots."]
	var replies := ["One drop every time the tender fills. I counted six leaves this morning.","I tucked the straw round the stem. There’s a cricket living in it now."]
	for i in 2:
		var key: int = book.PIP_ROUTES[i]
		var date: int = book.pips[i]
		label(sheet,book.PIP_NAMES[i]+("    /    Day %d"%date if date else ""),17,RED,true)
		copy(replies[i] if date else tasks[i])
		if not date:
			var route: String = s.TOWNS[key/3]+" passengers  ·  "+s.TOWNS[key%3]+" freight"
			if s.available_pair(key/3,key%3):
				button(sheet,"Preview    /    "+route,preview_route.bind(key))
			else:
				copy(route+"    /    Deliver or cancel the donation first.")
	if not book.pips.has(0):
		copy("Pencilled under both names — “First apple goes to the keeper. We’ll split the second.”")
		button(sheet,"Keeper’s basket    /    %d of 6"%s.basket.fruit.size(),open.bind("basket"))
	button(sheet,"Visit the water crane",view.bind(game.pip_view))
	button(sheet,"Back to Windfall",open.bind("notebook"),INK)

func show_cab_index():
	cab_return = "register"
	open("cab_index")

func leave_cab_index():
	if cab_return in ["planner","register"]: open(cab_return)
	else: close()

func read_cab_leaf(i: int):
	cab_leaf = i
	reading_index = true
	open("notebook")

func leave_notebook():
	open("cab_index" if reading_index else "register")

func cab_index() -> Array:
	var book = s.register
	var last: int = book.opening(s.day)
	var pick: int = book.suggestion(s)
	var left: int = book.trips_left(last)
	heading("Cab index    /    %d of 9 pages complete"%(9-book.leaves.count(0)))
	if left:
		copy("Find the first train by passenger row and freight column. Swap the towns on the next train for the engineer’s reply.")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	sheet.add_child(grid)
	label(grid,"FREIGHT  →",13,RED)
	for town in s.TOWNS:
		label(grid,town,15,GREEN,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cells := []
	for i in 9:
		if i%3==0:
			label(grid,s.TOWNS[i/3],15,GREEN,true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var status := "Reply today" if i==last else "First trip"
		var route: int = book.reverse_route(i) if i==last else i
		if book.leaves[i]: status = "Day %d"%book.leaves[i]
		elif not s.available_pair(route/3,route%3): status = "Donation fixed"
		var cell := button(grid,book.LEAVES[i][0]+"\n"+status,read_cab_leaf.bind(i),INK if book.leaves[i] else (RED if i==pick else GREEN))
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_font_size_override("font_size",15)
		cells.append(cell)
	if left==0:
		copy("Every page has two voices. Open any one to read the inscription inside the back cover.")
	elif pick<0:
		copy("The donated booking rules out the remaining routes today. Deliver it or cancel it in Town.")
	else:
		if s.district.pledge>=0:
			copy("The suggested train carries your donation.")
		else:
			copy("As few as %d more %s. A reply between different towns also starts the opposite page."%[left,"train" if left==1 else "trains"])
		var key: int = book.reverse_route(pick) if pick==last else pick
		var action := "Reply today" if pick==last else "First trip"
		button(sheet,"Preview    /    %s    •    %s  ·  %s"%[action,s.TOWNS[key/3],s.TOWNS[key%3]],preview_route.bind(key),RED)
	var back: String = {"planner":"planner","register":"register"}.get(cab_return,"train")
	button(sheet,"Back to the "+back,leave_cab_index,INK)
	return cells

func begin_order():
	if s.cider.next(s):
		cider_message = ""
		open("orders")
		game.store_progress()

func pick_address(i: int):
	if cider_pick<0:
		cider_pick = i
	else:
		if s.cider.swap(i,cider_pick):
			game.play_effect(preload("res://audio/clack.wav"))
			game.store_progress()
		cider_pick = -1
	cider_message = ""
	open("orders")
	sheet.get_node("Cask%d"%i).grab_focus()

func seal_order():
	cider_pick = -1
	if s.cider.seal():
		game.play_effect(preload("res://audio/bell.wav"))
		game.store_progress()
	else:
		cider_message = "Check the clues again. The labels can still move."
	open("orders")

var supper_choice := 0

func platform_supper():
	if s.supper.menu<0: open("menus")
	else: s.supper.inspect_menu(self,s.supper.menu)

var tasting_town := 0
var tasting_blend := 0

func tastings():
	var c = s.cider
	heading("Cider tastings    /    %d of 9"%c.count())
	copy("“I’ve got three empty pitchers,” says Inés. “What if we let two trains fill each one?”" if c.tasted==0 and c.first.max()==c.CLOSED else "Each town keeps its own pitcher. Try all three pairs in each town or pour a favorite again.")
	copy("Open a tasting, then send two different flavors to that town on paid trains. Either flavor can arrive first. Each cask earns $12.")
	for town in 3:
		var state: String = "%d of 3"%c.count(town)
		if c.first[town]==c.EMPTY: state = "Waiting for a train"
		elif c.first[town]>=0: state = c.FLAVORS[c.first[town]]+" in the pitcher"
		button(sheet,s.TOWNS[town]+"    /    "+state,pick_pitcher.bind(town))
	if c.tasted==511:
		button(sheet,"Platform supper",platform_supper,RED)
	if c.tasted:
		button(sheet,"Visit the painted tiles",view.bind(game.blend_view),RED)
		button(sheet,"See the bottles at the mercantile",view.bind(game.bottle_view))
	button(sheet,"Back to orders",open.bind("orders"),INK)

func pick_pitcher(town: int):
	tasting_town = town
	open("pitcher")

func start_tasting(id := -1):
	var opened: bool = s.cider.host(tasting_town) if id<0 else s.cider.plan(id)
	if opened:
		game.refresh()
		open("pitcher")
		game.store_progress()

func read_blend(id: int):
	tasting_blend = id
	open("blend")

func blend_pair(id: int) -> String:
	var flavors: Array = s.cider.FLAVORS.duplicate()
	flavors.remove_at(id%3)
	return " + ".join(flavors)

func pitcher():
	var c = s.cider
	var town := tasting_town
	var first: int = c.first[town]
	heading(s.TOWNS[town]+"    /    %d of 3 blends"%c.count(town))
	if first==c.CLOSED:
		for i in 3:
			var id := town*3+i
			if c.tasted & (1<<id):
				button(sheet,c.BLENDS[id][0]+"    /    "+blend_pair(id),read_blend.bind(id))
			else:
				button(sheet,"Plan "+blend_pair(id)+"    /    Bottle %d"%(id+1),start_tasting.bind(id))
		button(sheet,"Open a tasting",start_tasting,RED)
	else:
		if c.omit[town]>=0:
			var target: int = town*3+c.omit[town]
			label(sheet,"Bottle %d    /    "%(target+1)+blend_pair(target),18,GREEN,true)
			copy("Choose either flavor first. Send both trains with freight to "+s.TOWNS[town]+". A different pair replaces this plan." if first<0 else "Send the marked flavor with freight to "+s.TOWNS[town]+" to finish this bottle. Another flavor changes the blend.")
		else:
			copy("Send a taster to the flavor’s home town and freight to "+s.TOWNS[town]+". Each matching train brings one cask.")
		if first>=0: label(sheet,c.FLAVORS[first]+" arrived first. Choose a second flavor.",18,GREEN,true)
		if s.district.pledge>=0: copy("Finish or cancel the donation before sending cider.")
		var flavors := range(3)
		if c.omit[town]>=0:
			flavors.erase(c.omit[town])
			flavors.append(c.omit[town])
		for i in flavors:
			if i==first: continue
			var line: String = "Preview "+c.FLAVORS[i]+" from "+s.TOWNS[i]
			if first>=0:
				var id: int = c.blend_id(town,first,i)
				line += "   /   "+(c.BLENDS[id][0] if c.tasted & (1<<id) else "New blend")
			if c.suggested(town,i): line += "   /   Planned"
			button(sheet,line,preview_route.bind(i*3+town),RED if c.suggested(town,i) else GREEN).disabled = s.district.pledge>=0
	if guide.reading: button(sheet,"Back to the window",close,INK)
	else: button(sheet,"Back to tastings",open.bind("tastings"),INK)

func cider_orders():
	var c = s.cider
	if c.index<0:
		heading("Inés’s cider orders")
		copy("“The labels came loose on the cart. Can you help me sort these before the train gets here?”")
		copy("Each order sends three casks to three different towns. Match the labels, then carry a taster and a cask on each paid train for an extra $12.")
		button(sheet,"Take the first order",begin_order,RED)
	else:
		var order: Array = c.ORDERS[c.index]
		heading("Cider order    /    %d of 6"%(c.index+1))
		label(sheet,order[0],21,GREEN,true)
		if c.sent<0:
			copy(order[1])
			copy("Choose two casks to swap their shipping labels." if cider_pick<0 else "Choose another label to swap with "+c.FLAVORS[cider_pick].to_lower()+", or the same one to cancel.")
			for i in 3:
				var line := "%s from %s    →    %s"%[c.FLAVORS[i],s.TOWNS[i],s.TOWNS[c.labels[i]]]
				var tag := button(sheet,line,pick_address.bind(i),RED if cider_pick==i else GREEN)
				tag.name = "Cask%d"%i
			if not cider_message.is_empty(): copy(cider_message)
			button(sheet,"Check and seal the order",seal_order,RED)
		elif c.sent==7:
			copy(order[2])
			if c.index+1<c.ORDERS.size():
				button(sheet,"Take the next order",begin_order,RED)
			else:
				copy("All eighteen casks delivered. Inés hangs your shipping labels above the copper urn.")
				button(sheet,"Cider tastings    /    %d of 9 blends"%c.count(),open.bind("tastings"),RED)
		else:
			copy("Send a taster to the recipe’s town and freight to the label’s town. Each cask adds $12 to the two paid fares.")
			if s.district.pledge>=0: copy("Finish the donation or cancel it in Town before sending cider.")
			for i in 3:
				var f: int = c.labels[i]
				var line := "%s    /    %s  →  %s"%[c.FLAVORS[i],s.TOWNS[i],s.TOWNS[f]]
				if c.sent & (1<<i):
					label(sheet,"Delivered    •    "+line,17,GREEN,true)
				else:
					button(sheet,"Preview "+line,preview_route.bind(i*3+f)).disabled = s.district.pledge>=0
	button(sheet,"Back to recipes",open.bind("cider"),INK)

func read_mark(i: int):
	postmark = i
	open("postcard")

func mark_album(previous: String) -> Array:
	var book = s.postmarks
	var plan: Vector2i = book.plan(s.mail_town)
	if previous!="postcard": postmark = maxi(plan.x,0)
	heading("Postmark album    /    %d of 9"%book.count())
	copy("Passengers deliver the waiting bag. Freight sets the next destination. Collect one postmark for each pairing.")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	sheet.add_child(grid)
	label(grid,"FREIGHT  →",13,RED)
	for town in s.TOWNS:
		label(grid,town,16,GREEN,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cells := []
	for i in 9:
		if i%3==0:
			label(grid,s.TOWNS[i/3],16,GREEN,true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var ready: bool = i/3==s.mail_town
		var sent: bool = (book.mask & (1<<i))!=0
		var title := "Read card" if sent else ("Ready" if ready else "Needs bag")
		var cell := button(grid,title,read_mark.bind(i),RED if plan.x==i else (INK if sent else GREEN))
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cells.append(cell)
	if plan.x<0:
		copy("Edith fixes a gold seal to the last sash. “For the one who always knew where to send us.”")
		button(sheet,"Round-robin letters    /    %d of 6"%book.rounds.count(),open.bind("round_letters"),RED)
	elif s.district.pledge>=0:
		copy("Donated trains leave the mail at the depot. Finish the donation or cancel it in Town.")
	else:
		copy("Waiting bag    /    %s    •    As few as %d more %s."%[s.TOWNS[s.mail_town],plan.y,"trains" if plan.y!=1 else "train"])
		var job := "Move the bag" if book.mask & (1<<plan.x) else "New mark"
		button(sheet,"Preview    /    %s    •    %s  →  %s"%[job,s.TOWNS[plan.x/3],s.TOWNS[plan.x%3]],preview_route.bind(plan.x),RED)
	if book.mask: button(sheet,"See the seals at the ticket window",view.bind(game.sorting_view))
	button(sheet,"Back to railway mail",open.bind("mail"),INK)
	return cells

func mark_card():
	var book = s.postmarks
	var p := postmark/3
	var f := postmark%3
	var sent: bool = (book.mask & (1<<postmark))!=0
	heading(book.CARDS[postmark][0] if sent else "An empty page")
	label(sheet,"%s passengers    •    %s freight"%[s.TOWNS[p],s.TOWNS[f]],18,GREEN,true)
	if sent:
		sheet.add_child(preload("res://picnic_print.gd").new(f))
		copy(book.CARDS[postmark][1])
	if s.district.pledge>=0:
		copy("Complete your donation first. The bag will wait.")
	elif p==s.mail_town:
		if not sent: copy("Your bag is ready. Carry it on this train for the postmark.")
		button(sheet,"Preview this train",preview_route.bind(postmark),RED)
	else:
		copy("First deliver the bag to %s with freight to %s. Then run the train above."%[s.TOWNS[s.mail_town],s.TOWNS[p]])
		button(sheet,"Preview the first train",preview_route.bind(s.mail_town*3+p),RED)
	if guide.reading: button(sheet,"Back to the seals",close,INK)
	else: button(sheet,"Back to the album",open.bind("postmarks"),INK)
