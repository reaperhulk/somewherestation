extends PanelContainer

# The wagon rolls along the north rail. A bundle keeps its forward
# velocity at release, even when the player changes pace in flight.
const Model = preload("res://model.gd")
const FLIGHT := .62
const WIDTH := .39
const REPLIES := [
	"Marta circles a new road in the county notices.",
	"Tomás folds the feed prices into his hat.",
	"Ramón clips a drawing of a steam whistle.",
	"Edith reads the first column to the children.",
	"Elena saves the recipe for apple buns."
]
const READERS := [
	["Creek walkers","Cabin owners"],["School garden","Mule driver"],
	["Town pump","Night crew"],["Story hour","Camp writers"],["Flume picnic","Lift crew"]
]
var choices := []
var offer: Label
var cycle: Button
var restart: Button
var towns := []
var game
var street
var world := Node3D.new()
var wagon := Model.new()
var arms := []
var wheels := []
var packet := Model.new()
var marker := Label3D.new()
var hits := 0
var save_failed := false
var ready_to_throw := false
var bins := []
var drops := []
var route := []
var distance := 0.
var start_at := 0.
var stop_at := 0.
var speed := 1.15
var rolling := false
var finished := false
var fast := false
var landed := 0
var throws := 0
var flight := -1.
var origin := Vector3.ZERO
var end := Vector3.ZERO
var tip := ""
var notice := 0.
var label: Label
var action: Button
var pace: Button
var pause: Button
var last := -1
var contact := Vector3.ZERO

static func offered(s) -> bool:
	if s.done or s.level<2 or s.district.pledge>=0 or s.album.selected>=0 or s.reminder()>=0: return false
	if s.letters.draft>=0 or s.introductions.invited>=0: return false
	var i: int = s.bluff_street.latest(s.day)
	return i>=0 and not s.bluff_street.papers&(1<<i)

static func porch(line, i: int) -> Vector3:
	return Vector3(line.lot(i)-.425,0,-3.658)

static func bundle(m, p: Vector3):
	m.part(p,Vector3(.32,.104,.155),"fff2ca")
	m.part(p+Vector3(0,.055,.044),Vector3(.282,.009,.034),"352721")
	m.part(p+Vector3(0,.055,-.022),Vector3(.265,.008,.009),"6a543c")
	m.part(p,Vector3(.023,.118,.171),"ab301e")

static func stand(m, p: Vector3, color: String, gold: bool):
	for side in [-1,1]:
		m.part(p+Vector3(.31*side,.19,0),Vector3(.064,.4,.228),"643b25")
		m.part(p+Vector3(.427*side,.458,0),Vector3(.05,.158,.353),color)
	m.part(p+Vector3.UP*.375,Vector3(.9,.067,.358),"7f4b31")
	m.part(p+Vector3(0,.43,.165),Vector3(.889,.136,.036),color)
	m.part(p+Vector3(0,.382,-.166),Vector3(.896,.125,.042),color)
	m.part(p+Vector3(0,.45,-.169),Vector3(.9,.026,.045),"e9b757" if gold else "fff0c5")
	for j in range(-2,3):
		m.part(p+Vector3(j*.166,.382,-.193),Vector3.ONE*(.076 if gold else .033),m.BRASS,Vector3(0,0,PI*.25))

