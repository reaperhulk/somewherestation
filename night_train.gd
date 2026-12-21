extends PanelContainer

# A ceremonial circuit of the live layout. Keep the timetable, queued
# bookings, photo stops and construction completely outside this ride.
const SCORES := [preload("res://audio/sunset.ogg"),preload("res://audio/lamplight.ogg"),preload("res://audio/dawn.ogg")]
const PICNIC_SCORES := [preload("res://audio/hop.ogg"),preload("res://audio/round.ogg")]
const Score = preload("res://lamp_score.gd")
var score: Score
var visits
var day_off := false
var homeward := false
var first_light := false
var coach_opening := false
var ticket := -1
var game
var lines := []
var seen := []
var elapsed := 0.0
var scene := -1
var ride := -1
var before := 0.0
var place: Label
var letter: Label
var reading := false
var pause_button: Button
var history := VBoxContainer.new()

func begin(station, captions: Array, index: int, replay := -1):
	ticket = replay
	game = station
	var ui = game.desk
	if ui.dedication_ticket: ui.dedication_ticket.stop_phrase()
	lines = captions
	seen = captions.duplicate()
	ride = index
	homeward = ride==game.service.picnic.HOMEWARD
	day_off = ride==game.service.charter.DAY_OFF
	first_light = ride==-1 and game.service.charter.lamp_guest>=0
	before = game.evening
	ui.page = "special"
	ui.shade.hide()
	ui.controls.hide()
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE,26)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_top = -118
	add_theme_stylebox_override("panel",ui.box("122826ed",14,15))
	var row := HBoxContainer.new()
	add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(history)
	history.hide()
	place = ui.label(text,"",17,ui.HONEY,true)
	letter = ui.label(text,"",19)
	letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ride==-1 and game.bluff and game.cottonwood and game.bend_stop:
		visits = preload("res://night_visits.gd").new()
		visits.begin(self,row)
	pause_button = ui.button(row,"Pause    ·    Space",toggle_reading,ui.INK)
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var skip: Button = ui.button(row,"Return to ticket    ·    Esc" if ride<0 else "Valley specials    ·    Esc",finish,ui.GREEN)
	skip.focus_mode = Control.FOCUS_NONE
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if homeward: skip.text = "Ticket album    ·    Esc" if ticket>=0 else "Crew picnic    ·    Esc"
	game.reset_view()
	game.clear_water_stop()
	for sequence in game.loading:
		sequence.sync(true,true,false)
	var seats := Vector4(0,1,2,3)
	if homeward:
		seats = Vector4(3,7,2,0)
	elif ride==-1:
		seats = game.party.dedication_profiles(game.service,ui.night_picks)
	coach_opening = homeward or (ride==-1 and ui.night_picks.count(-1)<3)
	var glazing: ShaderMaterial = game.cars[2].boxes.mesh.material
	glazing.set_shader_parameter("occupied",true)
	glazing.set_shader_parameter("profiles",seats)
	game.evening = 0. if ride==0 or day_off else 1.
	game.lighting()
	game.band.stop()
	if day_off:
		game.band.stream = preload("res://audio/day_off.ogg")
	elif homeward:
		game.band.stream = PICNIC_SCORES[ticket%2 if ticket>=0 else int(game.service.picnic.votes.count(1)>=2)]
	elif ride>=0:
		game.band.stream = SCORES[ride]
	elif -1 not in ui.night_picks:
		score = Score.new(game.service.charter,ui.night_picks)
		game.band.stream = score.tune
	if not game.muted:
		resume_music()
	game.whistle()
	advance(0.)

# Freeze the ride clock, including the last lamp and the ticket punch.
# The score resumes at the same musical phrase even after a mute change.
func visiting() -> bool:
	return visits!=null and visits.enabled and scene<3

func toggle_towns():
	if not visits or scene>=3 or game.special!=self: return
	visits.manual = true
	visits.enabled = not visits.enabled
	scene = -1
	frame_ride()

