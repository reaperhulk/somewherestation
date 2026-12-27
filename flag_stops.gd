extends RefCounted

# At the goods landing a wagon can supply the booked passengers.
# At the stage road the waiting party can join the booked freight.
# The day-one split between two towns leaves a dated waybill.
# The first town to finish lends a second bay to its own passenger local.
const PLACES := ["Wagon landing","Stage road"]
const DISTANCES := [24.,43.]
var calls := []
var picked := ""
var transfer := -1
var second_bay := false
var return_goods := ""
var offered_goods := ""
var earned_reload := false
var earned_stage := false
var express := -1
var hub := -1

# Reconstruct the ranch train from either half of its split waybill.
static func ranch(s) -> bool:
	var book = s.charter
	return (book.dates[3]==1 and book.early_freight[6]==1) or (book.dates[6]==1 and book.stage_guests&64 and s.seats.days[3]==1)

static func sponsor(s) -> int:
	return -1 if s.celebrated else founder(s)

static func founder(s) -> int:
	var book = s.charter
	if ranch(s): return 1 if book.dates[3]==1 else 2
	if book.dates[0]==1 and (book.early_freight[3]==1 or book.early_freight[6]==1): return 0
	if book.dates[6]==1 and book.stage_guests&64 and s.seats.days[0]==1: return 2
	if book.dates[3]==1 and book.stage_guests&8: return 1
	return -1

# The first freight determines which passenger is waiting at Stage road.
static func music(s) -> bool:
	return s.charter.early_freight[6]==1 or sponsor(s)==2

static func opening_keys(s) -> Array:
	return tickets(sponsor(s),music(s),ranch(s))

# Complete the waiting order with a third town or reverse the original train.
static func tickets(a: int,sheet_music: bool,from_ranch: bool) -> Array:
	var passenger := 1 if from_ranch else 0
	var freight := 2 if sheet_music or a==2 else 1
	var third := 3-passenger-freight
	var shared := freight*3+third if a==passenger else third*3+passenger
	return [shared,freight*3+passenger]

static func last_road(s) -> bool:
	var first := sponsor(s)
	if first<0 or s.stamps[first]!=3 or s.charter.waiting(): return false
	# Two different roads opened. Each neighbour has one project left.
	return s.council.plans.links==(7^(1<<first)) and s.stamps.count(2)==2

# A partner that finished early lends the bay once to its two neighbours.
# The three-road finale takes precedence when both spokes already exist.
static func loan(s) -> bool:
	var town := sponsor(s)
	if town<0 or s.council.plans.partner!=town or s.stamps[town]!=3: return false
	var a := (town+1)%3
	var b := (town+2)%3
	return s.stamps[a]<3 and s.stamps[b]<3 and not s.charter.waiting() and not (s.council.plans.links&(1<<town)) and not last_road(s)

static func double_call(s,calls_for_trip: Array) -> bool:
	return calls_for_trip.size()==2 and (calls_for_trip[0].town==sponsor(s) or last_road(s) or loan(s))

static func offers(s, pair: Array) -> Array:
	var result := []
	if s.celebrated or pair[0]==pair[1]: return result
	for side in 2:
		var town: int = pair[side]
		if town<0 or s.stamps[town]>=3 or s.charter.held[town]!=0: continue
		result.append(order(s,town,side))
	return result

static func order(s,town: int,side: int) -> Dictionary:
	var stage: int = s.stamps[town]
	var load_name: String = s.CARGO[town][stage] if side==0 else s.PEOPLE[town][stage]
	return {"side":side,"town":town,"index":town*3+stage,"load":load_name,"at":DISTANCES[side]}

static func unfinished(s) -> Array:
	if not s.relief or s.register.entries.is_empty() or sponsor(s)<0: return []
	var trip: Dictionary = s.register.entries.front()
	if trip.train!="local" or trip.day!=s.day-1 or trip.day<2 or trip.pair[0]==trip.pair[1]: return []
	if trip.day==2:
		if trip.pair[0]*3+trip.pair[1] not in opening_keys(s): return []
		var passenger := 1 if ranch(s) else 0
		if s.relief!=(2 if sponsor(s)==passenger else 1): return []
	elif s.relief!=3: return []
	var orders := []
	for side in 2:
		if not s.relief&(1<<side): continue
		var town: int = trip.pair[side]
		if s.charter.held[town]==1<<side and s.stamps[town]<3:
			orders.append(order(s,town,side))
		elif not s.stamps[town] or s.charter.dates[3*town+s.stamps[town]-1]!=trip.day:
			return []
	return orders

