extends "res://model.gd"

# Branch coordinates, independent of the copy of the town seal on Main Street.
const SITES := [Vector3(-18.56,0,2.4),Vector3(23.7,0,9.08),Vector3(0,2.25,-15)]
const IVORY := "ffdc98"
const LACQUER := "972b22"
const PINE := "20544d"
const SLATE := "354046"
var chimes
var concert_line := -1
var level := 0
var seals := 0
var founder := -1
# -2 before delivery, -1 for a local workshop, otherwise the signing town.
var winter_crew := -2
var tray
var baked := -1

func serve(gifts: int):
	if gifts==baked: return
	baked = gifts
	if tray: tray.free()
	tray = preload("res://breakfast_tray.gd").new()
	tray.build(gifts)
	add_child(tray)

var bay_owner := -1
var vane
var team
const TRIM := ["a32e1c","126453","294776","653824"]
var signs := []
var pickup := -1
var placard := AABB()
var placard_start := -1
var carving_start := -1
var branch := -1
const Sign = preload("res://loading_sill.gd")
const CUTS := 24
const PAIR_SPACE := 2*CUTS+12
var arrivals := []
var route_buyer := -1
const Carving = preload("res://evening_carving.gd")
var crest := AABB()
var evening := -1
var gilt := false
var pair_sign := AABB()
var backing := []

# The cupola shares the round hardware batch with its swinging bell.
const PIVOT := Vector3(0,3.57,0)
const DURATION := 2.4
var bell_parts := []
var first_bell := -1
var swing := 0.

func ring():
	if bell_parts: swing = DURATION

func advance_bell(delta: float):
	if swing<=0.: return
	swing = maxf(0.,swing-delta)
	var t := DURATION-swing
	var wave := sin(t*TAU/.8)*.405*exp(-t*.76)*smoothstep(0.,.42,swing)
	var tilt := Basis(Vector3.BACK,wave)
	var motion := Transform3D(tilt,PIVOT-tilt*PIVOT)
	for i in bell_parts.size():
		batches[1].set_instance_transform(first_bell+i,motion*bell_parts[i])

func hit_sign(camera: Camera3D,pixel: Vector2) -> bool:
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	if ray.z>=0.: return false
	if pickup>=0 and placard.intersects_ray(origin,ray)!=null: return true
	for rect in signs:
		if rect.intersects_ray(origin,ray)!=null: return true
	return false

func build(town: int, count: int, crew_town := -2, lender := -1, concert := -1, earned := 0):
	seals = earned
	founder = town if earned else -1
	bay_owner = lender
	winter_crew = crew_town
	level = count
	position = SITES[town]
	if town==1: rotation.y = PI
	if count:
		match town:
			0: foundry()
			1: packing()
			2: stage_house()
	if winter_crew>=-1:
		match town:
			0: snow_fence(TRIM[winter_crew])
			1: pantry(TRIM[winter_crew])
			2: footlights(TRIM[winter_crew])
		if not count:
			team = preload("res://mule_team.gd").new()
			team.build(self,team.FEET[town],town)
	if count and lender>=0:
		vane = preload("res://railway_vane.gd").new()
		vane.build(self,town)
	if town==2 and concert>=0:
		concert_line = concert
		chimes = preload("res://stage_bells.gd").new()
		chimes.build(self,concert)
	if count:
		branch = town
		fit_placard()
	street_details = true
	finish(true)
	if count: batches[5].visible_instance_count = placard_start
	for batch in get_children():
		if batch is MultiMeshInstance3D and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			batch.visibility_range_end = 22.