func toggle_reading():
	if game.special!=self: return
	reading = not reading
	if reading:
		game.band.stop()
		game.sounds.stop()
		game.silence_train()
		pause_button.text = "Resume    ·    Space"
		modulate.a = 1.
		var ui = game.desk
		var heading := "Paused    /    %d of 4"%(scene+1)
		if score: heading += "    •    "+score.credit(scene)
		ui.label(history,heading,16,ui.CREAM)
		for i in scene:
			ui.label(history,seen[i][0],17,ui.HONEY,true)
			var line: Label = ui.label(history,seen[i][1],19)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		history.show()
	else:
		history.hide()
		for item in history.get_children():
			history.remove_child(item)
			item.queue_free()
		pause_button.text = "Pause    ·    Space"
		offset_top = -118
		if not game.muted: resume_music()

func resume_music():
	# Follow the scene clock across master mute. The dedication's shorter
	# waltz leaves the last part of the ride to the train alone.
	if not reading and elapsed<game.band.stream.get_length():
		game.band.play(elapsed)

func advance(delta: float):
	if reading: return
	elapsed += delta
	if elapsed>=16.:
		finish()
		return
	if first_light and (elapsed==0. or elapsed>=12.):
		var progress := clampf((elapsed-12.3)*1.4,0.,4.)
		game.scenery.glass.set_shader_parameter("first_light",progress)
		game.scenery.light_goods(game.evening,progress)
		# Two existing lights cover the four lanterns in pairs.
		game.lamps[0].light_energy = 1.62*smoothstep(0.,0.64,progress)
		game.lamps[1].light_energy = 1.62*smoothstep(1.85,2.49,progress)
	frame_ride()
	game.advance_steam(delta)

func frame_ride():
	var shot := int(elapsed/4.)
	if shot!=scene:
		scene = shot
		seen[scene] = lines[scene]
		if visits:
			visits.clear(game)
			visits.button.visible = scene<3
			if scene<3 and not visits.manual:
				visits.enabled = bool(game.service.charter.town_views & (1<<visits.stops[scene]))
			visits.button.text = "V    See train" if visits.enabled else "V    Visit towns"
		if visiting():
			seen[scene] = visits.caption(game.service,scene,lines[scene])
			visits.frame(game,scene)
		elif day_off:
			match scene:
				0: game.tile_view()
				1,2: game.engine_view()
				3: game.postcard_view()
		elif scene==0:
			if coach_opening: game.painted_view()
			elif ride<0: game.number_seven()
			else: game.beside_cab()
		elif scene==3: game.postcard_view()
		elif ride==1: game.engine_view()
		elif scene==1: game.bridge_view()
		else: game.tunnel_view()
		place.text = seen[scene][0]
		letter.text = seen[scene][1]
	var t := smoothstep(0.,4.,fmod(elapsed,4.))
	if visiting():
		visits.pan(game,t)
		if visits.solo: visits.play(game,fmod(elapsed,4.))
	elif day_off:
		relief_camera(t)
	else:
		ride_camera(t)
	if (ride in [0,2] or day_off) and elapsed>1.:
		var dusk := smoothstep(1.,14.,elapsed)
		game.evening = dusk if ride==0 or day_off else 1.-dusk
		game.lighting()
	modulate.a = 1. if reading else 0.77+0.23*smoothstep(0.,0.38,fmod(elapsed,4.))
	game.journey = clampf((elapsed-1.)/14.,0.,1.)
	if coach_opening and scene==0 and not visiting():
		# Follow the painted coach as it rolls away from the platform.
		game.position_train()
		var coach = game.cars[2]
		game.focus = coach.transform*Vector3(0,1.13,0.53)
		game.yaw = coach.rotation.y-lerpf(0.1,0.64,t)
	game.update_view()

