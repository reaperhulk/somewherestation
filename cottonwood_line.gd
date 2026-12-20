extends "res://branch.gd"

var landing_light := OmniLight3D.new()
var harvest := false
var arrangement := 0
var ties: MultiMesh
const START := 172
const END := 267
const STOP := Vector3(23.7,0.,5.5)

const SENDERS := ["Tomás","Mrs. Reed","Inés"]
const PROJECTS := ["Corral","Schoolhouse","Orchard"]
const NOTES := [
	["“Will you bring us out with the fence posts? Ben says he can mind the calves by himself. He started with five and came home with six.”",
	"“Please send the posts. We’ve stretched a string around the meadow, but only Ben remembers to use the gate.”",
	"“Save us seats for Cottonwood. Ben counted the posts twice. He wants to know which one the meadowlark picked.”"],
	["“The children have drawn a railway in chalk from the depot to the school. Bring the class and the desks and we’ll put a real train on it.”",
	"“Send the desks, please. We’ve been doing sums on the glass. Every time it rains we have to start again.”",
	"“Nine desks, nine pencils. Now I need nine children. Please put them in the coach where they can see the creek.”"],
	["“Bring us and the young apple trees on the school train. Each child has promised a pail of water. One has promised a pie.”",
	"“We’ve dug the holes. Send the saplings before the children fill them with tadpoles.”",
	"“Please send the crew out to the creek. The roots are still wrapped, but the children have already named every tree.”"]
]

# The local builds the school. Its new rail line carries the orchard crew.
static func invitation(s) -> Dictionary:
	var stage: int = s.stamps[1]
	if stage>=3 or s.album.selected>=0 or s.district.pledge>=0: return {}
	var held: int = s.charter.held[1]
	var key: int = s.charter.route(s,1)
	if s.reminder()>=0 and not (s.done&3):
		key = s.reminder()
	elif held==s.charter.EMPTY:
		# Either half can travel first if the other car is already spoken for.
		if s.manifest[0]>=0: key = s.manifest[0]*3+1
		if s.manifest[1]>=0: key = key/3*3+s.manifest[1]
	var p := key/3
	var f := key%3
	if s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]: return {}
	var next: int = s.charter.after(s,1,p,f)
	if next==held: return {}
	var tasks := []
	if next==s.charter.COMPLETE:
		tasks.append(["Finish the corral","Open the east line","Plant the orchard"][stage])
	elif next==s.charter.PEOPLE: tasks.append("Next load    /    "+s.CARGO[1][stage])
	else: tasks.append("Next coach    /    "+s.PEOPLE[1][stage])
	for town in s.charter.awards(s,p,f):
		if town!=s.TOWNS[1]: tasks.append(town+" stamp")
	return {"key":key,"train":"east" if stage==2 else "local","items":tasks,"change":false,
		"sender":SENDERS[stage],"note":NOTES[stage][held]}

static func eligible(s) -> bool:
	return s.stamps[1]>=2 and s.done==7 and s.album.selected<0 and 1 in s.manifest

func start(game):
	active = true
	var pair: Array = game.service.manifest
	car = 3 if pair[1]==1 else 2
	arrangement = 2 if pair==[1,1] else car-2
	stop = route.get_closest_offset(STOP)+game.CAR_OFFSETS[car]-game.PARKED
	arrival = stop/route.get_baked_length()*(duration-DWELL)

func alignment(oval: Curve3D):
	for i in START: route.add_point(oval.get_point_position(i))
	var p := oval.get_point_position(START)
	var tangent := oval.get_point_position(START+1)-oval.get_point_position(START-1)
	var q := p+tangent.normalized()*2.35
	var pass_end := Vector3(15,0,-7.55)
	for i in 51:
		section.add_point(p.bezier_interpolate(q,Vector3(10,0,-7.55),pass_end,i/50.))
	for i in range(1,66):
		var x := 15.+13.*i/65.
		section.add_point(Vector3(x,0,-5.5-2.05*(1.-smoothstep(15.,26.,x))))
	for i in range(1,81):
		var a := PI*i/80.
		section.add_point(Vector3(28.+5.5*sin(a),0,-5.5*cos(a)))
	var end := oval.get_point_position(END)
	var back := oval.get_point_position(END-1)-oval.get_point_position(END+1)
	var r := end+back.normalized()*3.7
	for i in range(89,-1,-1):
		section.add_point(end.bezier_interpolate(r,Vector3(16,0,5.5),Vector3(28,0,5.5),i/90.))
	for i in section.point_count: route.add_point(section.get_point_position(i))
	for i in range(END+1,oval.point_count): route.add_point(oval.get_point_position(i))
	departure = oval.get_closest_offset(p)
	extra = route.get_baked_length()-oval.get_baked_length()
	duration = DWELL+14.*route.get_baked_length()/oval.get_baked_length()

