extends "res://site_work.gd"

const Boat = preload("res://timetable_boat.gd")
const PORT_NAMES := ["Bandstand","School","Clinic"]
const WINDOW := .59
var previous_projection: int
var previous_size: float
var boat
var pier
var guide
var title: Label
var call: Label
var push: Button
var next: Button
var controls := []
var stage := 0
var step := 0.
var wind := 0.
var rising := true
var held := false
var flight := 0.
var duration := 0.
var miss := ""
var applause := -1.
var scene_visible := true

# A full Silver Bend booking always finishes the next project. Never
# preempt a fare, photograph, pledge, reserved letter or penciled train.
static func clear_day(s) -> bool:
	return not s.done and s.album.selected<0 and s.district.pledge<0 and s.reminder()<0 and s.letters.draft<0 and s.introductions.invited<0 and s.fair.flags.commission<0

static func offer(s) -> String:
	if s.level>=2 or not clear_day(s) or s.register.entries.is_empty(): return ""
	var trip: Dictionary = s.register.entries[0]
	if trip.day!=s.day-1 or trip.get("train")!="bend": return ""
	match s.stamps[2]:
		1: return "Fountain train" if s.exchange.lineup() else ""
		2: return "Sail the boat" if s.boat_ports<3 else "Clinic train"
		3:
			if s.birds.unlocked(s) and not s.birds.count(): return "Dr. Chen’s birds"
	return ""

static func go(ui):
	if not offer(ui.s) or ui.game.moving: return
	match ui.s.stamps[2]:
		1: travel(ui)
		2:
			if ui.s.boat_ports<3: open_pool(ui)
			else: travel(ui)
		3: ui.open("birds")

static func travel(ui):
	if ui.game.moving or not clear_day(ui.s) or ui.s.stamps[2] not in [1,2]: return
	preload("res://planner.gd").reserve_plan(ui,8,-1,false)
	if ui.s.manifest!=[2,2]: return
	ui.game.act(2)
	ui.game.run_bend()
	if ui.game.moving:
		ui.game.bend_stop.meet_diaz = true
		ui.ride_map.toggle_tour()

static func open_pool(ui):
	var g = ui.game
	if g.moving or g.site_work or ui.s.stamps[2]<2: return
	ui.close()
	g.site_work = new()
	g.site_work.begin(g,0)

func begin(g, i: int):
	game = g
	var ui = g.desk
	stage = ui.s.boat_ports%3
	step = Boat.PORTS[stage]
	if g.bend_stop.boat: g.bend_stop.boat.hide()
	boat = Boat.new()
	boat.make()
	g.add_child(boat)
	boat.sail(step)
	g.bend_stop.town.watch_pool(boat.position)
	# Both locked shots face away from the base board. The open
	# square view on exit needs the foreground cliffs again.
	scene_visible = g.scenery.visible
	g.scenery.hide()
	pier = Model.new()
	g.add_child(pier)
	for j in 5:
		pier.part(Vector3((j-2)*.075,.012,.346),Vector3(.072,.03,.196),"b56531")
	for side in [-1,1]:
		pier.part(Vector3(.182*side,.086,.306),Vector3(.035,.17,.035),pier.BRASS,Vector3.ZERO,1)
		pier.part(Vector3(.182*side,.176,.306),Vector3.ONE*.056,"f7cb47",Vector3.ZERO,2)
	pier.part(Vector3(0,.17,.408),Vector3(.018,.31,.018),pier.IRON)
	pier.part(Vector3(.103,.268,.392),Vector3(.208,.146,.014),"ce2c1a",Vector3(1.21,0,0))
	pier.part(Vector3(.095,.284,.389),Vector3(.069,.069,.009),"fff3ba",Vector3(1.21,0,0))
	pier.finish()
	guide = Model.new()
	g.add_child(guide)
	for j in 33: guide.part(Vector3.ZERO,Vector3(.032,.012,.032),"ffdf83",Vector3.ZERO,1)
	guide.finish(true)
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	title = ui.label(stack,"",19,ui.HONEY,true)
	call = ui.label(stack,"",17,ui.CREAM)
	var row := HBoxContainer.new()
	stack.add_child(row)
	push = ui.button(row,"Hold Space    /    Blow",func(): pass,ui.RED)
	push.button_down.connect(charge)
	push.button_up.connect(release)
	controls = [push,ui.button(row,"←    Less",adjust.bind(-1)),ui.button(row,"More    →",adjust.bind(1)),ui.button(row,"Return    Sail",launch),ui.button(row,"H    Aim",aim)]
	next = ui.button(row,"",continue_trip,ui.RED)
	ui.button(row,"Esc    Leave",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_bottom = -18
	offset_top = -146
	game.reset_view()
	# A parallel overhead view keeps the tall central bowl from hiding
	# the boat on the back half of the pool.
	previous_projection = game.camera.projection
	previous_size = game.camera.size
	game.camera.size = 3.25
	game.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	game.focus = Boat.WATER
	game.pitch = 1.558
	game.yaw = 0.
	game.distance = 4.68
	game.update_view()
	game.frame_shadows()
	refresh()

func needed() -> float:
	return fposmod(Boat.PORTS[stage+1]-step,16.)

func on_target() -> bool:
	return absf(wrapf(step+wind-Boat.PORTS[stage+1],-8.,8.))<=WINDOW

func refresh():
	var done := stage==3
	for b in controls:
		b.visible = not done
		b.disabled = duration>0.
	next.visible = done
	pier.visible = not done
	guide.visible = not done and wind>0. and not duration
	if done:
		title.text = "Ramón’s timetable    /    3 of 3 stops"
		restore_lens()
		game.focus = Boat.spot(15.,.48)+Vector3.UP*.265
		game.pitch = .36
		game.yaw = -.48
		game.distance = 2.85
		game.update_view()
		game.frame_shadows()
		call.text = "“Dr. Chen needs a train for the nurses and their supplies. Shall we try a bigger timetable?”" if game.service.stamps[2]==2 else "“Made all three stops and kept the timetable dry!”    — Ramón"
		next.text = "Return    Bring the clinic train" if game.service.stamps[2]==2 and clear_day(game.service) else "Return    Silver Bend"
		return
	title.text = "Ramón’s timetable    /    Stop %d of 3    •    %s"%[stage+1,PORT_NAMES[stage]]
	pier.position = Boat.spot(Boat.PORTS[stage+1],.59)
	pier.rotation.y = Boat.PORTS[stage+1]*TAU/16.
	if duration:
		call.text = "Sailing to the "+PORT_NAMES[stage].to_lower()+"…"
		return
	call.text = miss+"Hold Space to blow. Release when the gold trail ends at the red flag. Or use ← → and Return."
	if not guide.visible: return
	var count := mini(32,ceili(wind*2.))
	var batch: MultiMesh = guide.batches[1]
	batch.visible_instance_count = count+1
	for j in count+1:
		var end := j==count
		var radius := .098 if end else .028
		var pos := Boat.spot(step+wind*(j+1)/(count+1))
		batch.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3(radius,.021,radius)),pos+Vector3.UP*.013))
	if on_target(): call.text = "On course    •    Release Space or press Return to sail."