func collect(s, wired := false) -> String:
	if calls.is_empty(): return ""
	var call: Dictionary = calls.front()
	var town: int = call.town
	var i: int = call.index
	var trip: Dictionary = s.register.entries[0]
	if trip.train!=("west" if wired else "local") or trip.day!=s.day-1 or trip.pair[call.side]!=town: return ""
	if s.charter.held[town]!=(1<<call.side) or s.stamps[town]!=i%3: return ""
	# Both halves arrived on this train. Record the actual service date,
	# even though dispatch already advanced the desk to tomorrow.
	trip.notes.erase(s.TOWNS[town]+"    •    "+s.charter.story(s,town))
	transfer = i
	if call.side==1:
		s.seats.roadside = i
		s.seats.days[i] = trip.day
		s.charter.stage_guests |= 1<<i
	s.charter.early_freight[i] = 0
	s.charter.dates[i] = trip.day
	s.charter.held[town] = 0
	var plans = s.council.plans
	if not wired and call.side==0 and plans.return_load(s,trip.pair):
		plans.loaded = true
		return_goods = plans.GOODS[plans.partner]
		trip.notes.append("Return load    •    "+return_goods+" aboard for the post clock")
	s.stamps[town] += 1
	s.council.plans.complete(s,town,trip.notes)
	if trip.day==2 and s.council.plans.road_pin>=0:
		if (s.council.plans.road_pin>=6)!=(trip.pair[0]*3+trip.pair[1]==opening_keys(s)[1]): s.council.plans.road_pin = -1
	if markers: lower(call.side,true)
	if second_bay and not s.charter.held[trip.pair[0]] and not s.charter.held[trip.pair[1]]:
		award_road(s,trip)
	if s.relief and not unfinished(s): s.relief = 0
	var again := second_bay and calls.size()==2 and not wired
	if not again and calls.size()>1 and markers: lower(calls.back().side,false)
	picked = s.TOWNS[town]+"    •    "+s.LETTERS[town][i%3]
	s.last_report = picked
	trip.notes.append(("Creek wire" if wired else PLACES[call.side])+"    •    "+call.load+" for "+s.TOWNS[town])
	trip.notes.append(picked)
	if again:
		calls.pop_front()
		trip.notes.append(s.TOWNS[sponsor(s)]+" lent a spare compartment for Stage road.")
	else: calls.clear()
	return picked

func award_road(s,trip: Dictionary):
	var town: int = trip.pair[1]
	var plans = s.council.plans
	var previous: int = plans.links
	var old_stage: int = plans.double_stage
	plans.read_waybills(s.charter)
	plans.read_pioneer(s)
	if plans.pioneer>=0 and not previous&(1<<(5-plans.pioneer)):
		trip.notes.append("Pioneer coach    •    "+s.council.NAMES[plans.pioneer]+" reunites the first two towns in spring. Build two works at either stop to take two groups there.")
		if plans.pioneer==3: trip.notes.append("Fence trade opened    •    Both locals bring iron and food during construction")
		if plans.pioneer==4: trip.notes.append("Band supper opened    •    Canyon Mail brings food during construction")
	if plans.links&1 and not previous&1 and ranch(s):
		trip.notes.append("Orchard Flyer    •    Any home can run it early with the schoolhouse and bandstand.")
	if plans.express_to==town and plans.links!=previous:
		express = plans.express_from
		trip.notes.append("Express stage    •    "+s.TOWNS[express]+" sends 2 "+s.council.GOODS[express]+" to the "+s.TOWNS[town]+" local during construction. Two works double the load.")
	if plans.loan_from==town and previous!=plans.links:
		trip.notes.append(plans.loan_note(s.council))
	if previous!=7 and plans.links==7:
		hub = plans.stage_hub
		trip.notes.append("Last road    •    "+s.TOWNS[hub]+" keeps the large stage. Its spring local carries three groups. Two can go on to either neighbour together.")
	earned_stage = old_stage!=plans.double_stage
	if earned_stage:
		trip.notes.append("Double stage    •    Three groups can ride either local. Two can take the stage between "+s.TOWNS[trip.pair[0]]+" and "+s.TOWNS[town]+" on spring outings.")
	if (earned_stage or plans.links!=previous) and plans.school_town()==town:
		s.funds += 6
		trip.notes.append("Freight school    •    "+s.TOWNS[town]+" paid $6 and reserved a winter shunt.")
	if plans.road_pin>=0 and express>=0:
		if plans.road_pin==6+town: trip.notes.append("Pinned route complete    •    Express stage to "+s.TOWNS[town])
		plans.road_pin = -1
	if plans.road_pin>=0 and (earned_stage or hub>=0):
		if plans.road_pin==(3+town if earned_stage else hub):
			trip.notes.append("Pinned route complete    •    "+("Double stage to " if earned_stage else "Large stage at ")+s.TOWNS[town])
		plans.road_pin = -1
	if plans.links!=previous:
		var line: int = s.council.orders.corridor(s.council,trip.pair[0],town)
		trip.notes.append("Roadside crew    •    We’ll cover the first winter stop on "+s.council.NAMES[line]+".")
	if plans.links!=previous and plans.host<0 and plans.partner in [-1,trip.pair[0],town]:
		earned_reload = true
		trip.notes.append("Spare bay    •    "+s.TOWNS[trip.pair[0]]+" and "+s.TOWNS[town]+" will reload each other’s first clock delivery.")

