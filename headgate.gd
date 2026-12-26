extends "res://model.gd"

# The station garden sits between the end of the platform and the windpump fence.
const SITE := Vector3(6.60,0,3.29)
const PAINT := preload("res://garden_visitors.gd").PAINT
const OUTER := ["ec5527","f7b635","758ade"]
const INNER := ["b82e21","dd6317","493f92"]
const PIVOT := Vector3(-.96,.655,-.533)
var wheel: Node3D
var pattern := []
var blooms := 0
var toys := preload("res://market_train.gd").new()
var cabinet := preload("res://garden_case.gd").new()
var visitors := preload("res://garden_visitors.gd").new()

func centre() -> Vector3:
	if toys.selected>=0: return position+Vector3(.42,.93,0)
	return position+Vector3(.61 if visitors.arms else 0.,.47,0)

func matches(w,coach,market=null) -> bool:
	return pattern==w.best and cabinet.records==coach.best and cabinet.awards==coach.gold and cabinet.lamps==coach.fair.display() and (not market or (toys.records==market.best and toys.books==market.books and toys.letters==market.pals.earned and toys.answers==market.pals.replies and toys.village.scores==market.week.best and toys.house.scores==market.hospital.best and toys.house.lanterns==market.mixed.lanterns))

func plant(p: Vector3,town: int,index: int,gold: bool):
	var h := .28+.08*(2-index)+.045*sin(town*5+index)
	var crown := p+Vector3.UP*h
	part(p+Vector3.UP*h*.5,Vector3(.019,h,.019),"406639",Vector3.ZERO,5)
	for n in 7:
		var yaw := n*2.4+town+index
		var tip := Vector3(.098,.055,0).rotated(Vector3.UP,yaw)
		part(p+tip+Vector3.UP*(.017*n),Vector3(.245,.046,.085),["516b30","85983e","397044"][n%3],Vector3(0,yaw,.41),2)
	# Petals are turned toward the platform, with a gilded centre for a shortest run.
	var facing := Basis.from_euler(Vector3(-.82+.11*index,.28*sin(town*3+index),.35*index))
	for n in 10:
		var face := facing*Basis(Vector3.BACK,TAU*n/10.)
		part(crown+face.y*.079,Vector3(.057,.115,.034),OUTER[town] if n%2 else INNER[town],face.get_euler(),2)
	part(crown+facing.z*.024,Vector3(.108,.108,.068),"ffcf42" if gold else "692e13",facing.get_euler(),2)
	blooms += 1

