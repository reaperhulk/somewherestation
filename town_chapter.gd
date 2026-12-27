extends HBoxContainer

const Booking = preload("res://booking_preview.gd")
const Survey = preload("res://road_survey.gd")
const Flags = preload("res://flag_stops.gd")
const REWARDS := [
	["Plot the canyon road","Grow peaches","Print the Gazette"],
	["Paint the gate","Open the east line","Plant the orchard"],
	["Conduct the band","Sail paper boats","Visit Dr. Chen"]
]
const POWER := ["Shunt six cars","Open western freight","Run passenger trains west","Ride the night train"]
var ui
var enabled := false
var board := preload("res://council_board.gd").new()
var council_button: Button
var offer := preload("res://freight_offer.gd").new()
var offer_button: Button
var plans_button: Button
var bay_button: Button
var relief_button: Button
var plate_button: Button
var platform_button: Button
var toggle: Button
var mesa: Button
var review: Button
var build_now: Button
var band: Button
var orders: Button
var trains := []
var shunts := []
var keys := []
var target := -1

func build(desk, header, message):
	ui = desk
	platform_button = ui.button(header,"Platform letters",ui.open.bind("platform_letters"),ui.GREEN)
	header.move_child(platform_button,3)
	council_button = ui.button(header,"Valley council",ui.open.bind("council"),ui.RED)
	header.move_child(council_button,3)
	toggle = ui.button(header,"Station desk",flip,ui.GREEN)
	header.move_child(toggle,3)
	plans_button = ui.button(header,"Town plans",ui.open.bind("town_plans"),ui.INK)
	header.move_child(plans_button,3)
	bay_button = ui.button(header,"Spare bay\nShift 1",ui.open.bind("spare_bay"),ui.RED)
	header.move_child(bay_button,3)
	relief_button = ui.button(message,"Shift R    Relief run",ui.open.bind("relief"),ui.RED)
	build_now = ui.button(message,"",construct,ui.RED)
	orders = ui.button(message,"Orders",ui.open.bind("work_orders"))
	band = ui.button(message,"Conduct",conduct)
	add_theme_constant_override("separation",10)
	for i in 2:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = SIZE_EXPAND_FILL
		add_child(row)
		var b: Button = ui.button(row,"",choose.bind(i),ui.GREEN if not i else "73472f")
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.clip_text = true
		trains.append(b)
		shunts.append(ui.button(row,"Shunt\n+ bonus",yard.bind(i),ui.INK))

	mesa = ui.button(self,"",ride_mesa,ui.GREEN)
	mesa.hide()
	review = ui.button(self,"",ui.open.bind("works_choice"),ui.RED)
	review.hide()
	offer_button = ui.button(self,"Free partner\nShift 5",offer.open.bind(ui),ui.RED)
	offer_button.hide()
	plate_button = ui.button(self,"B    Route sign",read_plate,ui.INK)
	plate_button.hide()

func ride_mesa():
	if ui.page=="" and mesa.is_visible_in_tree() and ui.game.mesa_line:
		ui.game.mesa_line.open(ui)

func read_plate():
	if ui.game.stage_stop and ui.game.stage_stop.watching:
		ui.game.stage_stop.visit(ui.game,false,not ui.game.stage_stop.reading)

func flip():
	enabled = not enabled
	toggle.release_focus()
	ui.update()

func construct():
	if ui.s.celebrated: board.action(ui)
	elif ui.s.level==1: ui.build_trestle()
	else: ui.construct()

func conduct():
	if ui.s.celebrated and ui.s.council.home==0: ui.open("iron_works")
	elif ui.s.celebrated and ui.s.council.home==1: ui.open("market_rows")
	elif ui.s.celebrated and ui.s.council.home==2: ui.open("troupe")
	else: ui.game.bend_stop.conduct(ui.game)

# A half-delivery frees the other slot for a second town. Only advertise
# a roadside transfer when the actual route offers the local track.
func offers(s) -> Array:
	if crossroads() and Flags.music(s): return Flags.opening_keys(s)
	var choices := usual_offers(s)
	var double_ticket := -1
	var sponsor := Flags.sponsor(s)
	if sponsor>=0 and s.day>2 and not s.charter.waiting() and s.stamps[sponsor]<3:
		var guests := []
		for town in 3:
			if town==sponsor or s.stamps[town]>=3: continue
			var route: String = ui.game.Driving.pair_route(s,[sponsor,town])
			if route in ["Depot","Creek switch",ui.game.Driving.FORK]: guests.append(town)
		if guests:
			guests.sort_custom(func(a,b):return s.stamps[a]<s.stamps[b])
			double_ticket = sponsor*3+guests[0]
	var i: int = s.council.plans.focus
	if i>=0 and s.stamps[i]<3:
		choices.erase(i*4)
		choices.push_front(i*4)
	if double_ticket>=0: return [choices[0],double_ticket]
	return choices.slice(0,2)

