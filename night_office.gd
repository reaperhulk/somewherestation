extends "res://model.gd"

# Positions relative to the works, facing the platform or square.
const SITES := [Vector3(3.13,0,1.04),Vector3(3.45,.076,.86),Vector3(1.96,0,1.97)]
const ANGLE := [.31,PI-.32,-.29]
const PAINT := ["8f2b21","175449","234667"]
const INK := "311f21"
const CREAM := "ffdf9d"
const SLOT := Vector3(0,.71,.316)
const TARGET := Vector3(0,.95,.17)
const FRONT := AABB(Vector3(-.58,.12,.245),Vector3(1.16,1.58,.24))
var letters := preload("res://post_replies.gd").new()
var keys := preload("res://post_keys.gd").new()
var host := -1
var pressed := Vector2.INF
var lamp := OmniLight3D.new()
var glow := StandardMaterial3D.new()
var rack := []
var layout := []
var sorted_letters := [-1,-1,-1]

func build(mail):
	host = mail.delivered.front()
	if host==1: rotation.y = PI
	position = preload("res://civic_works.gd").SITES[host]+basis*SITES[host]
	var enamel: String = PAINT[host]
	part(Vector3(0,.084,0),Vector3(1.29,.42,.81),WOOD,Vector3.ZERO,0,DECKING,11)
	part(Vector3(0,.47,0),Vector3(1.11,.61,.553),enamel,Vector3.ZERO,0,DECKING,10)
	part(Vector3(0,1.098,-.198),Vector3(1.1,.676,.097),INK)
	for x in [-.52,.52]:
		part(Vector3(x,1.054,0),Vector3(.066,1.38,.555),enamel,Vector3.ZERO,0,CLAPBOARD)
		part(Vector3(x,.975,.282),Vector3(.086,1.35,.066),enamel)
		part(Vector3(x,.99,.319),Vector3(.021,1.13,.009),CREAM,Vector3.ZERO,5)
		for y in [.34,.846,1.39]:
			part(Vector3(x,y,.29),Vector3(.109,.05,.083),BRASS,Vector3.ZERO,5)
	for y in [.328,1.392,1.74]:
		part(Vector3(0,y,0),Vector3(1.19,.067,.667),enamel)
		part(Vector3(0,y,.34),Vector3(1.202,.016,.018),BRASS,Vector3.ZERO,5)
	part(Vector3(0,1.56,0),Vector3(1.121,.317,.566),enamel)
	part(Vector3(0,1.81,.025),Vector3(1.31,.079,.856),ROOF,Vector3(-.079,0,0),0,TIN_SHEETS)
	part(Vector3(0,1.85,.438),Vector3(1.335,.051,.061),INK)
	var sign := Label3D.new()
	sign.text = "NIGHT POST"
	sign.position = Vector3(0,1.56,.297)
	sign.font_size = 64
	sign.pixel_size = .00213
	sign.modulate = Color(CREAM)
	sign.outline_size = 0
	sign.double_sided = false
	sign.visibility_range_end = 14.
	add_child(sign)
	# Brass posting flap and recessed panel below the ledge.
	part(Vector3(0,.468,.283),Vector3(.87,.166,.025),WOOD)
	part(Vector3(0,.468,.299),Vector3(.8,.12,.015),enamel)
	part(SLOT-Vector3.UP*.054,Vector3(.642,.152,.084),BRASS)
	part(SLOT-Vector3(0,.05,-.046),Vector3(.533,.054,.018),INK,Vector3.ZERO,5)
	for x in [-.291,.291]:
		part(Vector3(x,.651,.361),Vector3(.025,.025,.02),CREAM,Vector3(0,0,PI/4),5)
	part(Vector3(0,.803,.108),Vector3(1.17,.071,.788),WOOD,Vector3.ZERO,0,DECKING,9)
	part(Vector3(0,.803,.505),Vector3(1.17,.021,.012),BRASS,Vector3.ZERO,5)
	# Three columns of pigeonholes. Leave space for the signed replies.
	for x in [-.156,.156]:
		part(Vector3(x,1.103,.029),Vector3(.026,.531,.36),WOOD)
	for y in [1.05,1.207]:
		part(Vector3(0,y,.019),Vector3(.99,.024,.384),WOOD)
		for j in 3:
			var p := Vector3((j-1)*.316,y+.024,.09)
			for k in 1+((j+int(y*10))%4):
				part(p+Vector3(.014*sin(5*j+k),k*.018,.009*k),Vector3(.223,.016,.179),["c99459","eee2ae","b66742"][k%3],Vector3(0,.08*sin(k+1),0),5)
	# Oil-lit backboard, one unshadowed surface behind the shelves.
	var pane := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.974,.53,.018)
	glow.albedo_color = Color("ad6d36")
	glow.emission_enabled = true
	glow.emission = Color("ff9d39")
	mesh.material = glow
	pane.mesh = mesh
	pane.position = Vector3(0,1.102,-.132)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	lamp.position = Vector3(0,1.17,.522)
	lamp.light_color = Color("ffb965")
	lamp.omni_range = 1.22
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 9.
	lamp.distance_fade_length = 3.
	add_child(lamp)
	for i in 3:
		var p := Vector3((i-1)*.316,.941,.192)
		rack.append(groups[5].size())
		part(p,Vector3(.25,.154,.018),"ffdf9d",Vector3.ZERO,5)
		for side in [-1,1]:
			part(p+Vector3(.059*side,.035,.012),Vector3(.138,.009,.006),"945535",Vector3(0,0,side*.508),5)
		part(p+Vector3.BACK*.021,Vector3(.047,.047,.014),PAINT[i],Vector3(0,0,PI/4),5)
	for i in 12: layout.append(groups[5][rack[0]+i][0])
	engrave()
	keys.build(self)
	finish(true)
	for node in get_children():
		if node is MeshInstance3D: node.visibility_range_end = 13.
		if node is MultiMeshInstance3D: node.visibility_range_end = 26. if node.multimesh==batches[0] else 15.
	sort_mail(mail)

