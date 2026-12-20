extends "res://model.gd"

func build(office):
	position = office.FOCUS-Vector3.UP*.9
	street_details = true
	var blue: bool = office.dates[0]>0
	var trim := "235578" if blue else "9c3826"
	var ivory := "ffdfa0"
	var jobs: Array = office.counts()
	# Painted counter, tongue-and-groove back, and striped canvas hood.
	part(Vector3(0,.072,0),Vector3(1.72,.14,1.13),"754027",Vector3.ZERO,0,DECKING,10)
	part(Vector3(0,1.,-.452),Vector3(1.54,1.72,.072),trim)
	part(Vector3(0,.482,.33),Vector3(1.48,.685,.18),trim)
	part(Vector3(0,.842,.33),Vector3(1.68,.072,.386),"d79a54")
	for side in [-1,1]:
		part(Vector3(0,.485+side*.264,.427),Vector3(1.47,.042,.034),ivory)
		part(Vector3(.746*side,.95,.33),Vector3(.09,1.65,.09),"64321e")
		part(Vector3(.746*side,1.49,.33),Vector3(.124,.067,.124),ivory)
	for j in 13:
		var x := (j-6)*.14
		var color := trim if j%2==0 else ivory
		part(Vector3(x,1.862,0),Vector3(.14,.053,1.29),color,Vector3(.115,0,0))
		part(Vector3(x,1.727,.63),Vector3(.141,.16,.044),color)
	# A folded envelope and a wax button on the front.
	part(Vector3(0,.49,.437),Vector3(.58,.323,.029),ivory)
	for side in [-1,1]:
		part(Vector3(.135*side,.568,.458),Vector3(.304,.019,.009),WOOD,Vector3(0,0,side*.47))
	part(Vector3(0,.492,.469),Vector3(.095,.023,.095),"ae3024",Vector3(PI/2,0,0),1)
	if jobs[0]:
		var sleeves := []
		figure(Vector3(-.237,.14,-.065),"327568","fff0bc","bf7749",1.29,true,"461e18",sleeves)
		for i in 3:
			part(Vector3(-.51,.895+i*.033,.36),Vector3(.247,.03,.154),ivory,Vector3(0,.13*i,0))
		if office.dates.size()==4:
			score(office,office.order())
			fit_stamp(sleeves[0])
	if jobs[0]==2:
		figure(Vector3(.462,0,.914),"934228","edba6c","d69b71",1.,false,"421f18")
		part(Vector3(.462,.555,1.062),Vector3(.278,.171,.037),ivory,Vector3(.16,0,0))
	if jobs[1]:
		part(Vector3(0,1.204,-.398),Vector3(1.38,.76,.08),"361916")
		for i in 6: part(Vector3((i-2.5)*.28,1.21,-.3),Vector3(.031,.78,.16),"d09250")
		for i in 4: part(Vector3(0,.844+i*.244,-.30),Vector3(1.43,.03,.16),"ce8340")
		for i in [0,2,3,4,6,9,10,12,13]:
			part(Vector3((i%5-2)*.28,.931+.244*(i/5),-.287),Vector3(.196,.114,.092),ivory,Vector3(0,0,.12))
	if jobs[1]==2:
		for spec in [[.905,.287,.048],[1.01,.069,.21],[1.122,.372,.042]]:
			part(Vector3(.413,spec[0],.33),Vector3(spec[1],spec[2],spec[1]),BRASS,Vector3.ZERO,1)
		part(Vector3(.413,1.237,.33),Vector3(.259,.19,.19),"bf7542")
		part(Vector3(.413,1.237,.33),Vector3(.03,.2,.203),ivory)
	finish(not hits.is_empty())

const SHOULDER := Vector3(-.424,.971,-.065)
const GRIP := Vector3(-.51,1.099,.36)
var track_path := ""
var hits := []
var moving_parts := []
var angle := 0.

func fit_stamp(sleeve: Array):
	var arm := GRIP-SHOULDER
	var pose := Transform3D(Basis(Quaternion(Vector3.UP,arm.normalized())).scaled_local(Vector3(.13,arm.length(),.13)),SHOULDER+arm*.5)
	groups[1][sleeve[0]][0] = pose
	groups[2][sleeve[2]][0].origin = GRIP
	moving_parts.append([1,sleeve[0],pose])
	moving_parts.append([2,sleeve[2],groups[2][sleeve[2]][0]])
	var first: int = groups[1].size()
	# The top envelope reaches .976. The rubber foot rests flush on it.
	part(Vector3(-.51,.992,.36),Vector3(.154,.032,.154),IRON,Vector3.ZERO,1)
	part(Vector3(-.51,1.022,.36),Vector3(.154,.028,.154),BRASS,Vector3.ZERO,1)
	part(Vector3(-.51,1.1,.36),Vector3(.061,.136,.061),"562d1a",Vector3.ZERO,1)
	part(Vector3(-.51,1.172,.36),Vector3(.114,.047,.114),"982e1b",Vector3.ZERO,1)
	for i in range(first,groups[1].size()):
		moving_parts.append([1,i,groups[1][i][0]])

func score(office, arrangement: String):
	track_path = office.recording(arrangement)
	hits = preload("res://post_cues.gd").STAMPS[arrangement]

func sync_stamp(game):
	var player = game.porch_music
	if not player.playing or player.stream.resource_path!=track_path or game.camera.position.distance_squared_to(position)>144.:
		if angle: swing(0.)
		return
	stamp_at(player.get_playback_position()+AudioServer.get_time_since_last_mix()-game.band_latency)

func stamp_at(seconds: float):
	var i := hits.bsearch(seconds)
	# Raise, strike, then hold on the paper before the next beat.
	var lead: float = hits[i]-seconds if i<hits.size() else 0.
	swing(-.49*smoothstep(0.,.075,lead)*(1.-smoothstep(.075,.31,lead)))

func swing(radians: float):
	if angle==radians: return
	angle = radians
	var motion := Transform3D(Basis(Vector3.RIGHT,angle),SHOULDER)
	motion.origin -= motion.basis*SHOULDER
	for piece in moving_parts:
		batches[piece[0]].set_instance_transform(piece[1],motion*piece[2])
