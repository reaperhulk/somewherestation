extends "res://model.gd"

const SITE := [Vector3(-16.58,0,2.96),Vector3(27.32,.06,8.92),Vector3(-2.73,2.25,-13.29)]
const ANGLE := [0.,PI,0.]
const SIZE := [.70,1.,.92]
const COLOR := ["9f3923","20594d","294775"]
const TRIM := "ffda94"
const PIVOT := Vector3(0,.777,.606)
var city := -1
var gilded := false
var clock := 0.
var handle := []
var flow := -1
var rings := []

# The same silhouette appears on the road. The distant copy goes
# straight into the two scenery batches already used by the landing.
static func carve(m,base: Vector3,k: float,town: int,gold: bool,detail: bool):
	var paint: String = COLOR[town]
	var cap: String = BRASS if gold else "644239"
	var offset: int = m.groups[0].size()
	var drum: int = m.groups[1].size()
	m.part(Vector3(0,.005,.206),Vector3(1.32,.201,1.64),"b05d37",Vector3.ZERO,0,BRICK)
	m.part(Vector3(0,.125,.206),Vector3(1.34,.059,1.65),"ad7346",Vector3.ZERO,0,DECKING,11)
	for side in [-1,1]:
		for z in [-.34,.34]:
			m.part(Vector3(side*.34,.493,z),Vector3(.101,.697,.107),"6b3621")
			m.part(Vector3(side*.34,.201,z),Vector3(.127,.098,.127),IRON)
		m.part(Vector3(side*.399,.497,0),Vector3(.048,.903,.067),WOOD,Vector3(side*.802,0,0))
		m.part(Vector3(side*.34,.845,0),Vector3(.13,.117,1.05),paint)
	m.part(Vector3(0,.923,0),Vector3(1.06,.061,1.067),"ae6338",Vector3.ZERO,0,DECKING,9)
	m.part(Vector3(0,1.321,0),Vector3(.965,.748,.965),"cb8446",Vector3.ZERO,1,1,33)
	for y in [.976,1.658]:
		m.part(Vector3(0,y,0),Vector3(.989,.042,.989),IRON,Vector3.ZERO,1)
	m.part(Vector3(0,1.714,0),Vector3(1.2,.091,1.2),paint,Vector3.ZERO,1)
	m.part(Vector3(0,1.764,0),Vector3(1.188,.022,1.188),TRIM,Vector3.ZERO,1)
	m.part(Vector3(0,1.941,0),Vector3(1.21,.345,1.21),paint,Vector3.ZERO,1,9)
	m.part(Vector3(0,2.122,0),Vector3(.154,.105,.154),cap,Vector3.ZERO,1)
	m.part(Vector3(0,2.207,0),Vector3(.065,.106,.065),cap,Vector3.ZERO,1)
	m.part(Vector3(0,1.316,.482),Vector3(.714,.275,.069),paint)
	for sign in [-1,1]:
		m.part(Vector3(0,1.316+sign*.125,.52),Vector3(.71,.014,.016),TRIM)
		m.part(Vector3(.257*sign,1.316,.52),Vector3(.105,.015,.016),TRIM)
		m.part(Vector3(.144*sign,1.316,.526),Vector3(.042,.042,.018),BRASS,Vector3(0,0,PI/4))
	m.part(Vector3(0,1.316,.529),Vector3(.152,.152,.021),cap,Vector3(0,0,PI/4))
	for i in 3+town:
		m.part(Vector3(0,1.316,.544),Vector3(.017,.129,.01),TRIM,Vector3(0,0,PI*i/(3+town)))
	if not detail: m.part(PIVOT,Vector3(.194,.032,.034),paint)
	# Trough with an enamel liner and a brass outlet.
	m.part(Vector3(0,.299,.731),Vector3(.963,.296,.484),WOOD,Vector3.ZERO,0,DECKING,10)
	m.part(Vector3(0,.456,.731),Vector3(.904,.021,.412),"328e91",Vector3.ZERO,0,2)
	for d in [-1,1]:
		m.part(Vector3(0,.45,.731+d*.228),Vector3(.992,.072,.045),"d69b57")
		m.part(Vector3(.47*d,.45,.731),Vector3(.045,.072,.49),"d69b57")
		m.part(Vector3(.352*d,.308,.731),Vector3(.042,.287,.495),IRON)
	m.part(Vector3(0,.796,.394),Vector3(.084,.257,.084),BRASS,Vector3.ZERO,1)
	m.part(Vector3(0,.672,.537),Vector3(.083,.376,.083),BRASS,Vector3(PI/2,0,0),1)
	m.part(Vector3(0,.648,.72),Vector3(.091,.105,.091),BRASS,Vector3.ZERO,1)
	m.part(Vector3(0,.709,.606),Vector3(.053,.128,.053),IRON,Vector3.ZERO,1)
	if detail:
		for d in [-1,1]:
			m.part(Vector3(.534,.927,.111*d),Vector3(.042,1.56,.044),"77442d")
		for n in 10:
			m.part(Vector3(.548,.223+.149*n,0),Vector3(.043,.034,.264),"d6a263")
		for n in 7:
			m.part(Vector3(-.338+.11*n,.469,.74+.134*sin(n*4.)),Vector3(.063,.004,.014),"88d2bf",Vector3(0,.26*sin(n),0),0,2)
	if base!=Vector3.ZERO or k!=1.:
		var mount := Transform3D(Basis.from_scale(Vector3.ONE*k),base)
		for shape in 2:
			for n in range(offset if shape==0 else drum,m.groups[shape].size()):
				m.groups[shape][n][0] = mount*m.groups[shape][n][0]