func sort_mail(mail):
	for i in 3:
		var status := 0 if i not in mail.delivered else (2 if mail.gold[i] else 1)
		if sorted_letters[i]==status: continue
		sorted_letters[i] = status
		var index: int = rack[i]
		for k in 4:
			var pose: Transform3D = layout[4*i+k]
			if i not in mail.delivered: pose.origin.z -= .382
			batches[5].set_instance_transform(index+k,pose)
		batches[5].set_instance_color(index+3,linear_paint(BRASS if mail.gold[i] else PAINT[i]))

func light(dusk: float):
	glow.emission_energy_multiplier = .22+2.7*dusk
	lamp.visible = dusk>.01
	lamp.light_energy = .47*dusk

func hit(camera: Camera3D,pixel: Vector2) -> bool:
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	return ray.z<0. and FRONT.intersects_ray(origin,ray)!=null

# The rail is in the same shadowless brass batch as the letter seals.
# Order endpoints in the direction of the ordinary one-way post.
const ENDS := [[0,1],[2,0],[1,2]]
const RAIL := Vector3(0,.468,.329)
var plates := []
var reverses := []
var heads := []
var first_detail := 0
var two_way := -1
var selected := -1
var near_rail := true

func engrave():
	first_detail = groups[5].size()
	for i in 3:
		var p := RAIL+Vector3.RIGHT*((i-1)*.26)
		plates.append(groups[5].size())
		part(p-Vector3.BACK*.017,Vector3(.249,.108,.011),BRASS,Vector3.ZERO,5)
		part(p-Vector3.BACK*.009,Vector3(.239,.098,.008),"172026",Vector3.ZERO,5)
		for side in [-1,1]:
			var end: Vector3 = p+Vector3.RIGHT*(.083*side)
			part(end,Vector3(.052,.052,.009),CREAM,Vector3(0,0,PI/4),5)
			part(end+Vector3.BACK*.006,Vector3(.043,.043,.006),PAINT[ENDS[i][int(side>0)]],Vector3(0,0,PI/4),5)
			part(end+Vector3.BACK*.011,Vector3(.012,.012,.004),BRASS,Vector3.ZERO,5)
		part(p,Vector3(.073,.008,.008),CREAM,Vector3.ZERO,5)
		for side in [1,-1]:
			if side<0: reverses.append(groups[5].size())
			for y in [-1,1]:
				part(p+Vector3(side*.031,.009*y,.001),Vector3(.027,.008,.008),CREAM,Vector3(0,0,-side*y*.74),5)
				if side<0: heads.append(groups[5].back()[0])

func update_routes(c):
	keys.sync(self,c)
	var winter: Array = c.winter.supplied
	var mask: int = c.tour.post
	if c.mail.job>=0: mask |= c.mail.links
	if winter.size()>=2: mask |= 1<<(winter[0]+winter[1]-1)
	if mask==two_way: return
	two_way = mask
	for i in 3:
		for k in 2:
			var pose: Transform3D = heads[2*i+k]
			if not mask&(1<<i): pose.origin.z -= .021
			batches[5].set_instance_transform(reverses[i]+k,pose)

func fit_rail(camera_position: Vector3):
	var close := camera_position.distance_squared_to(to_global(RAIL))<49.
	if close==near_rail: return
	near_rail = close
	batches[5].visible_instance_count = (-1 if keys.earned else keys.start) if close else first_detail

func plate_at(camera: Camera3D,pixel: Vector2) -> int:
	if not near_rail: return -1
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	if ray.z>=0.: return -1
	var p := origin+ray*((RAIL.z-origin.z)/ray.z)-RAIL
	if absf(p.y)>.071 or absf(p.x)>.39: return -1
	return 1+roundi(p.x/.26)

func at_key(g) -> bool:
	return keys.current>=0 and g.distance<2. and g.focus.is_equal_approx(to_global(keys.center(keys.current)))

func examining(g) -> bool:
	return g.focus.is_equal_approx(to_global(RAIL)) and g.distance<3.

func select(i: int):
	if selected==i: return
	selected = i
	for k in 3:
		batches[5].set_instance_color(plates[k]+1,linear_paint("28665c" if k==i else "172026"))

func inspect(g,i: int):
	select(i)
	g.focus = to_global(RAIL)
	g.yaw = rotation.y+.145*(i-1)
	g.pitch = .125
	g.distance = 1.09*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	g.desk.chapter.sync()

func caption(c) -> String:
	var tour: bool = c.tour.post&(1<<selected)!=0
	var winter: bool = c.winter.supplied.size()>=2 and c.winter.supplied[0]+c.winter.supplied[1]==selected+1
	if not tour and not winter and c.mail.job>=0 and c.mail.links&(1<<selected):
		return "Both ways    •    "+c.NAMES[c.mail.job]+" freight partners"
	if tour and not winter and c.mail.job>=0 and not c.mail.links&(1<<selected):
		return "Two-way tour mail    •    New jobs only"
	if tour and winter: return "Both ways    •    Winter express and tour"
	if tour: return "Both ways    •    Shared tour train"
	if winter: return "Both ways    •    Winter express"
	return "One way    •    Pair these towns on tour"
