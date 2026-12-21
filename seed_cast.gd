extends Control

const Bank = preload("res://wildflowers.gd")
const FLIGHT := .83
const END := 6.18
const GRAVITY := Vector3.DOWN*9.81
var cab
var game
var town := 0
var points := []
var chosen := -1
var pinned := -1
var elapsed := -1.
var released := Vector3.ZERO
var planted := false
var row := HBoxContainer.new()
var send: Button
var before := []

func begin(engine):
	cab = engine
	game = cab.game
	town = game.service.register.entries[0].pair[0]
	before = Bank.neighbors(game.service.meadow)
	for i in 6: points.append(Bank.ground(game.scenery.valley,i))
	mouse_filter = MOUSE_FILTER_IGNORE
	game.desk.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cab.buttons.hide()
	if cab.dairy: cab.dairy.hide()
	cab.scale_line.hide()
	cab.offset_top = -119
	cab.buttons.get_parent().add_child(row)
	row.add_theme_constant_override("separation",9)
	key_button("←    Aim left",nudge.bind(-1))
	send = key_button("Space    Scatter",scatter,game.desk.RED)
	key_button("→    Aim right",nudge.bind(1))
	key_button("Esc    Back to engine",leave,game.desk.INK)
	game.follow = false
	game.focus = Vector3(-1.025,0.,9.1)
	game.pitch = .57
	game.yaw = 0.
	game.distance = 10.3
	game.update_view()
	aim()

func key_button(title: String, action: Callable, tint := "23534d") -> Button:
	var key: Button = game.desk.button(row,title,action,tint)
	key.size_flags_horizontal = SIZE_EXPAND_FILL
	key.focus_mode = FOCUS_NONE
	return key

func window() -> Vector3:
	return game.cars[2].transform*Vector3(.13,1.36,.74)

func predicted() -> float:
	return window().x-cab.speed*FLIGHT

func aim():
	var index := pinned
	if index<0: index = clampi(roundi((predicted()-Bank.CENTER.x)/Bank.SPACING+2.5),0,5)
	queue_redraw()
	if chosen==index: return
	chosen = index
	var old: int = game.service.meadow[chosen]
	var offer: Array = game.service.meadow.duplicate()
	offer[chosen] = town
	var result := Bank.neighbors(offer)
	var text := "Plant two different colors side by side for butterflies."
	var changes := PackedStringArray()
	for i in 3:
		if result[i]>=0 and before[i]<0: changes.append(Bank.WINGS[i]+" arrives")
		if before[i]>=0 and result[i]<0: changes.append(Bank.WINGS[i]+" leaves")
	if not changes.is_empty(): text = "    •    ".join(changes)
	elif result.count(-1)==0: text = "All three butterflies stay."
	if old==town: text = "Already growing here. Aim at another patch."
	cab.label.text = Bank.NAMES[town]+"    /    "+text
	cab.report.text = "Patch %d    •    %d / 3 visitors"%[chosen+1,3-before.count(-1)]
	send.text = "Space    Scatter" if old<0 or old==town else "Space    Replace "+Bank.NAMES[old]
	send.disabled = old==town

func nudge(direction: int):
	if elapsed>=0.: return
	# Keep an explicit selection fixed as the coach passes. A moving aim
	# must never switch a player's intended throw onto an occupied bed.
	pinned = clampi(chosen+direction,0,5)
	aim()

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and elapsed<0.:
		for i in 6:
			if project(points[i]).distance_to(event.position)<size.y*.069:
				nudge(i-chosen)
				break
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT: nudge(-1)
			KEY_RIGHT: nudge(1)
			KEY_ESCAPE: leave()
			KEY_SPACE, KEY_Q: scatter()

func scatter():
	if elapsed>=0. or send.disabled: return
	released = window()
	elapsed = 0.
	game.service.meadow[chosen] = town
	# The fare has already been paid. Save the planting in that same day.
	game.store_progress()
	game.desk_sound(game.UNFOLD)
	cab.label.text = game.service.TOWNS[town]+"    /    "+Bank.NAMES[town]+" on the wind"
	for i in 3: row.get_child(i).disabled = true

func grow():
	if planted: return
	planted = true
	game.plant_bank()
	var result := Bank.neighbors(game.service.meadow)
	cab.label.text = Bank.NAMES[town]+" beside the depot    /    Q to visit when parked"
	cab.report.text = "%d / 3 butterflies"%(3-result.count(-1))
	for i in 3:
		if result[i]>=0 and before[i]<0:
			cab.label.text = "A "+Bank.WINGS[i].to_lower()+" butterfly found the flowers!"
			game.desk_sound(game.CHECK_MARK)

func leave():
	if cab.cast_seeds!=self: return
	if elapsed>=0.: grow()
	cab.cast_seeds = null
	cab.offset_top = -222 if cab.dairy else -159
	if cab.dairy: cab.dairy.show()
	cab.buttons.show()
	row.hide()
	row.queue_free()
	cab.seed_button.visible = elapsed<0. and cab.metres<END
	game.engine_view()
	cab.set_lever(cab.Lever.POWER)
	cab.scale_line.show()
	cab.instruments()
	hide()
	queue_free()

func advance(delta: float):
	# Walk the coach past the depot. Stop at the last bed so there is
	# no time limit, even if the player came in late at full throttle.
	var v: float = minf(.89,sqrt(maxf(0.,2.*(END-cab.metres))))
	cab.speed = move_toward(cab.speed,v,delta*4.)
	cab.metres = minf(END,cab.metres+cab.speed*delta)
	if cab.metres>=END: cab.speed = 0.
	if elapsed<0.:
		aim()
	else:
		elapsed += delta
		if elapsed>=FLIGHT: grow()
		if elapsed>=FLIGHT+2.: leave()
		else: queue_redraw()

func project(p: Vector3) -> Vector2:
	return game.camera.unproject_position(p)

func arc(start: Vector3, finish: Vector3, t: float) -> Vector3:
	var velocity := (finish-start-GRAVITY*.5*FLIGHT*FLIGHT)/FLIGHT
	return start+velocity*t+GRAVITY*.5*t*t

func _draw():
	if planted: return
	var target: Vector3 = points[chosen]
	var color := Color(Bank.COLORS[town])
	if elapsed<0.:
		for i in 6:
			var at := project(points[i])
			var active := i==chosen
			var radius := size.y*(.038 if active else .022)
			var kind: int = game.service.meadow[i]
			draw_circle(at,radius+2.,Color("18241fe6"),true,-1,true)
			draw_circle(at,radius,Color("ffd27c") if active else Color("fff3cd"),false,3. if active else 1.,true)
			var font := get_theme_default_font()
			draw_string(font,at+Vector2(-20,6),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,40,17,Color("fff4d8"))
			if kind>=0: draw_circle(at+Vector2(0,radius),6.,Color(Bank.COLORS[kind]),true,-1,true)
		for i in 19:
			var point := project(arc(window(),target,FLIGHT*i/19.))
			draw_circle(point,4.,Color("221710ad"),true,-1,true)
			draw_circle(point,2.8,Color("ffe1a0"),true,-1,true)
	else:
		for i in 27:
			var t := maxf(0.,elapsed-.004*i)
			var drift := Vector3(sin(2.4*i),.1*sin(i),cos(2.4*i))*.4*i/27.
			var point := project(arc(released,target+drift,t))
			draw_circle(point,3.6,Color("58391b"),true,-1,true)
			draw_circle(point,2.7,color if i%2 else Color("ffde91"),true,-1,true)
