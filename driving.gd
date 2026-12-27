extends PanelContainer

# The engine can roll along the shared approach before we commit the
# manifest. Dispatch owns booked fares. The driver earns transfers at the stop.
const TIP := 4
const LIMIT := 6.4
const DRAG := .16
const TOLERANCE := .82
enum Lesson { NONE, FIRST, BAND, SPARE }
var contract_sign: Button
var contract_stop := ""
var bay_local := false
const BACK_LIMIT := 6.
var backing := 0.
var reverse_from := 0.
var reverse_time := 0.
var reverse_button: Button
enum Lever { POWER, COAST, BRAKE }
var game
var relay_index := -1
var relay_loan := -1
var shuttle_strip
var relay_town := -1
var spring_view
var board_meeting := false
var receipt := []
var receipt_button: Button
var clerk_trip := []
var wagon_trip := []
var night_trip := []
var spring_seats := []

var relay_panel
var trial
var pilot
var trade
var supply_town := -1
var pickup_trial := -1
var pilot_line := -1
var brake_test := -1
var warrant := -1
var express
var part := -1
var thrust := 1.65
var tip := TIP
var order_from := -1
var order_to := -1
var guest_loader := false
var order
var speed := 0.
var metres := 0.
var target := 0.
var return_brakes := false
var swing_brakes := false
var resistance := 2.
var lever := Lever.POWER
var junction := false
var orchard := false
var fork := false
var early_flyer := false
var local_pickup := false
const FORK := "Valley fork"
const Booking = preload("res://booking_preview.gd")
var direct := -1
var selected := -1
var label: Label
var report: Label
var buttons := HBoxContainer.new()
var scale_line := BrakeLine.new()
var survey_called := false
const MailCrane = preload("res://mail_crane.gd")
var crane: MailCrane
var automatic := false
var second_town := ""
var second_leg := false
var letter_run := -1
var watching_wagon := false
var wagon_button: Button
var crew_call
var favor
var favor_offer: Button
var tour_title := ""
const Favor = preload("res://tour_favor.gd")
var winter_pair := false
var winter_first := false
var sister_load := []
var sister_base := []
var sister_order := []
var sister_pairs := 0
var sister_button: Button
var sister_trade
var sister_first := false
var planned_bonus := false
var sister_label := ""
var winter_crew := false
var yard_crew := false
var roadside_crew := false
var booking := preload("res://platform_transfer.gd").new()
var crew_braking := false
var waiting := 0.
var line
var destination := "Depot"
const Flags = preload("res://flag_stops.gd")
var flags := Flags.new()
const Wire = preload("res://creek_wire.gd")
var wire: Wire
var offers := []
var connection := {}
var pass_button: Button
const Cream = preload("res://cream_run.gd")
var dairy: Cream
var rider: Button
const Cast = preload("res://seed_cast.gd")
var seed_button: Button
var cast_seeds: Cast
var echo
var invite_button: Button
const Peaches = preload("res://peach_run.gd")
var peaches: Peaches
var peach_button: Button
var seed_start := false
const Pennants = preload("res://pennant_run.gd")
var pennants: Pennants

# Split northern and eastern bookings share a short approach at the depot.
# Westbound trains always reach the working points before deciding.
static func route(s) -> String:
	return pair_route(s,s.manifest)

static func pair_route(s, pair: Array) -> String:
	if s.celebrated and 1 in pair and 2 in pair and s.district.pledge<0 and s.album.selected<0: return "Orchard Flyer"
	if not s.celebrated and 1 in pair and 2 in pair and s.stamps[1]>=2 and s.stamps[2]>0 and s.parcels.handcar<0: return FORK
	if s.level>=2 and (pair[1]==0 or (s.level>=3 and pair[0]==0)): return "Creek switch"
	for town in [pair[1],pair[0]]:
		if town==1 and s.stamps[1]>=2: return "Cottonwood"
		if town==2 and s.stamps[2]>=1: return "Silver Bend"
	return "Depot"

static func available(s) -> bool:
	return (s.done&3)==3 and s.album.selected<0 and s.district.pledge<0

var parcel_town := 0
var rehearsal := false
var teacher
var first_load
const LoadOffer = preload("res://first_load.gd")
var school
var fitting := -1
var assist := false
var guided := false
var ranch_first := false
var band_first := false
var lesson_hold := false
var lookout: Button
var scouting := false
var preview_index := -1
var preview_keys: HBoxContainer
var switch_flag: Button
var signalled := false

