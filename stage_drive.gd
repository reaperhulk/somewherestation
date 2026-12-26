extends Control

# The driver sets the gait. The white tick on the road shows where
# the coach would come to rest if the player pulled the brake now.
const WALK := 1
const TROT := 2
const STOP := 0
const BRAKE := 2.1
const SPEED := [0.,.92,2.18]
const POSTS := [3.,7.4,12.]
const TOLERANCE := .43
const GAIT := ["Stop","Walk","Trot"]
const OUT := ["Walk over the ruts","Trot up the grade","Stop for the fiddler"]
const IN := ["Trot to the forge","Stop for a picker","Walk past the band"]
var game
var road
var return_page := "town_plans"
var rider
var arm := []
var pickup_post := -1
var lines := []
var line := -1
var course := []
var orders := []
var step := 0
var gait := 0
var speed := 0.
var miles := 0.
var ended := false
var title: Label
var message: Label
var reading: Label
var strip: Control
var buttons := []

func begin(g,requested := -1):
	game = g
	var ui = g.desk
	if ui.page=="winter_workshop": return_page = ui.page
	if g.stage_stop.watching and g.stage_stop.reading: return_page = "route_sign"
	if ui.page: ui.close()
	g.stage_stop.watching = false
	if g.stage_stop.fill: g.stage_stop.fill.hide()
	g.reset_view()
	ui.controls.hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card = ui.panel(self,"162a2cf7",14)
	card.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE,PRESET_MODE_MINSIZE,20)
	card.grow_vertical = GROW_DIRECTION_BEGIN
	var stack := VBoxContainer.new()
	card.add_child(stack)
	var row := HBoxContainer.new()
	stack.add_child(row)
	title = ui.label(row,"",20,ui.HONEY,true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	reading = ui.label(row,"",17)
	strip = Control.new()
	strip.custom_minimum_size.y = 42
	stack.add_child(strip)
	strip.draw.connect(draw_course)
	var bar := HBoxContainer.new()
	stack.add_child(bar)
	message = ui.label(bar,"",16)
	message.size_flags_horizontal = SIZE_EXPAND_FILL
	for i in 6:
		if ui.s.council.plans.stage_source(i)>=0: lines.append(i)
	for pair in [["1   Walk",KEY_1],["2   Trot",KEY_2],["Space   Brake",KEY_SPACE],["R   Retry",KEY_R],["Tab   Reverse",KEY_TAB],["Esc   Leave",KEY_ESCAPE]]:
		if pair[1]==KEY_TAB and lines.size()==1: continue
		var b = ui.button(bar,pair[0],key.bind(pair[1]),ui.RED if pair[1]==KEY_SPACE else ui.GREEN)
		b.focus_mode = FOCUS_NONE
		buttons.append(b)
	var first: int = lines[0]
	if return_page=="winter_workshop" and ui.s.council.plans.driver_badges & (1<<first):
		first = lines.back()
	select(requested if requested in lines else first)

func select(service: int):
	line = service
	var c = game.service.council
	var source: int = c.plans.stage_source(line)
	var town := line if line<3 else source
	if road: road.free()
	road = preload("res://stage_road.gd").new()
	game.add_child(road)
	road.dispatch_town = source
	road.travelers = game.stage_stop.travelers.duplicate(true)
	course = [[WALK,TROT,STOP][source],[TROT,STOP,WALK][town],STOP]
	orders = [OUT[source],IN[town],"Stop at the landing"]
	if course[0]==course[1]:
		course[1] = [WALK,TROT,STOP][town]
		orders[1] = ["Walk past the foundry","Trot to the orchard","Stop for the drummer"][town]
	# Reserve one window for the waiting traveler. The same carved
	# figure starts on the shoulder and rides in the coach after boarding.
	rider = null
	pickup_post = course.find(STOP)
	if pickup_post<2:
		road.pickup = road.travelers.size()-1
		var city := source if pickup_post==0 else town
		var sleeves := []
		rider = road.Model.new()
		rider.street_details = true
		road.add_child(rider)
		road.Uniforms.passenger(rider,Vector3.ZERO,.508,city,road.pickup,sleeves)
		rider.finish(true)
		arm = sleeves[1]
	road.build(town)
	title.text = c.NAMES[source]+"    →    "+c.NAMES[line]
	if line<3: title.text += " local"
	if c.plans.driver_badges & (1<<line): title.text += "    •    Licensed"
	else:
		title.text += "    /    +$2 per train"
		if c.built.size()<9: title.text += "  +1 "+c.GOODS[source]
		title.text += "  •  Winter crew"
	reset()

func reset():
	step = 0
	gait = STOP
	miles = 0.
	speed = 0.
	ended = false
	frame()

func key(code: Key):
	match code:
		KEY_ESCAPE:
			game.stage_drive = null
			road.free()
			hide()
			queue_free()
			game.desk.controls.show()
			game.reset_view()
			game.update_view()
			game.desk.update()
			if return_page=="route_sign":
				game.stage_stop.visit(game,false,true)
			else: game.desk.open(return_page)
		KEY_R: reset()
		KEY_TAB:
			if lines.size()>1: select(lines[1-lines.find(line)])
		KEY_1: gait = WALK
		KEY_2,KEY_UP: gait = TROT
		KEY_SPACE,KEY_DOWN: gait = STOP

func stopping_point() -> float:
	return miles+speed*speed/(2.*BRAKE)

func advance(delta: float):
	if ended or (not gait and not speed): return
	while delta>0. and not ended:
		var dt := minf(delta,1./120.)
		delta -= dt
		var before := speed
		speed = move_toward(speed,SPEED[gait],dt*(BRAKE if gait==STOP else 1.65))
		miles += (before+speed)*.5*dt
		var gap: float = POSTS[step]-miles
		if course[step]==STOP:
			if gap < -TOLERANCE: finish(false)
			elif not speed and gap<=TOLERANCE: pass_post()
		elif gap<=0:
			if absf(speed-SPEED[course[step]])<=.29: pass_post()
			else: finish(false)
	frame()

func pass_post():
	game.play_effect(preload("res://audio/punch.wav"))
	step += 1
	if step==3: finish(true)

func finish(ok: bool):
	ended = true
	speed = 0.
	gait = STOP
	if not ok:
		message.text = "Missed post %d   •   %s   /   R to retry" % [step+1,orders[step]]
		return
	var p = game.service.council.plans
	if p.driver_badges & (1<<line):
		message.text = "Clean drive    •    Already licensed"
		return
	p.driver_badges |= 1<<line
	var c = game.service.council
	c.winter.fit_stage(c)
	if not game.store_progress():
		p.driver_badges &= ~(1<<line)
		c.winter.fit_stage(c)
		message.text = "Could not save licence. Check free space."
	else:
		message.text = "Licence earned    •    Spring Overland unlocked" if c.outings.licensed(c) else "First licence    •    Tab to drive the return"
		game.stage_stop.signboard.display(c,game.stage_stop.booking)

func frame():
	road.advance(0.,miles,speed)
	if rider:
		var aboard := step>pickup_post
		rider.position = road.carriage.position+Vector3((road.pickup-1)*.37,.749,.151) if aboard else Vector3(POSTS[pickup_post]-5.68,0,.83)
		rider.wave_hand(arm,0. if aboard else 1.,road.elapsed)
	var approach := smoothstep(7.,12.,miles)
	game.focus = road.position+road.carriage.position+Vector3(.89,.4,0).lerp(Vector3(.08,.47,-.57),approach)
	game.yaw = .42-miles*.022-.27*approach
	game.pitch = .21+.104*approach
	game.distance = (4.72+3.74*approach)*maxf(1.,1.54/get_viewport_rect().size.aspect())
	game.update_view()
	reading.text = "Reins    %s     /     %.1f yd/s" % [GAIT[gait],speed]
	if not ended:
		message.text = orders[step]+"    •    "+("Brake when the white tick reaches gold" if course[step]==STOP else "Hold "+GAIT[course[step]].to_lower()+" at the post")
	for i in 3: buttons[i].disabled = ended or gait==[WALK,TROT,STOP][i]
	strip.queue_redraw()

func draw_course():
	var unit := (strip.size.x-34.)/13.
	var gold := Color("ffca79")
	strip.draw_line(Vector2(17,29),Vector2(strip.size.x-17,29),Color("627d73"),4.)
	for i in 3:
		var x: float = 17+unit*POSTS[i]
		var tint := gold if i==step else Color("94c9af") if i<step else Color("c1c6b8")
		var w := unit*TOLERANCE if course[i]==STOP else 3.
		strip.draw_rect(Rect2(x-w,22,2*w,14),tint)
		strip.draw_string(get_theme_default_font(),Vector2(x-62,15),"Passed" if i<step else GAIT[course[i]],HORIZONTAL_ALIGNMENT_CENTER,124,15,tint)
	strip.draw_circle(Vector2(17+unit*miles,29),8.,Color("de7040"))
	var tick := 17+unit*stopping_point()
	strip.draw_line(Vector2(tick,19),Vector2(tick,40),Color.WHITE,3.)
