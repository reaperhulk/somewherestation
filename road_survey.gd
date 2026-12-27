extends Control

# Identify the destination, not the ticket. Either first road can
# lead to the same three-town network. Recompute from the waybills.
const Flags = preload("res://flag_stops.gd")
const PAPER := Color("ffedc4")
const GOLD := Color("ffc665")
const SITES := [Vector2(48,87),Vector2(154,87),Vector2(101,36)]
var first := -1
var choice := -1
var names := []
var title: Font

# The pin records a destination within one of three service types.
# Each value is the actual sequence of passenger/freight ticket keys.
static func opening(a: int,music := false,ranch := false) -> Dictionary:
	var result := {}
	var keys := Flags.tickets(a,music,ranch)
	var third: int = keys[0]
	var return_key: int = keys[1]
	for b in 3:
		if b==a: continue
		var other: int = 3-a-b
		var first_key: int = 3*a+b
		result[b] = [third,first_key,3*a+other,3*other+b]
		result[3+b] = [third,first_key,first_key]
		result[6+b] = [return_key,first_key]
	return result

static func goal(s,id: int) -> String:
	return ("Large stage at " if id<3 else "Double stage to " if id<6 else "Express stage to ")+s.TOWNS[id%3]

static func paths(s,routes: Array) -> Dictionary:
	var result := {}
	var a := Flags.sponsor(s)
	if a<0 or s.charter.waiting() or not routes or Flags.loan(s): return result
	var plans = s.council.plans
	for key in routes:
		var b: int = key%3
		var other: int = 3-a-b
		if plans.express_offer(s.charter)==a and plans.express_from<0:
			result[6+b] = [key]
			continue
		if Flags.last_road(s):
			result[b] = [key]
			continue
		if plans.linked(a,b):
			result[3+b] = [key]
			continue
		if s.stamps[a]==1 and s.stamps[b]==1:
			result[3+b] = [key,key]
		# Fill the first town's last two bays, leaving both neighbours
		# exactly one pickup short of opening the third road.
		if s.stamps[b]!=1: continue
		var legs := [key]
		if s.stamps[a]==1 and s.stamps[other]==1:
			legs.append(3*a+other)
		elif not (s.stamps[a]==2 and s.stamps[other]==2 and plans.linked(a,other)):
			continue
		for hub in [b,other]:
			if not result.has(hub) or hub==b:
				result[hub] = legs+[3*(3-a-hub)+hub]
	return result

static func options(ui) -> Dictionary:
	if ui.chapter.crossroads(): return opening(Flags.sponsor(ui.s),Flags.music(ui.s),Flags.ranch(ui.s))
	return paths(ui.s,ui.chapter.bay_routes())

static func pinned(ui) -> int:
	var draft: Array = ui.s.council.plans.bay_draft
	if draft and Flags.loan(ui.s):
		for ticket in ui.chapter.bay_routes():
			if ticket%3==draft[0]: return ticket
		return -1
	var id: int = ui.s.council.plans.road_pin
	if id<0: return -1
	var legs: Array = options(ui).get(id,[])
	return legs.front() if legs else -1

static func pin(ui,i: int):
	if ui.page not in ["road_survey","freight_school","spring_survey"]: return
	var ids := options(ui).keys()
	ids.sort()
	if i>=ids.size() or i < -1: return
	ui.s.council.plans.road_pin = ids[i] if i>=0 else -1
	ui.chapter.sync()
	ui.open("spare_bay")
	ui.game.store_progress()

static func footer(ui):
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if ui.chapter.crossroads():
		ui.button(row,"S    Link two towns in 2 trips",ui.s.council.plans.sisters.begin.bind(ui),ui.RED)
	if options(ui):
		ui.button(row,"M    Map the stage roads",ui.open.bind("road_survey"),ui.GREEN).size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(row,"Esc    Back to town projects",ui.close,ui.INK).size_flags_horizontal = SIZE_EXPAND_FILL