func begin(g):
	game = g
	var ui = g.desk
	var s = g.service
	if not (s.done&4): g.act(2)
	g.reset_view()
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,14))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	label = ui.label(header,"",18,ui.CREAM,true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report = ui.label(header,"",16,ui.HONEY)
	stack.add_child(scale_line)
	scale_line.custom_minimum_size.y = 28
	stack.add_child(buttons)
	buttons.add_theme_constant_override("separation",9)
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_bottom = -18
	offset_top = -159
	var priority: int = s.council.plans.focus
	if not guided and not rehearsal and not pennants and s.council.plans.partner<0 and priority>=0 and s.stamps[priority]==2 and s.parcels.handcar<0:
		for call in Flags.offers(s,s.manifest):
			if call.town!=priority: continue
			flags.contract_town = priority
			contract_stop = Flags.PLACES[call.side]
			contract_sign = ui.button(stack,"",seek_contract,ui.GREEN)
			stack.move_child(contract_sign,0)
			contract_sign.focus_mode = Control.FOCUS_NONE
	resistance = [1.85,2.2,2.5][s.manifest[1]]
	if s.council.midnight.pending>=0:
		relay_index = s.council.midnight.pending
		relay_loan = s.council.midnight.loan
		relay_town = s.manifest[0]
	pickup_trial = s.council.shift.school.pending
	pilot_line = pickup_trial if pickup_trial>=0 else s.council.first.pending
	var market = s.council.markets
	if market.testing and market.pending in range(3):
		brake_test = market.pending
		market.testing = false
	part = s.council.iron.pending
	if s.council.iron.fitted[0]==0: resistance *= 1.30
	if s.council.iron.fitted[0]==1: thrust *= 1.25
	if s.council.iron.fitted[2]==4: tip += s.council.iron.rate(s.council,4)
	if s.parcels.handcar>=0:
		# Serve the recipient directly. Cottonwood still uses the stage
		# connection until the schoolhouse opens its railway platform.
		parcel_town = s.manifest[1]
		selected = 0
		launch()
		return
	if (rehearsal and s.day==2 and Flags.music(s) and s.manifest[0]*3+s.manifest[1] in Flags.opening_keys(s)) or pennants or (bay_local and (s.council.plans.return_load(s,s.manifest) or Flags.double_call(s,Flags.offers(s,s.manifest)))):
		selected = 0
		launch()
		return
	if s.celebrated and s.fair.loads[s.manifest[1]]==0: direct = s.manifest[1]
	orchard = g.east!=null and g.bend_stop!=null and s.seeds.ready(s)
	fork = route(s)==FORK
	junction = fork or orchard or (g.bluff!=null and g.Bluff.eligible(s))
	if junction and contract_sign: contract_cue()
	if fork:
		begin_fork(s)
	elif orchard:
		second_town = "Cottonwood"
		scale_line.hide()
		offset_top = -172 if contract_sign else -122
		label.text = "Orchard Flyer    /    Choose one stop or drive both legs."
		report.text = "Fare   +$%d"%s.quote()
		add_key("1    Silver Bend"+("\nSmooth stop for both loads" if direct==2 else ""),choose.bind(0))
		add_key("2    Cottonwood"+("\nSmooth stop for both loads" if direct==1 else ""),choose.bind(1))
		add_key("3    Both stops\n"+s.seeds.flyer_job(s.manifest),choose.bind(2),ui.RED)
		add_key("Esc    Crew",delegate)
		g.engine_view()
		g.update_view()
	elif junction:
		var street = s.bluff_street
		var shop: int = street.pending(s)
		var prize: String = "Open the "+street.SHOPS[shop].to_lower() if shop>=0 else ("Unload freight" if s.manifest[1]==0 else "Set down passengers")
		if direct==0: prize = "Smooth stop for both loads"
		label.text = "Creek switch    /    Click the stand or choose a track. The engine will wait."
		report.text = "Fare   +$%d"%s.quote()
		if g.Through.eligible(s): second_town = "Cottonwood"
		elif g.Through.mail_ready(s): second_town = "Silver Bend"
		scale_line.hide()
		offset_top = -172 if contract_sign else -122
		offers = Flags.offers(s,s.manifest)
		add_key("1    Local curve"+("\nBoth flags" if Flags.double_call(s,offers) else "\nFlag pickup" if offers else "    /    Home"),choose.bind(0))
		var gifts: Array = s.new_lamps("west")
		add_key("2    Red Bluff"+("    +1 lamp" if gifts else "")+"\n"+prize,choose.bind(1),ui.RED)
		if second_town!="":
			var both: Array = s.new_lamps("limited" if second_town=="Cottonwood" else "canyon")
			var extra := "    +%d lamp%s"%[both.size(),"" if both.size()==1 else "s"] if both else ""
			var route_note := "Two stops" if second_town!="Silver Bend" or not s.mailbag.pouches(s) else "Catch mail"
			add_key("3    Red Bluff + "+second_town+"\n"+route_note+extra,choose.bind(2))
		if offers:
			add_key("4    Wire ahead\nWest + pickup",wire_ahead)
		add_key("Esc    Crew",delegate)
		g.focus = g.bluff.stand.position+Vector3(1.45,.47,.4)
		g.distance = 10.3
		g.pitch = .61
		g.yaw = -.26
		g.update_view()
	else:
		launch()

func begin_fork(s):
	scale_line.hide()
	offset_top = -172 if contract_sign else -122
	report.text = "Fare   +$%d"%s.quote()
	var awards: Array = s.charter.awards(s,s.manifest[0],s.manifest[1])
	for town in [2,1]:
		var notes := PackedStringArray()
		if s.new_lamps("bend" if town==2 else "east"): notes.append("+1 lamp")
		if Cream.available(s,town) or (s.stamps[town]==2 and s.TOWNS[town] in awards): notes.append("Pace for "+Cream.STOCK[town])
		if not notes: notes.append("Coach stop" if s.manifest[0]==town else "Freight stop")
		add_key("%d    %s\n%s"%[3-town,s.TOWNS[town],"   •   ".join(notes)],choose.bind(2-town))
	var jobs := Booking.pickup_jobs(s,s.manifest)
	label.text = "Valley fork    /    Choose a platform. Both fares travel today."
	local_pickup = not jobs.is_empty()
	if local_pickup:
		label.text = "Valley fork    /    Local can stop at both flags." if Flags.double_call(s,Flags.offers(s,s.manifest)) else "Valley fork    /    Call at a town or brake for one extra pickup."
		add_key("3    Local pickup\n"+jobs,choose.bind(2),game.desk.RED)
	early_flyer = game.desk.chapter.board.Early.flyer(s)
	if early_flyer: add_key("4    Orchard Flyer\nBoth stops",choose.bind(3),game.desk.RED)
	add_key("Esc    Crew",delegate)
	game.engine_view()
	game.update_view()

# The badge follows the chosen order, independent of the current brake
# target. Only refresh it when the route or available pickups change.
func contract_index() -> int:
	for i in flags.calls.size():
		if flags.calls[i].town==flags.contract_town: return i
	return -1

func contract_cue():
	var town: int = flags.contract_town
	var name: String = game.service.TOWNS[town]
	var title := "◆    "+name+" freight contract    /    "
	var i := contract_index()
	contract_sign.disabled = false
	if junction:
		contract_sign.text = title+"C    Take local "+("3" if fork else "1")+" to "+contract_stop
	elif game.service.council.plans.partner==town:
		contract_sign.text = "◆    "+name+" signed    •    +$3 on split freight    /    Free winter shunts"
		contract_sign.disabled = true
	elif i<0:
		contract_sign.text = title+"Still waiting    •    Finish the order on a later train"
		contract_sign.disabled = true
	elif preview_index==i:
		var warning := "Space skips the wagon to sign here" if i==1 else "Sign here"
		contract_sign.text = title+warning+"    /    C    Back to driving"
	elif preview_index>=0:
		var note := "Both stops possible" if flags.second_bay else "One stop only"
		contract_sign.text = title+note+"    /    C    Inspect "+contract_stop
	else:
		var note := "Second stop" if i==1 and flags.second_bay else "Pass the wagon first" if i==1 else "Next stop"
		contract_sign.text = title+note+"    •    C    Inspect "+contract_stop

func seek_contract():
	if not contract_sign or contract_sign.disabled or automatic or wire or backing>0. or cast_seeds or booking.visiting: return
	if junction:
		choose(2 if fork else 0)
		return
	var i := contract_index()
	if i<0 or not lookout or long_stop(): return
	if preview_index==i:
		leave_pickup()
		return
	if watching_wagon: toggle_wagon()
	show_pickup(i)

func add_key(title: String, callback: Callable, tint := "23534d"):
	var b = game.desk.button(buttons,title,callback,tint)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE

func wire_ahead():
	if not junction or not offers or wire or selected>=0: return
	wire = Wire.new()
	wire.begin(self,offers)

func choose(index: int):
	if connection or (index==3 and not early_flyer): return
	selected = index
	if selected==3:
		game.desk_sound(preload("res://audio/clack.wav"))
		label.text = "Orchard Flyer    /    Silver Bend and Cottonwood"
		return
	if orchard or fork:
		game.desk_sound(preload("res://audio/clack.wav"))
		label.text = "Calling at "+["Silver Bend","Cottonwood","the local flags" if fork else "Silver Bend and Cottonwood"][index]
		return
	game.bluff.stand.west = selected>0
	game.desk_sound(preload("res://audio/clack.wav"))
	label.text = "Points set for "+["the local curve","Red Bluff","Red Bluff and "+second_town][index]

func launch():
	# Snapshot the instruction before the switch commits the train.
	var council = game.service.council
	planned_bonus = not automatic and not sister_order and council.morning_orders and council.morning_orders.front()>=0
	if planned_bonus:
		sister_order = [council.morning.front(),council.morning_orders.front()]
	if selected!=2 or automatic: school = null
	var mentor: int = game.service.CabSchool.active(game.service)
	if mentor>=0 and mentor in game.service.manifest:
		fitting = mentor
		match fitting:
			0: resistance *= 1.15
			1: thrust *= 1.15
			2: tip += 3
	var early: bool = preload("res://early_services.gd").active(game.service) and not council.contract
	var fittings: int = council.outings.tickets.earned
	var post = council.mail
	if not automatic: receipt = post.receipts.offer(council,post.pending)
	if post.job>=0 and post.pending==(post.state&3) and post.wagon(post.state)>=0:
		var city: int = post.wagon(post.state)
		if post.contracts[city]<0: wagon_trip = [city,post.pending,post.job]
	if post.job>=0 and post.pending>=3 and (post.state&3)==post.clerk:
		for edge in post.routes[post.clerk]:
			if edge[1]==post.pending: clerk_trip = [post.clerk,edge[0],post.job,post.pending]
	var winter = council.winter
	var planned: int = winter.plan.front() if council.finished() and winter.plan and not winter.credit else -1
	junction = false
	var sacks: Array = game.service.mailbag.pouches(game.service) if not school and pilot_line<0 and warrant<0 and selected==2 and second_town=="Silver Bend" and not automatic else []
	var calls := Pennants.offers(game.service,game.service.manifest) if pennants else Flags.offers(game.service,game.service.manifest)
	flags.second_bay = not pennants and Flags.double_call(game.service,calls)
	if not pennants and council.plans.return_load(game.service,game.service.manifest):
		flags.offered_goods = council.plans.GOODS[council.plans.partner]
	for b in buttons.get_children():
		buttons.remove_child(b)
		b.queue_free()
	offset_top = -159
	if fork and selected==3:
		fork = false
		orchard = true
		selected = 2
		second_town = "Cottonwood"
	if fork and selected==2:
		# Third key selects the local here, never a two-leg through train.
		selected = 0
		game.act(3)
		game.engine_view()
	elif orchard or fork:
		destination = "Cottonwood" if selected==1 else "Silver Bend"
		if selected==2: game.run_flyer()
		elif selected==1: game.run_east()
		else: game.run_bend()
	elif selected==2:
		destination = "Red Bluff"
		if second_town=="Cottonwood": game.run_through()
		else: game.run_mail()
	elif selected==1:
		destination = "Red Bluff"
		game.run_west()
	elif (parcel_town==1 and game.East.eligible(game.service)) or (selected<0 and route(game.service)=="Cottonwood"):
		destination = "Cottonwood"
		game.run_east()
	elif (parcel_town==2 and game.Bend.eligible(game.service)) or (selected<0 and route(game.service)=="Silver Bend"):
		destination = "Silver Bend"
		game.run_bend()
	else:
		game.act(3)
		game.engine_view()
	if not game.moving:
		finish()
		return
	if selected==2 or direct<0 or destination!=game.service.TOWNS[direct]: direct = -1
	line = game.branch_line()
	if flags.offered_goods and not line and not game.tail_car():
		game.fit_return_car(false,0.)
	if flags.second_bay and not line and not game.tail_car():
		game.spare_car = game.SpareCar.new()
		game.spare_car.build(calls[0].town)
		game.add_child(game.spare_car)
		game.position_train()
	if game.tail_car():
		# Same tractive force and brakes acting on the heavier consist.
		var mass: float = 1.06+.017*game.water_wagon.count if game.water_wagon else game.tail_car().weight()
		thrust /= mass
		resistance /= mass
		if game.market_car: resistance *= game.market_car.braking()
	winter_pair = selected==2 and planned>=3 and game.service.register.entries[0].train==council.LINES[planned] and winter.supplied.size()<3
	roadside_crew = winter_pair and council.plans.roadside_crew(planned)
	yard_crew = winter_pair and council.yard.crew(council,planned)
	winter_crew = winter_pair and council.winter_crew(planned)
	var actual: int = council.LINES.find(game.service.register.entries[0].train)
	if selected==2 and not automatic:
		sister_load = game.service.charter.sister_goods(council,actual)
		planned_bonus = planned_bonus and sister_load and sister_order[0]==actual
		if sister_load: sister_label = "+"+council.quantities(sister_load)
	swing_brakes = not automatic and selected==2 and winter.swing_ready and actual==winter.swing_line
	if early: supply_town = council.Contract.unit(council.home)
	if supply_town>=0 and selected==2 and not automatic and actual==council.Contract.line_for(supply_town):
		trade = council.Contract.new()
		trade.source = supply_town
	if receipt and actual!=receipt[3]: receipt.clear()
	tip += post.receipts.bonus(council,actual)
	if clerk_trip and actual!=clerk_trip[3]: clerk_trip.clear()
	if wagon_trip and actual!=wagon_trip[1]: wagon_trip.clear()
	if actual in range(3,6) and fittings&(1<<(actual-3)):
		return_brakes = true
		resistance *= 1.10
	if not automatic and ((pilot_line>=0 and actual==pilot_line) or (brake_test>=0 and actual==brake_test and game.market_car)):
		pilot = preload("res://pilot_run.gd").new()
		buttons.get_parent().add_child(pilot)
		buttons.get_parent().move_child(pilot,1)
	if actual in range(3): tip += council.midnight.bonus(actual)
	if relay_index>=0 and actual==relay_town and not automatic:
		relay_panel = preload("res://wire_panel.gd").new()
		relay_panel.prepare(council,relay_town,relay_index,relay_loan)
	if warrant>=0 and not automatic and selected==2 and actual==council.orders.corridor(council,winter.supplied[0],winter.supplied[1]):
		express = preload("res://express_run.gd").new()
		buttons.get_parent().add_child(express)
		buttons.get_parent().move_child(express,1)
		offset_top = -210
	elif selected==2 and not trade and not school: booking.offer(self)
	target = line.stop if line else game.path.get_baked_length()
	if council.coach.shuttle.leg and not automatic:
		shuttle_strip = preload("res://shuttle_strip.gd").new()
		shuttle_strip.board(self,council.coach)
	game.desk.controls.hide()
	scale_line.show()
	add_key("↑    Power",set_lever.bind(Lever.POWER))
	add_key("→    Coast",set_lever.bind(Lever.COAST))
	add_key("Space    Brake +10%" if return_brakes else "Space    Brake",set_lever.bind(Lever.BRAKE))
	if not game.desk.actions[0].disabled:
		add_key(game.desk.actions[0].text,visit)
		rider = buttons.get_child(-1)
	if not line and calls:
		flags.calls = calls
		ranch_first = guided and calls.front().index==3
		band_first = guided and calls.back().index==6
		if flags.second_bay or (rehearsal and game.service.day==3 and Flags.sponsor(game.service)>=0):
			game.service.relief = 3 if flags.second_bay else 1<<calls[0].side
			game.store_progress()
		flags.install(game,guided)
		if pennants: pennants.begin(self)
		add_key("",road_call)
		pass_button = buttons.get_child(-1)
	if flags.calls and not guided and not pennants and not automatic and game.service.cab_ticket<0 and Flags.sponsor(game.service)>=0:
		teacher = preload("res://cab_teacher.gd").new()
		teacher.start(self)
	if school: school.start(self)
	if fitting==0: buttons.get_child(2).text = "Space    Brake +15%" if not return_brakes else "Space    Brake +26.5%"
	elif fitting==1: buttons.get_child(0).text = "↑    Power +15%"
	if sister_load:
		var brake: Button = buttons.get_child(2)
		brake.text += "    ♥ 0/2"
		brake.tooltip_text = game.service.charter.sister_hint(council,actual)
		sister_base = sister_load.duplicate()
		add_key("J    Trade",offer_trade,game.desk.RED)
		sister_button = buttons.get_child(-1)
		sister_button.tooltip_text = brake.tooltip_text
		if sister_order and sister_order[0]==actual:
			select_bonus(sister_order[1])
	add_key("Q    Seeds",sow)
	seed_button = buttons.get_child(-1)
	if flags.calls and not (guided or rehearsal or pennants):
		add_key("V    See flags",look_ahead)
		lookout = buttons.get_child(-1)
		if flags.second_bay:
			add_key("R    Back up",back_to_flag,game.desk.RED)
			reverse_button = buttons.get_child(-1)
			reverse_button.hide()
	if contract_sign and line:
		# A platform service or wired collection has its own stop instructions.
		contract_sign.hide()
		contract_sign.queue_free()
		contract_sign = null
	if contract_sign:
		offset_top -= 50
		contract_cue()
	if school or pilot or express or rehearsal or game.water_wagon: seed_button.hide()
	if guided:
		add_key("V    See Tomás",look_ahead)
		lookout = buttons.get_child(-1)
		seed_button.hide()
		buttons.get_child(1).hide()
		if rider: rider.hide()
	if relay_panel:
		game.sunset = true
		set_lever(Lever.POWER)
		relay_panel.install(self)
		game.journey = clock_at(metres)
		game.update_view()
		return
	var guest: int = game.service.exchange.invitation(game.service)
	if guest>=0 and line==game.bend_stop:
		add_key("2    Echo to invite\n"+["Marta","Mrs. Reed"][guest],play_echo,game.desk.RED)
		invite_button = buttons.get_child(-1)
	elif not school and not pilot and not express and not game.water_wagon and Peaches.available(game.service):
		add_key("2    Resume tray" if game.service.rain.packing else "2    Pack peaches",pack_peaches,game.desk.RED)
		peach_button = buttons.get_child(-1)
	if sacks:
		crane = MailCrane.new()
		crane.begin(self,sacks)
	var s = game.service
	if order_to>=0 and s.council.orders.ready(s.council,order_from) and s.register.entries[0].train==s.council.LINES[order_from]:
		order = preload("res://order_run.gd").new()
		buttons.get_parent().add_child(order)
		buttons.get_parent().move_child(order,1)
		order.begin(self,order_from,order_to)
		offset_top = -230
		if order.town==2 or (order.payment and order.other==2): add_key("X    Whistle",sound_call,game.desk.RED)
	if pilot: pilot.begin(self)
	if game.tail_car():
		add_key("W    "+wagon_title(),toggle_wagon)
		wagon_button = buttons.get_child(-1)
		var freight = game.transfer_car
		if freight and freight.supplier>=0:
			wagon_button.tooltip_text = s.council.NAMES[freight.supplier]+" ×%d    /    "%freight.units+wagon_title()+"    •    Final gold "+freight.gold_load()
		if freight and freight.founders:
			var agreement: String = freight.shift_name()
			if freight.supplier>=0: agreement += " + contract"
			wagon_button.tooltip_text = agreement+"    /    "+freight.title()+"    •    Final gold "+freight.gold_load()
		if freight and freight.loan>=0:
			var bay: String = s.TOWNS[freight.bay_owner]+" → "+s.TOWNS[freight.loan]+" ×2"
			if freight.supplier>=0: bay += " + contract ×%d"%freight.units
			wagon_button.tooltip_text = bay+"  /  "+freight.title()+"  •  Final gold "+freight.gold_load()
		if freight and freight.stage>=0:
			var stage: String = s.TOWNS[freight.stage]+" stage ×%d"%freight.stage_units
			if freight.supplier>=0: stage += " + contract ×%d"%freight.units
			wagon_button.tooltip_text = stage+"    /    "+freight.title()+"    •    Final gold "+freight.gold_load()
	add_key("Esc    Crew takes over",delegate,game.desk.INK)
	night_trip = s.council.markets.mixed.stage_trip
	if night_trip: add_key("G    Night stage",ride_stage,game.desk.RED)
	if receipt:
		add_key("I    Receipt",visit_receipt,game.desk.RED)
		receipt_button = buttons.get_child(-1)
	if clerk_trip: add_key("K    Clerk",visit_clerk,game.desk.RED)
	if wagon_trip: add_key("K    Parcels",visit_clerk,game.desk.RED)
	if s.council.tour.aboard:
		spring_seats = s.council.tour.aboard
		add_key("P    Spring seat" if s.council.tour.reunion_aboard() else "P    Loading crew" if s.council.tour.loading_crew()>=0 else "P    Pact coach" if s.council.tour.pact_aboard() else "P    Feeder coach" if s.council.tour.feeder_aboard()>=0 else "P    Engine loan" if s.council.tour.relay_aboard()>=0 else "P    Tour coach",visit_spring)
		if Favor.offer(self)>=0:
			favor_offer = buttons.get_child(-1)
			tour_title = favor_offer.text
			favor_offer.text += "\nWinter shunt"
			favor_offer.tooltip_text = "Visit the coach before braking to try for a free winter move."
	elif s.council.outings.boarded or s.council.coach.aboard:
		spring_seats = s.council.coach.aboard if s.council.coach.aboard else s.council.outings.roster
		var name := "Passengers"
		if not s.council.coach.aboard:
			if s.council.outings.writer>=0: name = "Postcard"
			elif s.council.outings.invitation: name = "School request"
			elif s.council.outings.special_ride>=0: name = s.council.outings.Special.TITLES[s.council.outings.special_ride]
			elif s.council.outings.breakfast_guest>=0: name = "Breakfast car"
			elif s.council.outings.thanks_ride>=0: name = "Thank-you train"
			elif s.council.outings.relief_base>=0: name = "Relief coach"
			elif s.council.outings.bench_town>=0: name = "Ruby bench"
			elif s.council.outings.pass_pair: name = s.council.outings.Pass.title(s.council)
		add_key("P    "+name,visit_spring)
	if s.council.iron.unlocked(s.council,part) and s.register.entries[0].train==s.council.LINES[s.council.iron.sponsor(part)]:
		trial = preload("res://speed_trial.gd").new()
		buttons.get_parent().add_child(trial)
		buttons.get_parent().move_child(trial,1)
		trial.begin(self,part)
	elif express: express.begin(self)
	elif not order and not pilot: begin_delivery()
	if game.transfer_car and s.council.workshop_load and s.council.first.paired(s.council) and not (pilot or order or express or trial or school or flags.calls or crane or automatic):
		crew_call = preload("res://crew_call.gd").new(self,s.council)
	LoadOffer.offer(self)
	set_lever(Lever.POWER)
	instruments()
	game.journey = clock_at(metres)
	game.update_view()
	if seed_start and not automatic: sow()
	if board_meeting and not automatic and council.tour.loading_crew()>=0: visit_spring()

func begin_delivery():
	if school or connection or game.water_wagon or game.market_car: return
	var s = game.service
	var place: int = s.TOWNS.find(destination) if line else s.register.entries[0].pair[1]
	if flags.calls or not Cream.available(s,place) or target-metres<23.: return
	dairy = Cream.new()
	buttons.get_parent().add_child(dairy)
	buttons.get_parent().move_child(dairy,1)
	dairy.begin(place,line.route if line else game.path,game.PARKED,metres,target)
	offset_top = -222

func clear_delivery():
	if not dairy: return
	dairy.hide()
	dairy.queue_free()
	dairy = null
	offset_top = -159

func sow():
	if junction or cast_seeds or not seed_button.visible or metres>=Cast.END: return
	cast_seeds = Cast.new()
	cast_seeds.begin(self)

func inspecting() -> bool:
	return preview_index>=0 or (guided and lesson_hold and not flags.calls.is_empty())

func at_stage() -> bool:
	if preview_index>=0: return flags.calls[preview_index].side==1
	return scouting or flags.calls.size()==1

func pickup_point() -> Vector2:
	var target: Vector3
	if at_stage():
		target = flags.guest.to_global(Vector3.UP*.58)
	else:
		target = flags.posts[0][1].to_global(Vector3.UP*.40)
	return game.camera.unproject_position(target)

func show_pickup(index: int):
	if not preview_keys:
		preview_keys = HBoxContainer.new()
		preview_keys.add_theme_constant_override("separation",9)
		buttons.get_parent().add_child(preview_keys)
		switch_flag = game.desk.button(preview_keys,"",other_pickup)
		game.desk.button(preview_keys,"Space    Whistle for a crew stop",signal_pickup,game.desk.RED)
		game.desk.button(preview_keys,"V    Back to driving",leave_pickup,game.desk.INK)
		for key in preview_keys.get_children():
			key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			key.focus_mode = Control.FOCUS_NONE
	preview_index = index
	if contract_sign: contract_cue()
	preview_keys.show()
	buttons.hide()
	scale_line.hide()
	offset_top = -172 if contract_sign else -122
	var call: Dictionary = flags.calls[index]
	label.text = Flags.PLACES[call.side]+"    /    "+call.load+"    •    "+game.service.TOWNS[call.town]
	report.text = "Build the "+Booking.WORK[call.town][call.index%3].to_lower()
	if flags.offered_goods: report.text += "    +    Bring back "+flags.offered_goods
	if flags.second_bay and flags.calls.size()==2 and not (contract_sign and index==contract_index() and index==1):
		report.text = "Skip wagon and stop here" if index else "Stop here first to collect both"
	switch_flag.visible = flags.calls.size()>1
	if switch_flag.visible:
		var other: Dictionary = flags.calls[1-index]
		switch_flag.text = ("←    " if index else "→    ")+Flags.PLACES[other.side]+"    /    "+Booking.WORK[other.town][other.index%3]
	if at_stage() or flags.bounce: flags.preview(at_stage())
	game.desk_sound(preload("res://audio/clack.wav"))
	game.update_view()

func other_pickup():
	if flags.calls.size()>1: show_pickup(1-preview_index)

func leave_pickup():
	if at_stage(): flags.preview(false)
	preview_index = -1
	preview_keys.hide()
	if contract_sign: contract_cue()
	buttons.show()
	scale_line.show()
	offset_top = -209 if contract_sign else -159
	instruments()
	game.update_view()

func signal_pickup():
	var skip_wagon := preview_index==1
	leave_pickup()
	if skip_wagon: pass_flag()
	game.whistle(true)
	set_lever(Lever.POWER)
	assist = true
	instruments()

func long_stop() -> bool:
	if not reverse_button or not flags.calls: return false
	var beyond := metres+speed*speed/(2.*resistance)-aim_distance()
	return beyond>TOLERANCE and beyond<=BACK_LIMIT

func back_to_flag():
	if backing>0. or speed>0. or not long_stop(): return
	set_lever(Lever.BRAKE)
	if teacher: teacher.assisted = true
	reverse_from = metres
	var gap := metres-aim_distance()
	# A cubic start and stop has peak speed 1.5d/t and acceleration
	# 6d/t². Respect the loaded wagon and a 2 yd/s backing limit.
	reverse_time = maxf(.75*gap,sqrt(6.*gap/minf(thrust,resistance)))
	backing = reverse_time
	for b in buttons.get_children(): b.disabled = true
	game.engine_bell.pull(true)
	instruments()

func look_ahead():
	if backing>0. or long_stop(): return
	if not guided and lookout and flags.calls:
		if watching_wagon: toggle_wagon()
		show_pickup(0)
		return
	if not guided or not lesson_hold or flags.calls.size()!=2: return
	scouting = not scouting
	flags.preview(scouting)
	game.desk_sound(preload("res://audio/clack.wav"))
	instruments()
	game.update_view()

func set_lever(value: int):
	if waiting>0. or crew_braking or backing>0.: return
	if assist and rehearsal: return
	assist = false
	if guided:
		if value==Lever.BRAKE and scouting:
			game.whistle(true)
			signalled = true
			road_call()
			game.update_view()
			return
		if value==Lever.BRAKE and lesson_hold:
			if inspecting() and at_stage() and flags.bounce: flags.preview(false)
			lesson_hold = false
		elif value!=Lever.POWER or speed>0.: return
	if first_load:
		if value==Lever.POWER: first_load.depart(self)
		first_load.brake(value==Lever.BRAKE and speed>0.)
	if lever!=value: game.desk_sound(preload("res://audio/clack.wav"))
	if value==Lever.POWER:
		if speed==0. and long_stop(): pass_flag()
		flags.picked = ""
	lever = value
	for i in 3:
		buttons.get_child(i).modulate = Color("ffce78") if i==lever else Color.WHITE

func visit():
	if not rider or not rider.visible: return
	game.desk.choose(0)
	if game.desk.page!="": hide()

func play_echo():
	if echo or cast_seeds or not invite_button or not invite_button.visible: return
	var guest: int = game.service.exchange.invitation(game.service)
	if guest<0: return
	echo = preload("res://guest_echo.gd").new()
	echo.start(self,guest)

func pack_peaches():
	if peaches or not peach_button or not peach_button.visible or cast_seeds or target-metres<=9.: return
	peaches = Peaches.new()
	peaches.begin(self)

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_VISIBILITY_CHANGED] and crane and crane.raising:
		crane.hold(false)