func relief_camera(t: float):
	match scene:
		0:
			# Follow the three groups of tiles as the dulcimer sounds.
			game.focus = game.Tiles.FOCUS+Vector3(0,0,lerpf(-0.36,0.,t))
			game.distance = lerpf(0.72,1.45,t)
			game.pitch = 0.045
		1:
			game.distance = lerpf(14.,7.,t)
			game.yaw = lerpf(PI+0.64,PI+0.21,t)
			game.pitch = lerpf(0.83,0.65,t)
		2:
			game.distance = lerpf(7.6,12.,t)
			game.yaw = lerpf(-0.49,-1.18,t)
			game.pitch = lerpf(0.18,0.46,t)
		3:
			game.distance = lerpf(14.,32.,t)
			game.yaw = lerpf(-0.58,-0.24,t)
			game.pitch = lerpf(0.19,0.59,t)

func ride_camera(t: float):
	match scene:
		0:
			if coach_opening:
				game.distance = lerpf(3.45,9.,t)
				game.pitch = lerpf(0.09,0.28,t)
			elif ride<0:
				game.distance = lerpf(6.6,10.,t)
				game.yaw = lerpf(-1.03,-0.49,t)
				game.pitch = lerpf(0.11,0.24,t)
			else:
				game.distance = lerpf(1.86,6.2,t)
				game.yaw = lerpf(-0.58,-0.19,t)
				game.pitch = lerpf(0.105,0.25,t)
		1:
			if ride==1:
				game.distance = lerpf(7.,13.,t)
				game.yaw = lerpf(PI+0.37,PI+0.8,t)
				game.pitch = lerpf(0.62,0.79,t)
			else:
				game.focus = game.TRESTLE.lerp(Vector3(0.5,0.82,-5.36),t)
				game.distance = lerpf(12.5,27.,t)
				game.yaw = lerpf(-0.58,-1.27,t)
				game.pitch = lerpf(0.43,0.76,t)
		2:
			if ride==1:
				game.distance = lerpf(9.,6.6,t)
				game.yaw = lerpf(-0.28,-0.95,t)
			else:
				game.focus.y = lerpf(1.75,0.46,t)
				game.distance = lerpf(16.,14.,t)
				game.yaw = lerpf(-0.52,-0.32,t)
		3:
			if ride==1:
				game.focus = Vector3(-1.1,1.43,5.82)
				game.distance = lerpf(14.,9.,t)
				game.yaw = lerpf(0.23,-0.19,t)
				game.pitch = lerpf(0.41,0.18,t)
			else:
				game.distance = lerpf(19.,14.,t)

func finish():
	if not game or game.special!=self:
		return
	if visits:
		visits.clear(game)
		if visits.glow: visits.glow.queue_free()
	game.special = null
	game.band.stop()
	game.band.stream = preload("res://audio/fair.wav")
	game.sounds.stop()
	game.silence_train()
	game.reset_view()
	if first_light: game.scenery.glass.set_shader_parameter("first_light",4.)
	game.evening = before
	game.lighting()
	game.journey = 0.
	game.travelled = 0.
	var new_tale: bool = ride==-1 and elapsed>=16. and game.service.charter.tales.publish(game.desk.night_picks)
	var new_tile: bool = first_light and elapsed>=16. and game.service.charter.set_tile()
	game.desk.controls.show()
	game.refresh()
	game.update_view()
	hide()
	queue_free()
	if homeward:
		if ticket>=0:
			game.desk.ticket_slot = ticket
			game.desk.open("tickets")
		else:
			var saved: bool = elapsed>=16. and game.service.picnic.punch()
			game.desk.open("picnic")
			if saved: game.store_progress()
		return
	var stamp: bool = ride>=0 and elapsed>=16. and not (game.service.introductions.punched & (1<<ride))
	if stamp:
		game.service.introductions.punched |= 1<<ride
	if new_tale:
		game.desk.read_tale(game.service.charter.tales.number(game.desk.night_picks))
	else:
		game.desk.open("finale" if ride<0 else "specials")
	if stamp or new_tile or new_tale:
		game.store_progress()