# The last few boxes on the existing shadowless trim batch hold the
# pickup board. Keep offsets for the bell and weather vane unchanged.
func fit_placard():
	var sign: AABB = signs[0]
	var side := -1. if branch==2 else 1.
	var p := sign.get_center()+Vector3(side*(sign.size.x*.5+.69),-.045,.16)
	placard = AABB(p-Vector3(.48,.27,.06),Vector3(.96,.54,.16))
	placard_start = groups[5].size()
	part(p+Vector3(-side*.47,.19,-.095),Vector3(.51,.055,.12),IRON,Vector3.ZERO,5)
	part(p+Vector3(-side*.705,.145,-.125),Vector3(.055,.153,.092),IRON,Vector3.ZERO,5)
	part(p,Vector3(.96,.53,.084),BRASS,Vector3.ZERO,5)
	part(p+Vector3.BACK*.038,Vector3(.92,.488,.034),Sign.INK,Vector3.ZERO,5)
	for edge in [-1,1]:
		for y in [-.194,.194]:
			part(p+Vector3(edge*.408,y,.058),Vector3(.044,.044,.016),IVORY,Vector3(0,0,PI/4),5)
	carving_start = groups[5].size()
	backing = groups[5].slice(placard_start+2)
	for i in CUTS+PAIR_SPACE+Carving.SPACE: part(p,Vector3.ONE*.001,IRON,Vector3.ZERO,5)

func cargo(city: int,rank: int,at: Vector3,scale_xy: float):
	var cuts: Array = groups[0]
	var start := cuts.size()
	match city:
		0: Sign.iron(self,Vector3.ZERO,rank)
		1: Sign.produce(self,Vector3.ZERO,rank)
		2: Sign.theatre(self,Vector3.ZERO,rank)
	assert(cuts.size()-start<=CUTS)
	var mount := Transform3D(Basis.from_scale(Vector3(scale_xy,scale_xy,3.)),at)
	for i in range(start,cuts.size()): cuts[i][0] = mount*cuts[i][0]

# A twin plate hangs above an outbound order. When the last order leaves
# it takes the lower position, retaining both original inbound waybills.
func route_plates():
	var center := placard.get_center()
	var pair := center+(Vector3.UP*.55 if pickup>=0 else Vector3.FORWARD*.025)
	pair_sign = AABB(pair-Vector3(.68,.228,.075),Vector3(1.36,.456,.16))
	if pickup>=0:
		for side in [-1,1]:
			part(center+Vector3(side*.365,.274,-.05),Vector3(.05,.28,.045),IRON)
	part(pair,Vector3(1.34,.445,.077),BRASS)
	for i in 2:
		var source: int = arrivals[i][0]
		var p := pair+Vector3(.322*(2*i-1),0,.039)
		part(p,Vector3(.626,.397,.022),TRIM[source])
		part(p+Vector3.BACK*.012,Vector3(.568,.339,.015),Sign.INK)
		cargo(source,arrivals[i][1],p+Vector3.BACK*.025,4.84)
	for side in [-1,1]:
		part(pair+Vector3(0,side*.158,.055),Vector3(.066,.066,.018),IVORY,Vector3(0,0,PI/4))

func hit_route(camera: Camera3D,pixel: Vector2) -> bool:
	if not arrivals: return false
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	return ray.z<0. and pair_sign.intersects_ray(origin,ray)!=null

func hit_carving(camera: Camera3D,pixel: Vector2) -> bool:
	if evening<0: return false
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	return ray.z<0. and crest.intersects_ray(origin,ray)!=null

func show_pickup(rank: int,inbound := [],story := -1,gold := false):
	if placard_start<0: return
	if rank>=level: rank = -1
	if pickup==rank and arrivals==inbound and evening==story and gilt==gold: return
	evening = story
	gilt = gold
	pickup = rank
	arrivals = inbound
	var batch: MultiMesh = batches[5]
	var cuts: Array = groups[0]
	# With no pickup keep only the iron bracket. The route frames and
	# carvings share the existing shadowless trim MultiMesh.
	var first := placard_start+(2 if inbound or rank>=0 else 0)
	if rank>=0:
		cuts.append_array(backing)
		cargo(branch,rank,placard.get_center()+Vector3.BACK*.046,6.95)
	if inbound: route_plates()
	if evening>=0: Carving.new().build(self,evening,gilt)
	assert(first+cuts.size()<=batch.instance_count)
	for i in cuts.size():
		var cut: Array = cuts[i]
		batch.set_instance_transform(first+i,cut[0])
		batch.set_instance_color(first+i,cut[1])
		batch.set_instance_custom_data(first+i,cut[2])
	batch.visible_instance_count = first+cuts.size()
	cuts.clear()