func usual_offers(s) -> Array:
	var direct := []
	var split := []
	var held := []
	for i in 3:
		if s.stamps[i]<3: direct.append(i)
		if s.charter.held[i]: held.append(i)
	# Prefer a missing prerequisite or a waiting delivery, then the
	# least developed town. Keep the player's last town in reach.
	var weight := []
	for i in 3:
		var priority: int = -s.stamps[i]
		if i in held: priority += 5
		if s.level==1 and i==0 and not s.stamps[0]: priority += 10
		if s.level==2 and not s.stamps[i]: priority += 10
		weight.append(priority)
	direct.sort_custom(func(a,b): return weight[a]>weight[b])
	if not direct:
		for i in 3:
			if s.level>=2 and s.TOWNS[i] in s.lamps_left(): split.append(i*4)
		if not split: return [0,4]
		return split.slice(0,2)
	var first: int = direct[0]
	for i in held:
		for j in direct:
			if i==j: continue
			var pair := [i,j] if s.charter.held[i]==2 else [j,i]
			if s.charter.held[j] and s.charter.held[j]==s.charter.held[i]: continue
			var route: String = ui.game.Driving.pair_route(s,pair)
			if not s.charter.held[j] and route not in ["Depot","Creek switch",ui.game.Driving.FORK]: continue
			var key: int = pair[0]*3+pair[1]
			if key not in split: split.append(key)
	if split and s.day==2: return split.slice(0,2) if split.size()>1 else [first*4,split[0]]
	var result := [first*4]
	if split: result.append(split[0])
	elif direct.size()>1:
		var second: int = direct[1]
		# A new town or another chapter in the one just served.
		for i in direct:
			if i!=first and s.stamps[i] and absi(s.charter.dates[i*3+s.stamps[i]-1])==s.day-1: second = i
		var pair := [second,first]
		var route: String = ui.game.Driving.pair_route(s,pair)
		if not held and route in ["Depot","Creek switch",ui.game.Driving.FORK]:
			result.append(second*3+first)
		else:
			result.append(second*4)
	return result

func caption(s,key: int) -> String:
	var p := key/3
	var f := key%3
	var cargo: String = s.request(0,p)+"  +  "+s.request(1,f)
	var route: String = ui.game.Driving.pair_route(s,[p,f])
	var line := "Direct"
	if route=="Creek switch": line = "Take the west track"
	if s.stamps[p]>=3 and s.stamps[f]>=3:
		var gift := "Bring home the lamp" if s.TOWNS[p] in s.lamps_left() else "Earn the final fare"
		return s.TOWNS[p]+"   /   "+gift+"\n"+cargo+"\n"+line
	var calls := Flags.offers(s,[p,f])
	if s.day==2 and calls.size()==1 and Flags.sponsor(s)>=0:
		var call: Dictionary = calls.front()
		var reward := "Four road plans"
		if key==Flags.opening_keys(s)[1]: reward = "Express stage next trip"
		return Booking.WORK[call.town][call.index%3]+"    /    "+reward+"\n"+cargo+"\nBrake for "+call.load
	if Flags.double_call(s,calls) and route in ["Depot","Creek switch",ui.game.Driving.FORK]:
		var track := "Local" if route=="Depot" else "Local 1" if route=="Creek switch" else "Local 3"
		var plans = s.council.plans
		var reward := "Brake at both flags for a free clock reload" if plans.partner in [-1,p,f] and not plans.linked(p,f) and plans.host<0 else "Brake at both flags"
		if s.council.plans.express_offer(s.charter)==p:
			reward = "Stop at both flags for an express stage"
		if Flags.last_road(s): reward = "Both flags give "+s.TOWNS[f]+" the large stage"
		return Booking.WORK[p][s.stamps[p]]+" + "+Booking.WORK[f][s.stamps[f]]+"\n"+cargo+"\n"+track+"    •    "+reward
	var town: int = calls[0].town if calls else p
	var stage: int = s.stamps[town]
	if calls:
		var other := f if town==p else p
		var also: String = Booking.WORK[other][s.stamps[other]]
		line = "Brake for "+calls[0].load.replace("A printing","a printing")+"  •  "+also+(" started" if calls.size()==2 else " guaranteed")
		if route==ui.game.Driving.FORK: line = "Local  /  "+line
		if route=="Creek switch": line = "Local  /  "+line
	elif p!=f: line = "Also finish the "+Booking.WORK[f][s.stamps[f]].to_lower()
	elif s.charter.held[p]: line = "Complete the waiting order"
	if not calls and p==f and route!="Creek switch": line = s.TOWNS[p]+"    /    "+line
	if not calls and p==f and s.level>=2 and s.TOWNS[p] in s.lamps_left() and route!="Depot": line += "    •    Collect lamp"
	return Booking.WORK[town][stage]+"   →   "+REWARDS[town][stage]+"\n"+cargo+"\n"+line