func build_cart():
	world.add_child(wagon)
	wagon.part(Vector3(0,.52,0),Vector3(1.37,.11,1.02),"84332b")
	for i in 9:
		wagon.part(Vector3((i-4)*.146,.593,0),Vector3(.14,.044,1.),"b4773f")
	for a in [-1,1]:
		wagon.part(Vector3(.458*a,.36,0),Vector3(.066,1.07,.066),wagon.IRON,Vector3(PI*.5,0,0),1)
		wagon.part(Vector3(0,.457,.268*a),Vector3(1.22,.103,.113),"462722")
		for b in [-1,1]:
			var wheel := Model.new()
			wagon.add_child(wheel)
			wheels.append(wheel)
			wheel.position = Vector3(.458*a,.36,.382*b)
			wheel.part(Vector3.ZERO,Vector3(.36,.079,.36),wagon.IRON,Vector3(PI*.5,0,0),1)
			for j in 4:
				wheel.part(Vector3(0,0,.044*b),Vector3(.03,.317,.012),"be5134",Vector3(0,0,j*PI*.25))
			wheel.part(Vector3(0,0,.071*b),Vector3(.095,.069,.095),wagon.BRASS,Vector3(PI*.5,0,0),1)
			wheel.finish()
	wagon.figure(Vector3(-.208,.62,0),"255b58","dfae62","b07149",1.03,false,"38241c",arms)
	for i in 3:
		bundle(wagon,Vector3(.398,.68+i*.12,-.14))
	for side in [-1,1]:
		wagon.part(Vector3(.592,.87,side*.39),Vector3(.046,.547,.046),wagon.IRON)
	wagon.part(Vector3(.592,1.143,0),Vector3(.063,.065,.857),"734533")
	wagon.finish(true)
	world.add_child(packet)
	bundle(packet,Vector3.ZERO)
	packet.finish()
	world.add_child(marker)
	marker.text = "+"
	marker.font_size = 80
	marker.outline_size = 15
	marker.outline_modulate = Color("452115")
	marker.pixel_size = .0058
	marker.modulate = Color("ffcc56")
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.render_priority = 3
	contact = arm_pose(1.)

# Lift around the shoulder and extend toward the boardwalk. Keep the
# release point fixed relative to the hand as the cart rounds the curve.
func arm_pose(lift: float) -> Vector3:
	var arm: Array = arms[0]
	var shoulder: Vector3 = arm[1]*Vector3(0,.5,0)
	var turn := Basis(Vector3.RIGHT,-1.27*lift)
	var pose := Transform3D(turn,shoulder-turn*shoulder)
	wagon.batches[1].set_instance_transform(arm[0],pose*arm[1])
	wagon.batches[2].set_instance_transform(arm[2],pose*arm[3])
	return (pose*arm[3]).origin+Vector3.UP*.093

func start(g):
	game = g
	street = g.service.bluff_street
	var ui = g.desk
	ui.close()
	ui.page = "paper_round"
	ui.controls.hide()
	g.reset_view()
	g.add_child(world)
	if g.bluff.paper_boxes: g.bluff.paper_boxes.hide()
	if g.bluff.signs: g.bluff.signs.hide()
	build_cart()
	for i in 5:
		if not street.dates[i]: continue
		route.append(i)
		var p := porch(g.bluff,i)
		var basket := Model.new()
		world.add_child(basket)
		stand(basket,p,"b53824",false)
		basket.finish()
		bins.append(basket)
		var hit := Model.new()
		world.add_child(hit)
		stand(hit,p,"1c624f",true)
		bundle(hit,p+Vector3.UP*.467)
		hit.finish()
		drops.append(hit)
	var line: Curve3D = game.bluff.section
	start_at = line.get_closest_offset(porch(game.bluff,route.front())+Vector3(2.84,0,-1.84))
	stop_at = line.get_closest_offset(porch(game.bluff,route.back())+Vector3(-.71,0,-1.84))
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,13))
	var column := VBoxContainer.new()
	add_child(column)
	label = ui.label(column,"",18,ui.HONEY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offer = ui.label(column,"",18,ui.CREAM,true)
	offer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	column.add_child(row)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	action = ui.button(row,"",toss,ui.RED)
	pace = ui.button(row,"",change_speed)
	pause = ui.button(row,"",toggle)
	restart = ui.button(row,"R   Restart",reset)
	cycle = ui.button(row,"1   Next parcel",next_parcel)
	for town in [1,2]:
		towns.append(ui.button(row,"",send.bind(town),ui.GREEN))
	ui.button(row,"Esc   Leave",leave,ui.INK)
	for b in row.get_children(): b.focus_mode = Control.FOCUS_NONE
	custom_minimum_size.x = 886
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM,PRESET_MODE_MINSIZE,16)
	reset()