func build(game):
	alignment(game.path)
	game.tunnel.cut(true)
	game.scenery.mesas.open_passes(true,game.bend_stop!=null)
	add_child(rail)
	var m := Model.new()
	add_child(m)
	lay(game,m,game.cottonwood)
	platform(m)
	dock_x = STOP.x
	landing(m)
	m.finish(true)
	deck = m.batches[0].mesh.material
	ties = m.batches[5]

# The passenger door and freight runners both open on the school side.
# Keep the landing clear between the brass edge and the town steps.
func landing(m):
	var p := STOP+Vector3(-1.,0.,-1.87)
	landing_light.position = p+Vector3(.63,2.86,-1.02)
	landing_light.light_color = Color("ffdfaf")
	landing_light.omni_range = 5.
	landing_light.light_energy = 2.65
	landing_light.hide()
	add_child(landing_light)
	# The 62-board finish receives the carts’ contact shadows.
	m.part(p+Vector3.UP*.17,Vector3(6.18,.34,1.52),"ba7944",Vector3.ZERO,0,m.DECKING,62)
	m.part(p+Vector3(0,.271,.755),Vector3(6.2,.135,.072),m.WOOD)
	m.part(p+Vector3(0,.343,.722),Vector3(6.17,.009,.068),"e6b369",Vector3.ZERO,5)
	for i in 2:
		m.part(p+Vector3(0,.112-.056*i,-.904-i*.281),Vector3(2.83,.224-.112*i,.29),"995936",Vector3.ZERO,0,m.DECKING,21)
	for side in [-1,1]:
		var end := p+Vector3(side*2.73,.34,-.43)
		m.part(end+Vector3.UP*.28,Vector3(.55,.56,.54),"804830",Vector3.ZERO,0,m.DECKING,5)
		for dy in [.063,.503]:
			m.part(end+Vector3.UP*dy,Vector3(.581,.075,.562),"d1975a",Vector3.ZERO,5)
		m.part(end+Vector3(0,.28,.286),Vector3(.33,.154,.019),"edd5a0",Vector3.ZERO,5)
		m.part(end+Vector3(0,.287,-.28),Vector3(.33,.154,.019),"edd5a0",Vector3.ZERO,5)

func platform(m):
	var base := STOP+Vector3.BACK*1.53
	m.part(base+Vector3.UP*.21,Vector3(6.52,.42,1.39),"ad7646",Vector3.ZERO,0,m.DECKING,48)
	m.part(base+Vector3(0,.33,-.691),Vector3(6.54,.138,.064),"e3ad67")
	for side in [-1,1]:
		for i in 2:
			m.part(base+Vector3(side*(3.4+i*.29),.14-i*.07,0),Vector3(.31,.28-i*.14,1.18),"895530")
		m.part(base+Vector3(side*2.53,1.19,.53),Vector3(.112,1.62,.112),m.GREEN)
		m.part(base+Vector3(side*2.53,1.99,.53),Vector3(.19,.092,.19),m.BRASS)
		m.part(base+Vector3(side*2.53,2.17,.53),Vector3(.14,.26,.14),"ffdd91")
		m.part(base+Vector3(side*2.53,2.325,.53),Vector3(.204,.067,.204),m.GREEN)
		for x in [-.4,.4]:
			m.part(base+Vector3(1.66*side+x,.586,.255),Vector3(.084,.413,.29),m.GREEN)
		m.part(base+Vector3(1.66*side,.753,.255),Vector3(1.14,.069,.34),"a25530")
		m.part(base+Vector3(1.66*side,.96,.415),Vector3(1.14,.341,.065),"a25530")
	m.figure(base+Vector3(.57,.42,-.14),"305467","dca552","b16e48",.98,false,"30252a")
	m.figure(base+Vector3(-.36,.42,.18),"9d3428","f6dfb4","c48053",.86,true,"352422")