# A scheduled double pickup can use the original curve even after
# a town opens a platform. Ordinary tickets keep their usual routing.
func bay_routes() -> Array:
	var s = ui.s
	var town := Flags.sponsor(s)
	if town<0 or s.day<3 or s.done or s.level>=4 or s.parcels.handcar>=0: return []
	var routes := []
	if Flags.last_road(s) or Flags.loan(s):
		for p in 3:
			if p==town: continue
			var f: int = 3-town-p
			if s.available_pair(p,f): routes.append(3*p+f)
		return routes
	for other in 3:
		if s.available_pair(town,other) and Flags.double_call(s,Flags.offers(s,[town,other])):
			routes.append(3*town+other)
	return routes

func last_road_page(s,town: int):
	ui.heading("Last road    /    Choose the stage stop")
	ui.copy(s.TOWNS[town]+" lends its spare wagon to the other two towns. Finish both projects to open the last road and recruit the third winter crew.").custom_minimum_size.x = 745
	ui.copy("The stage brings supplies to the train below. Two works in the stage town double the load. In spring its local takes three groups. Two can go on together by road.")
	var routes := bay_routes()
	for i in routes.size():
		var p: int = routes[i]/3
		var f: int = routes[i]%3
		ui.label(ui.sheet,"Wagon landing    /    "+s.CARGO[p][2]+"    →    Stage road    /    "+s.PEOPLE[f][2],17,ui.GREEN,true)
		var jobs: String = Booking.WORK[p][2]+" + "+Booking.WORK[f][2]
		var title: String = "%d    Large stage at "%(i+1)+s.TOWNS[f]+"    •    $%d"%s.pair_quote(p,f)
		if Survey.pinned(ui)==routes[i]: title = "◆    "+title
		var stage: String = s.council.NAMES[5-f]+" +2 "+s.council.GOODS[f]
		ui.button(ui.sheet,title+"\n"+jobs+"    /    "+stage,book_bay.bind(i),ui.RED if not i else ui.GREEN)
	var plans = s.council.plans
	if plans.partner<0:
		ui.copy("Set a priority in Town plans to sign a freight partner free. Hiring later costs $%d."%plans.PRICE if plans.focus<0 else "Finish both projects to sign "+s.TOWNS[plans.focus]+" as your freight partner.")
	ui.copy("Brake at both flags. Use V then Space for a crew stop. Press ↑ to continue. A missed pickup leaves the third road closed.")
	Survey.footer(ui)

