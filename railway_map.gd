extends Control

# A timetable diagram. Positions are schematic, with north up.
const FirstBells = preload("res://first_bells.gd")
const INK := Color("183939")
const PAPER := Color("ffedbf")
const GOLD := Color("e5b266")
const FADED := Color("92a296")
const SITES := [Vector2(112,139),Vector2(588,139),Vector2(350,82)]
const STOPS := ["west","east","bend"]
var laid := []
var runnable := []
var links := []
var surveyed := []
var built := []
var available := []
var arroyo := 0

func stop(ui, title: String, action: Callable, point: Vector2, ready: bool, open: bool):
	var item: Button = ui.button(self,title,action,ui.RED if ready else (ui.GREEN if open else ui.INK))
	for state in ["normal","pressed","hover","focus","disabled"]:
		var border := item.get_theme_stylebox(state)
		border.content_margin_top = 4
		border.content_margin_bottom = 4
	item.position = point
	item.size = Vector2(188,54)
	links.append(item)


static func row(ui) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",8)
	ui.sheet.add_child(bar)
	return bar

static func link(ui, bar, title: String, target: String, available := false):
	var item = ui.button(bar,title,ui.open.bind(target),ui.RED if available else ui.GREEN)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func add_tram(ui, songs: bool):
	var office = ui.s.mailbag.post
	arroyo = office.dates.size()
	if not arroyo: return
	var replies: int = 3-office.letters.choices.count(-1)
	var title := "Arroyo tram"
	var hint := ""
	var action = ui.open.bind("hill_post")
	if arroyo<4:
		hint = "%s  •  %d/4"%[["Landing","Trestle","Rails"][arroyo-1],arroyo]
	elif not songs:
		hint = "%d of 3 replies"%replies
		action = ui.open.bind("arroyo_letters")
	elif replies:
		title = "Clinic gifts"
		hint = "Three Good Nights" if replies==3 else "Window Light"
		action = ui.view.bind(office.letters.visit.bind(ui.game))
	else:
		hint = "A Penny a Page"
		action = ui.view.bind(office.crossing.bind(ui.game))
	stop(ui,title+"\n"+hint,action,Vector2(18,12),false,arroyo==4)
	links.back().size.x = 174