func signboard(title: String, p: Vector3, width: float, paint: String):
	var main := signs.is_empty()
	signs.append(AABB(p-Vector3(width*.5,.194,.04),Vector3(width,.388,.1)))
	part(p,Vector3(width,.33,.08),paint)
	for side in [-1,1]:
		part(p+Vector3(0,side*.164,0),Vector3(width+.05,.032,.105),BRASS)
		var endpoint := (founder+(1 if side<0 else 2))%3
		if main and seals&(1<<endpoint):
			var pin := p+Vector3(side*(width*.5-.028),0,.075)
			signs.append(AABB(pin-Vector3(.206,.206,.035),Vector3(.412,.412,.108)))
			var tilt := Vector3(0,0,PI/4)
			part(pin,Vector3(.292,.292,.07),BRASS,tilt,5)
			part(pin+Vector3.BACK*.039,Vector3(.254,.254,.021),TRIM[endpoint],tilt,5)
			town_badge(pin+Vector3.BACK*.061,endpoint,6.)
		else:
			part(p+Vector3(side*(width*.5-.091),0,.043),Vector3(.078,.078,.012),BRASS,Vector3(0,0,PI/4),5)
	var ink := Label3D.new()
	ink.text = title
	ink.position = p+Vector3.BACK*.043
	ink.modulate = Color("ffe5ab")
	ink.font_size = 64
	ink.pixel_size = .0032
	ink.outline_size = 0
	ink.double_sided = false
	ink.visibility_range_end = 18.
	add_child(ink)

func sash(p: Vector3, width: float):
	part(p,Vector3(width,.61,.055),WOOD)
	part(p+Vector3.BACK*.032,Vector3(width-.08,.53,.016),"315056",Vector3.ZERO,5,2)
	for i in [-1,0,1]:
		part(p+Vector3(i*width*.29,0,.044),Vector3(.025,.56,.025),IVORY,Vector3.ZERO,5)
		part(p+Vector3(0,i*.267,.044),Vector3(width,.035,.028),IVORY,Vector3.ZERO,5)

func stack_at(x: float):
	var p := Vector3(x,0,-.44)
	part(p+Vector3.UP*1.51,Vector3(.44,3.02,.43),"9d482e",Vector3.ZERO,0,BRICK)
	for y in [2.42,2.87,3.]:
		part(p+Vector3.UP*y,Vector3(.49,.076,.48),SLATE)
	part(p+Vector3.UP*3.05,Vector3(.35,.024,.34),"31242a")