const Model = preload("res://model.gd")
var contract_town := -1
var markers: Node3D
var posts := {}
var stage_post: Node3D
var wagon: Node3D
var bounce: OmniLight3D
var hand: Model
var hand_arms := []
var hand_phase := 0.
var guest: Model
var sleeves := []
var phase := 0.
var lead := 0.

# Follow the curve between the pilot and the next flag. Passing either
# post changes the destination without jumping the camera to the next one.
func frame_approach(metres: float, delta: float):
	var ahead := 0.
	if calls:
		var gap: float = calls.front().at-metres
		ahead = minf(7.6,.54*gap+.85)*smoothstep(1.,4.,gap)*(1.-smoothstep(14.,21.,gap))
		if second_bay and gap<0.: ahead = .44*gap*smoothstep(0.,1.,-gap)
	lead = lerpf(lead,ahead,1.-exp(-5.*delta))
	if absf(lead)<.002: lead = 0.

# The stage passenger and luggage leave together. Animate only on approach.
func signal_train(metres: float, delta: float):
	if not guest or not guest.is_visible_in_tree(): return
	var gap: float = DISTANCES[1]-metres
	if gap>17.: return
	wave(delta,1.-smoothstep(12.,17.,gap))

func wave(delta: float, weight := 1.):
	phase += delta
	guest.wave_hand(sleeves[1],weight,phase)

func preview(active: bool):
	if active and not bounce:
		bounce = OmniLight3D.new()
		stage_post.add_child(bounce)
		bounce.position = Vector3(-1.2,1.65,1.)
		bounce.light_color = Color("ffe1b7")
		bounce.light_energy = 1.35
		bounce.omni_range = 2.5
	bounce.visible = active
	guest.wave_hand(sleeves[1],1. if active else 0.,phase)

func waiting_guest(luggage, i: int):
	guest = Model.new()
	luggage.add_child(guest)
	guest.position = Vector3(-.077,0,1.177)
	guest.rotation.y = -1.02
	if i==3:
		guest.rancher(Vector3.ZERO,sleeves)
	else:
		var coat: String = ["8a4924","913e36","40526a","456449","243d5c","bd7027","ae211e","415464","eee1cf"][i]
		guest.figure(Vector3.ZERO,coat,"f0c673","b5794b",1.06,i in [0,1,2,4,5,8],"291914",sleeves)
	guest.finish(true)

# The assistant stays at the goods landing when the stakes leave.
# The striped staff matches the survey crew's rod on the ridge.
func wagon_hand(post,rancher: bool):
	hand = Model.new()
	post.add_child(hand)
	hand.position = Vector3(-.045,.34,.478)
	hand.rotation.y = -2.09
	if rancher:
		hand.rancher(Vector3.ZERO,hand_arms)
		hand.finish(true)
		return
	hand.figure(Vector3.ZERO,"306465","be7833","a86945",1.06,false,"30241d",hand_arms,true)
	hand.tailor(Vector3.ZERO,1.06,"30241d",-1)
	for i in 4:
		hand.part(Vector3(0,.473+.052*i,.121),Vector3(.027,.026,.018),hand.BRASS,Vector3.ZERO,2)
	hand.part(Vector3(0,.435,0),Vector3(.312,.038,.255),"492919",Vector3.ZERO,1)
	hand.part(Vector3(0,.435,.13),Vector3(.056,.035,.014),hand.BRASS)
	for i in 12:
		hand.part(Vector3(-.205,.053+.106*i,.139),Vector3(.05,.106,.054),"fff1c7" if i%2 else "ad241c")
	hand.part(Vector3(-.205,1.29,.139),Vector3(.061,.036,.064),hand.BRASS)
	hand.finish(true)

func wave_survey(delta: float):
	hand_phase += delta
	hand.wave_hand(hand_arms[1],1.,hand_phase*.61)