func build(w,coach,market=null):
	position = SITE
	pattern = w.best.duplicate()
	street_details = true
	var trim: String = PAINT[w.hub]
	# Stone flume and three laterals. Each raised bed has its own stop board.
	part(Vector3(0,.083,-.53),Vector3(2.77,.24,.51),"b5643e",Vector3.ZERO,0,BRICK)
	part(Vector3(0,.213,-.53),Vector3(2.68,.023,.38),"379795",Vector3.ZERO,5,2)
	for side in [-1,1]:
		part(Vector3(0,.219,-.53+.225*side),Vector3(2.76,.088,.07),"e1b171")
		part(Vector3(side*1.36,.216,-.53),Vector3(.068,.095,.44),"d29a69")
	for i in 24:
		part(Vector3(-1.24+.106*i,.226,-.53+sin(i*13.)*.13),Vector3(.072,.005,.018),"86ccc1",Vector3(0,sin(i)*.42,0),5)
	for town in 3:
		var x := (town-1)*.92
		var base := Vector3(x,.105,.36)
		part(base,Vector3(.68,.23,1.12),"653c28")
		for sign in [-1,1]:
			part(base+Vector3(sign*.35,0,0),Vector3(.052,.283,1.21),"a16537",Vector3.ZERO,0,DECKING,2)
			part(base+Vector3(0,0,sign*.58),Vector3(.66,.283,.047),PAINT[town])
			part(base+Vector3(sign*.286,.028,.609),Vector3(.026,.026,.013),BRASS,Vector3.ZERO,5)
		part(base+Vector3(.439,.068,-.021),Vector3(.12,.046,1.26),"357e82",Vector3.ZERO,5,2)
		part(base+Vector3(.51,.014,-.021),Vector3(.036,.261,1.26),"c89058")
		if town==w.hub:
			for side in [-1,1]:
				part(base+Vector3(.142*side,.015,.609),Vector3(.167,.025,.013),BRASS,Vector3.ZERO,5)
			part(base+Vector3(0,.015,.611),Vector3(.106,.106,.016),BRASS,Vector3(0,0,PI/4),5)
		for row in 3:
			var i := town+row*3
			var p := Vector3(x+.124*(1-2*(row%2)),.22,.018+.344*row)
			if w.best[i]: plant(p,town,row,w.best[i]==w.depths[i])
			else: part(p,Vector3(.233,.065,.184),"885031",Vector3.ZERO,2)
	# Oak trestle, sluice board and screw lift.
	for side in [-1,1]:
		part(Vector3(.048+side*.233,.68,-.525),Vector3(.103,1.41,.13),WOOD)
		part(Vector3(.048+side*.233,.36,-.525),Vector3(.134,.144,.151),IRON)
		part(PIVOT+Vector3(0,-.3,side*.192),Vector3(.091,.73,.076),WOOD)
	part(Vector3(.048,.43,-.525),Vector3(.38,.355,.068),trim,Vector3.ZERO,0,DECKING,4)
	part(Vector3(.048,.99,-.525),Vector3(.034,.837,.034),BRASS,Vector3.ZERO,1)
	part(Vector3(.048,1.203,-.525),Vector3(.644,.157,.179),trim)
	part(Vector3(.048,1.40,-.525),Vector3(.34,.039,.042),IRON)
	part(Vector3(.201,1.45,-.525),Vector3(.052,.128,.052),BRASS,Vector3.ZERO,1)
	part(PIVOT,Vector3(.127,.564,.127),IRON,Vector3(PI/2,0,0),1)
	part(PIVOT+Vector3.BACK*.284,Vector3(.096,.04,.096),BRASS,Vector3(PI/2,0,0),1)
	# One rigid batch turns around the iron axle.
	var rotor := preload("res://model.gd").new()
	wheel = rotor
	add_child(wheel)
	wheel.position = PIVOT
	for n in 20:
		var a := n*TAU/20.
		var radial := Vector3.UP.rotated(Vector3.BACK,a)
		for side in [-1,1]:
			rotor.part(radial*.407+Vector3.BACK*.125*side,Vector3(.132,.056,.04),trim,Vector3(0,0,a))
		if n%2==0:
			rotor.part(radial*.424,Vector3(.035,.111,.217),"b77b41",Vector3(0,0,a))
			rotor.part(radial*.229,Vector3(.046,.377,.064),"c18c50",Vector3(0,0,a))
			rotor.part(radial*.41+Vector3.BACK*.15,Vector3(.023,.026,.014),BRASS,Vector3(0,0,a))
	rotor.finish()
	visitors.build(self,w)
	cabinet.build(self,coach)
	toys.build(self,market)
	finish(true)
	for batch in get_children()+wheel.get_children():
		if batch is MultiMeshInstance3D:
			batch.visibility_range_end = 17. if batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 32.

var pressed := Vector2.INF

func bed(camera: Camera3D,pixel: Vector2) -> int:
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	var guest := visitors.hit(origin,ray)
	if guest>=0: return guest
	var nearest := INF
	var choice := -1
	for town in 3:
		var box := AABB(Vector3((town-1)*.92-.392,0,-.24),Vector3(.784,.68,1.20))
		var point = box.intersects_ray(origin,ray)
		if point!=null and origin.distance_squared_to(point)<nearest:
			nearest = origin.distance_squared_to(point)
			choice = town
	return choice