func foundry():
	part(Vector3(0,.13,0),Vector3(2.84,.34,2.43),"875032",Vector3.ZERO,0,DECKING,22)
	part(Vector3(0,1.12,-.39),Vector3(2.54,1.64,.93),"af5936",Vector3.ZERO,0,BRICK)
	part(Vector3(0,1.96,-.23),Vector3(2.86,.14,1.6),SLATE,Vector3(-.09,0,0))
	stack_at(-.87)
	# Firebox and open sliding doors.
	part(Vector3(0,.87,.088),Vector3(1.02,1.15,.09),IRON)
	# The hearth is luminous even on the lowest tier. No local shadow map.
	var hearth := MeshInstance3D.new()
	var coal := QuadMesh.new()
	coal.size = Vector2(.694,.293)
	var fire := ShaderMaterial.new()
	fire.shader = preload("res://forge_coals.gdshader")
	fire.set_shader_parameter("grain",noise_texture())
	coal.material = fire
	hearth.mesh = coal
	hearth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hearth.position = Vector3(0,.738,.146)
	add_child(hearth)
	for i in 11:
		part(Vector3((i-5)*.063,.619+.032*sin(i*1.68),.179),Vector3(.077,.072,.063),"a73914",Vector3(0,0,i*.4),5)
	for i in 5:
		part(Vector3((i-2)*.153,.752,.185),Vector3(.018,.34,.018),IRON,Vector3.ZERO,5)
	for y in [.559,.921]: part(Vector3(0,y,.194),Vector3(.842,.069,.096),SLATE)
	for side in [-1,1]:
		var p := Vector3(.87*side,.93,.167)
		part(p,Vector3(.67,1.25,.084),PINE,Vector3.ZERO,0,DECKING,6)
		for y in [-.49,.49]: part(p+Vector3(0,y,.053),Vector3(.66,.054,.035),IRON)
		strut(p+Vector3(-.29,-.48,.057),p+Vector3(.29,.48,.057),.054,IRON)
		part(Vector3(side*1.29,1.01,.06),Vector3(.115,1.48,.17),WOOD)
	part(Vector3(-.42,.48,.8),Vector3(.35,.36,.34),WOOD,Vector3.ZERO,1)
	part(Vector3(-.42,.668,.8),Vector3(.327,.042,.248),IRON)
	part(Vector3(-.42,.72,.8),Vector3(.179,.097,.185),SLATE)
	part(Vector3(-.42,.782,.8),Vector3(.39,.084,.207),IRON)
	part(Vector3(-.42,.832,.8),Vector3(.401,.026,.215),"bab6a5",Vector3.ZERO,5,2)
	part(Vector3(-.708,.786,.8),Vector3(.092,.207,.131),SLATE,Vector3(0,0,PI/2),1,9)
	for y in [.368,.603]: part(Vector3(-.42,y,.8),Vector3(.366,.03,.36),SLATE,Vector3.ZERO,1)
	signboard("EXCHANGE" if level==6 else ("ENGINE WORKS" if level>=5 else "SWITCH FORGE"),Vector3(0,1.43,1.196) if level>=3 else Vector3(0,1.75,.42),2.46,SLATE)
	if level>=2:
		part(Vector3(0,2.23,-.21),Vector3(1.93,.55,.83),WOOD)
		sash(Vector3(0,2.24,.211),1.89)
		part(Vector3(0,2.58,-.21),Vector3(2.24,.095,1.04),ROOF)
	if level>=3:
		for side in [-1,1]:
			part(Vector3(1.28*side,1.08,1.09),Vector3(.12,1.6,.13),SLATE)
			strut(Vector3(side*1.28,1.22,1.09),Vector3(side*.92,1.62,1.09),.085,SLATE)
		for y in [1.63,1.96]: part(Vector3(0,y,1.09),Vector3(2.89,.063,.112),SLATE)
		for i in 10:
			strut(Vector3(-1.36+i*.272,1.65+i%2*.28,1.09),Vector3(-1.36+(i+1)*.272,1.93-i%2*.28,1.09),.041,"a04c32")
	if level>=4:
		part(Vector3(0,2.026,.87),Vector3(2.93,.067,.87),ROOF,Vector3(.058,0,0),0,4,13)
	if level>=5:
		stack_at(.87)
		var hub := Vector3(.64,.71,.87)
		# Use the same machined tyre as No. 7. Chock the wheel on both sides.
		part(hub,Vector3(.82,.155,.82),IRON,Vector3(PI/2,0,0),1,7)
		for side in [-1,1]:
			part(hub+Vector3(.272*side,-.372,0),Vector3(.152,.076,.24),WOOD)
		for i in 6: part(hub+Vector3.BACK*.087,Vector3(.58,.03,.024),LACQUER,Vector3(0,0,i*PI/6),5,2)
		part(hub+Vector3.BACK*.109,Vector3(.14,.079,.14),BRASS,Vector3(PI/2,0,0),1)
	if level==6:
		signboard("CANYON",Vector3(0,2.82,-.12),1.68,LACQUER)
		for side in [-1,1]: part(Vector3(side*.63,2.7,-.12),Vector3(.064,.4,.07),IRON)

