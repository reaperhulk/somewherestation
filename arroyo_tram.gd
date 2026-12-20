extends "res://model.gd"

# The district's cable tram has its own gauge and never shares No. 7's rails.
const FOCUS := Vector3(-11.52,2.16,-13.52)
const HERE := Vector3(-7.48,2.4,-13.52)
const THERE := Vector3(-15.56,2.4,-13.52)
const CREAM := "ffde98"
const TIE := "925230"
var progress := 0
var cart
var elapsed := -1.
var outgoing := 0
var parcel := -1
var riding := false
const LOOK := Vector3.UP*.39
var colors: Array[Color] = []
var freight: Array[Transform3D] = []
const WRAPS := ["204984","b16c31","3541a2","ce3827","458553","dca337"]
var bundles: Array[Transform3D] = []

func build(office):
	progress = office.dates.size()
	var paint := "235578" if office.dates[0]>0 else "9c3826"
	# Carry the brass bead around the lower tray. The ravine remains
	# open below the bents, down to the sandy floor of the little canyon.
	for edge in [[-2.11,.35,.4,"452620"],[-1.99,.048,.31,"ca864a"],[-1.92,.09,.12,"a66532"],[-1.5,.8,0.,"ac5735"],[-.99,.24,0.,"db8d55"]]:
		part(Vector3(-13,edge[0],-15),Vector3(10.+edge[2],edge[1],8.+edge[2]),edge[3])
	var cliffs := preload("res://mesas.gd").new()
	cliffs.mesh = cliffs.cast([[-15.52,-14.44,2.52,2.52,2.07,20],[-16.28,-17.33,1.55,1.42,4.29,16],
		[-13.93,-17.41,1.42,1.44,3.32,14],[-9.97,-17.14,1.76,1.77,2.84,16],[-17.,-12.1,1.,1.09,1.58,12]])
	add_child(cliffs)
	var brush := preload("res://flora.gd").new()
	brush.rng.seed = 1887
	for i in 88:
		var r := brush.rng.randf_range(.22,.77)
		brush.plant(Vector3(brush.rng.randf_range(-17.66,-8.18),-.89,brush.rng.randf_range(-18.6,-11.27)),r,r,[2,3,4,5][i%4])
	add_child(brush)
	brush.upload()
	# Landing on the far rim. Plank pilings reach through the caprock.
	part(Vector3(-15.56,2.15,-14.29),Vector3(3.12,.2,2.58),TIE,Vector3.ZERO,0,DECKING,15)
	for x in [-16.86,-14.22]:
		for z in [-15.3,-13.28]:
			part(Vector3(x,.64,z),Vector3(.17,2.95,.17),WOOD)
	for i in 2:
		# Move supplies to the side decks before raising the walls.
		var crate := Vector3(-16.48+i*.59,2.53,-14.79)
		if progress>=3: crate.x = -15.56+(2*i-1)*1.277
		part(crate,Vector3(.452,.56,.55),"bf7634",Vector3.ZERO,0,DECKING,5)
		for side in [-1,1]:
			part(crate+Vector3(.145*side,0,0),Vector3(.038,.57,.56),WOOD,Vector3.ZERO,5)
		part(crate+Vector3(0,.054,.282),Vector3(.202,.121,.013),CREAM,Vector3.ZERO,5)
	if progress>=2: bridge()
	if progress>=3:
		receiving_house(paint)
		for i in 42:
			part(Vector3(-16.2+i*.228,2.287,HERE.z),Vector3(.116,.074,.82),TIE,Vector3.ZERO,5)
		for side in [-1,1]:
			part(Vector3(-11.52,2.362,HERE.z+.221*side),Vector3(9.48,.076,.052),IRON)
			part(Vector3(-11.52,2.4,HERE.z+.221*side),Vector3(9.48,.014,.068),"b6a28e",Vector3.ZERO,5,2)
			part(Vector3(-11.52+side*4.698,2.492,HERE.z),Vector3(.13,.322,.73),paint)
		part(Vector3(-11.52,2.36,HERE.z),Vector3(9.48,.024,.024),"4a3a30")
	if progress==4: wagon(paint)
	finish()

func bridge():
	for side in [-1,1]:
		part(Vector3(-11,2.162,HERE.z+side*.24),Vector3(6.15,.176,.126),WOOD)
	for i in 5:
		var center := Vector3(-8.51-i*1.29,0,HERE.z)
		part(center+Vector3.UP*2.,Vector3(.2,.16,1.18),TIE)
		for side in [-1,1]:
			var foot := center+Vector3(0,-.9,side*.73)
			var head := center+Vector3(0,2.,side*.378)
			strut(head,foot,.131,WOOD)
			if i<4:
				strut(foot+Vector3(0,.26,-side*.1) if i%2 else head,
					Vector3.LEFT*1.29+(head if i%2 else foot+Vector3(0,.26,-side*.1)),.073,TIE)
		for y in [-.54,.58]:
			part(center+Vector3.UP*y,Vector3(.18,.108,1.56-y*.21),TIE)