func install(game,guided := false):
	markers = Node3D.new()
	game.add_child(markers)
	for call in calls:
		var frame: Transform3D = game.path.sample_baked_with_rotation(game.PARKED+call.at+1.9,true)
		var post := Model.new()
		markers.add_child(post)
		post.transform = frame.translated_local(Vector3(1.53,0,0))
		post.part(Vector3(0,.31,0),Vector3(.19,1.21,.19),"654630")
		post.part(Vector3(0,1.36,0),Vector3(.103,1.71,.103),"eed9ac")
		post.part(Vector3(0,2.24,0),Vector3(.153,.083,.153),post.BRASS)
		# Individual boards and runners share the existing box batch.
		var long_platform: bool = call.side==1 or guided
		var length := 2.115 if long_platform else 1.48
		var planks := 10 if long_platform else 7
		var gap := length/planks
		for i in planks:
			post.part(Vector3(0,.301,-1.28+gap*(i+.5)),Vector3(.75,.078,gap-.006),"a96b3a" if i%3 else "92552b")
		for side in [-1,1]:
			post.part(Vector3(.27*side,.22,-1.28+length*.5),Vector3(.11,.084,length-.047),"633d28")
		for z in [-1.13,.05]:
			post.part(Vector3(0,-.15,z),Vector3(.56,.66,.154),"422d21")
		if long_platform:
			post.part(Vector3(0,-.15,.68),Vector3(.56,.66,.154),"422d21")
		post.finish()
		var flag := Model.new()
		post.add_child(flag)
		flag.position = Vector3(-.083,2.08,0)
		flag.part(Vector3(0,0,-.41),Vector3(.06,.06,.86),"3f2817")
		if call.has("design"):
			var cloth := preload("res://fair_line.gd").new()
			flag.add_child(cloth)
			cloth.signal_flag(call.design)
		else:
			flag.part(Vector3(0,-.208,-.451),Vector3(.039,.391,.735),"e79124" if call.side==0 else "16777c")
			flag.part(Vector3(0,-.21,-.635),Vector3(.044,.394,.107),"fff1bd")
			# Both faces share the flag batch and lower with the fabric.
			if contract_town>=0 and call.get("town",-1)==contract_town:
				for i in 3:
					var width: float = [.236,.190,.094][i]
					flag.part(Vector3(0,-.21,-.386),Vector3(.05+.006*i,width,width),["45211c","ffdfa1","a9311e"][i],Vector3(PI/4,0,0))
		flag.finish()
		var delivery: bool = call.side==0 and not call.has("design")
		var luggage = preload("res://freight.gd").new() if delivery else Model.new()
		post.add_child(luggage)
		luggage.position = Vector3(0,.34,-.663)
		if delivery:
			# The flag stop uses the same leading truck as the depot ramp.
			wagon = post
			if guided: wagon_hand(post,call.index==3)
			luggage.packing = luggage.style_for(call.load)
			var cargo: Vector3 = Vector3.UP*(.28+luggage.DECK)
			luggage.load_parts(Vector3.UP*.28 if second_bay else cargo,call.load)
			if second_bay:
				var truck = preload("res://freight.gd").new()
				post.add_child(truck)
				truck.position = luggage.position
				truck.truck(cargo)
				truck.finish()
				luggage.position.y += luggage.DECK
			else: luggage.truck(cargo)
		elif call.side==0:
			luggage.part(Vector3(0,.244,0),Vector3(.59,.488,.872),"c8813e")
			for z in [-.34,.34]:
				luggage.part(Vector3(0,.244,z),Vector3(.61,.503,.084),"fac579")
			for side in [-1,1]:
				luggage.part(Vector3(side*.303,.244,0),Vector3(.03,.06,.78),"f2be73",Vector3(-.51,0,0))
		else:
			stage_post = post
			waiting_guest(luggage,call.index)
			for i in 2:
				var at := Vector3(0,.16+i*.32,0)
				luggage.part(at,Vector3(.472,.32,.764),"873324" if i else "19514f")
				for z in [-.25,.25]:
					luggage.part(at+Vector3(0,0,z),Vector3(.486,.334,.062),"e0ab60")
				luggage.part(at+Vector3(-.25,0,0),Vector3(.054,.049,.19),post.BRASS)
		luggage.finish()
		posts[call.side] = [flag,luggage]

func lower(side: int, loaded: bool):
	if side==0 and hand: hand.wave_hand(hand_arms[1],0.,hand_phase)
	var flag = posts[side][0]
	flag.create_tween().tween_property(flag,"rotation:x",-1.48,.46).set_trans(Tween.TRANS_SINE)
	if loaded: posts[side][1].hide()
	elif side==1: guest.wave_hand(sleeves[1],0.,phase)