func packing():
	part(Vector3(0,.171,1.172),Vector3(1.93,.49,.34),"b77642",Vector3.ZERO,0,DECKING,16)
	part(Vector3(0,.14,0),Vector3(4.04,.55,2.02),"9f6538",Vector3.ZERO,0,DECKING,34)
	part(Vector3(0,1.05,-.49),Vector3(3.69,1.37,.96),"c98845",Vector3.ZERO,0,CLAPBOARD)
	for side in [-1,1]:
		var x: float = side*1.78
		part(Vector3(x,1.12,.83),Vector3(.112,1.5,.112),PINE)
		strut(Vector3(x,1.32,.83),Vector3(x-side*.44,1.77,.83),.077,PINE)
		sash(Vector3(.58*side,1.11,0),.9)
		part(Vector3(0,1.98,side*.56),Vector3(4.17,.09,1.22),PINE,Vector3(side*.33,0,0),0,4,17)
	part(Vector3(0,2.19,0),Vector3(4.21,.117,.14),"734225")
	part(Vector3(0,1.79,.85),Vector3(3.86,.14,.14),IVORY)
	signboard("VALLEY GRAIN" if level==6 else ("FRUIT EXPRESS" if level>=4 else "PACKING SHED"),Vector3(0,1.89,1.14) if level>=4 else Vector3(0,1.68,1.14),2.31,LACQUER)
	for i in 4:
		if winter_crew>=-1 and i in [1,2]: continue
		var p := Vector3((i-1.5)*.63,.561,.61)
		part(p,Vector3(.58,.29,.54),"ac5932",Vector3.ZERO,0,CLAPBOARD)
		for side in [-1,1]:
			part(p+Vector3(side*.24,0,.278),Vector3(.056,.32,.03),"dca566")
		for j in 9:
			part(p+Vector3((j%3-1)*.158,.155+.025*sin(j),(j/3-1)*.154),Vector3.ONE*.153,["bb2816","f69b27","99aa42"][(i+j/7)%3],Vector3.ZERO,2)
	if level>=2:
		part(Vector3(-1.44,1.073,.065),Vector3(.616,1.316,.21),"ade2d5",Vector3.ZERO,0,DECKING,6)
		for y in [.51,1.61]: part(Vector3(-1.44,y,.182),Vector3(.591,.06,.038),SLATE)
		for i in 3: part(Vector3(-1.44,1.09,.18),Vector3(.395,.038,.026),IVORY,Vector3(0,0,i*PI/3),5)
	if level>=3:
		for side in [-1,1]:
			var pot := Vector3(side*1.55,.569,.536)
			part(pot,Vector3(.38,.32,.38),"a74628",Vector3.ZERO,1)
			for j in 9:
				var angle := j*2.4
				var offset := Vector3(sin(angle),0,cos(angle))
				part(pot+offset*.108+Vector3.UP*.283,Vector3(.125,.39,.152),["679031","9baf47"][j%2],Vector3(.65,angle,0),2)
	if level>=4:
		# One continuous bolt of canvas. Both faces use the same stripe phase.
		part(Vector3(0,1.627,1.186),Vector3(3.838,.053,.747),LACQUER,Vector3(.38,0,0),0,CANVAS,19)
		part(Vector3(0,1.436,1.534),Vector3(3.838,.154,.044),LACQUER,Vector3.ZERO,0,CANVAS,19)
	if level>=5:
		part(Vector3(0,2.27,0),Vector3(1.62,.69,.91),"ba5933")
		sash(Vector3(0,2.36,.46),1.41)
		part(Vector3(0,2.71,0),Vector3(1.91,.102,1.15),PINE)
	if level==6:
		for side in [-1,1]:
			var p := Vector3(side*1.434,0,-.391)
			# The water tank's stave finish carries the iron hoops and rivets.
			part(p+Vector3.UP*2.23,Vector3(.857,1.825,.857),"d89455",Vector3.ZERO,1,1,48)
			part(p+Vector3.UP*3.13,Vector3(.96,.066,.96),SLATE,Vector3.ZERO,1)
			part(p+Vector3.UP*3.31,Vector3(1.,.314,1.),PINE,Vector3.ZERO,1,9)
			part(p+Vector3.UP*3.49,Vector3(.132,.086,.132),BRASS,Vector3.ZERO,1)
			# A ladder on the track side ends just under the cap.
			for dx in [-.104,.104]:
				part(p+Vector3(dx,2.63,.464),Vector3(.029,.99,.029),SLATE,Vector3.ZERO,5)
			for j in 7:
				part(p+Vector3(0,2.23+j*.135,.477),Vector3(.227,.019,.02),"c19154",Vector3.ZERO,5)
			for y in [2.305,3.035]:
				part(p+Vector3(0,y,.436),Vector3(.232,.031,.08),SLATE,Vector3.ZERO,5)

