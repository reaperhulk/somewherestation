extends RefCounted

# At the goods landing a wagon can supply the booked passengers.
# At the stage road the waiting party can join the booked freight.
# Either transfer uses the single spare compartment on the local.
const PLACES := ["Wagon landing","Stage road"]
const DISTANCES := [24.,43.]
var calls := []
var picked := ""

static func offers(s, pair: Array) -> Array:
	var result := []
	if s.celebrated or pair[0]==pair[1]: return result
	for side in 2:
		var town: int = pair[side]
		if town<0 or s.stamps[town]>=3 or s.charter.held[town]!=0: continue
		var stage: int = s.stamps[town]
		var load_name: String = s.CARGO[town][stage] if side==0 else s.PEOPLE[town][stage]
		result.append({"side":side,"town":town,"index":town*3+stage,"load":load_name,"at":DISTANCES[side]})
	return result

func collect(s) -> String:
	if calls.is_empty(): return ""
	var call: Dictionary = calls.front()
	var town: int = call.town
	var i: int = call.index
	var trip: Dictionary = s.register.entries[0]
	if trip.train!="local" or trip.day!=s.day-1 or trip.pair[call.side]!=town: return ""
	if s.charter.held[town]!=(1<<call.side) or s.stamps[town]!=i%3: return ""
	# Both halves arrived on this train. Record the actual service date,
	# even though dispatch already advanced the desk to tomorrow.
	trip.notes.erase(s.TOWNS[town]+"    •    "+s.charter.story(s,town))
	if call.side==1:
		s.seats.days[i] = trip.day
		s.charter.stage_guests |= 1<<i
	s.charter.early_freight[i] = 0
	s.charter.dates[i] = trip.day
	s.charter.held[town] = 0
	s.stamps[town] += 1
	if markers: lower(call.side,true)
	if calls.size()>1 and markers: lower(calls.back().side,false)
	picked = s.TOWNS[town]+"    •    "+s.LETTERS[town][i%3]
	s.last_report = picked
	trip.notes.append(PLACES[call.side]+"    •    "+call.load+" for "+s.TOWNS[town])
	trip.notes.append(picked)
	calls.clear()
	return picked

const Model = preload("res://model.gd")
var markers: Node3D
var posts := {}

func install(game):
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
		post.part(Vector3(0,.26,-.54),Vector3(.75,.16,1.48),"855532")
		for z in [-1.13,.05]:
			post.part(Vector3(0,.01,z),Vector3(.56,.47,.154),"422d21")
		post.finish()
		var flag := Model.new()
		post.add_child(flag)
		flag.position = Vector3(-.083,2.08,0)
		flag.part(Vector3(0,0,-.41),Vector3(.06,.06,.86),"3f2817")
		flag.part(Vector3(0,-.208,-.451),Vector3(.039,.391,.735),"e79124" if call.side==0 else "16777c")
		flag.part(Vector3(0,-.21,-.635),Vector3(.044,.394,.107),"fff1bd")
		flag.finish()
		var luggage := Model.new()
		post.add_child(luggage)
		luggage.position = Vector3(0,.34,-.663)
		if call.side==0:
			luggage.part(Vector3(0,.244,0),Vector3(.59,.488,.872),"c8813e")
			for z in [-.34,.34]:
				luggage.part(Vector3(0,.244,z),Vector3(.61,.503,.084),"fac579")
			for side in [-1,1]:
				luggage.part(Vector3(side*.303,.244,0),Vector3(.03,.06,.78),"f2be73",Vector3(-.51,0,0))
		else:
			for i in 2:
				var at := Vector3(0,.16+i*.32,0)
				luggage.part(at,Vector3(.472,.32,.764),"873324" if i else "19514f")
				for z in [-.25,.25]:
					luggage.part(at+Vector3(0,0,z),Vector3(.486,.334,.062),"e0ab60")
				luggage.part(at+Vector3(-.25,0,0),Vector3(.054,.049,.19),post.BRASS)
		luggage.finish()
		posts[call.side] = [flag,luggage]

func lower(side: int, loaded: bool):
	var flag = posts[side][0]
	flag.create_tween().tween_property(flag,"rotation:x",-1.48,.46).set_trans(Tween.TRANS_SINE)
	if loaded: posts[side][1].hide()