func select_bonus(n: int):
	var loads := preload("res://sister_trade.gd").quotes(sister_base)
	if n not in range(loads.size()): return
	sister_pairs = n
	sister_load = loads[n]
	sister_label = "+"+game.service.council.quantities(sister_load)
	sister_button.text = "J    Trade %d"%n if n else "J    Trade"
	sister_button.tooltip_text = "Two gold stops    •    "+sister_label
	buttons.get_child(2).tooltip_text = sister_button.tooltip_text

func offer_trade():
	if not sister_button or not sister_button.visible or window_busy() or crew_braking or (trade and trade.paused) or (relay_panel and not relay_panel.sent): return
	if crane and crane.raising: crane.hold(false)
	sister_trade = preload("res://sister_trade.gd").new()
	sister_trade.open(self)

func handle(event):
	if sister_trade:
		if event is InputEventKey and event.pressed and not event.echo and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode in [KEY_ESCAPE,KEY_J]: sister_trade.choose(-1)
			elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]: sister_trade.choose(event.keycode-KEY_1)
		return
	if backing>0.: return
	if trade and trade.paused:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_1,KEY_2]: trade.choose(self,event.keycode-KEY_1)
			elif event.keycode==KEY_ESCAPE: trade.choose(self,-1)
		return
	if spring_view:
		if event is InputEventMouseButton: spring_view.click_window(event)
		if event is InputEventKey and event.pressed and not event.echo: spring_view.key(event.keycode)
		return
	if relay_panel and not junction and not relay_panel.sent:
		if event is InputEventKey and event.pressed and not event.echo: relay_panel.key(event.keycode)
		return
	if booking.visiting:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_V,KEY_ESCAPE]:
			booking.visit(self)
		return
	if booking.paused:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_1,KEY_2,KEY_3: booking.choose(self,event.keycode-KEY_1)
				KEY_ESCAPE: booking.choose(self,-1)
		return
	if peaches:
		peaches.handle(event)
		return
	if wire:
		wire.handle(event)
		return
	if echo:
		echo.handle(event)
		return
	if cast_seeds:
		cast_seeds.handle(event)
		return
	if crane and event is InputEventKey and event.keycode==KEY_C:
		if not event.echo: crane.hold(event.pressed)
		return
	if contract_sign and event is InputEventKey and event.keycode==KEY_C and not event.alt_pressed and not event.shift_pressed:
		if event.pressed and not event.echo: seek_contract()
		return
	if preview_index>=0 and event is InputEventKey:
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_V,KEY_ESCAPE: leave_pickup()
				KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: signal_pickup()
				KEY_LEFT,KEY_RIGHT: other_pickup()
		return
	if inspecting() and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var scale_y: float = game.get_viewport().get_visible_rect().size.y
		var radius := Vector2(.093,.186) if at_stage() else Vector2(.15,.103)
		var hit: bool = ((event.position-pickup_point())/(scale_y*radius)).length_squared()<=1.
		if not hit and not at_stage() and flags.hand:
			var surveyor: Vector2 = game.camera.unproject_position(flags.hand.to_global(Vector3.UP*.58))
			hit = ((event.position-surveyor)/(scale_y*Vector2(.08,.18))).length_squared()<=1.
		if hit:
			if preview_index>=0: signal_pickup()
			else: set_lever(Lever.BRAKE)
		return
	if junction and not orchard and not fork and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var center: Vector2 = game.camera.unproject_position(game.bluff.stand.position+Vector3.UP*.55)
		if event.position.distance_to(center)<game.get_viewport().get_visible_rect().size.y*.09:
			choose(0 if selected>0 else 1)
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE:
		delegate()
	elif event.keycode==KEY_X: sound_call()
	elif junction:
		if event.keycode in [KEY_1,KEY_LEFT]: choose(0)
		if event.keycode in [KEY_2,KEY_RIGHT]: choose(1)
		if event.keycode==KEY_4:
			if early_flyer: choose(3)
			else: wire_ahead()
		if event.keycode==KEY_3 and (second_town!="" or local_pickup): choose(2)
	else:
		match event.keycode:
			KEY_V:
				if booking.windows: booking.visit(self)
				else: look_ahead()
			KEY_R:
				if not event.is_command_or_control_pressed() and not event.alt_pressed: back_to_flag()
			KEY_W: toggle_wagon()
			KEY_T:
				if first_load and not event.is_command_or_control_pressed() and not event.alt_pressed and not event.shift_pressed:
					first_load.toggle(self)
			KEY_B:
				if first_load: first_load.compare(self)
				elif crew_call: crew_call.handoff(self)
			KEY_P: visit_spring()
			KEY_I: visit_receipt()
			KEY_K: visit_clerk()
			KEY_G: ride_stage()
			KEY_F:
				if watching_wagon: toggle_wagon()
				if scouting: return
				if event.shift_pressed: game.coach_view()
				elif game.coach_shot>=0:
					game.engine_view()
					game.update_view()
			KEY_H:
				if order and not event.is_command_or_control_pressed() and not event.alt_pressed:
					game.order_signals = not game.order_signals
					order.signal_board.sync()
			KEY_J:
				if not event.is_command_or_control_pressed() and not event.alt_pressed: offer_trade()
			KEY_Q: sow()
			KEY_2:
				if peach_button: pack_peaches()
				elif invite_button: play_echo()
				else: road_call()
			KEY_1: visit()
			KEY_UP: set_lever(Lever.POWER)
			KEY_RIGHT: set_lever(Lever.COAST)
			KEY_SPACE,KEY_DOWN: set_lever(Lever.BRAKE)