func reset():
	choices.clear()
	show_choices()
	landed = 0
	hits = 0
	throws = 0
	distance = start_at
	rolling = false
	finished = false
	speed = 2.4 if fast else 1.15
	flight = -1.
	arm_pose(1.)
	packet.rotation = Vector3.ZERO
	packet.show()
	marker.show()
	tip = ""
	notice = 0.
	last = -1
	for i in route.size():
		bins[i].show()
		drops[i].hide()
	position_cart()
	refresh()

func change_speed():
	fast = not fast
	if not rolling:
		speed = 2.4 if fast else 1.15
		position_cart()
	refresh()

func toggle():
	if finished: return
	rolling = not rolling
	refresh()

func toss():
	if finished:
		reset()
		return
	if not rolling:
		toggle()
		return
	if flight>=0.: return
	flight = 0.
	throws += 1
	origin = wagon.global_transform*contact
	end = Vector3(marker.position.x,.467,-3.658)
	packet.position = origin
	packet.show()
	marker.hide()
	game.desk_sound(preload("res://audio/leaf.wav"))
	refresh()

func target(at: float) -> int:
	for i in route.size():
		if landed&(1<<i): continue
		if absf(porch(game.bluff,route[i]).x-at)<=WIDTH: return i
	return -1

func deliver():
	flight = -1.
	packet.rotation.x = 0.
	packet.position = wagon.global_transform*contact
	marker.show()
	var i := target(end.x)
	notice = 1.1
	if i<0:
		tip = "Off the porch    /    R to retry"
		return
	landed |= 1<<i
	hits += 1
	bins[i].hide()
	drops[i].show()
	last = route[i]
	tip = REPLIES[last]
	if game.porch_music.level:
		var notes = preload("res://mandolin.gd").NOTES
		game.desk_sound(notes[[0,1,2,3,0][last]],2. if last==4 else 1.)
	if not street.papers&(1<<last):
		street.papers |= 1<<last
		save_failed = not game.store_progress()

func position_cart():
	var line: Curve3D = game.bluff.section
	# Only the initial endpoints need a nearest-track query. Follow
	# the baked rail by arc length, including the bend past the bakery.
	var p := line.sample_baked(distance)
	wagon.position = p
	var heading := (line.sample_baked(distance+.08)-line.sample_baked(distance-.08)).normalized()
	wagon.rotation.y = atan2(-heading.z,heading.x)
	for wheel in wheels: wheel.rotation.z = (start_at-distance)/.18
	var hand: Vector3 = wagon.global_transform*contact
	if flight<0.: packet.position = hand
	marker.position = Vector3(hand.x-speed*heading.x*FLIGHT,.641,-3.66)
	game.focus = Vector3(p.x-.9,.867,-4.18)
	game.yaw = PI+.05
	game.pitch = .396
	game.distance = 6.82
	game.update_view()
	game.bluff.neighbors.pass_train(p)

func advance(delta: float):
	if not rolling: return
	var shown := notice>0.
	var airborne := flight>=0.
	notice = maxf(0.,notice-delta)
	speed = move_toward(speed,2.4 if fast else 1.15,delta*2.8)
	distance = maxf(stop_at,distance-delta*speed)
	position_cart()
	if flight>=0.:
		flight += delta
		var t := minf(1.,flight/FLIGHT)
		packet.position = origin.lerp(end,t)+Vector3.UP*(4.905*FLIGHT*FLIGHT*t*(1.-t))
		packet.rotation.x = t*TAU
		arm_pose(1.+.13*sin(PI*t*2.)-.82*sin(PI*t))
		if t>=1.: deliver()
	if distance<=stop_at and flight<0.:
		rolling = false
		finished = true
		var s = game.service
		if not (s.done&3) and s.reminder()<0 and s.letters.draft<0 and s.introductions.invited<0:
			for j in route.size():
				if landed&(1<<j) and s.parcels.offered(s,route[j]): choices.push_front(route[j])
		show_choices()
		marker.hide()
		if landed==31 and throws==5 and not street.gold:
			street.gold = true
			save_failed = not game.store_progress()
	if finished or shown!=(notice>0.) or airborne!=(flight>=0.) or ready_to_throw!=(target(marker.position.x)>=0):
		refresh()