func build(site: int,gold: bool):
	city = site
	gilded = gold
	position = SITE[site]
	rotation.y = ANGLE[site]
	scale = Vector3.ONE*SIZE[site]
	carve(self,Vector3.ZERO,1.,site,gold,true)
	for i in 8:
		var angle := TAU*i/8
		part(PIVOT+Vector3(.096,0,0).rotated(Vector3.UP,angle),Vector3(.022,.019,.084),"ac291c",Vector3(0,angle,0))
		handle.append([groups[0].size()-1,groups[0].back()[0]])
	for i in 2:
		part(PIVOT,Vector3(.2,.018,.017),BRASS,Vector3(0,i*PI/2,0))
		handle.append([groups[0].size()-1,groups[0].back()[0]])
	flow = groups[1].size()
	part(Vector3(0,.58,.72),Vector3.ONE*.001,"81e4dc",Vector3.ZERO,1,2)
	for i in 10:
		rings.append(groups[0].size())
		part(Vector3(0,.44,.72),Vector3.ONE*.001,"cefff1",Vector3.ZERO,0,2)
	finish(true)
	for b in get_children(): b.visibility_range_end = 29.

func centre() -> Vector3:
	return to_global(Vector3(0,1.14,.19))

func turn(g):
	if clock>0.: return
	clock = 3.
	g.play_effect(preload("res://audio/water.wav"))

func advance(delta: float):
	if clock<=0.: return
	clock = maxf(clock-delta,0.)
	var t := 3.-clock
	var amount := smoothstep(0.,.32,t)*smoothstep(0.,.32,clock)
	var turn_basis := Basis(Vector3.UP,amount*2.34)
	var pose := Transform3D(turn_basis,PIVOT-turn_basis*PIVOT)
	for piece in handle: batches[0].set_instance_transform(piece[0],pose*piece[1])
	var h := .147*amount
	var w := (.042+.006*sin(27.*t))*amount
	batches[1].set_instance_transform(flow,Transform3D(Basis.from_scale(Vector3(w,h,w)+Vector3.ONE*.001),Vector3(0,.606-h*.5,.72)))
	var r := .135*fposmod(t*2.,1.)
	for i in rings.size():
		var angle := TAU*i/rings.size()
		var spin := Basis(Vector3.UP,angle)
		var dim := Vector3(.012,.005,.57*r)*amount+Vector3.ONE*.001
		batches[0].set_instance_transform(rings[i],Transform3D(spin.scaled_local(dim),Vector3(0,.471,.72)+spin.x*r))