func window_busy() -> bool:
	return sister_trade or spring_view or watching_wagon or scouting or booking.visiting or booking.paused or preview_index>=0 or peaches or cast_seeds or echo

func ride_stage():
	if not night_trip or window_busy(): return
	if crane and crane.raising: crane.hold(false)
	spring_view = preload("res://night_stage.gd").new()
	spring_view.board_stage(self)

func visit_receipt():
	if not receipt or window_busy(): return
	if crane and crane.raising: crane.hold(false)
	spring_view = preload("res://receipt_window.gd").new()
	spring_view.open_counter(self)

func visit_clerk():
	if wagon_trip and not window_busy():
		if crane and crane.raising: crane.hold(false)
		spring_view = preload("res://parcel_counter.gd").new()
		spring_view.open_counter(self)
		return
	if not clerk_trip or window_busy(): return
	if crane and crane.raising: crane.hold(false)
	spring_view = preload("res://clerk_window.gd").new()
	spring_view.open_counter(self)

func visit_spring():
	if not spring_seats or window_busy(): return
	if crane and crane.raising: crane.hold(false)
	spring_view = preload("res://spring_windows.gd").new()
	spring_view.visit(self,spring_seats)

func wagon_title() -> String:
	if first_load and first_load.coupled and first_load.choice()==LoadOffer.TRADE: return "Mixed"
	if game.return_car: return ["Iron","Apples","Crew"][game.return_car.origin] if game.return_car.count else "Empty car"
	if game.spare_car: return game.spare_car.title()
	if game.market_car: return game.market_car.title()
	if game.transfer_car: return game.transfer_car.title()
	return game.service.council.water.barrels(game.water_wagon.count)