static func page(ui):
	var s = ui.s
	var paths_left := options(ui)
	var ids := paths_left.keys()
	ids.sort()
	var early: bool = ui.chapter.crossroads()
	ui.sheet.add_theme_constant_override("separation",3 if early else 7)
	ui.heading("Stage roads    /    Choose a destination")
	if early:
		ui.copy("Pin a road with 1–6. Stop at the flag today, then at both flags on each later trip. You can change the pin before departure.").custom_minimum_size.x = 840
	else:
		ui.copy("Select a card to pin the next train. Stop at both flags each trip. Follow the towns listed along the bottom for your second pickup.").custom_minimum_size.x = 840
	var opening_line: int = s.council.plans.opening_line(s)
	var grid := GridContainer.new()
	grid.columns = 2
	ui.sheet.add_child(grid)
	for i in ids.size():
		var id: int = ids[i]
		var b := id%3
		var hub := id<3
		var express := id>=6
		var stops := []
		for key in paths_left[id]: stops.append(["Bluff","Cottonwood","Bend"][key%3])
		var selected: bool = s.council.plans.road_pin==id
		var card = ui.button(grid,"",pin.bind(ui,i),ui.RED if selected else ui.INK)
		card.custom_minimum_size = Vector2(436,158 if early else 172)
		var trade := "Trade the last two wagons at the sending town for the first two at the receiving town."
		if hub: trade = "Swap the front and rear wagons at "+s.TOWNS[b]+" for both neighbors’ rear wagons."
		elif not express: trade += " Each direction has its own licence."
		card.tooltip_text = "Drive the stage to earn a winter crew.\n"+trade
		var picture = new()
		picture.first = Flags.sponsor(s)
		picture.choice = id
		picture.names = s.TOWNS
		picture.title = ui.title_font
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		card.add_child(picture)
		picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var label: String = "Large stage" if hub else "Double stage"
		var supply: String = s.council.NAMES[5-b]+"    +2 "+s.council.GOODS[b] if hub else "Locals swap 2 supplies"
		var spring: String = s.TOWNS[b]+" seats 3" if hub else "Both locals seat 3"
		var winter := "3 winter routes" if hub else "1 winter route"
		var night := "Night connection    +$4–6" if hub else "Night    Both locals  +$4–6"
		if express:
			label = "Express stage"
			supply = s.TOWNS[b]+" local    +2 "+s.council.GOODS[picture.first]
			spring = "Spring via "+s.council.NAMES[5-b]
			night = "One way at night    +$6–8"
		var pair := opening_line-2
		var bonus: bool = opening_line>=3 and (hub or picture.first+b==pair)
		if bonus:
			winter = ("Winter ×3" if hub else "Winter ×1")+"  •  "+["Fence trade","Band supper","Early Flyer"][pair-1]
			card.tooltip_text += "\n"+[
				"Both locals carry iron and food. Two works in the sending town double the extra load.",
				"Canyon Mail brings two food, plus one per stop with two works.",
				"Run the Orchard Flyer from any home once the schoolhouse and bandstand open."
			][pair-1]
		picture.caption(ui,Vector2(216,12),str(i+1)+"    "+label,18,true)
		picture.caption(ui,Vector2(216,38),supply,15)
		picture.caption(ui,Vector2(216,59),winter,14 if bonus else 15,bonus)
		picture.caption(ui,Vector2(216,80),spring if express else spring+" in spring",14)
		picture.caption(ui,Vector2(216,101),night,14)
		var subtitle := "%d trip"%stops.size()+("s" if stops.size()>1 else "")
		if early:
			var project: String = ui.chapter.Booking.WORK[picture.first][1] if express else ("Canyon road" if Flags.ranch(s) else "Corral" if Flags.music(s) else "Bandstand")
			subtitle += "    /    "+project+" today"
		else: subtitle += "    /    "+" → ".join(stops)
		picture.caption(ui,Vector2(14,131 if early else 137),("Signed    •    " if id==s.council.plans.trained_road and selected else "Pinned    •    " if selected else "")+subtitle,15,true)
	if not early: ui.copy("Gold marks the larger stage. Each spring seat carries one group. Build two works in a supplying town to double its delivery.").custom_minimum_size.x = 840
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if ids: ui.button(row,"T    Freight school    /    Earn $6",ui.open.bind("freight_school"),ui.RED)
	if ids: ui.button(row,"P    Spring forecast",ui.open.bind("spring_survey"),ui.GREEN)
	if s.council.plans.road_pin in ids: ui.button(row,"X    Clear pin",pin.bind(ui,-1),ui.RED)
	ui.button(row,"Esc    Back to day two" if early else "Esc    Back to spare wagon",ui.open.bind("spare_bay"),ui.GREEN).size_flags_horizontal = SIZE_EXPAND_FILL

func caption(ui,at: Vector2,value: String,points: int,gold := false):
	var node = ui.label(self,value,points,ui.HONEY if gold else ui.CREAM,gold)
	node.position = at
	node.mouse_filter = MOUSE_FILTER_IGNORE

func _draw():
	var hub := choice<3
	for a in 3:
		for b in a:
			if not hub and (first not in [a,b] or choice%3 not in [a,b]): continue
			var axis: Vector2 = (SITES[b]-SITES[a]).normalized()
			for side in [-1,1]:
				var d: Vector2 = axis.orthogonal()*3.*side
				draw_line(SITES[a]+d,SITES[b]+d,GOLD if not hub else PAPER,2.,true)
	if choice>=6:
		var toward: Vector2 = SITES[choice%3]-SITES[first]
		var arrow: Vector2 = SITES[first]+toward*.62
		for side in [-1,1]:
			draw_line(arrow,arrow-toward.normalized().rotated(.65*side)*16.,GOLD,4.,true)
	for i in 3:
		var lit := i==choice%3 or (not hub and i==first)
		var color := GOLD if lit else PAPER
		var point: Vector2 = SITES[i]
		draw_circle(point,10. if lit else 6.,color,true,-1.,true)
		draw_circle(point,4. if lit else 3.,Color("172d2b"),true,-1.,true)
		var text_at := point+Vector2(-50,-15 if i==2 else 29)
		draw_string(title,text_at,names[i],HORIZONTAL_ALIGNMENT_CENTER,100,14,color)
	draw_line(Vector2(14,128),Vector2(422,128),Color("ffffff55"),1.)