func receiving_house(paint: String):
	var p := Vector3(-15.56,2.25,-14.99)
	part(p+Vector3.UP*.694,Vector3(1.96,1.39,1.11),"d99852",Vector3.ZERO,0,DECKING,15)
	for side in [-1,1]:
		part(p+Vector3(side*.976,.69,.56),Vector3(.108,1.39,.092),paint)
		part(p+Vector3(0,1.6,side*.45),Vector3(2.37,.086,1.06),ROOF,Vector3(side*.437,0,0))
		part(p+Vector3(0,1.37,side*.93),Vector3(2.41,.1,.077),CREAM)
		# Raised seams follow the pitch of the roof. The solid panels
		# underneath supply their shadow.
		for i in 11:
			part(p+Vector3((i-5)*.224,1.646,side*.47),Vector3(.022,.028,1.04),
				"b9653c",Vector3(side*.437,0,0),5,2)
		part(p+Vector3(.5+side*.329,.539,.596),Vector3(.049,1.078,.065),CREAM,Vector3.ZERO,5)
		for h in [.255,.73]:
			part(p+Vector3(.5+side*.21,h,.616),Vector3(.033,.345,.019),WOOD,Vector3.ZERO,5)
	for h in [.083,.426,.568,.9]:
		part(p+Vector3(.5,h,.616),Vector3(.45,.033,.019),WOOD,Vector3.ZERO,5)
	part(p+Vector3(.5,1.08,.599),Vector3(.74,.063,.068),CREAM,Vector3.ZERO,5)
	# Painted envelope above the door, matching the car's livery.
	part(p+Vector3(.5,.737,.619),Vector3(.293,.161,.023),CREAM,Vector3.ZERO,5)
	for side in [-1,1]:
		part(p+Vector3(.5+.071*side,.767,.633),Vector3(.16,.016,.012),paint,Vector3(0,0,side*.5),5)
	for i in 5:
		part(p+Vector3(0,1.416+i*.074,0),Vector3(1.96,.078,1.25-i*.304),paint)
	part(p+Vector3(0,1.84,0),Vector3(2.4,.079,.122),"723526")
	part(p+Vector3(.5,.521,.577),Vector3(.62,1.042,.063),paint)
	part(p+Vector3(.68,.49,.634),Vector3(.068,.068,.064),BRASS)
	var window := p+Vector3(-.25,.747,.59)
	part(window,Vector3(.938,.628,.066),"31262a")
	# Transom panes sit above the tallest parcel.
	for i in 4:
		part(window+Vector3((i-1.5)*.232,.211,.035),Vector3(.213,.151,.014),"ac7040",Vector3.ZERO,5)
	part(window+Vector3(0,.119,.047),Vector3(.95,.032,.046),CREAM,Vector3.ZERO,5)
	for side in [-1,1]:
		part(window+Vector3(.49*side,0,.04),Vector3(.048,.701,.07),CREAM)
		part(window+Vector3(0,.327*side,.04),Vector3(1.031,.043,.07),CREAM)
	part(window+Vector3(0,-.296,.283),Vector3(1.08,.06,.53),paint)
	# Iron supports below the mail shelf.
	for side in [-1,1]:
		var edge := window+Vector3(.417*side,-.34,0)
		strut(edge+Vector3.DOWN*.274,edge+Vector3.BACK*.49,.045,IRON)

func wagon(paint: String):
	cart = preload("res://model.gd").new()
	add_child(cart)
	cart.position = HERE
	cart.part(Vector3(0,.243,0),Vector3(.972,.119,.592),WOOD)
	for side in [-1,1]:
		for axle in [-.321,.321]:
			var hub := Vector3(axle,.119,.221*side)
			cart.part(hub,Vector3(.232,.085,.232),IRON,Vector3(PI/2,0,0),1)
			cart.part(hub,Vector3(.097,.127,.097),BRASS,Vector3(PI/2,0,0),1)
		cart.part(Vector3(.458*side,.478,0),Vector3(.05,.385,.61),paint)
		cart.part(Vector3(0,.403,side*.285),Vector3(.892,.212,.048),paint)
		cart.part(Vector3(0,.522,side*.285),Vector3(.892,.032,.06),CREAM)
		cart.part(Vector3(0,.401,side*.316),Vector3(.25,.128,.021),CREAM)
		for end in [-1,1]:
			cart.part(Vector3(.059*end,.424,side*.329),Vector3(.142,.014,.01),WOOD,Vector3(0,0,end*.45))
	# Unload the bundles at the far rim by hiding the tail of the box batch.
	outgoing = cart.groups[0].size()
	for i in 3:
		cart.part(Vector3(-.18,.348+.099*i,0),Vector3(.396,.09,.397),CREAM,Vector3(0,.09*i,0))
	cart.part(Vector3(-.18,.509,0),Vector3(.047,.333,.45),paint)
	cart.part(Vector3(.217,.5225,0),Vector3(.346,.439,.426),"bf773a")
	cart.part(Vector3(.217,.5345,0),Vector3(.069,.463,.44),CREAM)
	for i in range(outgoing,cart.groups[0].size()):
		bundles.append(cart.groups[0][i][0])
		colors.append(cart.groups[0][i][1])
	cart.finish(true)
	freight.assign(bundles)