func toggle_wagon():
	if not game.tail_car() or not wagon_button: return
	watching_wagon = not watching_wagon
	if crew_call:
		crew_call.button.visible = false
		if crew_call.partner_button: crew_call.partner_button.hide()
		crew_call.hide_sheet(self)
	wagon_button.text = "W    Engine" if watching_wagon else "W    "+wagon_title()
	if watching_wagon:
		game.coach_view(0)
		if game.transfer_car or game.market_car: instruments()
	else:
		game.engine_view()
		game.update_view()

func delegate():
	if junction:
		if selected<0: choose(2-game.service.manifest[1] if fork else (2 if orchard else 0))
		automatic = true
	else: finish()

func finish():
	if planned_bonus and sister_load:
		planned_bonus = false
		preload("res://sister_schedule.gd").hold(self)
	if sister_trade: sister_trade.choose(-1)
	if spring_view: spring_view.leave()
	if watching_wagon: toggle_wagon()
	if booking.windows: booking.windows.queue_free()
	if crane:
		crane.clear()
		crane = null
	if flags.markers: flags.markers.queue_free()
	game.driver = null
	game.desk.controls.show()
	game.desk.update()
	queue_free()

# Invert the normal easing so wheels, steam, cargo and stop events read
# the same mileage as the driving controls. A handoff preserves position.
func clock_at(distance: float) -> float:
	if second_leg:
		# Invert the two-second acceleration ramps in ThroughTrain.mileage.
		var start: float = line.arrival+line.DWELL
		var seconds: float = line.second-start
		var scaled := clampf((distance-line.stop)/(target-line.stop),0.,1.)*(seconds-2.)
		var t2 := scaled+1.
		if scaled<1.: t2 = 2.*sqrt(scaled)
		elif scaled>seconds-3.: t2 = seconds-2.*sqrt(maxf(0.,seconds-2.-scaled))
		return (start+t2)/line.duration
	var ratio := clampf(distance/target,0.,1.)
	var t := .5-sin(asin(1.-2.*ratio)/3.)
	return t*line.arrival/line.duration if line else t

func approach(delta: float):
	if wire: return
	# Hold the pilot two units back from the blades until they settle.
	target = game.path.get_baked_length()
	var limit: float = 2. if orchard or fork else game.bluff.departure-game.PARKED-2.
	metres = minf(limit,metres+delta*.48)
	game.journey = clock_at(metres)
	game.update_view()
	if selected<0 or (not orchard and not fork and game.bluff.stand.amount!=float(selected>0)): return
	speed = .48 if metres<limit else 0.
	launch()
	if automatic: finish()

# Keep 1 bound to the original coach. At a successful stop the pass
# control follows the extra booking, its partner and their shared letter.
func update_transfer():
	var i := flags.transfer
	if i<0: return
	var s = game.service
	var writer: String = s.letters.WRITERS[i]
	var action := next_visit()
	if action=="seat": pass_button.text = "2    Sit with\n"+writer
	elif action=="freight_tag": pass_button.text = "2    Mark tag\n"+s.TOWNS[i/3]
	else: pass_button.text = "2    Note from\n"+writer

func next_visit() -> String:
	var s = game.service
	var i := flags.transfer
	if s.seats.choices[i]<0 and (i==s.seats.roadside or s.tags.choices[i]>=0): return "seat"
	if s.tags.choices[i]<0: return "freight_tag"
	return "home_note"

func sound_call():
	if pilot: pilot.whistle()
	if order: order.whistle()
	booking.whistle()
	if pennants and flags.calls: pennants.sound(self)
	elif game.whistle(true):
		if crew_call: crew_call.whistle(self)
		if favor: favor.signal_crew(self)
		if teacher and flags.calls: teacher.whistle(self)
		if school and waiting<=0.: school.whistle(self)

func road_call():
	if flags.calls:
		if rehearsal:
			if not assist: set_lever(Lever.POWER)
			assist = not assist
			instruments()
			return
		if guided and not lesson_hold: return
		if inspecting() and at_stage(): flags.preview(false)
		scouting = false
		lesson_hold = false
		pass_flag()
		return
	if pennants and pennants.winner>=0:
		game.desk.open("pennant_song")
		hide()
		return
	var i := flags.transfer
	if i<0: return
	var ui = game.desk
	match next_visit():
		"seat": ui.visit_seat(i)
		"freight_tag": ui.read_tag(i)
		"home_note":
			ui.tag_index = i
			ui.open("home_note")
	if ui.page!="": hide()

func pass_flag():
	if not flags.calls: return
	assist = false
	flags.lower(flags.calls.front().side,false)
	flags.calls.pop_front()
	if contract_sign: contract_cue()
	if teacher: teacher.reset()
	if pennants: pennants.reset(self)
	if not flags.calls:
		LoadOffer.offer(self)
		if flags.transfer>=0: update_transfer()
		else: pass_button.hide()
	instruments()

func aim_distance() -> float:
	return target if not flags.calls else flags.calls[0].at