func refresh():
	ready_to_throw = target(marker.position.x)>=0
	marker.modulate = Color("fff6c5") if ready_to_throw else Color("ffcc56")
	marker.pixel_size = .008 if ready_to_throw else .0058
	var message := "Roll past the shops. Toss when the gold cross reaches a red box."
	if route.size()==5 and not street.gold:
		message = "Five boxes in five throws earns brass trim. Toss when the cross turns white."
	if rolling:
		message = "Space now!" if ready_to_throw and flight<0. else "Aim for the red boxes"
		if flight>=0.: message = "Paper away!"
		elif notice>0. and not ready_to_throw: message = tip
	elif throws or distance<start_at: message = "Paused    /    Space to keep rolling"
	if finished:
		message = "All five in five!    /    Brass trim for every box" if landed==31 and throws==5 else (REPLIES[last] if last>=0 else "No deliveries yet. Try the slower pace.")
		if hits==5 and throws>5 and not street.gold: message = "All five delivered. Try five throws for brass trim."
		if hits<route.size() and hits: message = "Missed a porch    /    R to retry. Each delivery stays on the street."
	if save_failed: message = "Could not save the delivery. Check free disk space."
	label.text = "%d / %d    •    %d throw%s    /    "%[hits,route.size(),throws,"" if throws==1 else "s"]+message
	action.text = "Space    Again" if finished else ("Space    Toss" if rolling else "Space    Roll")
	pace.text = "F   Slow down" if fast else "F   Speed up"
	pause.text = "P   Pause" if rolling else "P   Roll"
	pause.disabled = finished

func show_choices():
	var active := not choices.is_empty()
	offer.visible = active
	cycle.visible = choices.size()>1
	for b in towns: b.visible = active
	for b in [pace,pause,restart]: b.visible = not active
	if active:
		var s = game.service
		var i: int = choices.front()
		offer.text = "%s offers %s. Choose one train to drive now."%[street.OWNERS[i],s.parcels.GOODS[i].to_lower()]
		if not s.parcels.stamp(i,1) and not s.parcels.stamp(i,2):
			offer.text = "%s offers %s. Drive now to give the first recipient a table gift."%[street.OWNERS[i],s.parcels.GOODS[i].to_lower()]
		offer.text += "\n"+s.parcels.supper(s)
		for j in 2:
			var sent: bool = s.parcels.stamp(i,j+1)>0
			towns[j].disabled = sent
			var link := " via stage" if s.stamps[j+1]<2-j else ""
			towns[j].text = "%d   %s%s\n%s"%[2+j,s.TOWNS[j+1],link,"Delivered" if sent else READERS[i][j]]
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM,PRESET_MODE_MINSIZE,16)

func next_parcel():
	if choices.size()<2: return
	choices.append(choices.pop_front())
	show_choices()

func send(town: int):
	if game.rounds!=self or choices.is_empty() or towns[town-1].disabled: return
	var s = game.service
	var i: int = choices.front()
	leave()
	preload("res://planner.gd").reserve_plan(game.desk,s.parcels.COURIERS[i]*3+town,-1,false)
	s.parcels.handcar = i
	game.drive()
	s.parcels.handcar = -1

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_SPACE: toss()
		KEY_1: next_parcel()
		KEY_2,KEY_3: send(event.keycode-KEY_1)
		KEY_P: toggle()
		KEY_F: change_speed()
		KEY_R: reset()
		KEY_ESCAPE: leave()

func leave():
	if game.rounds!=self: return
	game.rounds = null
	world.queue_free()
	game.bluff.neighbors.stop_visit()
	if game.bluff.signs: game.bluff.signs.show()
	game.desk.controls.show()
	game.desk.close()
	if game.bluff.paper_boxes: game.bluff.paper_boxes.show()
	game.bluff_view(last if last>=0 else route.front())
	queue_free()