func stage_house():
	# Keep the score, instruments and conductor visible below the eaves.
	for side in [-1,1]:
		var leg := Vector3(side*1.432,0,.593)
		for y in [.86,1.94]:
			part(leg+Vector3.UP*y,Vector3(.199,.117,.199),BRASS,Vector3.ZERO,1)
		for j in 4:
			part(leg+Vector3(side*.052*j,1.42,.079),Vector3(.071,1.294,.114),[LACQUER,"681627"][j%2],Vector3(0,0,-side*.061*j),1)
		if level>=2:
			for j in 9:
				var a := j/8.
				part(Vector3(side*(.077+a*1.29),2.055-.154*sin(a*PI),1.55-.51*a*a),Vector3(.234,.323,.16),LACQUER,Vector3.ZERO,2)
				part(Vector3(side*(.077+a*1.29),1.927-.154*sin(a*PI),1.55-.51*a*a),Vector3(.077,.112,.077),BRASS,Vector3.ZERO,2)
		if level>=4:
			var box := Vector3(side*1.944,0,.53)
			part(box+Vector3.UP*.28,Vector3(.71,.63,.94),PINE,Vector3.ZERO,0,DECKING,7)
			for j in 5: part(box+Vector3(.14*(j-2),.782,.441),Vector3(.058,.382,.058),IVORY,Vector3.ZERO,1)
			part(box+Vector3(0,.98,.441),Vector3(.78,.087,.135),BRASS)
			if level>=5:
				for z in [-.39,.39]:
					part(box+Vector3(side*.29,1.326,z),Vector3(.088,1.54,.088),IVORY)
				part(box+Vector3.UP*2.124,Vector3(.95,.116,1.21),LACQUER)
				part(box+Vector3.UP*2.213,Vector3(.773,.062,1.08),BRASS)
				part(box+Vector3(0,2.323,.32),Vector3(.16,.232,.16),BRASS,Vector3.ZERO,2)
	signboard("GRAND THEATRE" if level==6 else ("OPERA HOUSE" if level>=3 else "HIRING HALL"),Vector3(0,2.289,1.953),2.396,PINE)
	if level>=3:
		# A scalloped brass crown clears the lettering from both platforms.
		for i in 13:
			var x := (i-6)*.178
			var y := 2.51+.235*cos(x*1.47)
			part(Vector3(x,(y+2.46)*.5,1.951),Vector3(.18,y-2.45,.07),LACQUER)
			part(Vector3(x,y,1.951),Vector3(.183,.052,.087),BRASS,Vector3(0,0,-.32*sin(x*1.47)),5)
			part(Vector3(x,2.045,1.954),Vector3(.086,.106,.086),IVORY,Vector3.ZERO,2)
		part(Vector3(0,2.592,1.997),Vector3(.147,.147,.025),BRASS,Vector3(0,0,PI/4),5)
	for side in [-1,1]:
		strut(Vector3(side*1.13,2.29,1.94),Vector3(side*1.13,2.29,1.29),.075,BRASS)
	if level==6:
		part(Vector3.UP*2.907,Vector3(1.13,.104,1.13),PINE,Vector3.ZERO,1)
		for i in 6:
			var a := (i+.5)*PI/3
			var p := Vector3(sin(a)*.47,3.283,cos(a)*.47)
			part(p,Vector3(.072,.709,.072),IVORY,Vector3.ZERO,1)
		part(Vector3.UP*3.651,Vector3(1.264,.087,1.264),BRASS,Vector3.ZERO,1)
		part(Vector3.UP*3.905,Vector3(1.324,.446,1.324),LACQUER,Vector3.ZERO,1,9)
		part(Vector3.UP*4.144,Vector3.ONE*.207,BRASS,Vector3.ZERO,2)
		part(PIVOT,Vector3(.059,.933,.059),SLATE,Vector3(0,0,PI/2),1)
		first_bell = groups[1].size()
		part(PIVOT-Vector3.UP*.08,Vector3(.168,.173,.168),BRASS,Vector3.ZERO,1)
		part(PIVOT-Vector3.UP*.205,Vector3(.377,.254,.377),BRASS,Vector3.ZERO,1,9)
		part(PIVOT-Vector3.UP*.326,Vector3(.395,.034,.395),BRASS,Vector3.ZERO,1)
		part(PIVOT-Vector3.UP*.362,Vector3(.071,.083,.071),IRON,Vector3.ZERO,1)
		for i in range(first_bell,groups[1].size()): bell_parts.append(groups[1][i][0])