func advance(delta: float) -> float:
	if sister_trade: return game.journey
	if backing>0.:
		backing = maxf(0.,backing-delta)
		metres = lerpf(aim_distance(),reverse_from,smoothstep(0.,reverse_time,backing))
		if backing>0.:
			flags.signal_train(metres,delta)
			flags.frame_approach(metres,delta)
			instruments()
			return clock_at(metres)
		for b in buttons.get_children(): b.disabled = false
		# Let the regular stopped train settle the pickup exactly once.
		delta = 0.
	if spring_view:
		spring_view.wave(delta)
		return game.journey
	if relay_panel and not relay_panel.sent: return clock_at(metres)
	if booking.windows:
		if game.coach_shot>=0 or waiting>0.: booking.windows.wave(delta)
		if booking.visiting: return game.journey
	if preview_index>=0:
		if at_stage(): flags.wave(delta)
		return clock_at(metres)
	if peaches:
		peaches.advance(delta)
		return clock_at(metres)
	if peach_button and peach_button.visible and metres>=target-9.: peach_button.hide()
	if echo:
		echo.advance(delta)
		return clock_at(metres)
	if cast_seeds:
		cast_seeds.advance(delta)
		return clock_at(metres)
	if seed_button.visible and metres>=Cast.END: seed_button.hide()
	if booking.paused or (trade and trade.paused): return line.arrival/line.duration
	if waiting>0.:
		waiting = maxf(0.,waiting-delta)
		if waiting==0.:
			second_leg = true
			if school: school.next_stop(self)
			for i in 3: buttons.get_child(i).disabled = false
			destination = second_town
			target = line.second_stop
			if trade and trade.accepted: trade.begin(self)
			elif express: express.begin(self)
			elif booking.kind<0: begin_delivery()
			booking.sample_leg(self)
			set_lever(Lever.POWER)
			scale_line.show()
			instruments()
		return (line.arrival+line.DWELL-waiting)/line.duration
	if crew_braking:
		var clock: float = minf(line.arrival,game.journey*line.duration+delta)/line.duration
		metres = line.mileage(clock)
		if clock>=line.arrival/line.duration:
			unload("Crew secured the train")
		return clock
	if guided:
		if lesson_hold:
			if inspecting() and at_stage(): flags.wave(delta)
			elif inspecting() and flags.hand: flags.wave_survey(delta)
			return clock_at(metres)
		# Bound the approach step even after a long frame. Stop just inside
		# gold so a single brake command can finish the entire stop.
		delta = minf(delta,.05)
		if lever==Lever.POWER and aim_distance()-metres-speed*speed/(2.*resistance)<=.24:
			lesson_hold = true
			if game.coach_shot>=0: game.engine_view()
			if inspecting() and at_stage() and not signalled: flags.preview(true)
			if signalled:
				signalled = false
				set_lever(Lever.BRAKE)
			instruments()
			return clock_at(metres)
	if assist and flags.calls:
		if teacher: teacher.assisted = true
		delta = minf(delta,.05)
		if aim_distance()-metres-speed*speed/(2.*resistance)<=.24:
			assist = false
			set_lever(Lever.BRAKE)
	if swing_brakes and not flags.calls and lever==Lever.COAST and speed>0.:
		# Use the actual load and stopping distance on each leg. Power
		# cancels the request and the ordinary brake always takes priority.
		delta = minf(delta,.05)
		if target-metres-speed*speed/(2.*resistance)<=.24: set_lever(Lever.BRAKE)
	if crane:
		delta = crane.approach(self,delta)
	# Give the player time to line up the brake without a reflex test.
	if lever!=Lever.BRAKE and speed>0. and not (pennants and flags.calls):
		var gap := aim_distance()-metres-speed*speed/(2.*resistance)
		delta *= lerpf(.18,1.,smoothstep(TOLERANCE,4.5,absf(gap)))
	if pilot: delta = pilot.pace(delta)
	if order: delta = order.pace(delta)
	if express: delta = express.pace(self,delta)
	if trial: delta = trial.pace(delta,metres)
	var a: float = [thrust,-DRAG,-resistance][lever]
	if second_leg and booking.kind>=0 and booking.progress<booking.END: delta = minf(delta,.1)
	var next := clampf(speed+a*delta,0.,LIMIT)
	var changing := (next-speed)/a
	var before := metres
	metres += (speed+next)*.5*changing+next*(delta-changing)
	if first_load: first_load.sample(self,metres-before)
	if school: school.sample(self,metres-before)
	if teacher and flags.calls: teacher.sample(self,metres-before)
	if dairy: dairy.sample_speed(before,metres,speed,next)
	var initial := speed
	speed = next
	if express: express.sample(self,before,initial)
	if pilot: pilot.sample(self)
	if favor: favor.sample(self,metres-before)
	if trial: trial.sample(self,before,initial)
	if order: order.sample(self)
	if second_leg and booking.kind>=0: booking.sample_leg(self)
	if crane:
		crane.cross(self)
		if metres>=MailCrane.END+crane.offset():
			crane.clear()
			crane = null
	if flags.calls:
		flags.signal_train(metres,delta)
		var gap := aim_distance()-metres
		if pennants: pennants.advance(self)
		elif gap-speed*speed/(2.*resistance)<-TOLERANCE and not long_stop():
			pass_flag()
		elif speed==0. and absf(gap)<=TOLERANCE and lever==Lever.BRAKE:
			var side: int = flags.calls.front().side
			if flags.collect(game.service):
				if contract_sign: contract_cue()
				if teacher: teacher.collect(self,gap)
				LoadOffer.offer(self)
				if game.return_car and flags.return_goods:
					var empty: float = game.return_car.weight()
					game.fit_return_car(true,metres)
					var ratio: float = empty/game.return_car.weight()
					thrust *= ratio
					resistance *= ratio
					if not watching_wagon: wagon_button.text = "W    "+wagon_title()
				if game.spare_car:
					var mass: float = game.spare_car.weight()
					game.spare_car.board(flags,side,metres)
					var factor: float = mass/game.spare_car.weight()
					thrust *= factor
					resistance *= factor
					if not watching_wagon: wagon_button.text = "W    "+wagon_title()
				if guided: game.first_visit = flags.transfer/3
				game.engine_bell.pull(true)
				game.store_progress()
				game.sync_platform()
				update_transfer()
	if flags.markers: flags.frame_approach(metres,delta)
	var remaining := target-metres
	if remaining>0. and remaining-speed*speed/(2.*resistance)<-TOLERANCE:
		# Keep the second platform playable after the crew rescues the first.
		if selected==2 and not second_leg:
			clear_delivery()
			crew_braking = true
			for i in 3: buttons.get_child(i).disabled = true
			scale_line.hide()
			label.text = "Crew braking    /    Take the controls again after "+destination
			report.text = ""
			return clock_at(metres)
		finish()
		game.desk.instruction.text = "Crew braking    •    Try braking a little earlier next time."
		if connection:
			game.stop_report = "Missed pickup    •    Still needed at "+game.service.TOWNS[connection.town]+" — "+connection.load
			game.desk.instruction.text = game.stop_report
		return clock_at(metres)
	if remaining<=0. or (speed==0. and remaining<=TOLERANCE):
		var precise := lever==Lever.BRAKE and absf(remaining-speed*speed/(2.*resistance))<=TOLERANCE
		var end := clock_at(target)
		var s = game.service
		var extra := ""
		var bonus := ""
		var replied := false
		var collected := ""
		if precise:
			var held: int = s.council.held_supply
			if held>=0 and destination==s.TOWNS[held]:
				collected = "Freight collected    •    "+s.council.held_label()
				s.council.stock[held] += 1
				s.council.held_supply = -1
				s.register.entries[0].notes.append(collected)
			if second_leg and letter_run>=0: replied = s.council.markets.pals.deliver(s,letter_run)
			if relay_panel:
				bonus = s.council.midnight.settle(s.council,relay_panel.town,relay_panel.index,true)
			if connection:
				flags.calls = [connection]
				if flags.collect(s,true):
					bonus = s.TOWNS[connection.town]+" stamp    •    "+connection.load
					game.sync_platform()
			if direct>=0: bonus = s.fair.direct_load(s,direct)
			if express and second_leg: bonus = express.award(self)
			elif second_leg: bonus = booking.settle(self)
			if dairy: extra = dairy.deliver(s)
			if order and order.loaded():
				bonus = s.council.orders.settle(s,order_from,order_to,order.rank,guest_loader)
				if bonus:
					var request: String = order.award(s)
					if request: bonus += "    •    "+request
			if trial and not trial.missed and not trial.active():
				bonus = s.council.iron.certify(s,part)
			if pilot: bonus = pilot.award(self,remaining-speed*speed/(2.*resistance))
			if winter_pair:
				if not second_leg: winter_first = true
				elif winter_first or winter_crew:
					s.council.winter.credit = true
					s.register.entries[0].notes.append(shunt_result())
			if school: bonus = school.settle(self,remaining)
			var charges: Dictionary = s.register.entries[0].charges
			if game.water_wagon and (second_leg or selected!=2):
				var bonus_pay: int = game.water_wagon.count
				charges["Water wagon"] = bonus_pay
				s.funds += bonus_pay
				s.register.entries[0].notes.append("Water wagon    •    Smooth delivery    +$%d"%bonus_pay)
			if game.market_car and (second_leg or selected!=2):
				var reward: int = game.market_car.reward
				charges["Market freight"] = reward
				s.funds += reward
				s.register.entries[0].notes.append("Market freight    •    Smooth delivery    +$%d"%reward)
			if game.transfer_car and (second_leg or selected!=2):
				var goods: Array = game.transfer_car.gold_goods()
				for i in 3: s.council.stock[i] += goods[i]
				s.register.entries[0].notes.append(game.transfer_car.source+" delivery    •    Smooth stop    "+game.transfer_car.gold_load())
			if sister_load:
				if not second_leg: sister_first = true
				elif sister_first:
					planned_bonus = false
					if s.council.winter.sister_line<0:
						s.council.winter.sister_line = s.charter.sister_line(s.council)
						s.register.entries[0].notes.append("Winter crew hired    •    R then X to exchange wagons between sister towns.")
					for i in 3: s.council.stock[i] += sister_load[i]
					s.register.entries[0].notes.append("Sister towns    •    Two gold stops    "+("Traded %d    •    "%sister_pairs if sister_pairs else "")+sister_label)
			if first_load: bonus = first_load.deliver(s)
			if favor:
				var earned: String = favor.settle(s,remaining-speed*speed/(2.*resistance))
				if earned: bonus = earned+("    •    "+bonus if bonus else "")
			charges["Smooth stop"] = charges.get("Smooth stop",0)+tip
			s.funds += tip
			game.store_progress()
		var result := "Smooth stop at %s    •    +$%d"%[destination,tip] if precise else "Crew secured the train"
		if dairy:
			if extra: result = extra+"    •    Stop +$%d"%tip
			elif precise: result += "    /    Try 55% in green for "+Cream.STOCK[dairy.town]
			clear_delivery()
		if bonus: result = bonus+"    •    +$%d"%tip+("    •    "+extra if extra else "")
		if collected: result = collected
		if selected==2 and not second_leg:
			if express and not precise: express.failure = "First stop missed"
			unload(result)
			if precise and trade: trade.pause(self)
			elif precise and booking.index>=0: booking.pause(self)
			return end
		finish()
		game.stop_report = "Smooth stop    +$%d"%tip if second_leg and bonus else result
		if trade and trade.accepted: game.stop_report = bonus if bonus else ("Trade missed    •    Retry in Council → Supply contract" if s.celebrated else "Trade missed    •    Try the starred train again")
		if express: game.stop_report = bonus if bonus else express.retry()
		if second_leg and booking.kind>=0 and not bonus: game.stop_report = "Extra booking waiting    •    Retry on this line"
		if precise and winter_pair and (winter_first or winter_crew): game.stop_report = shunt_result()
		if precise and game.market_car: game.stop_report += "    •    Market freight +$%d"%game.market_car.reward
		if precise and game.transfer_car: game.stop_report += "    •    "+game.transfer_car.source+" "+game.transfer_car.gold_load()
		if precise and game.water_wagon: game.stop_report += "    •    Water +$%d"%game.water_wagon.count
		if precise and sister_first and second_leg: game.stop_report += "    •    ♥ "+sister_label
		if school and bonus: game.stop_report = bonus
		if collected: game.stop_report = collected
		if replied: game.stop_report = "School reply    •    Reverse bookings +$2    /    Read it on the toy train"
		game.desk.instruction.text = game.stop_report
		return end
	instruments()
	return clock_at(metres)

func shunt_result() -> String:
	return ("Two smooth stops" if winter_first else "Transfer yard crew" if yard_crew else "Roadside crew" if roadside_crew else "Shared coach crew")+"    •    Free local shunt earned"

func unload(result: String):
	if favor:
		if favor.whistle: favor.whistle.hide()
		scale_line.survey = false
		favor = null
	if pilot:
		scale_line.survey = false
		if pilot.call_button: pilot.call_button.hide()
		pilot.queue_free()
		pilot = null
		offset_top = -159
	if express: express.platform(self)
	crew_braking = false
	waiting = line.DWELL
	for i in 3: buttons.get_child(i).disabled = true
	metres = target
	speed = 0.
	scale_line.hide()
	label.text = result
	report.text = "Next stop    /    "+second_town
	if sister_load:
		var brake: Button = buttons.get_child(2)
		sister_button.hide()
		brake.text = brake.text.replace("    ♥ 0/2","    ♥ 1/2" if sister_first else "")
		if sister_first: report.text = "Gold at "+second_town+" for "+sister_label
		else: brake.tooltip_text = ""

# Keep the lever and bypass callbacks. Either route still works with
# the keyboard, and returning from the lookout restores both photos.
func first_offers(show_both: bool):
	var brake: Button = buttons.get_child(2)
	if show_both==(brake.icon!=null): return
	brake.icon = (preload("res://art/stock_pen.jpg") if ranch_first else preload("res://art/stake_road.jpg")) if show_both else null
	pass_button.icon = (preload("res://art/route-band-invitation.jpg") if band_first else preload("res://art/stock_pen.jpg")) if show_both else null
	for b in [brake,pass_button]:
		b.add_theme_constant_override("icon_max_width",108)
		b.add_theme_constant_override("h_separation",12)
		b.size_flags_stretch_ratio = 2.5 if show_both else 1.
	offset_top = -214 if show_both else -159