func can_launch() -> bool:
	return not duration and stage<3

func charge():
	if not can_launch(): return
	held = true
	rising = wind<16.

func release():
	if held:
		held = false
		launch()

func aim():
	if not can_launch(): return
	held = false
	wind = needed()
	refresh()

func adjust(direction: int):
	if not can_launch(): return
	held = false
	wind = clampf(wind+direction*.5,0.,16.)
	refresh()

func launch():
	if not can_launch() or not wind: return
	held = false
	duration = .62+wind*.119
	flight = 0.
	miss = ""
	game.desk_sound(preload("res://audio/atlas_bell.wav"),.9)
	refresh()

func salute(delta: float):
	applause += delta
	var a := smoothstep(0.,.42,applause)*(1.-smoothstep(1.17,1.74,applause))
	var b := smoothstep(.17,.57,applause)*(1.-smoothstep(1.42,1.94,applause))
	game.bend_stop.town.watch_pool(boat.position,a*(.91-.09*cos(applause*TAU*2.)),b)
	if applause>=1.94:
		applause = -1.
		set_process(false)

func _process(delta):
	if applause>=0.:
		salute(delta)
		return
	if held:
		var phase := fposmod((wind if rising else 32.-wind)+delta*5.,32.)
		rising = phase<16.
		wind = phase if rising else 32.-phase
		refresh()
	if not duration: return
	flight = minf(flight+delta,duration)
	var t := flight/duration
	boat.sail(step+wind*t*(2.-t),sin(t*PI*5.)*.15*(1.-t))
	game.bend_stop.town.watch_pool(boat.position)
	if flight<duration: return
	duration = 0.
	if on_target():
		stage += 1
		step = Boat.PORTS[stage]
		if stage>game.service.boat_ports:
			game.service.boat_ports = stage
			game.store_progress()
		if stage==3: applause = 0.
		game.desk_sound(game.CHECK_MARK)
	else:
		step = fposmod(step+wind,16.)
		miss = "Try again.    "
	boat.sail(step)
	game.bend_stop.town.watch_pool(boat.position)
	wind = 0.
	refresh()

func handle(event):
	if not event is InputEventKey or event.echo: return
	if event.keycode==KEY_SPACE:
		if event.pressed: charge()
		else: release()
	elif event.pressed:
		match event.keycode:
			KEY_LEFT: adjust(-1)
			KEY_RIGHT: adjust(1)
			KEY_H: aim()
			KEY_ENTER,KEY_KP_ENTER:
				if stage==3: continue_trip()
				else: launch()
			KEY_ESCAPE: leave(false)

func continue_trip():
	if stage!=3: return
	var ui = game.desk
	var ride: bool = ui.s.stamps[2]==2 and clear_day(ui.s)
	leave(false)
	if ride: travel(ui)
	else: ui.open("bend")

func restore_lens():
	game.camera.size = previous_size
	game.camera.projection = previous_projection

func leave(_keep: bool):
	if game.site_work!=self: return
	# Input can dismiss the visit before this frame’s processing pass.
	set_process(false)
	restore_lens()
	game.scenery.visible = scene_visible
	game.site_work = null
	game.bend_stop.place_boat(game.service)
	if not game.service.boat_ports: game.bend_stop.town.watch_pool(Boat.WATER)
	boat.free()
	pier.free()
	guide.free()
	hide()
	queue_free()
	game.desk.controls.show()
	game.bend_stop.fountain_view(game)
	game.update_view()
	game.frame_shadows()
	game.desk.update()