# Use the same wood, metal and shadowless detail batches as the works.
# The snow fence sits beyond the forge deck and leaves the anvil path open.
func snow_fence(trim: String):
	for x in [.035,1.435]:
		part(Vector3(x,.397,1.346),Vector3(.094,.854,.094),WOOD)
		part(Vector3(x,.825,1.346),Vector3(.115,.057,.115),trim)
		part(Vector3(x,.871,1.346),Vector3(.096,.045,.096),BRASS,Vector3.ZERO,1,9)
		for y in [.191,.65]: part(Vector3(x,y,1.399),Vector3(.106,.075,.025),IRON,Vector3.ZERO,5)
	for y in [.191,.65]:
		part(Vector3(.735,y,1.35),Vector3(1.32,.066,.054),WOOD)
	for i in 12:
		var x := .13+i*.11
		var height := .627+.018*sin(i*1.83)
		part(Vector3(x,.102+height*.5,1.394),Vector3(.081,height,.032),"b96837")
		part(Vector3(x,.122+height,1.394),Vector3(.082,.048,.033),trim,Vector3.ZERO,5)
		for y in [.191,.65]:
			part(Vector3(x,y,1.416),Vector3(.022,.014,.022),IRON,Vector3(PI/2,0,0),5)
	for y in [.399,.493]:
		part(Vector3(.735,y,1.427),Vector3(1.43,.013,.013),"d9ac67",Vector3.ZERO,5,2)
	part(Vector3(.735,.448,1.443),Vector3(.373,.217,.027),trim)
	for side in [-1,1]: part(Vector3(.735+.161*side,.448,1.46),Vector3(.023,.023,.012),BRASS,Vector3.ZERO,5)
	for i in 4:
		part(Vector3(.735,.448,1.461),Vector3(.159,.018,.01),IVORY,Vector3(0,0,PI*i/4),5)