func lesson():
	var goods := "posts" if ranch_first else "stakes"
	var guest := "Mr. Bell" if band_first else "Tomás"
	var site := "bandstand" if band_first else "corral"
	var stop := "Silver Bend" if band_first else "Cottonwood"
	var promise := site.capitalize()+" • Two pickups on later "+stop+" locals"
	lookout.visible = lesson_hold and flags.calls.size()==2
	lookout.text = "V    Back to wagon" if scouting else "V    See "+guest
	buttons.get_child(2).text = "Space    Whistle for "+guest if scouting else "Space    Brake"
	var stopped := speed==0. and lever==Lever.BRAKE
	var compare := lookout.visible and not scouting
	first_offers(compare)
	buttons.get_child(0).visible = not scouting and not compare
	buttons.get_child(0).disabled = not stopped
	buttons.get_child(2).disabled = not lesson_hold
	if rider: rider.visible = flags.transfer>=0
	if flags.calls:
		var wagon: bool = flags.calls.front().side==0
		pass_button.disabled = not lesson_hold
		pass_button.text = "2    Go on to "+guest if wagon else "2    Skip pickup"
		label.text = "Brake for the "+goods+" or go on to "+guest if wagon else "Brake for "+guest+" to finish the "+site
	elif stopped:
		label.text = (goods.capitalize()+" aboard" if flags.transfer in [0,3] else guest+" aboard")+"    /    ↑ Power to head home"
		pass_button.disabled = false
	else:
		label.text = "Depot    /    Brake on gold for a $%d tip"%tip
	if inspecting():
		label.text = promise if at_stage() else "Corral • Two pickups on later Cottonwood locals" if ranch_first else "Marta’s road • Two pickups on later Red Bluff locals"
		report.text = "Click "+guest+" or press Space" if at_stage() else "Click the "+goods+" or press Space"
	elif lesson_hold: report.text = "Paused on gold    •    Space to brake"
	elif lever==Lever.POWER: report.text = "Train will pause on gold"
	elif not stopped: report.text = "Braking…"
	if stopped and flags.transfer>=0:
		report.text = "Carry "+game.service.TOWNS[flags.transfer/3]+" passengers to use both flags"
	if compare:
		label.text = "One pickup    /    Choose who lends a second bay and teaches you to drive"
		report.text = "Paused on gold    •    V to look ahead"
		buttons.get_child(2).text = "Space    Take the posts\nHelp finish the corral\nLearn +15% power at Cottonwood" if ranch_first else "Space    Take the stakes\nMarta marks the road\nLearn +15% brakes at Red Bluff"
		pass_button.text = "2    Drive to "+guest+"\nHelp finish the "+site+"\n"+("Learn +$3 tips at Silver Bend" if band_first else "Learn +15% power at Cottonwood")
	if scouting:
		label.text = promise
		report.text = "Click "+guest+" or press Space to leave the "+goods
		pass_button.text = "2    Drive there"
	elif signalled:
		label.text = guest+" heard you    /    Crew stopping at Stage road"
		report.text = goods.capitalize()+" left at the wagon"

# Coasting is still available for cargo trials before we have enough
# speed to reach the platform. Reserve the gold cue for a safe glide.
func can_glide() -> bool:
	var left := target-metres
	return swing_brakes and not flags.calls and speed>0. and left>speed*speed/(2.*resistance) and left+.5<speed*speed/(2.*DRAG)

func instruments():
	if shuttle_strip: shuttle_strip.update_position()
	if pennants and flags.calls:
		pennants.display(self)
		return
	var left := aim_distance()-metres
	var stop := speed*speed/(2.*resistance)
	var aim := left-stop
	label.text = destination+"    /    Brake when the diamond reaches gold    •    +$%d"%tip
	if speed==0. and lever!=Lever.POWER: label.text = "Stopped short    /    Power to roll closer"
	elif absf(aim)<=TOLERANCE: label.text = "On target    /    Hold the brake" if lever==Lever.BRAKE else "On target    /    Brake now"
	elif aim<0.: label.text = "Running long    /    Brake now"
	if sister_load and aim>4. and (not second_leg or sister_first) and (speed>0. or lever==Lever.POWER):
		label.text = destination+("    /    Gold again for " if second_leg else "    /    Two gold stops for ")+sister_label
	if swing_brakes:
		var glide := can_glide()
		var coast: Button = buttons.get_child(1)
		var caption := "→    Coast to gold" if glide and lever!=Lever.BRAKE else "→    Coast"
		if coast.text!=caption: coast.text = caption
		if lever==Lever.COAST and aim>TOLERANCE:
			label.text = destination+("    /    Red Bluff crew will brake on gold    •    ↑ to cancel" if glide else "    /    ↑ Power until Coast to gold appears")
	if relay_panel and aim>4.: label.text = destination+"    /    Message sent    •    Brake on gold to gild the lamp"
	if game.water_wagon and aim>4. and (speed>0. or lever==Lever.POWER):
		var amount: int = game.water_wagon.count
		var reward := "    •    +$%d for water"%amount if second_leg or selected!=2 else ""
		var owner: String = game.water_wagon.pump_title
		var crew: int = game.water_wagon.gate_crew
		label.text = (owner+" pump    •    " if owner else "")+game.service.council.water.barrels(amount)+"    /    Brake on gold at "+destination+reward
		if crew>=0: label.text = game.service.council.ditch.night.TOOLS[crew]+"    •    "+label.text
		elif game.water_wagon.stage_town>=0:
			label.text = destination+"  +1    →    Stage to "+game.service.TOWNS[game.water_wagon.stage_town]+"  +%d"%(amount-1)+"    •    Brake on gold"+reward
		elif game.water_wagon.brigade>=0:
			var base: String = game.service.council.NAMES[game.water_wagon.brigade]
			label.text = base+" brigade   •   "+(owner+" pump   •   " if owner else "")+game.service.council.water.barrels(amount)+"   /   Gold at "+destination+("   +$%d"%amount if reward else "")
	if game.return_car and flags.return_goods and aim>4. and speed>0.:
		var owner: String = game.service.TOWNS[game.return_car.origin]
		label.text = owner+"    /    "+wagon_title()+" aboard    •    Brake early for the depot"
	if game.transfer_car and aim>4. and (speed>0. or lever==Lever.POWER):
		var reward := "    •    Gold earns +1" if second_leg or selected!=2 else "    •    Gold at the last stop earns +1"
		if crew_call: reward = "    •    Final gold "+crew_call.gold_caption
		elif game.transfer_car.star_supply>=0: reward = "    •    Final gold "+game.transfer_car.gold_load()
		label.text = destination+"    /    "+wagon_title()+reward
	if game.market_car and aim>4. and (speed>0. or lever==Lever.POWER):
		var car = game.market_car
		var loadout: String = car.waybill() if watching_wagon else destination+"    /    "+car.title()
		label.text = loadout+("    •    "+car.order if car.returning else "    •    Gold +$%d"%car.reward)
	if winter_crew and aim>4.:
		label.text = destination+("    /    Brake on gold for a free shunt" if second_leg else "    /    Crew covers this stop for the shunt")
	elif winter_pair and aim>4. and (not second_leg or winter_first):
		label.text = destination+("    /    Stop on gold again for a free shunt" if second_leg else "    /    Two gold stops earn a free shunt")
	if flags.calls:
		var call: Dictionary = flags.calls.front()
		var place: String = game.service.TOWNS[call.town]
		var action := "Brake for " if aim>TOLERANCE else ("Hold for " if lever==Lever.BRAKE else "Brake now for ")
		if speed==0.: action = "Power toward "
		label.text = Flags.PLACES[call.side]+"    /    "+action+call.load+"    •    "+place+" stamp"
		pass_button.text = "2    Pass for\n"+(game.service.TOWNS[flags.calls[1].town] if flags.calls.size()>1 else "Depot")
	elif flags.picked and speed==0. and lever==Lever.BRAKE:
		label.text = flags.picked+("    /    ↑ Go" if first_load else "    /    ↑ to depart")
	report.text = "%s    •    %.1f yd/s    •    %.1f yd left"%[["Power","Coast","Brake"][lever],speed,left]
	if pennants and aim>5.:
		if pennants.winner>=0: label.text = game.service.last_report
		else: label.text = "No pennant this time    /    Brake for the depot"
	if dairy:
		var ingredient: String = Cream.STOCK[dairy.town].capitalize()
		var score := roundi(dairy.hits*100./Cream.SAMPLES)
		if dairy.hits>=dairy.NEED and aim>3.:
			label.text = ingredient+" ready    •    Brake on gold at "+destination+" to deliver"
		elif dairy.fraction<1. and aim>3.:
			label.text = destination+"    /    Optional "+ingredient.to_lower()+"    •    ↑ Power or → Coast in green"
		report.text = ("%d%%   ✓    •    " if score>=55 else "%d%%   Goal 55%%    •    ")%score+report.text
	if game.transfer_car and watching_wagon and aim>4. and (speed>0. or lever==Lever.POWER):
		var car = game.transfer_car
		label.text = wagon_title()+"    •    Final stop on gold earns +1 "+car.SINGLE[car.origin]
		if car.supplier>=0 or car.founders or car.stage>=0 or car.loan>=0:
			label.text = wagon_button.tooltip_text
	if direct>=0 and aim>3. and (not dairy or dairy.hits>=dairy.NEED):
		var venue: String = game.service.fair.VENUES[direct]
		if game.water_wagon:
			if speed>0. or lever==Lever.POWER:
				var barrels: int = game.water_wagon.count
				label.text = game.service.council.water.barrels(barrels)+"    /    Gold at "+destination+"    •    Both "+venue+" loads + $%d water"%barrels
		else:
			label.text = destination+"    /    Brake on gold for both "+venue+" loads"
	if rehearsal:
		for i in 3: buttons.get_child(i).disabled = assist
	if rehearsal and flags.calls:
		var load_name: String = "the band" if flags.calls.front().side==1 else "sheet music"
		var goal := "open Silver Bend"
		match flags.calls.front().index:
			0:
				load_name = "survey stakes" if not flags.calls.front().side else "Marta"
				goal = "open the canyon road"
			3:
				load_name = "Tomás" if flags.calls.front().side else "fence posts"
				goal = "finish the corral"
			7:
				load_name = "the pipes"
				goal = "open the fountain"
			1:
				load_name = "the Ortegas"
				goal = "bring them home"
			4:
				load_name = "the desks"
				goal = "open the school"
		label.text = "Brake on gold for "+load_name+" to "+goal
		pass_button.text = "2   Crew stop"
		if assist:
			label.text = "Crew stopping for "+load_name
			pass_button.text = "2   Take control"
		elif lever==Lever.BRAKE and speed==0.: label.text = "Stopped short    /    ↑ Power or 2 for crew stop"
		elif lever==Lever.BRAKE and absf(aim)<=TOLERANCE: label.text = "On target    /    Hold for "+load_name
		elif absf(aim)<=TOLERANCE: label.text = "Space now for "+load_name
	if connection and aim>TOLERANCE and lever!=Lever.BRAKE:
		label.text = "Red Bluff    /    Brake on gold for "+connection.load
	if peach_button and peach_button.visible and aim>5. and not dairy:
		label.text = "Elena’s harvest    /    2   Pack peaches for the band"
	if lookout and not guided:
		if flags.picked and speed==0.: report.text = ""
		if flags.return_goods and speed==0. and lever==Lever.BRAKE:
			label.text = "Project finished    •    "+flags.return_goods+" aboard    /    ↑ Depart"
			report.text = "Post clock    /    First collection trip saved"
		elif flags.hub>=0 and speed==0. and lever==Lever.BRAKE:
			label.text = "Three roads open    •    ↑ Depart"
			report.text = game.service.TOWNS[flags.hub]+" keeps the large spring stage"
		elif flags.earned_stage and speed==0. and lever==Lever.BRAKE:
			label.text = "Double stage earned    •    ↑ Depart"
			report.text = "Spring outings    /    Three groups per local, two can take the stage"
		elif flags.express>=0 and speed==0. and lever==Lever.BRAKE:
			label.text = "Express stage earned    •    ↑ Depart"
			report.text = game.service.TOWNS[flags.transfer/3]+" local    /    +2 "+game.service.council.GOODS[flags.express]+" in construction"
		elif flags.earned_reload and speed==0. and lever==Lever.BRAKE:
			label.text = "Both projects finished    •    ↑ Depart"
			report.text = "Town plans    /    Free clock reload between these towns"
		if flags.second_bay and flags.calls:
			if flags.picked and speed==0.:
				label.text = game.service.TOWNS[flags.transfer/3]+" stamp    •    ↑ Power for "+flags.calls.front().load+" at Stage road"
				report.text = "V    See next stop"
			elif flags.calls.size()==2 and aim>4.:
				label.text = "Two pickups    /    Brake for "+flags.calls.front().load+" first"
		if not reverse_button: lookout.visible = not flags.calls.is_empty()
		if assist:
			label.text = "Crew stopping for "+flags.calls.front().load+"    /    Move a lever to take over"
	if reverse_button:
		var late := long_stop()
		reverse_button.visible = late and speed==0. and backing<=0.
		lookout.visible = not late and backing<=0. and not flags.calls.is_empty()
		if late or backing>0.:
			var cargo: String = flags.calls.front().load
			if backing>0.:
				label.text = "Backing up for "+cargo
				report.text = "Crew driving    •    %.1f yd to flag"%-left
			elif speed==0.:
				label.text = "R    Back up for "+cargo+"    /    ↑ Pass the flag"
				report.text = "Stopped %.1f yd past the flag"%-left
			else:
				label.text = ("Hold the brake" if lever==Lever.BRAKE else "Brake now")+"    /    Stop within 6 yd to back up"
				report.text = "Stopping %.1f yd long"%-aim
			scale_line.show_stop(left,stop)
			return
	if teacher: teacher.display(self,aim)
	if guided: lesson()
	if crane and lever!=Lever.BRAKE: crane.display(self)
	if order:
		var loading: bool = not order.complete() and not order.missed
		order.visible = loading
		scale_line.visible = not loading
		offset_top = -184 if loading else -159
		if loading:
			var jobs = game.service.council.orders
			var task: String = jobs.VISITING[order.town] if guest_loader else jobs.JOBS[order.town]
			label.text = destination+"    /    "+task+"    •    Then brake on gold"
			if order.receiving:
				label.text = game.service.council.NAMES[order_to]+"    /    "+task+"    •    Optional, cargo aboard"
			elif order.payment:
				label.text = task+"    •    Next    /    "+jobs.JOBS[order_to]+" for +$%d"%order.payment
			if order.town==1: report.text = "Pickup    •    %.1f yd/s"%speed
			return
		if order.town==1 and order.complete() and speed==0. and aim>3.:
			label.text = "Cargo aboard    /    ↑ Power to leave the pickup"
		elif order.receiving and aim>3.:
			label.text = ("Buyer’s bonus missed" if order.missed else "Buyer ready    +$%d"%order.payment)+"    /    Brake on gold to deliver"
		elif order.missed and aim>3.: label.text = "Order waiting    /    Brake on gold for the regular fare"
		elif aim>3.: label.text = "Loaded    /    Brake on gold to deliver to "+game.service.council.NAMES[order_to]
	if trial:
		trial.visible = trial.active()
		scale_line.visible = not trial.visible
		offset_top = -184 if trial.visible else -159
		if trial.visible:
			label.text = game.service.council.iron.PARTS[part]+"    /    Cross each post in blue"
			return
		if aim>3.: label.text = "Post missed    /    Brake for the fare" if trial.missed else "Test passed    /    Brake on gold to fit "+game.service.council.iron.PARTS[part]
	if destination=="Red Bluff": survey_signal(aim)
	else: scale_line.signal_kind = -1
	if trade and not second_leg and not dairy and not crane and aim>4.: label.text = "Brake on gold at "+destination+" for a supply contract"
	if booking.index>=0: booking.prompt(self,aim)
	if pilot: pilot.display(self,aim)
	if letter_run>=0 and selected==2 and aim>3.:
		label.text = "School letter    /    Brake on gold at "+second_town+" for a reply" if second_leg else "School letter    /    Reply at the second stop"
	if school: school.display(self,aim)
	if crew_call: crew_call.display(self,aim)
	if favor_offer and (favor or aim<=10. or second_leg):
		favor_offer.text = tour_title
		favor_offer.tooltip_text = ""
		favor_offer = null
	if favor: favor.display(self,aim)
	var held: int = game.service.council.held_supply
	if held>=0 and destination==game.service.TOWNS[held] and aim>4. and not flags.calls:
		label.text = "Freight held    •    "+game.service.council.held_label()
	scale_line.show_stop(left,stop)