func build(ui, songs: bool):
	var game = ui.game
	var s = ui.s
	laid = [game.bluff!=null,game.east!=null,s.stamps[2]>0]
	runnable = [game.Bluff.eligible(s),game.East.eligible(s),game.Bend.eligible(s)]
	ui.heading("Music of the valley" if songs else "Valley railway map")
	surveyed = [s.bluff_street.count()==5,s.stamps[1]==3]
	built = [s.parcels.total()==10,game.flats!=null]
	available = [s.juniper.booking(s)>=0,built[1] and runnable[1]]
	custom_minimum_size = Vector2(700,262 if surveyed.has(true) else 226)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.sheet.add_child(self)
	for i in [0,2,1]:
		var caption: String
		var action = ui.open.bind(STOPS[i])
		if laid[i]:
			caption = ("Ready   •   " if runnable[i] else "Line open   •   ")+("17 s" if i==2 else "26½ s")
		elif i==0:
			caption = "Build the store" if s.level else "Build the office"
			action = ui.open.bind("town")
		else:
			caption = "Plan the "+("band" if i==2 else ("corral" if not s.stamps[1] else "school"))
			action = ui.preview_route.bind(s.charter.route(s,i))
		stop(ui,s.TOWNS[i]+"\n"+caption,action,SITES[i]-Vector2(94,70),runnable[i],laid[i])
	if surveyed[0]:
		var hint := ("Ready" if available[0] else "Line open")+"   •   26½ s" if built[0] else "%d / 10 parcels"%s.parcels.total()
		stop(ui,"Juniper Halt\n"+hint,ui.open.bind("halt" if built[0] else "parcels"),Vector2(18,192),available[0],built[0])
	if surveyed[1]:
		var hint := ("Ready" if available[1] else "Line open")+"   •   36.6 s" if built[1] else "%d / 6 apples"%s.orchard.count()
		stop(ui,"Cider Flats\n"+hint,ui.open.bind("east" if built[1] else "orchard"),Vector2(494,192),available[1],built[1])
	add_tram(ui,songs)
	if songs:
		ui.copy("Open a songbook or choose a station above for its timetable.")
		var music := row(ui)
		link(ui,music,"Town tunes","town_tunes")
		link(ui,music,"Last Light","last_light")
		if game.bluff and s.bluff_street.dates[2]: link(ui,music,"Dock chimes","pipes")
		if s.parcels.total()==10: link(ui,music,"Ten Letters","parcel_music")
		if s.stamps[1]==3: link(ui,music,"Orchard songbook","orchard")
		var cups: bool = built[1] and s.packing.dates.size()==3
		var waltz: bool = s.mailbag.post.dates.size()==4
		var bells := FirstBells.opened(s)>=0
		if cups or s.seeds.dates.size()==4 or waltz or bells:
			var counter := row(ui)
			if bells: FirstBells.offer(ui,counter)
			if waltz: link(ui,counter,"A Penny a Page","penny")
			if cups: link(ui,counter,"Three tin cups    /    %d of 3"%s.packing.verses,"packing")
			if s.seeds.dates.size()==4: link(ui,counter,"Harvest quartet","harvest")
		if s.concert.size()==8 or not s.little.dates.is_empty():
			var players := row(ui)
			if not s.little.dates.is_empty(): link(ui,players,"Music of the Limited","limited_music")
			if s.concert.size()==8: link(ui,players,"Guest musicians","guest_music")
			if s.little.count(): link(ui,players,"The Little Limited","little")
			if s.little.count()==3: link(ui,players,"The request book","school_book")
	else:
		var tickets: Array = ui.branch_jobs.connections(s)
		if not tickets: tickets = ui.branch_jobs.school_and_band(s)
		if not tickets: tickets = s.juniper.print_ticket(s)
		if tickets:
			var last := row(ui)
			for ticket in tickets:
				var title: String = ui.branch_jobs.milestone(ticket)
				var item = ui.button(last,title,ui.branch_jobs.choose.bind(ui,ticket),ui.RED if s.done==7 else ui.GREEN)
				item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif s.album.selected>=0: ui.copy("Your photograph needs the local train. Close the map and depart with 4.")
		elif FirstBells.opened(s)==s.day-1 and s.day>1:
			FirstBells.offer(ui,row(ui))
		elif surveyed!=built: ui.copy("Choose a dotted stop to plan the deliveries that open it.")
		elif s.done==7: ui.copy("Choose a ready stop to check its timetable. Press 4 from the station for the local.")
		elif laid.has(false): ui.copy("Choose a stop to see its timetable or help open the line. Dotted track shows the survey.")
		else: ui.copy("Book both fares and fill the tender. Each train you can take will show Ready.")
		if not laid[2] or not laid[1]:
			var offers := []
			if not laid[2]: offers.append(game.Bend.invitation(s))
			if not laid[1]: offers.append(game.East.invitation(s))
			var letters: HBoxContainer
			for request in offers:
				if not request: continue
				if not letters: letters = row(ui)
				var title: String = "Note from "+request.sender+"    •    "+s.TOWNS[request.town]
				ui.button(letters,title,ui.branch_jobs.choose.bind(ui,request)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if game.bluff or game.east:
			var routes := row(ui)
			if game.bluff:
				if surveyed[0]: link(ui,routes,"Return parcels    /    %d of 10"%s.parcels.total(),"parcels")
				else: link(ui,routes,"Bluff Street    /    %d of 5"%s.bluff_street.count(),"bluff_book")
			if game.bluff and game.east:
				var both: bool = game.Through.eligible(s)
				link(ui,routes,"Valley Limited   •   "+("Ready" if both else "39 s"),"limited",both)
			if game.bluff and laid[2]:
				var mail: bool = game.Through.mail_ready(s)
				link(ui,routes,"Canyon Mail   •   "+("Ready" if mail else "29½ s"),"canyon",mail)
			if built[1]: link(ui,routes,"Packing house    /    %d of 3"%s.packing.dates.size(),"packing",s.packing.ready(s))
			elif s.stamps[1]==3: link(ui,routes,"Orchard    /    %d of 6"%s.orchard.count(),"orchard")
		if game.bluff and game.east:
			var school := row(ui)
			if s.celebrated and game.bend_stop: link(ui,school,"Orchard Flyer   /   "+("Ready" if s.seeds.ready(s) else "%d of 4"%s.seeds.dates.size()),"flyer",s.seeds.ready(s))
			link(ui,school,"The Little Limited    /    %d of 6 tickets"%s.little.dates.size(),"little")
			if s.little.count()==3: link(ui,school,"The request book    /    %d of 3"%s.little.requests.count(),"school_book")
	var bottom := row(ui)
	link(ui,bottom,"Timetables" if songs else "Music of the valley","atlas" if songs else "atlas_music")
	link(ui,bottom,"Town work","branch_jobs")
	ui.button(bottom,"See the whole railway",ui.view.bind(game.whole_line)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(bottom,"Close    /    A",ui.close,ui.INK)

func track(points: PackedVector2Array, open: bool, active := false):
	var ink := GOLD if active else PAPER
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		if not open:
			draw_dashed_line(a,b,FADED,2.,6.)
			continue
		var crossbar := (b-a).normalized().orthogonal()*6.
		var steps := maxi(1,roundi(a.distance_to(b)/9.))
		for j in steps:
			var tie := a.lerp(b,float(j)/steps)
			draw_line(tie-crossbar,tie+crossbar,ink,2.,true)
	if open: draw_polyline(points,ink,5.,true)
	if open: draw_polyline(points,INK,2.,true)

# The short branch crosses the western stream above the Red Bluff line.
func draw_tram():
	var rail := PackedVector2Array([Vector2(200,41),Vector2(239,41),Vector2(280,82)])
	if arroyo>=2:
		for x in [201,214,227]:
			draw_polyline([Vector2(x,43),Vector2(x+6,59),Vector2(x+13,43)],GOLD,2.,true)
		draw_line(Vector2(200,46),Vector2(244,46),GOLD,2.)
	track(rail,arroyo>=3,arroyo==4)
	draw_circle(rail[0],6.,PAPER)
	draw_circle(rail[0],3.,INK)
	if arroyo==4:
		draw_rect(Rect2(210,23,24,13),GOLD)
		draw_rect(Rect2(208,21,28,3),PAPER)
		for x in [213,221,229]:
			draw_rect(Rect2(x,26,3,6),INK)
		for x in [215,229]:
			draw_circle(Vector2(x,37),4.,INK)
			draw_circle(Vector2(x,37),2.,PAPER)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	draw_rect(Rect2(5,5,690,size.y-10),GOLD,false,1.)
	# Mesa silhouettes and a stream under the two trestles.
	for side in [-1,1]:
		var ridge := PackedVector2Array()
		for p in [Vector2(95,60),Vector2(134,49),Vector2(146,29),Vector2(184,29),Vector2(191,46),Vector2(211,51),Vector2(224,39),Vector2(257,39),Vector2(267,50),Vector2(317,60)]:
			ridge.append(Vector2(350+p.x*side,p.y))
		draw_colored_polygon(ridge,Color("405952"))
		draw_polyline(ridge,Color("aa8d5b"),1.5,true)
		for k in 3:
			var stream := PackedVector2Array()
			for h in range(8,int(size.y)-6,3):
				stream.append(Vector2(350+side*(141+k*4+sin(h*.067)*6+sin(h*.029)*13),h))
			draw_polyline(stream,Color("498780"),1.6,true)
	if arroyo: draw_tram()
	track([Vector2(275,167),Vector2(251,143),Vector2(251,106),Vector2(275,82),Vector2(425,82),Vector2(449,106),Vector2(449,143),Vector2(425,167),Vector2(275,167)],true)
	for i in 2:
		var d := -1 if i==0 else 1
		track([Vector2(350+d*99,106),Vector2(350+d*136,87),Vector2(350+d*214,87),Vector2(350+d*238,111),SITES[i],Vector2(350+d*210,167),Vector2(350+d*75,167)],laid[i],runnable[i])
	for i in 2:
		if not surveyed[i]: continue
		var sign_x := -1 if i==0 else 1
		var site := Vector2(350+sign_x*278,167)
		track([SITES[i],Vector2(site.x,139),site,Vector2(350+sign_x*210,167)],built[i],available[i])
		draw_circle(site,9.,INK,true,-1.,true)
		draw_circle(site,7.,GOLD if available[i] else (PAPER if built[i] else FADED),true,-1.,true)
		draw_circle(site,3.,INK,true,-1.,true)
	for i in 3:
		draw_circle(SITES[i],10.,INK,true,-1.,true)
		draw_circle(SITES[i],8.,GOLD if runnable[i] else (PAPER if laid[i] else FADED),true,-1.,true)
		draw_circle(SITES[i],4.,INK,true,-1.,true)
	# Two-tone compass rose inside the local loop.
	var center := Vector2(350,125)
	draw_arc(center,20,0,TAU,48,FADED,1.,true)
	for i in 8:
		var axis := Vector2.UP.rotated(i*PI/4.)
		var point := center+axis*(28 if i%2==0 else 15)
		var wing := axis.orthogonal()*5.
		draw_colored_polygon([center,point,center+wing],GOLD)
		draw_colored_polygon([center,point,center-wing],PAPER)
	draw_circle(center,3.,INK)
	draw_circle(Vector2(350,167),9.,GOLD,true,-1.,true)
	draw_circle(Vector2(350,167),5.,INK,true,-1.,true)
	draw_string(ThemeDB.fallback_font,Vector2(250,201),"S O M E W H E R E",HORIZONTAL_ALIGNMENT_CENTER,200,16,GOLD)