func pantry(trim: String):
	if not level:
		part(Vector3(0,.17,.685),Vector3(1.49,.49,.83),WOOD,Vector3.ZERO,0,DECKING,13)
	part(Vector3(0,.814,.41),Vector3(1.211,.795,.068),PINE,Vector3.ZERO,0,DECKING,10)
	for y in [.45,.835,1.213]:
		part(Vector3(0,y,.67),Vector3(1.222,.067,.527),"b66d37")
		part(Vector3(0,y,.943),Vector3(1.227,.07,.026),trim,Vector3.ZERO,5)
		for side in [-1,1]: part(Vector3(.559*side,y,.96),Vector3(.023,.023,.014),BRASS,Vector3.ZERO,5)
	for side in [-1,1]:
		part(Vector3(.585*side,.836,.68),Vector3(.062,.823,.513),trim)
	for i in 4:
		var x := (i-1.5)*.269
		# Enamel flour tins. The lid sits below the upper shelf.
		part(Vector3(x,.61,.748),Vector3(.239,.251,.239),"f9dc9b",Vector3.ZERO,1)
		part(Vector3(x,.738,.748),Vector3(.247,.033,.247),trim,Vector3.ZERO,1)
		part(Vector3(x,.766,.748),Vector3(.061,.032,.061),BRASS,Vector3.ZERO,1)
		for y in [.504,.712]:
			part(Vector3(x,y,.748),Vector3(.242,.012,.242),"c79550",Vector3.ZERO,1)
		part(Vector3(x,.602,.869),Vector3(.102,.102,.01),trim,Vector3(0,0,PI*.25),5)
		part(Vector3(x,.598,.877),Vector3(.006,.084,.006),IVORY,Vector3.ZERO,5)
		for side in [-1,1]:
			for k in 2:
				part(Vector3(x+.013*side,.591+k*.025,.877),Vector3(.011,.031,.008),IVORY,Vector3(0,0,-side*.78),5)
	for i in 6:
		var p := Vector3((i-2.5)*.178,.869,.767-.04*(i%2))
		var h := .176+.041*(i%2)
		part(p+Vector3.UP*h*.5,Vector3(.146,h,.146),["bd5514","972219","60203a"][i/2],Vector3.ZERO,1,2)
		part(p+Vector3.UP*h,Vector3(.156,.035,.156),IVORY,Vector3.ZERO,1)
		part(p+Vector3.UP*(h+.023),Vector3(.128,.02,.128),BRASS,Vector3.ZERO,1)
		part(p+Vector3(0,h*.49,.073),Vector3(.089,.078,.012),"ffe6b6",Vector3.ZERO,5)
		part(p+Vector3(0,h*.49-.004,.081),Vector3(.043,.043,.007),["f29117","ba2014","6a2150"][i/2],Vector3(0,0,PI/4),5)

func footlights(trim: String):
	for side in [-1,1]:
		for i in 4:
			var a: float = side*(.251+i*.157)
			var p := Vector3(1.637*sin(a),.382,1.637*cos(a))
			part(p+Vector3.UP*.039,Vector3(.208,.078,.167),trim,Vector3(0,a,0))
			for edge in [-1,1]:
				var stud := Vector3(.071*edge,.039,.086).rotated(Vector3.UP,a)
				part(p+stud,Vector3(.017,.017,.009),BRASS,Vector3(0,a,PI*.25),5)
			part(p+Vector3.UP*.092,Vector3(.186,.029,.144),BRASS,Vector3(0,a,0),5)
			part(p+Vector3.UP*.179,Vector3(.168,.117,.168),IRON,Vector3(PI*.5-.32,a,0),1)
			part(p+Vector3.UP*.179+Vector3(.066*sin(a),.022,.066*cos(a)),Vector3(.15,.024,.15),BRASS,Vector3(PI*.5-.32,a,0),1,6)

func _ready():
	set_process(false)

func _process(delta: float):
	if vane:
		vane.advance(self,delta)
		if vane.time<=0.: set_process(false)
	elif team:
		team.advance(self,delta)
		if team.time<=0.: set_process(false)