func survey_signal(aim: float):
	scale_line.signal_kind = -1
	var s = game.service
	var pass_choice: int = s.seats.choices[0]
	var marker: int = s.tags.choices[0]
	if pass_choice<0 or marker<0 or lever==Lever.BRAKE or speed<=0. or aim< -TOLERANCE: return
	# Use the predicted stopping point, so the signal follows a coasting
	# engine as well as a fully powered train. One call per west approach.
	if aim>TOLERANCE+(3. if pass_choice==0 else 0.): return
	if not survey_called:
		survey_called = true
		if marker==0: game.desk_sound(preload("res://audio/atlas_bell.wav"))
	scale_line.signal_kind = marker
	var cue := "Marta’s bell" if marker==0 else "Marta’s flag"
	label.text = cue+("    /    Brake on gold at Red Bluff" if aim>TOLERANCE else "    /    Brake now at Red Bluff")

class BrakeLine extends Control:
	var survey := false
	var signal_kind := -1
	var transfer := -1.
	var left := 0.
	var stop := 0.
	func show_stop(remaining: float, braking: float):
		left = remaining
		stop = braking
		queue_redraw()
	func _draw():
		if transfer>=0.:
			var track := size.x-24.
			const Band = preload("res://platform_transfer.gd")
			draw_rect(Rect2(12,11,track,6),Color("52726d"))
			draw_rect(Rect2(12+track*Band.START,3,track*(Band.END-Band.START),22),Color("357ac6"))
			draw_circle(Vector2(12+track*transfer,14),8,Color("fff1c7"))
			return
		var x := size.x*.87
		# Keep the flag fixed while a late train rolls past and reverses.
		# Compress only the track beyond gold to fit the recovery window.
		var unit := (x-12.)/maxf(19.,left)
		var y := size.y*.5
		var train := x-unit*left
		var marker := train+unit*stop
		var edge := x+unit*TOLERANCE
		var beyond := (size.x-10.-edge)/(BACK_LIMIT-TOLERANCE)
		if -left>TOLERANCE: train = edge+(-left-TOLERANCE)*beyond
		if stop-left>TOLERANCE: marker = edge+(stop-left-TOLERANCE)*beyond
		marker = minf(size.x-9.,marker)
		draw_line(Vector2(8,y),Vector2(size.x-8,y),Color("52726d"),4.)
		draw_rect(Rect2(x-unit*TOLERANCE,2,2.*unit*TOLERANCE,size.y-4),Color("deb052"))
		if survey: draw_rect(Rect2(x-unit*.25,2,.5*unit,size.y-4),Color("3289c4"))
		draw_line(Vector2(train,y),Vector2(marker,y),Color("f6ecce"),3.)
		draw_circle(Vector2(train,y),5.,Color("76cebd"))
		var d := Vector2(marker,y)
		draw_colored_polygon(PackedVector2Array([d+Vector2.UP*9,d+Vector2.RIGHT*8,d+Vector2.DOWN*9,d+Vector2.LEFT*8]),Color("fff9e6"))
		if signal_kind>=0:
			var pole := Vector2(x+unit*TOLERANCE+14.,y)
			if signal_kind==1:
				draw_line(pole+Vector2.UP*11,pole+Vector2.DOWN*12,Color("ddab5c"),3.)
				draw_colored_polygon(PackedVector2Array([pole+Vector2(1,-11),pole+Vector2(27,-5),pole+Vector2(1,2)]),Color("fff8e4"))
			else:
				var brass := Color("ffd26e")
				var center := pole+Vector2.RIGHT*5
				draw_circle(center+Vector2.UP*3,7.,brass)
				draw_colored_polygon(PackedVector2Array([center+Vector2(-6,-5),center+Vector2(6,-5),center+Vector2(10,6),center+Vector2(-10,6)]),brass)
				draw_circle(center+Vector2.DOWN*9,2.6,brass)
