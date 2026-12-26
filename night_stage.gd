extends "res://spring_windows.gd"

const RIDERS := ["Marta","Silas","Annie"]
const TALES := [
	["The smith hung my first survey chain over the door.", "They’ve cut a gate in the fence just wide enough for my cart.", "I marked the high water on that post last spring."],
	["See the light in the forge? My boy has the evening shift.", "I’ve got a letter for Inés. She’ll know who sent it by the smell.", "They saved me a chair where I can hear the river."],
	["We brought the smith a cake in his own tin.", "Count the trees with me. We planted them the summer I turned ten.", "That’s my sister at the drum. Wait for the second roll."]
]

func board_stage(cab):
	begin_visit(cab)
	var g = driver.game
	var trip: Array = cab.night_trip
	saved.sun = g.sun.light_color
	saved.energy = g.sun.light_energy
	saved.env = g.camera.environment
	g.camera.environment = saved.env.duplicate()
	g.camera.environment.ambient_light_color = Color("7795e4")
	g.camera.environment.ambient_light_energy = .30
	g.sun.light_color = Color("a6caff")
	g.sun.light_energy = .46
	g.engine_view()
	g.follow = false
	road = preload("res://stage_road.gd").new()
	g.add_child(road)
	var wells = g.service.council.water.wells
	var site: int = trip[1]
	if wells.best[site]: road.cistern = 2 if wells.gold[site] else 1
	road.build(trip[1],trip[0])
	for i in 5:
		var title: String = str(i+1)+"    "+RIDERS[i] if i<3 else ("4    Road" if i==3 else "G    Back to train")
		var b = g.desk.button(controls,title,key.bind(KEY_1+i if i<4 else KEY_G),g.desk.GREEN if i<4 else g.desk.RED)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	stage_button = controls.get_child(3)
	key(KEY_4)

func key(code: int):
	if code in [KEY_ESCAPE,KEY_G]:
		leave()
		return
	if code not in range(KEY_1,KEY_5): return
	chosen = code-KEY_1 if code<KEY_4 else -1
	var g = driver.game
	var owner: String = g.service.TOWNS[road.supplier]
	if chosen<0:
		driver.label.text = owner+" stage    /    Bound for "+g.service.TOWNS[road.town]
		driver.report.text = "Connection    +$%d"%driver.night_trip[2]
	else:
		driver.label.text = TALES[chosen][road.town]
		driver.report.text = RIDERS[chosen]+"    /    "+owner+" stage"
	for i in 4:
		controls.get_child(i).modulate = Color("ffd58d") if i==(3 if chosen<0 else chosen) else Color.WHITE
	frame_road()

func frame_road():
	var g = driver.game
	var approach := smoothstep(4.9,8.,road.elapsed)
	var offset := Vector3(.91,.72,0).lerp(Vector3(.08,.91,-.57),approach)
	g.yaw = .46-road.elapsed*.037-.28*approach
	g.pitch = .078+.236*approach
	g.distance = 4.73+3.35*approach
	if chosen>=0:
		offset = Vector3((chosen-1)*.37,1.118,.216)
		g.yaw = .09*(chosen-1)
		g.pitch = .025
		g.distance = .94
	elif road.elapsed>=8.: driver.report.text = "Arrived    •    "+g.service.TOWNS[road.town]
	g.focus = road.position+road.carriage.position+offset
	g.distance *= maxf(1.,1.54/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()

func leave():
	var g = driver.game
	g.sun.light_color = saved.sun
	g.sun.light_energy = saved.energy
	g.camera.environment = saved.env
	super.leave()