# Lift above the side rail, cross it, then slide left behind the taller
# end boards. Reverse the same path when collecting a reply.
static func handoff(amount: float) -> Vector3:
	var across := smoothstep(.21,.59,amount)
	var along := smoothstep(.565,.82,amount)
	var height := .27*(smoothstep(0.,.21,amount)-smoothstep(.8,1.,amount))
	return Vector3(-.25*along,height+.028*across,-.567*across)

func unload(amount: float):
	var offset := handoff(amount)
	for i in freight.size():
		cart.batches[0].set_instance_transform(outgoing+i,freight[i].translated(offset))

# Six pieces at the end of the box batch serve both directions. Reuse
# them for a tied print run, a folded quilt or two wrapped honeycombs.
func pack(i: int, center: Vector3, size: Vector3, color: String):
	freight[i] = Transform3D(Basis.IDENTITY.scaled(size),center)
	cart.batches[0].set_instance_color(outgoing+i,linear_paint(color))

func reply():
	var cloth: String = WRAPS[parcel]
	match parcel/2:
		0:
			for i in 5:
				pack(i,Vector3(0,.346+.084*i,0),Vector3(.64,.084,.4),CREAM if i%2 else cloth)
			pack(5,Vector3(0,.523,0),Vector3(.058,.44,.421),"d19148")
		1:
			for i in 6:
				pack(i,Vector3(.018 if i%2 else -.018,.346+.086*i,0),
					Vector3(.703,.086,.456),cloth if i%3!=1 else "fff4c3")
		2:
			for i in 2:
				var at := Vector3(-.19+.38*i,.496,0)
				pack(3*i,at,Vector3(.335,.385,.39),cloth)
				pack(3*i+1,at+Vector3.UP*.204,Vector3(.355,.057,.41),"ed9a28")
				pack(3*i+2,at+Vector3.UP*.0415,Vector3(.055,.469,.425),CREAM)

func send(item := -1):
	if not cart: return
	parcel = item
	riding = item>=0
	cart.position = HERE
	freight.assign(bundles)
	for i in colors.size(): cart.batches[0].set_instance_color(outgoing+i,colors[i])
	if parcel>=0:
		var wrap: String = WRAPS[parcel]
		var height: float = [.377,.514,.455][parcel/2]
		var box := Vector3(.217,.303+height*.5,0)
		pack(3,Vector3(-.18,.509,0),Vector3(.047,.333,.45),wrap)
		pack(4,box,Vector3(.346,height,.426),wrap)
		pack(5,box+Vector3.UP*.011,Vector3(.069,height+.022,.44),CREAM)
	unload(0.)
	cart.batches[0].visible_instance_count = -1
	elapsed = 0.

func follow_parcel(game, delta: float):
	if elapsed<0.: return
	# Let players orbit and zoom. A pan, another view or a departure
	# releases the camera without interrupting the delivery.
	if riding and (game.moving or game.follow or game.focus!=cart.position+LOOK):
		riding = false
	advance(delta)
	if riding: game.focus = cart.position+LOOK
	if elapsed<0.: riding = false

func advance(delta: float):
	if elapsed<0.: return
	var before := elapsed
	elapsed += delta
	var back := 9. if parcel<0 else 9.8
	cart.position = HERE.lerp(THERE,smoothstep(.6,7.,elapsed)-smoothstep(back,15.4,elapsed))
	if parcel>=0:
		if before<8.4 and elapsed>=8.4: reply()
		if elapsed>=7. and before<back:
			unload(clampf((elapsed-7.)/1.25,0.,1.) if elapsed<8.4 else 1.-clampf((elapsed-8.5)/1.25,0.,1.))
	elif elapsed>=7. and before<8.8:
		if elapsed>=8.8:
			cart.batches[0].visible_instance_count = outgoing
			unload(0.)
		else: unload(clampf((elapsed-7.)/1.32,0.,1.))
	if elapsed>=16.:
		cart.batches[0].visible_instance_count = -1
		elapsed = -1.