func loan_page(s,town: int):
	var c = s.council
	ui.heading(s.TOWNS[town]+"    /    Lend the spare bay")
	var letter: String = [
		"Marta folded the survey map away. “There’s room in our wagon now. Who needs it?”",
		"Tomás swept the last straw out of the bay. “Tell the neighbours it’s theirs for the day.”",
		"Mr. Bell packed up the music stands. “Let’s put someone else in the front row.”"
	][town]
	ui.copy(letter).custom_minimum_size.x = 790
	ui.copy("Brake at both flags to finish two projects and open a winter road. The town you visit at Stage road sends supplies on the train shown under your ticket.")
	var routes := bay_routes()
	for i in routes.size():
		var p: int = routes[i]/3
		var f: int = routes[i]%3
		var goods: String = s.CARGO[p][s.stamps[p]]
		var guests: String = s.PEOPLE[f][s.stamps[f]]
		ui.label(ui.sheet,"Wagon landing    /    "+goods+"    →    Stage road    /    "+guests,18,ui.GREEN,true)
		var jobs: String = Booking.WORK[p][s.stamps[p]]+" + "+Booking.WORK[f][s.stamps[f]]
		var reward: String = c.NAMES[f]+" sends +2 "+c.GOODS[f]+" on "+c.NAMES[5-f]+" during construction"
		var mark := "◆    " if c.plans.bay_draft and c.plans.bay_draft[0]==f else ""
		ui.button(ui.sheet,mark+"%d    %s    •    $%d\n%s"%[i+1,jobs,s.pair_quote(p,f),reward],book_bay.bind(i),ui.RED if not i else ui.GREEN)
	ui.copy("V then Space for a crew stop. ↑ to continue. One work in the Stage road town reserves a spring seat. Three works give two seats and double the winter move from three wagons to six.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"M    Compare suppliers",ui.open.bind("bay_survey"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Back to town projects",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func crossroads() -> bool:
	var s = ui.s
	return s.day==2 and s.level<2 and not s.done and s.parcels.handcar<0 and Flags.sponsor(s)>=0 and (ui.BandTrain.connection(s).size()==2 or (Flags.music(s) and s.charter.waiting()==1))

func first_routes(town: int):
	var s = ui.s
	var music := Flags.music(s)
	var other: String = s.TOWNS[(2 if music else 1) if town==0 else 0]
	var third := "Cottonwood" if music else "Silver Bend"
	var waiting := ("bandstand" if music else "corral") if town==0 else "canyon road"
	var ranch := Flags.ranch(s)
	if ranch:
		other = s.TOWNS[3-town]
		third = "Red Bluff"
		waiting = "bandstand" if town==1 else "corral"
	var local: String = s.TOWNS[town]
	ui.heading("Day two    /    Where will the stage run?")
	ui.copy("Both trains finish the "+waiting+". The flag pickup decides which roads open next.").custom_minimum_size.x = 810
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	ui.sheet.add_child(row)
	for i in 2:
		var ticket := opening_ticket(town,i)
		var express: bool = ticket==Flags.opening_keys(s)[1]
		var col := VBoxContainer.new()
		row.add_child(col)
		col.custom_minimum_size.x = 408
		col.add_theme_constant_override("separation",8)
		var image := TextureRect.new()
		col.add_child(image)
		image.texture = [preload("res://art/route-neighbors-home-0.jpg"),preload("res://art/route-neighbors-home-1.jpg"),preload("res://art/route-band-invitation.jpg")][town if express else 2]
		if ranch and not express: image.texture = preload("res://art/stake_road.jpg")
		elif music and not express: image.texture = preload("res://art/stock_pen.jpg")
		if music: image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if town==2 and express: image.texture = preload("res://art/route-fountain.jpg")
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.custom_minimum_size.y = 156
		var project: String = Booking.WORK[town][1] if express else ("Canyon road" if ranch else "Corral" if music else "Bandstand")
		ui.label(col,project+"    /    "+("Express stage" if express else "Four road plans"),19,ui.RED,true)
		var note: String
		if express:
			note = "One more trip. Send a one-way stage from "+local+" to "+other+" or "+third+". Its local gains 2 "+s.council.GOODS[town]+". Earn $6 at night in that direction."
		else:
			note = "Two or three more trips. Double one road for supplies on both locals, or link all three towns for three winter crews. Either way you get extra seats in spring."
		var copy = ui.label(col,note,17,ui.INK)
		copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.size_flags_vertical = SIZE_EXPAND_FILL
		var call: Dictionary = Flags.offers(s,[ticket/3,ticket%3]).front()
		var mark := "◆    " if Survey.pinned(ui)==ticket else ""
		ui.button(col,mark+"%d    Drive    /    $%d\nBrake for "%[i+1,s.pair_quote(ticket/3,ticket%3)]+call.load,book_bay.bind(i),ui.GREEN if not express else "73472f")
	var teacher = preload("res://cab_teacher.gd")
	ui.label(ui.sheet,teacher.PEOPLE[town]+"    /    "+teacher.GOALS[town]+"    •    "+teacher.PRIZES[town]+" on "+local+" trains",16,ui.GREEN,true)
	if ranch: ui.copy("Link Cottonwood and Silver Bend for the early Flyer after the schoolhouse and bandstand. Press 2 aboard for a crew stop.").custom_minimum_size.x = 810
	elif music: ui.copy("Link Red Bluff and Silver Bend for food on Canyon Mail. Press 2 aboard for a crew stop.").custom_minimum_size.x = 810
	else: ui.copy("Link Red Bluff and Cottonwood to swap iron and food on both locals. Press 2 aboard for a crew stop.").custom_minimum_size.x = 810
	Survey.footer(ui)

# Match the two tickets on the desk when neither has been displaced by a town priority.
func opening_ticket(town: int,i: int) -> int:
	var both := Flags.opening_keys(ui.s)
	if both[0] in keys and both[1] in keys: return keys[i]
	return both[i]

func bay_page():
	var s = ui.s
	var town := Flags.sponsor(s)
	var plans = s.council.plans
	if crossroads():
		first_routes(town)
		return
	if Flags.loan(s):
		loan_page(s,town)
		return
	if Flags.last_road(s):
		last_road_page(s,town)
		return
	var express: bool = plans.express_offer(s.charter)==town
	ui.heading(s.TOWNS[town]+("    /    Express stage" if express else "    /    Spare bay"))
	ui.copy(["Marta","Tomás","Mr. Bell"][town]+" kept a second bay for you. Take the local curve past both flags, even if the branch line is open.").custom_minimum_size.x = 645
	ui.label(ui.sheet,"Wagon landing    /    "+s.CARGO[town][s.stamps[town]]+" for "+s.PEOPLE[town][s.stamps[town]],18,ui.RED,true)
	var routes := bay_routes()
	for i in routes.size():
		var other: int = routes[i]%3
		var stage: int = s.stamps[other]
		var project: String = Booking.WORK[town][s.stamps[town]]+" + "+Booking.WORK[other][stage]
		var reward: String = REWARDS[town][s.stamps[town]]+"    /    "+REWARDS[other][stage]
		var linked: bool = plans.linked(town,other)
		if express:
			reward = s.TOWNS[other]+" local    /    +2 "+s.council.GOODS[town]+"    •    Spring connection from "+s.council.NAMES[5-other]
		else: reward += "    •    Double stage" if linked else "    •    New road"
		ui.label(ui.sheet,"Stage road    /    "+s.TOWNS[other]+"    •    "+s.PEOPLE[other][stage]+" for "+s.CARGO[other][stage].to_lower(),17,ui.GREEN,true)
		var mark := "◆    " if Survey.pinned(ui)==routes[i] else ""
		var b = ui.button(ui.sheet,mark+"%d    Drive    /    %s    •    $%d\n%s"%[i+1,project,s.pair_quote(town,other),reward],book_bay.bind(i),ui.GREEN if not i else "73472f")
		var line: int = s.council.orders.corridor(s.council,town,other)
		b.tooltip_text = "Upgrade this spring road to two groups in either direction." if linked else s.council.NAMES[line]+"    •    In winter, brake on gold at the second stop to earn a free shunt."
	ui.copy("Brake at each flag or press V then Space for a crew stop. Press ↑ after the first pickup to continue. W shows the wagon.")
	if express:
		ui.copy("Stop twice to open the stage. In spring, a group can change at "+s.TOWNS[town]+" for the town the train skips. Two works here double stage seats and supplies. Run these locals in order at night for $6, or $8 with two works.")
	elif plans.links and s.stamps.count(2)==2 and s.stamps.count(1)==1 and not s.charter.waiting() and s.stamps[town]==2:
		ui.copy("New road opens a final train between neighbours. Double stage brings supplies from the other town on both locals. Each seats three groups in spring.")
	elif plans.links:
		ui.copy("New road    •    Link another town for spring trips and winter freight. Double stage    •    Both locals carry three groups in spring. Two can take the stage.")
	else:
		ui.copy("New road    •    A spring stagecoach and a crew at the first winter stop. Sign either town as freight partner for a free reload on their first clock delivery.")
	Survey.footer(ui)

func book_bay(i: int):
	if ui.page!="spare_bay" or ui.game.moving: return
	if crossroads() and i in [0,1]:
		depart(opening_ticket(Flags.sponsor(ui.s),i))
		return
	var routes := bay_routes()
	if i not in range(routes.size()): return
	drive_bay(routes[i])

func drive_bay(key: int):
	preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	if ui.s.manifest==[key/3,key%3]: ui.game.drive(false,false,ui.game.Driving.Lesson.SPARE)

func sync():
	review.hide()
	mesa.hide()
	offer_button.hide()
	plate_button.hide()
	var s = ui.s
	var available: bool = not ui.game.moving and s.level<4 and not s.done and s.reminder()<0 and s.district.pledge<0 and s.album.selected<0 and s.letters.draft<0 and s.introductions.invited<0 and not s.story_pin
	var late: bool = s.celebrated and not ui.game.moving and not (s.done&3) and s.district.pledge<0 and s.album.selected<0 and s.parcels.handcar<0 and s.reminder()<0
	available = available or late
	bay_button.visible = enabled and available and not late and (crossroads() or not bay_routes().is_empty())
	bay_button.text = "Last road\nShift 1" if bay_button.visible and Flags.last_road(s) else "Spare bay\nShift 1"
	if bay_button.visible and crossroads():
		bay_button.text = "Compare roads\nShift 1"
	elif bay_button.visible and Flags.loan(s):
		bay_button.text = "Lend bay\nShift 1"
	elif bay_button.visible and s.council.plans.express_offer(s.charter)>=0:
		bay_button.text = "Express stage\nShift 1"
	plans_button.visible = enabled and available and not late and s.day>1
	plans_button.text = "Town plans" if s.council.plans.focus<0 else "Plan • "+s.TOWNS[s.council.plans.focus]
	if ui.game.stage_stop and not s.council.plans.driver_badges: plans_button.text = "Town plans\nDrive stage"
	if s.council.plans.sisters.pinned>=3: plans_button.text = "Town plans\n♥ "+s.council.NAMES[s.council.plans.sisters.pinned]
	platform_button.visible = enabled and late and s.council.home>=0
	council_button.visible = enabled and available and (late or s.stamps.max()>=2 or s.first_load>=0)
	council_button.text = "Choose home" if s.council.home<0 else ("Home trains" if board.Early.active(s) else "Council")
	if s.first_load>=0 and s.stamps.max()<2 and s.council.home<0: council_button.text = "Home plans"
	council_button.tooltip_text = "" if s.council.home<0 else s.TOWNS[s.council.home]+" council"
	toggle.visible = available
	toggle.text = ("Desk" if bay_button.visible else "Station desk") if enabled else "Town projects"
	bay_button.get_parent().add_theme_constant_override("separation",5 if bay_button.visible else 10)
	visible = (enabled and available) or ui.game.wagon_visit.car!=null
	ui.footer.visible = not visible
	relief_button.visible = visible and not Flags.unfinished(s).is_empty()
	build_now.hide()
	band.hide()
	orders.hide()
	ui.desk_shortcuts(not visible)
	if not visible: return
	if ui.game.wagon_visit.car:
		ui.game.wagon_visit.panel(self,ui)
		return
	if ui.game.stage_stop and ui.game.stage_stop.watching:
		ui.game.stage_stop.panel(self,ui)
		return
	if late:
		board.sync(ui)
		return
	var results := []
	for i in 9:
		if s.day>1 and absi(s.charter.dates[i])==s.day-1: results.append(Booking.WORK[i/3][i%3])
	ui.instruction.text = "Built    •    "+"  +  ".join(results) if results else "Where shall we go next?"
	if s.charter.waiting():
		var pending := []
		for i in 3:
			if s.charter.held[i]: pending.append(Booking.WORK[i][s.stamps[i]])
		ui.instruction.text = (ui.instruction.text+"    •    Waiting    " if results else "Started    •    ")+" + ".join(pending)
	if not results and not s.charter.waiting() and s.level>=2:
		ui.instruction.text = "Lamps home    %d / 3"%(3-s.lamps_left().size()) if s.town_lamps else "Choose today’s train"
	var linked: int = s.charter.sister_line(s.council)
	if linked>=3 and absi(s.charter.dates[3*(s.council.KEYS[linked]/3)+1])==s.day-1:
		ui.instruction.text = "♥   "+s.council.NAMES[linked]+" linked    /    "+("Choose home" if s.council.home<0 else "Winter crew hired" if s.council.winter.sister_line==linked else "Two gold stops hire a crew")
	var priority: int = s.council.plans.focus
	var partner: int = s.council.plans.partner
	if partner<0 and priority>=0 and s.stamps[priority]==2:
		ui.instruction.text = "Finish the "+Booking.WORK[priority][2]+" to sign "+s.TOWNS[priority]+" permanently"
	if partner>=0 and absi(s.charter.dates[partner*3+2])==s.day-1:
		ui.instruction.text = "Freight partner signed    •    "+s.TOWNS[partner]+"    /    +$3 on split freight"
	if bay_button.visible and Flags.last_road(s):
		ui.instruction.text = "Shift 1    •    Link the last two towns before you finish either project"
	var pinned := Survey.pinned(ui) if bay_button.visible else -1
	if bay_button.visible:
		if pinned>=0 and not crossroads():
			ui.instruction.text = "◆    Shift 1 then %d    •    Pick up "%(bay_routes().find(pinned)+1)+s.TOWNS[pinned%3]+" at Stage road"
		elif crossroads():
			ui.instruction.text = "Built    •    "+Booking.WORK[Flags.sponsor(s)][0]+"    /    Shift 1    Compare roads"
		elif Flags.loan(s):
			ui.instruction.text = s.TOWNS[partner]+"    •    Shift 1    Lend the bay and choose a supply route"
		elif s.council.plans.express_offer(s.charter)>=0:
			ui.instruction.text += "    •    Shift 1    Choose the express stage"
		elif not s.council.plans.links and Survey.options(ui):
			ui.instruction.text = "Shift 1 then M    •    Compare stage roads before the next pickup"
	if s.ready_to_build():
		ui.left.text = ""
		build_now.text = "%s  $%d   →   %s"%[s.PROJECTS[s.level],s.COSTS[s.level],POWER[s.level]]
		build_now.show()
	else:
		var needs := []
		if s.funds<s.COSTS[s.level]: needs.append("$%d more"%(s.COSTS[s.level]-s.funds))
		if s.project_need(): needs.append(s.project_need())
		if s.needs_stops(): needs.append("Lamps in "+", ".join(s.lamps_left()))
		ui.left.text = "%s  $%d    •    "%[s.PROJECTS[s.level],s.COSTS[s.level]]+"  /  ".join(needs)
	if s.register.entries and s.register.entries[0].day==s.day-1:
		for note in s.register.entries[0].notes:
			if note.begins_with("Freight school") or note.begins_with("Fence trade opened") or note.begins_with("Band supper opened"): ui.instruction.text = note
	if relief_button.visible:
		ui.instruction.text = "Missed a flag    •    Rescue the order before departure"
	band.visible = s.stamps[2]>0 and not s.concert and not ui.game.porch_music.unavailable(ui.game)
	var c = s.council
	var clock := offer.delivery.available(s)
	if clock:
		offer_button.show()
		offer_button.text = "Deliver\nShift 5"
		offer_button.tooltip_text = "Compare destinations for "+c.plans.GOODS[partner]+" and plan a delivery."
		if c.plans.host>=0:
			offer_button.text = "Clock letter\nShift 5"
			offer_button.tooltip_text = "Visit the post clock in "+c.NAMES[c.plans.host]
		elif not c.plans.loaded:
			offer_button.text = "Collect\nShift 5"
			offer_button.tooltip_text = "Collect "+c.plans.GOODS[partner]+" for the post clock."
	if c.held_supply>=0 and board.Early.active(s):
		ui.instruction.text = "Freight held    •    "+c.held_label()+" before the lamps go up    /    Home trains"
	if c.morning and board.Early.active(s) and not board.Early.blocked(s,c.morning.front()):
		var line: int = c.morning.front()
		keys = [board.Early.ticket(s,line),-1]
		for i in 2:
			trains[i].get_parent().show()
			shunts[i].hide()
		trains[0].text = "1    Drive "+c.NAMES[line]+"\n+"+c.quantities(c.yield_for(line,true))
		if c.morning_orders and c.morning_orders.front()>=0:
			trains[0].text += "\n♥    Two gold stops    /    "+("Trade one pair" if c.morning_orders.front() else "Keep the load")
		trains[0].tooltip_text = "First of %d planned departures"%c.morning.size()
		trains[1].text = "2    Review home trains\n%d left for "%c.morning.size()+c.name_for(c.goal())
		if c.held_supply>=0:
			var pickup := "Add a stop in "+str(c.NAMES[c.held_supply])
			for trip in c.morning:
				if c.MASK[trip]&(1<<c.held_supply):
					pickup = "Collect on "+c.NAMES[trip]
					break
			trains[1].text = "2    Review home trains\n"+pickup
		trains[1].tooltip_text = "Edit the remaining trips or clear the plan to see town projects."
		return
	keys = offers(s)
	if pinned>=0:
		if crossroads():
			keys = [opening_ticket(Flags.sponsor(s),0),opening_ticket(Flags.sponsor(s),1)]
		else: keys = [keys[0],pinned]
		if Flags.loan(s):
			ui.instruction.text = "◆    2    Pick up "+s.TOWNS[pinned%3]+" at Stage road    •    Shift 1 then M to revise"
		else:
			var id: int = c.plans.road_pin
			var goal := Survey.goal(s,id)
			if id==c.plans.trained_road: goal += "   +$6"
			var left: int = Survey.options(ui)[id].size()
			ui.instruction.text = goal+"    •    %d trip"%left+("s" if left>1 else "")+" left    •    Shift 1 then M"
	var plan = c.plans.sisters
	var trips := 0
	if pinned<0 and plan.pinned>=3 and plan.can_drive(s):
		var path: Array = plan.itinerary(s)
		trips = path.size()
		if trips:
			keys.erase(path.front())
			keys.push_front(path.front())
			keys.resize(mini(2,keys.size()))
	for i in 2:
		trains[i].get_parent().visible = i<keys.size()
		if i>=keys.size(): continue
		var key: int = keys[i]
		trains[i].text = "%d    "%(i+1)+caption(s,key)
		if i==0 and trips:
			var goal := "Open both projects today" if trips==1 else "%d trips left    •    Pass optional flags"%trips
			if plan.flags and plan.flag_route(s,plan.pinned):
				ui.instruction.text = "♥    "+c.NAMES[plan.pinned]+"    /    1    Drive to link the towns today" if trips==1 else "♥    1    Drive the first flag route"
				goal = "Brake at both flags    •    V then Space for crew" if trips==1 else "Brake at the flag    •    2 trips left"
			trains[i].text = "1    ♥    Plan for "+c.NAMES[plan.pinned]+"\n"+s.request(0,key/3)+"  +  "+s.request(1,key%3)+"\n"+goal
		elif pinned==key and crossroads():
			trains[i].text = "◆    "+trains[i].text
		elif i==1 and pinned>=0:
			var p := key/3
			var f := key%3
			trains[i].text = "2    ◆    "+s.TOWNS[p]+" + "+s.TOWNS[f]+"    /    Brake at both flags\n"+s.CARGO[p][s.stamps[p]]+"    →    "+s.PEOPLE[f][s.stamps[f]]+"\nV then Space for a crew stop"
		trains[i].tooltip_text = "Drive    •    "+trains[i].text+"\nFare    $%d"%s.pair_quote(key/3,key%3)
		if "free clock reload" in trains[i].text:
			trains[i].tooltip_text += "\nSign either town in Town plans. Your first clock delivery to the other town reloads the spare bay."
		shunts[i].visible = not (i==1 and pinned>=0) and s.siding.open(s) and s.siding.reachable(key%3)
	if clock: return
	offer.collect(self)
	offer_button.visible = not offer.options.is_empty()
	offer_button.text = "Return load\nShift 5" if partner>=0 else "Free partner\nShift 5"
	offer_button.tooltip_text = "Bring back "+c.plans.GOODS[partner]+" for the post clock." if partner>=0 else "Choose a permanent freight partner on one of today’s trains."

func yard(i: int):
	target = keys[i]
	ui.open("siding")

func choose(i: int):
	if i>=keys.size() or ui.page!="" or not is_visible_in_tree(): return
	if ui.game.wagon_visit.car: ui.game.wagon_visit.action(ui,i)
	elif ui.game.stage_stop and ui.game.stage_stop.watching:
		if i==0: ui.game.stage_stop.visit(ui.game,not ui.game.stage_stop.close)
		else: ui.game.stage_stop.leave(ui.game)
	elif ui.s.celebrated: board.choose(ui,keys[i])
	elif ui.s.council.morning and keys.size()==2 and keys[1]==-1:
		if i==0: board.Early.drive(ui,ui.s.council.morning.front())
		else: board.guide.replan(ui)
	elif i==1 and bay_button.visible and not crossroads() and keys[i]==Survey.pinned(ui):
		drive_bay(keys[i])
	elif i==0 and ui.s.council.plans.sisters.flags and Survey.pinned(ui)<0:
		var plan = ui.s.council.plans.sisters
		var path: Array = plan.flag_route(ui.s,plan.pinned)
		if path and path.front()==keys[i] and plan.can_drive(ui.s): plan.drive_flags(ui,path)
		else: depart(keys[i])
	else: depart(keys[i])

func depart(key: int, track := -1, recipient := -1,guest := false):
	var s = ui.s
	target = -1
	preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	if s.manifest!=[key/3,key%3]: return
	if track>=0:
		s.siding.booked = track
		ui.game.store_progress()
	var lesson: int = ui.game.Driving.Lesson.BAND if s.day==2 and key/3!=key%3 else ui.game.Driving.Lesson.NONE
	ui.game.drive(false,false,lesson,recipient,guest)
