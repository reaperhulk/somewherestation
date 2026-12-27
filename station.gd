extends Node3D

const Model = preload("res://model.gd")
const Counter = preload("res://counter.gd")
var scenery := Model.new()
const Timetable = preload("res://depot_timetable.gd")
var timetable: Timetable
var timetable_hint := false
var tunnel := preload("res://tunnel.gd").new()
# The goods-door camera lifts Main Street away as one assembly.
# Child visibility (fair stalls, photographs and dusk lamps) stays intact.
var town := Node3D.new()
const MainStreet = preload("res://main_street.gd")
var street: MainStreet
const Playbill = preload("res://playbill.gd")
var playbill: Playbill
var ribbon := QuadMesh.new()
var woodsmoke := ShaderMaterial.new()
var gallery
var party := preload("res://travelers.gd").new()
var cargo := preload("res://freight.gd").new()
var loading := []
var platform_mode := false
var watching_return := false
var platform_light := OmniLight3D.new()
const SAVE := "user://station.cfg"
const RECOVERY := "user://station.recovery.cfg"
var recovered := false
var unreadable := false
var persist := true
var service = preload("res://service.gd").new()
var semaphores := preload("res://semaphores.gd").new()
var path := Curve3D.new()
const Bluff = preload("res://red_bluff.gd")
var bluff: Bluff
var homestead: Bluff

func west_land() -> Bluff:
	return bluff if bluff else homestead

var landing: MeshInstance3D
const Cottonwood = preload("res://cottonwood.gd")
var cottonwood: Cottonwood
const Branch = preload("res://branch.gd")
const East = preload("res://cottonwood_line.gd")
var east: East
const Flats = preload("res://cider_flats.gd")
var flats: Flats
const Through = preload("res://through_train.gd")
var through: Through
var canyon: Through
var flyer: Through
const Clockwork = preload("res://clockwork.gd")
var music_box: Clockwork
const Bend = preload("res://silver_bend.gd")
const Works = preload("res://creek_works.gd")
const PaperRound = preload("res://paper_round.gd")
var rounds
var works
var conductor
var curtain_call
var bend_stop: Bend
var survey_staffed := false
var survey: Node3D

var cars := []
const Flatcar = preload("res://flatcar.gd")
const WaterWagon = preload("res://water_wagon.gd")
var water_wagon: WaterWagon
const TransferCar = preload("res://transfer_car.gd")
var transfer_car: TransferCar
var return_car: TransferCar
var return_start := 0.
var wagon_visit := preload("res://wagon_visit.gd").new()
const MarketCar = preload("res://market_car.gd")
var market_car: MarketCar
const SpareCar = preload("res://spare_car.gd")
var spare_car: SpareCar

var mechanism := preload("res://motion.gd").new()
var sounds := AudioStreamPlayer.new()
var desk_voices: Array[AudioStreamPlayer] = []
const TAG = preload("res://audio/tag.wav")
const CHECK_MARK = preload("res://audio/check_mark.wav")
const LOOP_MARK = preload("res://audio/loop_mark.wav")
const LEAF = preload("res://audio/leaf.wav")
const UNFOLD = preload("res://audio/unfold.wav")
const PUNCH = preload("res://audio/punch.wav")
const LIFT = preload("res://audio/lift.wav")
const SET_DOWN = preload("res://audio/set_down.wav")
const ROLL_BACK = preload("res://audio/roll_back.wav")
var band := AudioStreamPlayer.new()
var band_latency := 0.0
var muted := false
var chime := preload("res://clock_chime.gd").new()
var ambience := preload("res://ambience.gd").new()
var travelled := 0.0
var porch := -1
var street_mode := false:
	set(value):
		if value!=street_mode:
			leave_porch()
			street_mode = value
			scenery.cutaway(value,false)
			for car in cars:
				car.visible = not value
			sync_platform()
var cab_view := false:
	set(value):
		if cab_view and not value and not street_mode and not platform_mode and scenery.cut_open:
			scenery.cutaway(false)
		if cab_view!=value: last_focus = Vector3.INF
		cab_view = value
var fireman_view := false
const ROD_FOCUS := [Vector3(.27,.68,.49),Vector3(-.39,.604,.675),Vector3(.94,.60,.65),
	Vector3(-1.24,1.255,.545),Vector3(-.51,1.258,.41),Vector3(-1.09,.718,.712)]
var rod_view := 0
var running_gear := false:
	set(value):
		if running_gear and not value and not street_mode and not platform_mode and scenery.cut_open:
			scenery.cutaway(false)
		if running_gear!=value: last_focus = Vector3.INF
		if not value: rod_view = 0
		running_gear = value
var bell_mode := false
var stack_mode := false
var valve_mode := false
var dome_mode := false:
	set(value):
		if not value:
			valve_mode = false
			stack_mode = false
			bell_mode = false
		dome_mode = value
const PILOT_FOCUS := Vector3(-1.956,.562,0.)
var link_mode := false
var lamp_mode := false:
	set(value):
		if not value: link_mode = false
		lamp_mode = value
var underframe_view := false
var tender_mode := false:
	set(value):
		if tender_mode and not value and not street_mode and not platform_mode and scenery.cut_open:
			scenery.cutaway(false)
		if tender_mode!=value: last_focus = Vector3.INF
		if not value:
			underframe_view = false
			if tender_mode: cars[1].bunker.pressed = Vector2.INF
		tender_mode = value
# -1 off, 0 full car, 1 leading pair, 2 trailing pair.
var coach_shot := -1:
	set(value):
		if coach_shot>=0 and value<0 and not street_mode and not platform_mode and scenery.cut_open:
			scenery.cutaway(false)
		if value!=coach_shot: last_focus = Vector3.INF
		coach_shot = value
var pilot_mode := false
var follow := false:
	set(value):
		if follow!=value:
			coach_shot = -1
			dome_mode = false
			lamp_mode = false
			tender_mode = false
			pilot_mode = false
			running_gear = false
			cab_view = false
			fireman_view = false
			follow = value
			scenery.ride(value)
const PARKED := 3.55
var engine_bell := preload("res://engine_bell.gd").new()
var rail_sound := preload("res://rail_sound.gd").new()
var record_train := false
const CAR_OFFSETS := [0.0, 2.91, 5.79, 9.34]
var camera := Camera3D.new()
var view_book := preload("res://view_book.gd").new()
var tabletop := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var focus := Vector3(0,1,1)
var yaw := -0.31
var pitch := 0.59
var distance := 48.5
const FirstBells = preload("res://first_bells.gd")
var special
var projection
var journey := 0.0
var moving := false
const Driving = preload("res://driving.gd")
var order_signals := true
var driver: Driving
var stop_report := ""

func drive(with_seeds := false, play_flags := false, lesson := Driving.Lesson.NONE,recipient := -1,guest := false):
	if moving or driver or desk.page!="" or not Driving.available(service): return
	if play_flags and Driving.Pennants.offers(service,service.manifest).is_empty(): return
	driver = Driving.new()
	driver.order_to = recipient
	driver.guest_loader = guest
	driver.order_from = service.manifest[0]
	if play_flags: driver.pennants = Driving.Pennants.new()
	driver.rehearsal = lesson==Driving.Lesson.BAND
	driver.guided = lesson==Driving.Lesson.FIRST
	driver.bay_local = lesson==Driving.Lesson.SPARE
	driver.seed_start = with_seeds
	driver.begin(self)

var construction := false
var noon_arrival := -1
var planting := false
var evening := 0.0
var sunset := false
var lamps := []
var buttons := []
var darkroom := preload("res://darkroom.gd").new()
var desk := preload("res://desk.gd").new()
var display := preload("res://display_options.gd").new()
var nocturne
var polka
var waltz
var first_visit := -1
const SurveyVisit = preload("res://survey_visit.gd")
const RanchVisit = preload("res://ranch_visit.gd")
const SiteWork = preload("res://site_work.gd")
const FutureWorks = preload("res://future_works.gd")
const SewingClass = preload("res://sewing_class.gd")
const WireVisit = preload("res://wire_visit.gd")
const FountainVisit = preload("res://fountain_visit.gd")
const RainVisit = preload("res://rain_visit.gd")
var site_work: SiteWork

func show_first_site(town_index: int):
	if town_index==2:
		bend_view()
		return
	reset_view()
	focus = Vector3(-13.85,.55,5.58) if town_index==0 else Vector3(20.1,.72,0)
	distance = 6.4 if town_index==0 else 8.
	pitch = .32 if town_index==0 else .44
	yaw = -.65 if town_index==0 else .3

var new_pennant := -1
var porch_music := preload("res://porch_music.gd").new()
var quality := 1
var args := OS.get_cmdline_user_args()
var frame := 0
var times := []
var last := 0
var peak_calls := 0
var peak_faces := 0
var warmup_ms := 0
var warmup_draws := 0
var capture_failed := false

func _ready():
	add_child(town)
	add_child(scenery)
	add_child(semaphores)
	scenery.landscape(path)
	scenery.counter = Counter.new()
	scenery.add_child(scenery.counter)
	woodsmoke.shader = preload("res://woodsmoke.gdshader")
	woodsmoke.set_shader_parameter("grit",preload("res://art/grit.png"))
	ribbon.subdivide_depth = 11
	ribbon.material = woodsmoke
	scenery.light_stoves(ribbon)
	add_child(rail_sound)
	rail_sound.build(path,scenery.track,PARKED,CAR_OFFSETS)
	add_child(tunnel)
	add_child(party)
	party.travelers()
	platform_light.position = Vector3(2.25,2.9,4.5)
	platform_light.omni_range = 5.7
	platform_light.light_energy = 2.9
	platform_light.light_color = Color("ffe1bb")
	platform_light.hide()
	add_child(platform_light)
	add_child(cargo)
	cargo.bind_platform(scenery.mail_batch.mesh.material)
	cargo.baggage()
	for i in CAR_OFFSETS.size():
		var car := Model.new()
		add_child(car)
		if i==1:
			car.tender()
		else:
			car.rolling_stock(i==0,i==3)
		cars.append(car)
	for i in 2:
		loading.append(preload("res://boarding.gd").new(party if i==0 else cargo,cars[i+2],i==1))
	cars[0].add_child(mechanism)
	rail_sound.fit_whistle(cars[0])
	engine_bell.fit(cars[0])
	sounds.volume_db = -12
	add_child(sounds)
	band.volume_db = -14
	band.stream = preload("res://audio/fair.wav")
	add_child(band)
	add_child(porch_music)
	add_child(ambience)
	add_child(chime)
	chime.position = scenery.platform.FACE
	add_child(camera)
	camera.fov = 37
	get_viewport().size_changed.connect(scale_view)
	camera.attributes = CameraAttributesPractical.new()
	camera.environment = Environment.new()
	var env := camera.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("30212a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d6e1ff")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var base := MeshInstance3D.new()
	# The inside of one box supplies both the tabletop and its distant sky.
	var studio := BoxMesh.new()
	studio.size = Vector3(256,160,256)
	tabletop.shader = preload("res://studio.gdshader")
	tabletop.set_shader_parameter("horizon",preload("res://art/horizon.png"))
	base.mesh = studio
	base.material_override = tabletop
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.position.y = 80-2.31
	add_child(base)
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-55,0)
	sun.light_color = Color("ffe7c8")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75
	for x in [-2.9,0.82]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffac52")
		lamp.omni_range = 3.4
		lamp.position = Vector3(x,1.74,5.85)
		lamps.append(lamp)
		add_child(lamp)
	sunset = "--dusk" in args
	evening = float(sunset)
	lighting()
	persist = not ("--bench" in args or "--smoke" in args or "--portrait" in args or "--integration" in args)
	if persist:
		quality = service.try_restore(SAVE)
		if quality<0:
			quality = service.try_restore(RECOVERY)
			recovered = quality>=0
			if not recovered:
				quality = 1
				unreadable = FileAccess.file_exists(SAVE) or FileAccess.file_exists(RECOVERY)
		if service.mail_open:
			scenery.show_mail(service.replies_count(),service.postmarks.mask,service.postmarks.rounds.stars())
		scenery.show_lamps(service.stars)
		semaphores.install(path,service.line.built)
		if service.garden.funded:
			grow_garden()
		if service.level>0:
			build_shop(service.level)
	add_child(desk)
	desk.build(self)
	desk.add_child(darkroom)
	darkroom.build(self)
	buttons = desk.actions
	if persist:
		var prefs := ConfigFile.new()
		if prefs.load("user://options.cfg")==OK:
			view_book.restore(prefs.get_value("camera","favorites",[]))
			muted = prefs.get_value("audio","muted",false)==true
			var level = prefs.get_value("audio","ambience",1)
			if level is int and level in range(3):
				ambience.level = level
			display.restore(prefs,get_window())
			var music = prefs.get_value("audio","porch",1)
			if music is int and music in range(3): porch_music.level = music
			var tier = prefs.get_value("video","tier",quality)
			if tier is int and tier in range(3):
				quality = tier
	if "--eco" in args:
		quality = 0
	if "--ultra" in args:
		quality = 2
	if "--bench" in args and "--smaa" in args:
		display.smoothing = "SMAA"
	configure()
	refresh()
	update_view()
	scenery.crane.align(scenery.platform.parts,cars[1].transform)
	scenery.crane.indicate(scenery.platform.parts,0.5 if service.done & 4 else 1.)
	mechanism.smoke.prime(cars[0].transform)
	if persist:
		ambience.mix_at(evening,not muted)
		desk.cover.show_cover()
	if "--portrait" in args:
		desk.controls.hide()
		follow = true
		pitch = 0.28
		distance = 10
		yaw = -0.52
		for i in 18:
			await RenderingServer.frame_post_draw
		save_capture("engine.png")
		distance = 6
		yaw = -0.17
		pitch = 0.14
		update_view()
		for i in 6:
			await RenderingServer.frame_post_draw
		save_capture("cab.png")
		for opposite in [false,true]:
			beside_cab(opposite)
			for i in 5: await RenderingServer.frame_post_draw
			save_capture("window-fireman.png" if opposite else "window-engineer.png")
		for low in [false,true]:
			tender_view(low)
			for i in 5: await RenderingServer.frame_post_draw
			save_capture("bunker-trucks.png" if low else "bunker-top.png")
		# Hold the same frame after the coach clears the ticket counter.
		set_process(false)
		reset_view()
		desk.reserve(0,0)
		desk.reserve(1,0)
		act(2)
		act(3)
		_process(4.5)
		for i in 3: depot_view()
		_process(.7)
		desk.controls.hide()
		for phase in ["day","dusk"]:
			evening = 0. if phase=="day" else 1.
			lighting()
			update_view()
			for i in 5: await RenderingServer.frame_post_draw
			save_capture("office-%s.png"%phase)
		get_tree().quit(int(capture_failed))
	if "--smoke" in args:
		for i in 4:
			act(i)
		if not moving or service.day!=2 or service.funds!=16:
			get_tree().quit(1)
			return
		act(4)
		_process(7.0)
		if not moving or mechanism.last_beat<=0:
			get_tree().quit(1)
			return
		_process(7.1)
		if moving or service.level!=1 or service.funds!=0 or buttons[0].disabled:
			get_tree().quit(1)
			return
		# Check the release importer preserves the PCM boundaries used by the songbook.
		var song = service.orchard
		song.order = [5,4,3,2,1,0]
		song.listen(self)
		if not porch_music.playing or not is_equal_approx(porch_music.stream.get_length(),25.2):
			get_tree().quit(1)
			return
		await get_tree().create_timer(.15).timeout
		porch_music.silence()
		await get_tree().create_timer(.35).timeout
		print("Station ready")
		get_tree().quit()

func toggle_sound():
	muted = not muted
	if desk.fiddle: desk.fiddle_caption()
	ambience.mix_at(evening,persist and not muted)
	if muted:
		porch_music.silence()
		chime.silence()
		if desk.mandolin:
			for voice in desk.mandolin.voices: voice.stop()
		for voice in desk_voices: voice.stop()
		if landmarks[2] and landmarks[2].chimes: landmarks[2].chimes.stop(landmarks[2])
		if bluff and bluff.rack: bluff.rack.silence()
		sounds.stop()
		band.stop()
		silence_train()
	elif special:
		special.resume_music()
	else:
		play_effect(preload("res://audio/clack.wav"))
	save_options()

func cycle_ambience():
	chime.silence()
	ambience.level = (ambience.level+1)%3
	ambience.mix_at(evening,persist and not muted)
	save_options()

func save_options():
	if not persist:
		return
	var prefs := ConfigFile.new()
	prefs.set_value("camera","favorites",view_book.slots)
	prefs.set_value("audio","muted",muted)
	prefs.set_value("audio","ambience",ambience.level)
	display.store(prefs)
	prefs.set_value("audio","porch",porch_music.level)
	prefs.set_value("video","tier",quality)
	if prefs.save("user://options.cfg")!=OK:
		desk.instruction.text = "Could not save preferences. Check free disk space."
		if desk.page!="":
			desk.copy(desk.instruction.text)

func exit_game():
	if store_progress():
		get_tree().quit()

func restart():
	if not persist:
		return
	var fresh = preload("res://service.gd").new()
	if service.save_game("user://station.previous.cfg",quality)!=OK or fresh.save_game(RECOVERY,quality)!=OK or fresh.save_game(SAVE,quality)!=OK:
		desk.copy("Could not save the backup or new game. Check free disk space.")
		return
	get_tree().reload_current_scene()

func store_progress() -> bool:
	if not persist: return true
	var backup := "" if recovered or unreadable else RECOVERY
	if service.save_game(SAVE,quality,backup)!=OK:
		if desk.page!="":
			desk.copy("Could not save. Check free disk space.")
		desk.instruction.text = "Could not save. Check free disk space."
		return false
	recovered = false
	unreadable = false
	return true

func whistle_ready() -> bool:
	if (persist or record_train) and not muted: return not rail_sound.valve.playing
	return mechanism.smoke.clock>=mechanism.smoke.busy_until

func whistle(short_call := false) -> bool:
	var audible := (persist or record_train) and not muted
	var smoke = mechanism.smoke
	if short_call and not whistle_ready(): return false
	smoke.pull(short_call)
	if audible: rail_sound.whistle(short_call)
	return true

# A page can settle while the punch closes. Skip excess taps rather
# than cutting a sample in half or taking over the station bell.
func desk_sound(sample: AudioStream, pitch := 1.0):
	if muted or not (persist or record_train): return
	var player: AudioStreamPlayer
	for voice in desk_voices:
		if not voice.playing:
			player = voice
			break
	if not player:
		if desk_voices.size()>=2: return
		player = AudioStreamPlayer.new()
		add_child(player)
		desk_voices.append(player)
	player.stream = sample
	player.volume_db = -21 if sample==LEAF or sample==UNFOLD or sample==TAG else -15
	player.pitch_scale = pitch
	player.play()

func play_effect(sample: AudioStream):
	if persist and not muted:
		sounds.stream = sample
		sounds.play()

func westbound() -> bool:
	return bluff!=null and bluff.active

func run_bend():
	if moving or not bend_stop or not Bend.eligible(service): return
	desk.close()
	bend_stop.start(self)
	act(3)
	engine_view()
	update_view()

func bend_view():
	reset_view()
	focus = BEND_CENTER
	distance = 13.4
	pitch = .69
	yaw = -.15
	update_view()

func wind_box():
	reset_view()
	focus = Clockwork.CENTER+Vector3.UP*.069
	distance = 1.16
	pitch = .52
	yaw = PI+.32
	music_box.wind(service.little,self)
	update_view()

func run_through():
	if moving or not bluff or not east or not Through.eligible(service): return
	desk.close()
	if not through:
		through = Through.new()
		add_child(through)
		through.build(self)
	through.start(self)
	var passenger: int = service.manifest[0]
	# The second audience still gets its own ending. The duet plays
	# only on later visits, so check the letters before today's stamp.
	var duet: bool = service.players.paired(service.players.play())
	act(3)
	if (persist or record_train) and moving:
		# Dispatch records the audience and advances to the next play.
		# Use today's dated letter for both the premiere and any encores.
		var letter: int = service.players.dates.find(service.day-1)
		if letter>=0: service.players.perform(self,letter,0.,duet)
		else: porch_music.begin(self,Through.score(passenger))
	engine_view()
	update_view()

func run_mail():
	if moving or not bluff or not bend_stop or not Through.mail_ready(service): return
	desk.close()
	if not canyon:
		canyon = Through.new()
		add_child(canyon)
		canyon.build_mail(self)
	canyon.start(self)
	act(3)
	if (persist or record_train) and moving: Through.play_mail(self)
	engine_view()
	update_view()

func run_flyer():
	if moving or not east or not bend_stop: return
	if not service.seeds.ready(service) and not desk.chapter.board.Early.flyer(service): return
	desk.close()
	if not flyer:
		flyer = Through.new()
		add_child(flyer)
		flyer.build_flyer(self)
	flyer.start(self)
	act(3)
	engine_view()
	update_view()

func branch_line() -> Branch:
	if flyer and flyer.active: return flyer
	if canyon and canyon.active: return canyon
	if through and through.active: return through
	if bend_stop and bend_stop.active: return bend_stop
	if flats and flats.active: return flats
	if east and east.active: return east
	return bluff if westbound() else null

func plate_view():
	reset_view()
	focus = Flats.Lunch.PLATE
	distance = .72
	pitch = .49
	yaw = -.21
	update_view()

func reading_lunch() -> bool:
	return not follow and not moving and (focus.is_equal_approx(Flats.Lunch.BOOK) or focus.is_equal_approx(Flats.Lunch.PLATE)) and flats and flats.lunch and flats.lunch.recipes>0

var recipe_press := Vector2.INF

func turn_recipe():
	if flats.lunch.flip():
		desk_sound(LEAF)
		flats.lunch.turn.tween_callback(desk.update)

func recipe_hit(pixel: Vector2) -> bool:
	if focus.is_equal_approx(Flats.Lunch.PLATE):
		var plate := Flats.Lunch.PLATE
		var point = Plane(Vector3.UP,plate.y).intersects_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
		return point!=null and point.distance_squared_to(plate)<.162*.162
	var spine := Flats.Lunch.BOOK
	var hit = Plane(Vector3.UP,spine.y).intersects_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
	return hit!=null and absf(hit.x-spine.x)<.21 and absf(hit.z-spine.z)<.13

func recipes_view():
	reset_view()
	focus = Flats.Lunch.BOOK
	distance = .64
	pitch = 1.19
	yaw = -.09
	update_view()

func visiting_child() -> bool:
	return not moving and not follow and focus.is_equal_approx(Flats.Lunch.SMALL) and flats and flats.lunch and flats.lunch.visitor

func little_chair_view():
	reset_view()
	focus = Flats.Lunch.SMALL
	distance = 2.04
	pitch = .33
	yaw = -.16
	update_view()

func lunch_view():
	reset_view()
	var n: int = flats.lunch.guests if flats.lunch else 3
	focus = Flats.Lunch.VIEWS[n-1]
	distance = [2.32,2.73,3.28][n-1]
	pitch = .415 if n<3 else .49
	yaw = -.31
	update_view()

func counter_view_flats():
	reset_view()
	focus = Vector3(39.05,.85,1.72)
	distance = 4.63 if flats and flats.lunch else 5.04
	pitch = .297 if flats and flats.lunch else .145
	yaw = -.26
	update_view()

func packing_view(dock: bool):
	reset_view()
	focus = Flats.LOADING_DOCK if dock else Flats.WAGON_DOORS
	yaw = -.29 if dock else (-.69 if flats.stage>=2 else -1.26)
	pitch = .19 if dock else .41
	distance = 7.46 if dock else 8.18
	update_view()

func flats_view():
	reset_view()
	focus = Vector3(43.2,1.,0.)
	yaw = -.46
	pitch = .68
	distance = 21.
	update_view()

func run_east(harvest := false, water := false):
	if moving or not east or not East.eligible(service): return
	if water and not flats: return
	desk.close()
	if water: flats.start(self)
	else: east.start(self)
	east.harvest = harvest and service.orchard.count()==6
	act(3)
	engine_view()
	update_view()

func run_west(ride := true, halt := false):
	if moving or not bluff: return
	if halt:
		if service.juniper.booking(service)<0: return
	elif not Bluff.eligible(service): return
	desk.close()
	bluff.start(self,halt)
	var street = service.bluff_street
	var shop: int = street.TRAINS.find(service.manifest[0]*3+service.manifest[1])
	act(3)
	if (persist or record_train) and moving:
		porch_music.depart(self,street.count(),halt,shop if shop>=0 and street.dates[shop] else -1)
	if ride: engine_view()
	update_view()

func halt_view():
	reset_view()
	focus = HALT_CENTER
	distance = 8.5
	pitch = .22
	yaw = PI*.5-.39
	update_view()

func print_view():
	reset_view()
	focus = bluff.portrait.global_position + Vector3.UP*.065
	distance = 2.57
	pitch = .08
	yaw = PI*.5-.09
	update_view()

func receipt_view():
	reset_view()
	focus = bluff.portrait.receipt.global_position
	distance = 1.99
	pitch = .05
	yaw = -PI*.5+.13
	update_view()

func print_side() -> int:
	if moving or follow or not bluff or not bluff.portrait or not bluff.portrait.receipt: return 0
	if focus.is_equal_approx(bluff.portrait.receipt.global_position): return -1
	if focus.is_equal_approx(bluff.portrait.global_position+Vector3.UP*.065): return 1
	return 0

func juniper_clock_view():
	reset_view()
	focus = western_clock()
	distance = 1.24
	pitch = .033
	yaw = PI*.5-.12
	update_view()

func at_puppy() -> bool:
	return not moving and not follow and bluff and bluff.party and service.juniper.signatures()==4 and focus.is_equal_approx(bluff.party.to_global(Vector3(.015,.215,.43)))

const CALL_FOCUS := Vector3(0,.66,.33)

func at_concert() -> bool:
	return not moving and not follow and bluff and bluff.party and service.juniper.calls.days.size()==4 and focus.is_equal_approx(bluff.party.to_global(CALL_FOCUS))

func concert_view():
	reset_view()
	focus = bluff.party.to_global(CALL_FOCUS)
	distance = 5.95
	pitch = .135
	yaw = PI*.5
	update_view()
	play_calls()

func stop_calls():
	if bluff and bluff.party and bluff.party.greeting==bluff.party.CONCERT: bluff.party.stop_visit()
	if porch_music.stream is AudioStreamPlaylist: porch_music.silence()

func play_calls():
	var calls = service.juniper.calls
	bluff.party.perform(calls.order)
	if persist or record_train:
		sounds.stop()
		porch_music.begin(self,calls.tune())

func puppy_view():
	reset_view()
	var party = bluff.party
	party.visit(party.GROUP)
	focus = party.to_global(Vector3(.015,.215,.43))
	distance = 1.18
	pitch = .18
	yaw = PI*.5-.32
	update_view()

var rosa

func portrait_session():
	if moving or rosa or service.juniper.party()!=4 or not bluff or not bluff.party: return
	rosa = preload("res://rosa.gd").new()
	add_child(rosa)
	rosa.begin(self)

func picnic_pair_view(i: int,j: int):
	reset_view()
	var party = bluff.party
	party.visit(party.GROUP)
	var center: float = (party.spot(i)+party.spot(j))*.5
	focus = Vector3(-34.83,1.29,-center)
	distance = 3.1
	pitch = .15
	yaw = PI*.5+.09*center
	update_view()

func picnic_view(i := -1):
	reset_view()
	var group := i<0
	var party = bluff.party
	party.visit(party.GROUP if group else i)
	if group: porch_music.begin(self,porch_music.JUNIPER)
	focus = Vector3(-34.83,1.57 if group else 1.20,0. if group else -party.spot(i))
	distance = 5.55 if group else 2.82
	pitch = .15 if group else .19
	yaw = PI*.5 if group else PI*.5+.12*party.spot(i)
	update_view()

const Dance = preload("res://harvest_dance.gd")
var dance: Dance

func harvest_dance():
	if moving or service.orchard.count()!=6 or porch_music.unavailable(self): return
	reset_view()
	service.orchard.listen(self)
	dance = Dance.new()
	add_child(dance)
	dance.gather_dancers(service.orchard,porch_music)
	focus = dance.CENTER+Vector3.UP*.58
	distance = 5.2
	pitch = .42
	yaw = .09
	update_view()

func clear_dance():
	if dance:
		if porch_music.stream==dance.tune: porch_music.silence()
		dance.free()
		dance = null

func works_view():
	reset_view()
	focus = view_book.WORKS_FOCUS
	distance = 5.3
	pitch = .54
	yaw = 3.06
	update_view()

func orchard_view(i := -1):
	reset_view()
	focus = Vector3(26.88,.65,.45) if i<0 else cottonwood.tree_at(i)+Vector3(.19,.37,.41)
	distance = 7.65 if i<0 else (2.4 if i%2 else 1.65)
	pitch = .69 if i<0 else .31
	yaw = .87 if i<0 else (1.23 if i%2 else -1.16)
	update_view()

func players_view():
	reset_view()
	if not porch_music.playing or porch_music.school_edition()<0:
		porch_music.school(self,2)
	focus = view_book.PLAYERS_FOCUS
	distance = 1.85
	pitch = .12
	yaw = -.18
	update_view()

const PennyWhistle = preload("res://penny_whistle.gd")
var paper_hint := false

const PaperPorch = preload("res://paper_porch.gd")
var paper_porch: PaperPorch
var porch_hint := false
var homework := [null,null,null]

const PRINT_TITLES := ["","Paper Creek","Glass Moon"]
const PRINT_SCORES := ["","res://audio/paper_creek.wav","res://audio/glass_moon.wav"]
var print_song: AudioStream
var print_site := -1

func stop_print_song():
	if not print_song: return
	if porch_music.stream==print_song:
		porch_music.silence()
		porch_music.stream = porch_music.porch
	print_song = null
	print_site = -1

func toggle_print_song(town: int):
	if print_song:
		stop_print_song()
		desk.update()
		return
	var sheet: int = homework[town].sheet_id
	if not sheet or porch_music.unavailable(self): return
	print_song = load(PRINT_SCORES[sheet])
	print_site = town
	porch_music.begin(self,print_song)
	desk.update()

func homework_at() -> int:
	if not moving and not follow:
		for town in 3:
			if homework[town] and focus.is_equal_approx(homework[town].aim()): return town
	return -1

# The back wall at Silver Bend covers the frame at this specific angle.
# Keep the full valley for a raised desk, an orbit or a wider composition.
var valley_far := 0.

func fit_backdrop():
	var limit := 3.5
	var short_view := (homework[2]!=null and not moving and not follow
		and paper_porch!=null and paper_porch.host!=2 and desk.controls.visible
		and focus.is_equal_approx(homework[2].aim()) and is_equal_approx(distance,1.02)
		and is_equal_approx(pitch,.124) and absf(angle_difference(yaw,homework[2].rotation.y+.135))<.00001
		and is_equal_approx(get_viewport().get_visible_rect().size.aspect(),16./9.))
	# The fixed depot portraits face the solid clapboards. Restore
	# distant scenery on the first orbit, zoom or wider resize.
	if enamel_hint and enamel.fixed(self):
		short_view = true
		limit = .95
	# The carriage side fills the frame at the passenger windows.
	# Leave shifted postcards, high curves and wide screens uncropped.
	if coach_shot==1 and driver and driver.spring_view:
		var visit = driver.spring_view
		var sill: bool = visit.painting or (visit.garden and visit.reading_pin)
		var target: Vector3 = visit.sill_focus() if sill else Vector3(visit.center,1.47,.54)
		var fixed_windows: bool = visit.seats and not visit.letter and not visit.road and absf(visit.center)<=(.618 if sill else .571)
		short_view = (fixed_windows and distance<=1.511 and follow and is_equal_approx(yaw,.08)
			and focus.is_equal_approx(cars[2].transform*target)
			and is_equal_approx(camera.position.distance_to(focus),distance)
			and is_equal_approx(pitch,.105 if sill else .043) and absf(camera.position.y-focus.y)<.09
			and get_viewport().get_visible_rect().size.aspect()<=16./9.+.00001)
		# The fixed camera looks into a solid sash. Leave room behind
		# its far edge at the oblique angle, even on the three-seat shot.
		limit = distance+.22
	if short_view and (valley_far or camera.far>limit):
		if not valley_far: valley_far = camera.far
		if not is_equal_approx(camera.far,limit): camera.far = limit
	elif not short_view and valley_far:
		camera.far = valley_far
		valley_far = 0.

func homework_view(town: int):
	if moving or not homework[town]: return
	reset_view()
	focus = homework[town].aim()
	yaw = homework[town].rotation.y+.135
	pitch = .124
	distance = 1.02
	update_view()
	desk.update()

func display_homework(room):
	for town in 3:
		if room.arrival(town,true) and room.arrival(town,false):
			if not homework[town]:
				homework[town] = preload("res://homework.gd").new()
				add_child(homework[town])
			homework[town].exhibit(room,town)
		elif homework[town]:
			homework[town].free()
			homework[town] = null

func at_porch() -> bool:
	return paper_porch and not moving and not follow and (focus.is_equal_approx(paper_porch.aim()) or porch_page() or at_pepper() or at_bindings())

func porch_page() -> bool:
	return paper_porch and paper_porch.loads==7 and focus.is_equal_approx(paper_porch.print_aim())

func at_pepper() -> bool:
	return paper_porch and paper_porch.asleep and focus.is_equal_approx(paper_porch.transform*PaperPorch.NAP)

func at_bindings() -> bool:
	return paper_porch and not paper_porch.volumes.is_empty() and focus.is_equal_approx(paper_porch.transform*PaperPorch.BINDINGS)

func inspect_bindings():
	if not at_porch() or not paper_porch.volumes: return
	desk_sound(LEAF)
	if at_bindings():
		porch_view()
	else:
		focus = paper_porch.transform*PaperPorch.BINDINGS
		yaw = paper_porch.rotation.y+.146
		pitch = .209
		distance = .61
		update_view()
	desk.update()

func pepper_view():
	if not paper_porch or not paper_porch.asleep or moving: return
	reset_view()
	focus = paper_porch.transform*PaperPorch.NAP
	yaw = paper_porch.rotation.y-.12
	pitch = .144
	distance = 1.08
	update_view()
	desk.update()

func inspect_paper():
	if not at_porch() or paper_porch.loads!=7: return
	desk_sound(LEAF)
	if porch_page() or at_pepper() or at_bindings():
		porch_view()
	else:
		focus = paper_porch.print_aim()
		yaw = paper_porch.rotation.y
		pitch = PaperPorch.PAGE_PITCH
		distance = PaperPorch.PAGE_DISTANCE
		update_view()
	desk.update()

func porch_view():
	if not paper_porch: return
	reset_view()
	focus = paper_porch.aim()
	yaw = paper_porch.rotation.y+[-.51,.235,-.265][paper_porch.host]
	pitch = .137
	distance = 4.61 if paper_porch.host==0 else 4.49
	update_view()

func reading_issue() -> bool:
	return not moving and not follow and focus.is_equal_approx(PennyWhistle.FOCUS) and scenery.penny_whistle and scenery.penny_whistle.visible

func replies_view():
	issue_view()
	turn_reply()

func issue_view():
	scenery.penny_whistle.shelve()
	reset_view()
	focus = PennyWhistle.FOCUS
	distance = .37
	pitch = 1.26
	yaw = -PI/2+.07
	update_view()

func read_issue():
	desk_sound(UNFOLD)
	desk.open("copy_61" if scenery.penny_whistle.index>=0 else "press_run")

func turn_reply():
	if not service.register.proof.press.copy_61.days: return
	desk_sound(LEAF)
	scenery.penny_whistle.next_letter(service.register.proof)
	desk.update()
	update_view()

func at_timetable() -> bool:
	return timetable!=null and not follow and not moving and focus.is_equal_approx(Timetable.FOCUS)

func timetable_view():
	reset_view()
	focus = Timetable.FOCUS
	distance = 1.04
	pitch = .025
	yaw = -.31

func read_square(key: int):
	if key<0 or not desk.PassTrips.available(service): return
	var proof = service.register.proof
	proof.selected = key
	if proof.days[key]: desk.open("proof")
	else: desk.resume_pass(proof.lines[key],key)

func at_board() -> bool:
	return not follow and focus==preload("res://school_board.gd").FOCUS and cottonwood and cottonwood.board

func board_view():
	reset_view()
	focus = preload("res://school_board.gd").FOCUS
	distance = 2.36
	pitch = .108
	yaw = -.15
	update_view()

func school_view():
	reset_view()
	focus = view_book.SCHOOL_FOCUS
	distance = 9.95
	pitch = .23
	yaw = -.49
	update_view()

func cottonwood_view():
	reset_view()
	focus = EAST_CENTER
	distance = 14.8
	pitch = .47
	yaw = -.29
	update_view()

# The outer rails extend well past the original east curve. Reserve
# room for the nearer table edge and both end caps in a wide shot.
var whole_shot := []

func board_distance() -> float:
	var frame := get_viewport().get_visible_rect().size
	var aspect := clampf(frame.aspect(),.9,2.)
	var half := (44. if west_land() else 34.) if flats else (36. if west_land() and cottonwood else 26.)
	var minimum := 84. if west_land() and cottonwood else 65.
	return maxf(minimum,ceilf(12.+half/(tan(deg_to_rad(camera.fov*.5))*.91*aspect)))

func whole_line():
	reset_view()
	if not cottonwood and not west_land():
		if bend_stop: focus.z = -3.5
		update_view()
		return
	focus = Vector3(0. if cottonwood and west_land() else (10. if cottonwood else -10.),1.,0.)
	distance = board_distance()
	if flats:
		focus.x = 6. if west_land() else 17.
	if bend_stop: focus.z = -3.5
	pitch = .68 if flats else .72
	yaw = -.09 if flats else -.14
	whole_shot = [focus,distance,pitch,yaw]
	update_view()

func bluff_view(i := -1):
	reset_view()
	if bluff.neighbors: bluff.neighbors.visit(i)
	focus = Vector3(-24 if i<0 else bluff.lot(i),1.66,-2.4)
	distance = 19.8 if i<0 else 8.5
	pitch = .36 if i<0 else .235
	yaw = PI-.19
	update_view()

func at_delivery_door() -> bool:
	return not moving and not follow and distance<8. and absf(focus.x+24.)<6. and is_equal_approx(focus.z,-.99) and cos(yaw)>.1

func delivery_door_view(i: int):
	reset_view()
	focus = Vector3(bluff.lot(i),1.28,-.99)
	distance = 4.1
	pitch = .18
	yaw = .12
	update_view()

func trade_view(i := -1):
	reset_view()
	bluff.neighbors.visit(service.mailbag.orders.LOTS[i] if i>=0 else -1)
	focus = bluff.signs.anchor(i if i>=0 else 2)
	if i<0: focus.y += .12
	distance = 2.17 if i>=0 else 8.4
	pitch = .07 if i>=0 else .36
	yaw = PI-.23 if i>=0 else PI-.055
	update_view()

func ortega_tile_view():
	reset_view()
	var step: bool = service.seats.choices[1]==0
	focus = Bluff.Ortega.SITE+(Bluff.Ortega.STEP if step else Bluff.Ortega.STOVE)
	distance = 2.72
	pitch = .79 if step else .034
	yaw = -.21 if step else -.05
	update_view()
	desk.update()

func ortega_view():
	reset_view()
	focus = Bluff.Ortega.CENTER
	distance = 6.25
	pitch = .32
	yaw = -.33
	update_view()
	desk.update()

func west_view():
	reset_view()
	focus = WEST_CENTER
	distance = 14.
	pitch = .32
	yaw = -.23
	update_view()

# This local carries a future clock delivery. Keep it independent of
# construction trains, which award supplies immediately on a gold stop.
func fit_return_car(loaded: bool,metres: float):
	if return_car:
		return_car.hide()
		return_car.queue_free()
	var pair: Array = service.register.entries.front().pair
	return_car = TransferCar.new()
	return_car.trade = pair[0]*3+pair[1]
	return_car.build(pair[1],2 if loaded else 0)
	add_child(return_car)
	return_start = metres
	position_train()

func tail_car() -> Flatcar:
	if return_car: return return_car
	if spare_car: return spare_car
	if market_car: return market_car
	return water_wagon if water_wagon else transfer_car

func park_market():
	var m = service.council.markets
	if m.job<0 or m.state.size()==1:
		if market_car:
			market_car.free()
			market_car = null
		return
	if market_car and market_car.certificates==m.brakes and market_car.slots==m.state.slice(1) and market_car.double_band==(m.gift and m.job>=6) and (market_car.band>=0)==m.gift and not market_car.returning: return
	if market_car: market_car.free()
	market_car = MarketCar.new()
	market_car.build(m.supplier,m.state.slice(1),m.gift,m.brakes,m.job>=6)
	market_car.brake_percent = m.boost(market_car.slots)
	add_child(market_car)
	market_car.place(path,PARKED-CAR_OFFSETS[3],0.,cars[3].transform)
	last_journey = -1.

func market_exchange():
	var next = market_car.returning
	market_car.remove_child(next)
	if driver:
		var factor: float = market_car.weight()/next.weight()
		driver.thrust *= factor
		driver.resistance *= factor*next.braking()/market_car.braking()
		if driver.wagon_button and not driver.watching_wagon: driver.wagon_button.text = "W    "+next.title()
	market_car.free()
	market_car = next
	add_child(market_car)
	market_car.show()

func stage_transfer(town: int,extra := [],supplier := -1,founders := false,trade := -1,stage := -1,loan := -1):
	var amount: int = service.council.built.count(service.council.yard.host)
	var source := "Yard"
	if extra:
		var owner: int = service.council.built[0]
		source = service.council.first.TITLES[owner]
		if town<0:
			town = 2 if owner==2 else extra.find(extra.max())
			amount = 0
		else: source = "Yard"
	var units := 0
	if supplier>=0:
		var c = service.council
		units = c.Contract.rate(c,supplier)
		extra = extra.duplicate() if extra else [0,0,0]
		extra[supplier] += units
		if town<0:
			town = supplier
			amount = 0
			source = c.NAMES[town]
	var partners := []
	if founders:
		var c = service.council
		var shift = c.shift
		var bonus: Array = shift.payload(c)
		partners = [c.built[shift.ticket],c.built[1-shift.ticket]]
		extra = extra.duplicate() if extra else [0,0,0]
		for i in 3: extra[i] += bonus[i]
		# A mixed load keeps its existing final-stop reward. A co-op
		# on its own rewards the first local, a guild the skipped town.
		if town<0:
			town = (partners[0]+2-shift.ticket)%3 if partners[0]==partners[1] else partners[0]
			amount = 0
			source = "Guild" if partners[0]==partners[1] else "Co-op"
	if trade>=0:
		extra = extra.duplicate() if extra else [0,0,0]
		extra[trade%3] += service.council.peddler.load_count
		if town<0:
			town = trade%3
			amount = 0
			source = "Peddler"
	# A partner loan and the three-road stage are alternative finishes.
	# Share a deck with contracted freight without moving its gold target.
	if loan>=0:
		extra = extra.duplicate() if extra else [0,0,0]
		extra[loan] += 2
		if town<0:
			town = loan
			amount = 0
			source = service.TOWNS[loan]
	var stage_units := 0
	if stage>=0:
		var c = service.council
		stage_units = c.plans.stage_load(c,c.plans.stage_line(stage))[stage]
		extra = extra.duplicate() if extra else [0,0,0]
		extra[stage] += stage_units
		# A shared deck keeps the original gold-stop reward.
		if town<0:
			town = stage
			amount = 0
			source = "Stage"
	if transfer_car:
		if not extra and transfer_car.supplier<0 and transfer_car.source=="Yard" and transfer_car.origin==town and transfer_car.count==amount and transfer_car.manifest[town]==amount: return
		transfer_car.free()
		transfer_car = null
	if town<0: return
	transfer_car = TransferCar.new()
	if founders: transfer_car.wagon_number = service.council.shift.ticket+1
	transfer_car.trade = trade
	transfer_car.loan = loan
	if loan>=0: transfer_car.bay_owner = service.council.plans.partner
	transfer_car.stage = stage
	transfer_car.stage_units = stage_units
	transfer_car.build(town,amount,extra,source,supplier,units,partners,service.council.shift.deck if founders else null)
	add_child(transfer_car)
	# The inspector can open in the same frame as a delivery or restore.
	transfer_car.place(path,PARKED-CAR_OFFSETS[3],0.,cars[3].transform)
	last_journey = -1.

func act(i):
	var pledge: int = service.district.pledge
	var volumes: int = service.almanac.volumes()
	var readings: int = service.library.seen
	var lines: int = service.wire.active()
	var winter = service.council.winter
	var planned: int = winter.plan.front() if i==3 and winter.plan and service.council.finished() else -1
	var staged: int = service.council.yard.origin
	var loaded_shift: bool = service.council.shift.step==1
	var market = service.council.markets
	var booked: int = market.pending
	var day: int = market.job
	var crates: Array = market.state
	var irrigation: bool = service.council.ditch.pending>=0
	var night_crew: int = service.council.ditch.night.mode if irrigation else -1
	var water = service.council.ditch if irrigation else service.council.water
	var transfer: int = water.pending if i==3 and water.job>=0 else -1
	var brigade: int = water.brigade if transfer>=0 and not irrigation else -1
	var before: Array = water.tanks
	# Finishing a job retires the stage. Keep the booked quantities.
	var delivery: Array = []
	if transfer>=0: delivery = water.rail(before,transfer) if irrigation else water.step(before,transfer)
	var previous_routes: int = service.show.finished
	var previous_bills: int = service.council.troupe.road.bills.size()
	var winding: int = service.council.clocks.active if service.council.finished() else -1
	var previous_casks: int = service.cider.filled()
	var cars_left: int = service.siding.left()
	var old_lamps: int = service.lamp_mask()
	var previous_recipes: int = service.fair.recipes
	var previous_quilts: int = service.quilt.given
	var previous_rooms: Array = service.hotel.rooms.duplicate()
	var building: bool = pledge>=0 and service.district.stage[pledge]<3
	if i < 3 and not moving:
		if service.serve(i):
			if i==2:
				scenery.crane.start()
			play_effect(preload("res://audio/water.wav") if i==2 else preload("res://audio/clack.wav"))
	elif i == 3 and not moving and service.dispatch(westbound(),east!=null and east.active,canyon!=null and canyon.active,flats!=null and flats.active,flyer!=null and flyer.active,bend_stop!=null and bend_stop.active):
		if market_car:
			market_car.free()
			market_car = null
		if booked>=0 and market.state!=crates and service.register.entries[0].train==service.council.LINES[booked]:
			market_car = MarketCar.new()
			market_car.book(market,day,booked,crates)
			add_child(market_car)
			last_journey = -1.
		# Only the service that collected a waiting load changes its origin.
		# Test the actual dispatch, since the points can override the booking.
		var line: int = service.council.LINES.find(service.register.entries[0].train)
		var supplier: int = service.council.contracted_supplier(line)
		var stage: int = service.council.plans.stage_source(line) if service.council.home>=0 and service.council.built.size()<9 else -1
		# Settlement advances a waiting shift only on its actual second train.
		var founders: bool = loaded_shift and service.council.shift.step==2
		var trade: int = service.council.peddler.aboard
		var loan: int = service.council.plans.loan_source(service.council,line)
		if loan>=0 or stage>=0 or trade>=0 or transfer_car or staged>=0 or service.council.workshop_load or supplier>=0 or founders:
			stage_transfer(staged if staged!=service.council.yard.origin else -1,service.council.workshop_load,supplier,founders,trade,stage,loan)
		if transfer>=0 and service.register.entries[0].train==service.council.LINES[water.line(service.council,transfer)]:
			var amount: int = before[(transfer%16)/4]-delivery[(transfer%16)/4]
			water_wagon = WaterWagon.new()
			var owners: Array = service.council.built.slice(0,2) if not irrigation and transfer in range(48,64) else []
			if night_crew>=0: sunset = true
			water_wagon.gate_crew = night_crew
			if brigade>=0: water_wagon.equip(brigade,water.drills,water.medals)
			if not irrigation and transfer>=64: water_wagon.stage_town = transfer/16-4
			water_wagon.build(amount,transfer%4,transfer%32>=16 and water_wagon.stage_town<0,owners)
			add_child(water_wagon)
			last_journey = -1.
		if not exchange_clock: build_exchange_clock()
		if service.council.mail.delivered: build_night_office()
		var badges: Array = service.council.outings.boarded
		if badges!=party.badges: party.prepare(loading[0].request,loading[0].visitor,false,-1,badges)
		# Dispatch consumes the first instruction. Keep its cargo only if
		# the driver actually reached that line, including a changed switch.
		var winter_train: bool = planned>=0 and service.register.entries[0].train==service.council.LINES[planned]
		if cargo.winter_load and not winter_train:
			cargo.prepare(loading[1].request,cargo.parcel,cargo.belonging,cargo.cider,cargo.packet)
		# An ordinary train can share both fares with the Canyon Mail.
		# Leave the sealed packet behind if the player changes services.
		if flyer and flyer.active and not service.seeds.dates.is_empty() and service.seeds.dates.back()==service.day-1:
			cargo.prepare(loading[1].request,cargo.parcel,cargo.belonging,cargo.cider,-1,service.seeds.dates.size()-1,cargo.winter_load,cargo.winter_ids)
			party.prepare(loading[0].request,loading[0].visitor,false,cargo.seed_job)
		elif cargo.packet>=0 and not (canyon and canyon.active):
			cargo.prepare(loading[1].request,cargo.parcel,cargo.belonging,cargo.cider,-1,-1,cargo.winter_load,cargo.winter_ids)
		clear_dance()
		if street and not service.yard.lending.returned.is_empty():
			street.display_loans(service.yard.lending)
		if street and (service.day-1 in service.yard.repairs.dates or service.day-1 in service.yard.openings.dates):
			street.display_train(service.yard)
		if street and street.brands and (street.brands.tags!=9-service.spares.dates.count(0) or street.brands.replies!=service.spares.replies.size()):
			street.mark_crates(service)
		if bluff: bluff.stand.west = westbound()
		chime.silence()
		clear_water_stop()
		# Leaving street mode syncs the platform. Dispatch has already
		# cleared the manifest, so preserve the party and trucks in transit.
		moving = true
		var ticket: int = service.council.markets.mixed.riding
		if ticket>=0:
			var school := ticket/3
			party.prepare("School excursion",loading[0].visitor,false,party.seed_job,[school,school,school])
			class_windows = preload("res://class_windows.gd").new(ticket)
			cars[2].add_child(class_windows)
		if street_mode or platform_mode or not town.visible:
			reset_view()
		planting = service.garden.changed
		noon_arrival = winding if service.council.clocks.active<0 else -1
		construction = noon_arrival>=0 or previous_casks!=service.cider.filled() or previous_quilts!=service.quilt.given or volumes!=service.almanac.volumes() or readings!=service.library.seen or lines!=service.wire.active() or building or previous_routes!=service.show.finished or service.fair.recipes!=previous_recipes or service.hotel.rooms!=previous_rooms
		if previous_bills!=service.council.troupe.road.bills.size(): construction = true
		if cars_left and not service.siding.left(): construction = true
		if service.town_lamps and service.level in [1,2,3] and old_lamps!=service.lamp_mask():
			construction = true
		if bluff and bluff.rack: bluff.rack.stop()
		engine_bell.pull(true)
		whistle()
		if (persist or record_train) and not westbound():
			if east and east.active:
				if flyer and flyer.active: service.seeds.depart(self)
				elif flats and flats.active: service.packing.listen(self,flats.tune)
				elif service.seeds.reel.dates[2]==service.day-1: service.seeds.reel.play(self)
				elif east.harvest: service.orchard.listen(self)
				else: porch_music.school(self,east.arrangement)
			elif bend_stop and bend_stop.active: porch_music.begin(self,load(porch_music.CLINIC) if bend_stop.lullaby else porch_music.BEND)
			else: porch_music.delivery(self)
		if persist:
			sunset = true
	elif i == 4 and service.improve():
		build_shop(service.level)
		if porch_music.playing and porch_music.stream==porch_music.light:
			porch_music.light.mix(service.level)
		play_effect(preload("res://audio/bell.wav"))
	elif i == 5:
		quality = (quality+1)%3
		configure()
		save_options()
		return
	refresh()
	return store_progress()

const CivicWorks = preload("res://civic_works.gd")
var night_office
var garden_hint := false
var night_office_hint := false
var exchange_clock
const MesaLine = preload("res://mesa_line.gd")
var mesa_line: MesaLine
var landmarks := [null,null,null]
var cisterns := [null,null,null]
var cistern_visit := -1
const StageStop = preload("res://stage_stop.gd")
var stage_stop: StageStop
var stage_drive

func take_reins(line := -1):
	if moving or not stage_stop or stage_drive: return
	stage_drive = preload("res://stage_drive.gd").new()
	desk.add_child(stage_drive)
	stage_drive.begin(self,line)

func fit_stage_stop():
	var route := StageStop.route(service.council)
	if stage_stop and stage_stop.booking!=route:
		stage_stop.free()
		stage_stop = null
	if route and not stage_stop:
		stage_stop = StageStop.new()
		add_child(stage_stop)
		stage_stop.park(route)
	if stage_stop: stage_stop.signboard.display(service.council,route)

func visit_cistern(site: int):
	if moving or site<0 or site>=3 or not cisterns[site]: return
	if desk.page: desk.close()
	reset_view()
	cistern_visit = site
	var stop = cisterns[site]
	focus = stop.centre()
	yaw = stop.rotation.y+(.14 if site==0 else .35)
	pitch = .285
	distance = 5.32*stop.SIZE[site]
	update_view()
	desk.chapter.sync()

func leave_cistern():
	cistern_visit = -1
	reset_view()
	update_view()
	desk.open("road_cisterns")

func fit_cisterns():
	var wells = service.council.water.wells
	for i in 3:
		if cisterns[i] and (not wells.best[i] or cisterns[i].gilded!=wells.gold[i]):
			cisterns[i].free()
			cisterns[i] = null
		if wells.best[i] and not cisterns[i]:
			var stop = preload("res://cistern.gd").new()
			stop.build(i,wells.gold[i])
			add_child(stop)
			cisterns[i] = stop
var visiting := -1
var visit_focus := Vector3.ZERO
var sign_press := Vector2.INF

func order_at_site() -> bool:
	return visiting>=0 and desk.page=="" and desk.chapter.visible and not moving and not follow and service.council.orders.ready(service.council,visiting)

func at_route_sign() -> bool:
	return visiting>=0 and desk.page=="" and desk.chapter.visible and not moving and not follow and landmarks[visiting]!=null and not landmarks[visiting].arrivals.is_empty()

func read_route_sign():
	var buyer: int = landmarks[visiting].route_buyer
	desk.open("freight_links")
	desk.sheet.get_node("Link%d"%buyer).grab_focus()

func build_exchange_clock():
	var p = service.council.plans
	if p.host<0: return
	if not exchange_clock:
		exchange_clock = preload("res://exchange_clock.gd").new()
		exchange_clock.build(p.host,p.partner)
		add_child(exchange_clock)
	exchange_clock.wind(service.council.clocks)

func build_night_office():
	var post = service.council.mail
	if not post.delivered: return
	if not night_office:
		night_office = preload("res://night_office.gd").new()
		night_office.build(post)
		add_child(night_office)
		night_office.light(evening)
	else:
		night_office.sort_mail(post)
	night_office.update_routes(service.council)

func at_visitors() -> bool:
	return headgate!=null and headgate.visitors.focus>=0 and focus.is_equal_approx(headgate.position+headgate.visitors.CENTRE)

func at_toys() -> bool:
	return headgate!=null and headgate.toys.here(self)

func at_cabinet() -> bool:
	return headgate!=null and headgate.cabinet.selected>=0 and focus.is_equal_approx(headgate.position+headgate.cabinet.aim())

func at_garden() -> bool:
	return headgate!=null and not moving and not follow and distance<=17. and (focus.is_equal_approx(headgate.centre()) or focus.is_equal_approx(headgate.position+Vector3(0,.47,0)) or at_visitors() or at_cabinet() or at_toys()) and service.council.finished()

func at_night_office() -> bool:
	return night_office!=null and not moving and not follow and distance<=7. and (focus.is_equal_approx(night_office.to_global(night_office.TARGET)) or night_office.examining(self) or night_office.at_key(self) or night_office.letters.here(self)) and service.council.finished()

func build_landmarks():
	cars[1].bunker.sign_service(service.council)
	var order := MesaLine.itinerary(service.council.built)
	if mesa_line and mesa_line.stops!=order:
		mesa_line.free()
		mesa_line = null
	if order and not mesa_line:
		mesa_line = MesaLine.new()
		add_child(mesa_line)
		mesa_line.build(order)
	if mesa_line: mesa_line.decorate(service.council)
	build_night_office()
	build_exchange_clock()
	fit_works()

func fit_signs():
	var c = service.council
	var inbound := [[],[],[]]
	var buyers := [0,1,2]
	for row in c.orders.Links.routes(c):
		if row.blocked<0 and row.next<0:
			# A town without a workplace borrows the sender’s bracket.
			var host: int = row.buyer if row.buyer in c.built else row.slots.front().source
			buyers[host] = row.buyer
			for slot in row.slots: inbound[host].append([slot.source,slot.rank])
	for i in 3:
		if landmarks[i]:
			landmarks[i].route_buyer = buyers[i]
			var works = c.coach.works
			var job: int = works.index(c,buyers[i]) if inbound[i] else -1
			if job>=0 and not works.best[job-works.FIRST]: job = -1
			landmarks[i].show_pickup(c.orders.sent[i].size(),inbound[i],job,job>=0 and works.gold[job-works.FIRST])

func fit_works():
	var c = service.council
	for i in 3:
		var count: int = c.built.count(i)
		var delivery: int = c.winter.supplied.find(i)
		var crew: int = c.builders[c.winter.roster[delivery]] if delivery>=0 else -2
		var lender: int = c.plans.partner if i==c.plans.loan_from and count else -1
		var seals: int = c.first.seals if count and i==c.built[0] else 0
		var concert: int = c.winter.fiddle_line if i==2 else -1
		if landmarks[i]:
			if landmarks[i].seals==seals and landmarks[i].concert_line==concert and landmarks[i].level==count and landmarks[i].winter_crew==crew and landmarks[i].bay_owner==lender:
				if i==1 and delivery>=0: landmarks[i].serve(c.winter.breakfast.gifts)
				continue
			landmarks[i].free()
			landmarks[i] = null
		if count or delivery>=0:
			var work := CivicWorks.new()
			work.build(i,count,crew,lender,concert,seals)
			if i==1 and delivery>=0: work.serve(c.winter.breakfast.gifts)
			add_child(work)
			landmarks[i] = work
	fit_signs()

func build_shop(level: int):
	# Keep the completed street in one set of batches as the town grows.
	if street:
		town.remove_child(street)
		street.queue_free()
	var shop := MainStreet.new()
	street = shop
	town.add_child(shop)
	for i in range(1,mini(level,3)+1):
		shop.storefront(i)
	if level>0 and not service.siding.left(): shop.brass_engine()
	if level<4 and service.town_lamps:
		shop.street_lamps(service.lamp_mask())
	if level==4:
		build_landmarks()
		shop.council_crests(service.council)
		shop.stage_prizes(service.council.troupe.road.bills)
		shop.noon_bells(service.council.clocks)
		for i in 3:
			if service.district.stage[i]>0:
				shop.north_lot(i,service.district.stage[i])
		if service.show.funded:
			if not gallery:
				gallery = preload("res://gallery.gd").new()
				town.add_child(gallery)
			gallery.cabinet(shop,service.show)
			gallery.hang(service.album,service.show.mounted())
		if service.wire.built():
			preload("res://wire_office.gd").build(shop,service.wire,service.library,service.almanac)
		shop.hotel_balcony(service.hotel)
		shop.street_lamps()
		for i in mini(service.quilt.given,2):
			shop.hang_quilt(i)
		for i in 3:
			if service.fair.built[i]:
				shop.venue(i,service.district.printed,service.fair.recipes,service.cider.filled(),service.spares)
		if service.quilt.given==3:
			shop.hang_quilt(2)
		for x in [-6.8,-3.1,1.03,4.9] if lamps.size()==2 else []:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("ffba67")
			lamp.omni_range = 3.25
			lamp.position = Vector3(x,2.01,0.47)
			lamps.append(lamp)
			town.add_child(lamp)
		lighting()
	shop.finish()
	shop.dress_fair(service.fair.flags)
	shop.light_stoves(ribbon)
	shop.mark_crates(service)
	shop.display_train(service.yard)
	shop.display_loans(service.yard.lending)
	shop.display_pottery(service.makers.catalog)
	shop.display_blends(service.cider.tasted)
	if porch>=0:
		shop.show_fair(false)
	# A rebuilt stall needs its camera-dependent effects refreshed even when stationary.
	last_distance = -1.0
	if shop.glass:
		shop.glass.set_shader_parameter("dusk",evening)
		fit_glass()

func fit_glass():
	if not service.glassworks.windows.is_empty():
		street.glass.set_shader_parameter("glasswork",preload("res://art/glass.png"))
		street.glass.set_shader_parameter("designs",service.glassworks.designs())

func configure():
	cars[0].crew.configure(quality)
	mechanism.smoke.configure(quality)
	scenery.flora.configure(quality)
	if west_land(): west_land().brush.configure(quality)
	if cottonwood: cottonwood.brush.configure(quality)
	if flats: flats.brush.configure(quality)
	scenery.scatter.configure(quality)
	get_viewport().scaling_3d_scale = display.scale(quality)
	display.apply_filter(get_viewport(),quality)
	scale_view()
	camera.environment.ssao_enabled = quality>0
	camera.attributes.dof_blur_far_enabled = quality>0
	camera.attributes.dof_blur_near_enabled = quality>0
	camera.attributes.dof_blur_amount = 0.023
	frame_shadows()

# Small camera moves within the booking hall should not resize shadow
# maps. Keep the whole line lit when riding through this same volume.
const DEPOT_BOUNDS := AABB(Vector3(-4.9,.35,3.4),Vector3(6.9,1.85,2.95))
# The plaza portraits, including the seed exchange and post office.
const PLAZA_BOUNDS := AABB(Vector3(-7.,2.5,-16.),Vector3(12.,1.5,3.5))
const TRAM_BOUNDS := AABB(Vector3(-16.9,1.9,-15.5),Vector3(9.9,2.1,2.8))
const WEST_CENTER := Vector3(-24,1.45,3.)
const EAST_CENTER := Vector3(23.7,1.45,0.)
const BEND_CENTER := Vector3(0,2.98,-14.6)
const SCHOOL_BOUNDS := AABB(Vector3(22.6,.1,-.7),Vector3(3.3,2.2,3.1))
# Keep small orbits around the two supper tables in the same shadow map.
const PORCH_BOUNDS := AABB(Bluff.Ortega.CENTER-Vector3(1.32,1.2,.65),Vector3(2.64,2.6,2.15))
const LUNCH_BOUNDS := AABB(Flats.Lunch.BASE-Vector3(1.25,0,1.35),Vector3(2.5,1.6,2.1))
const PRESS_BOUNDS := AABB(Bluff.PRINT_BENCH-Vector3(1.21,0,.62),Vector3(2.85,1.42,1.24))
const HALT_CENTER := Vector3(-35.,1.35,0.)
enum ShadowRange { VALLEY, PLATFORM, DETAIL, BOARD, TOWN, WORKS, TEAM, HALT, FREIGHT }
var shadow_range := -1
var shadow_tier := -1

# The ledger and clock cameras look across the platform, so the
# backgrounds need more depth coverage than a tabletop detail shot.
func works_portrait() -> bool:
	if visiting<0 or distance>10.5 or follow or street_mode or scenery.cut_open: return false
	var board = desk.chapter.board
	return absf(angle_difference(yaw,board.WORK_YAW[visiting]))<.25 and pitch>=board.WORK_PITCH[visiting]-.04

func post_portrait() -> bool:
	if not exchange_clock or distance>6.5 or pitch<.15: return false
	var plans = service.council.plans
	return focus.distance_squared_to(exchange_clock.position+plans.CLOCK_CENTER)<.25 and absf(angle_difference(yaw,plans.CLOCK_YAW[plans.host]))<.25

func frame_shadows():
	var zone := ShadowRange.BOARD if distance>80. else ShadowRange.VALLEY
	# Flag previews hold a fixed camera within five units of the subjects.
	# Keep the mountains visible while concentrating shadows around the stop.
	if driver and driver.inspecting():
		zone = ShadowRange.PLATFORM
	elif distance<=2. or conductor!=null:
		zone = ShadowRange.DETAIL
	elif (not follow and not moving and distance>=7.5 and distance<=9. and focus.distance_squared_to(HALT_CENTER)<.25
			and absf(angle_difference(yaw,PI*.5-.39))<.12 and pitch>=.18):
		zone = ShadowRange.HALT
	elif at_delivery_door() or stage_drive or (driver and driver.spring_view and driver.spring_view.road):
		zone = ShadowRange.PLATFORM
	elif mesa_line and (mesa_line.trip>=0 or (mesa_line.postbox and mesa_line.postbox.box_ui)):
		zone = ShadowRange.PLATFORM
	elif driver and driver.watching_wagon and tail_car() and not driver.booking.visiting:
		zone = ShadowRange.FREIGHT if transfer_car and tail_car()==transfer_car else ShadowRange.WORKS
	elif at_night_office() and pitch>=.15 and absf(angle_difference(yaw,night_office.ANGLE[night_office.host]))<.25:
		zone = ShadowRange.PLATFORM
	elif site_work is FutureWorks or (visiting>=0 and works_portrait()):
		zone = ShadowRange.WORKS
	elif distance<=7.5 and not follow and not street_mode and not scenery.cut_open:
		var chart = desk.ride_map
		var depot := distance<=6.25 and DEPOT_BOUNDS.has_point(focus)
		if (PRESS_BOUNDS.has_point(focus) or SCHOOL_BOUNDS.has_point(focus) or TRAM_BOUNDS.has_point(focus)
				or PORCH_BOUNDS.has_point(focus) or LUNCH_BOUNDS.has_point(focus)):
			zone = ShadowRange.DETAIL if distance<=3.5 else ShadowRange.PLATFORM
		elif distance<=3. and service.council.winter.at_team(self):
			zone = ShadowRange.TEAM
		elif distance<=3. and landmarks[0] and landmarks[0].winter_crew>=-1 and focus.distance_squared_to(CivicWorks.SITES[0]+service.council.winter.LOOK[0])<.09 and absf(angle_difference(yaw,.35))<.24:
			zone = ShadowRange.DETAIL
		elif depot or post_portrait() or PLAZA_BOUNDS.has_point(focus) or chart.near_dock(focus,chart.WEST) or chart.near_dock(focus,chart.EAST) or focus.distance_squared_to(chart.LIFT)<2.25:
			zone = ShadowRange.PLATFORM
	elif (distance<=12. and pitch>=.21 and absf(angle_difference(yaw,-.49))<=.45
			and not follow and not street_mode and not scenery.cut_open
			and focus.distance_squared_to(view_book.SCHOOL_FOCUS)<.49):
		# The school and its orchard fill the front portrait, including
		# Mrs. Reed's wider visit. Restore valley coverage for the ride.
		zone = ShadowRange.TOWN
	elif distance<=17. and pitch>=.3 and not follow and not street_mode and not scenery.cut_open:
		# Wide station portraits and small pans around their centers.
		if (focus.distance_squared_to(WEST_CENTER)<4. or focus.distance_squared_to(EAST_CENTER)<4.
				or focus.distance_squared_to(BEND_CENTER)<4.):
			zone = ShadowRange.TOWN
	if zone==shadow_range and quality==shadow_tier: return
	shadow_range = zone
	shadow_tier = quality
	var ultra := quality==2
	sun.directional_shadow_mode = quality if zone==ShadowRange.VALLEY else int(ultra and zone!=ShadowRange.BOARD)
	match zone:
		ShadowRange.HALT:
			# A split at 7.5 draws the same platform twice in the wide view.
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 12.
		ShadowRange.TEAM:
			# The subjects share a shallow plane. A second split draws the
			# same platform twice even on the shortest winter siding.
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 8.
		ShadowRange.DETAIL:
			sun.directional_shadow_max_distance = 12. if ultra else 8.
			sun.directional_shadow_split_1 = .35
		ShadowRange.PLATFORM:
			sun.directional_shadow_max_distance = 18. if ultra else 12.
			# Keep the original 7.5-unit near cascade for fine brasswork.
			sun.directional_shadow_split_1 = 7.5/18.
		ShadowRange.FREIGHT:
			sun.directional_shadow_max_distance = 12.
			sun.directional_shadow_split_1 = 7.5/12.
		ShadowRange.WORKS:
			sun.directional_shadow_max_distance = 24.
			sun.directional_shadow_split_1 = 7.5/24.
		ShadowRange.TOWN:
			sun.directional_shadow_max_distance = 30.
			sun.directional_shadow_split_1 = .39
		ShadowRange.BOARD:
			# Avoid splitting a distant miniature across several cascades.
			sun.directional_shadow_max_distance = 195.
			sun.directional_shadow_split_1 = .1
		ShadowRange.VALLEY:
			sun.directional_shadow_max_distance = 75.
			sun.directional_shadow_split_1 = .1

func sync_platform():
	scenery.counter.sync(service.manifest)
	# Dispatch clears the manifest and advances the charter. Keep the
	# actual travelers on board until the train reaches the depot.
	var coach: ShaderMaterial = cars[2].boxes.mesh.material
	var passengers := ""
	if moving and not service.register.entries.is_empty():
		passengers = service.register.entries[0].loads[0]
	elif service.manifest[0]>=0:
		passengers = service.request(0,service.manifest[0])
	coach.set_shader_parameter("occupied",(moving or passengers!="") and loading[0].landed<loading[0].EMPTY_AT)
	var seats := party.profiles("School excursion" if class_windows else passengers)
	if moving and party.seed_job>=0: seats.x = 7 if party.seed_job%2 else 1
	if moving and service.seats.roadside>=0:
		var guest: int = service.seats.roadside
		var party_seats := party.profiles(service.PEOPLE[guest/3][guest%3])
		seats.z = party_seats.x
		seats.w = party_seats.y
	coach.set_shader_parameter("profiles",seats)
	for i in loading.size():
		loading[i].sync(bool(service.done&(1<<i)),moving,street_mode)
		if not moving:
			var town: int = service.manifest[i]
			var parcel := -1
			if i==1 and service.district.pledge<0 and service.library.sends(service.manifest[0],town):
				parcel = service.library.packed
			var item := -1
			if i==1 and service.return_pay(service.manifest[0],town):
				item = service.lost.returned
			var cider := -1
			if i==1 and service.cider.rides(service,service.manifest[0],town):
				cider = service.manifest[0]*3+town
			var packet: int = service.mailbag.packet(service) if i==1 else -1
			var yard = service.council.winter
			var staged: Array = yard.staged(service.council,service.manifest) if i==1 else []
			loading[i].show_booking(service.request(i,town) if town>=0 else "",parcel,service.hotel_job(0,town) if i==0 else -1,item,cider,packet,staged,service.council.outings.staged(service.council,service.manifest) if i==0 else [],yard.loads(true) if staged else [])

const Tiles = preload("res://first_light.gd")
const PinCase = preload("res://pin_case.gd")

var freight_marks

func paint_boxcar():
	if service.tags.choices.count(-1)==9:
		if freight_marks:
			freight_marks.free()
			freight_marks = null
		return
	if not freight_marks:
		freight_marks = preload("res://freight_marks.gd").new()
		cars[3].add_child(freight_marks)
	freight_marks.mount(service.tags.choices)

func marks_view():
	reset_view()
	focus = freight_marks.to_global(freight_marks.CENTER)
	desk.guide.select(desk.tag_index)
	yaw = cars[3].rotation.y+0.095
	pitch = 0.06
	distance = 1.68
	update_view()

var class_windows
var sister_board

func sister_view():
	if not sister_board or moving: return
	reset_view()
	focus = cars[2].transform*(sister_board.CENTER-Vector3.UP*.19)
	yaw = cars[2].rotation.y-.11
	pitch = .105
	distance = 2.22
	update_view()

var coach_panels
var coach_brakes

func inspect_brakes():
	desk.close()
	reset_view()
	focus = cars[2].transform*Vector3(0,.46,.47)
	yaw = cars[2].rotation.y-.34
	pitch = .287
	distance = 1.26*maxf(1.,1.5/get_viewport().get_visible_rect().size.aspect())
	update_view()

func paint_coach():
	var route: int = service.charter.sister_line(service.council)
	if route>=3:
		if not sister_board:
			sister_board = preload("res://sister_board.gd").new()
			cars[2].add_child(sister_board)
		sister_board.mount(route,service.council.winter.sister_line==route)
	elif sister_board:
		sister_board.free()
		sister_board = null
	var earned: int = service.council.outings.tickets.earned
	if earned:
		if not coach_brakes:
			coach_brakes = preload("res://coach_brakes.gd").new()
			cars[2].add_child(coach_brakes)
		coach_brakes.mount(earned)
	elif coach_brakes:
		coach_brakes.queue_free()
		coach_brakes = null
	var lender: int = service.council.coach.lender if moving else -1
	if moving and not service.council.coach.aboard and service.council.outings.relief_base>=0:
		lender = service.council.outings.relief_base
	cars[2].lend(lender)
	var places := 0
	for town in 3:
		if service.picnic.visits[town]:
			places |= 1<<town
	var stories := 0
	for i in 9:
		if service.introductions.dates[i]: stories |= 1<<i
	if lender<0 and not places and not stories:
		if coach_panels:
			coach_panels.queue_free()
			coach_panels = null
		return
	if not coach_panels:
		coach_panels = preload("res://coach_panels.gd").new()
		cars[2].add_child(coach_panels)
	if coach_panels.places!=places or coach_panels.stories!=stories or coach_panels.lender!=lender:
		coach_panels.mount(places,stories,lender)

func story_view(i: int):
	reset_view()
	focus = cars[2].transform*Vector3((i-4)*coach_panels.SPACING,1.87,0.628)
	yaw = cars[2].rotation.y
	pitch = 0.04
	distance = 1.07
	update_view()

func painted_view():
	reset_view()
	focus = cars[2].transform*Vector3(0,1.13,0.53)
	yaw = cars[2].rotation.y-0.1
	pitch = 0.09
	distance = 3.45
	update_view()

const PorterLine = preload("res://porter_line.gd")
const SupperTable = preload("res://supper_table.gd")
const ParcelTray = preload("res://parcel_tray.gd")
const NoteBundle = preload("res://note_bundle.gd")
const HomeNote = preload("res://home_note.gd")
const DepotCopy = preload("res://depot_copy.gd")
const EveningBook = preload("res://evening_book.gd")
const Replies = preload("res://reply_board.gd")

var street_flowers: MeshInstance3D

const Bank = preload("res://wildflowers.gd")
var wildflowers: Bank

func plant_bank():
	if not wildflowers:
		wildflowers = Bank.new()
		add_child(wildflowers)
	wildflowers.sync(scenery.valley,service.meadow)
	wildflowers.fit(camera,pixels_at_unit_depth)

func flower_view():
	reset_view()
	focus = Bank.CENTER
	distance = 7.06
	pitch = .47
	yaw = .12
	update_view()
	desk.update()

const Cart = preload("res://cream_cart.gd")
var cream_cart: Cart

func cart_view():
	reset_view()
	focus = Cart.CENTER
	distance = 4.98
	yaw = -.25
	pitch = .34
	update_view()
	desk.update()

const BluffTable = preload("res://bluff_table.gd")
var bluff_tables := [null,null,null]

func bluff_table_view(town: int):
	reset_view()
	focus = BluffTable.SITES[town]+Vector3.UP*.79
	distance = 2.74
	pitch = .78
	yaw = -.17
	porch_music.begin(self,porch_music.LOCAL[town-1])
	desk.instruction.text = service.parcels.supper(service)
	update_view()

var enamel
var enamel_hint := false
const Enamel = preload("res://depot_enamel.gd")

func enamel_view():
	if not enamel or moving: return
	desk.close()
	reset_view()
	enamel.visit(self,-1)

var wire_lamps
var headgate

var colours

func fit_colours():
	var c = service.council
	if not c.tour.charter_record:
		if colours:
			colours.free()
			colours = null
		return
	if not colours:
		colours = preload("res://charter_flags.gd").new()
		cars[0].add_child(colours)
	colours.set_record(c)

func refresh():
	if wagon_visit.car: wagon_visit.clear()
	if not moving:
		if service.council.plans.host>=0 and not exchange_clock: build_exchange_clock()
		fit_apple()
		if service.council.winter.supplied or service.council.first.seals: fit_works()
		elif service.council.built: fit_signs()
		fit_cisterns()
		fit_stage_stop()
	if mesa_line: mesa_line.decorate(service.council)
	fit_colours()
	if not moving and (market_car or service.council.markets.job>=0): park_market()
	if not moving and (transfer_car or service.council.yard.origin>=0):
		stage_transfer(service.council.yard.origin)
	var ditch = service.council.ditch
	if not moving and ditch.hub>=0 and (not headgate or not headgate.matches(ditch,service.council.coach,service.council.markets)):
		if headgate: headgate.free()
		headgate = preload("res://headgate.gd").new()
		headgate.build(ditch,service.council.coach,service.council.markets)
		add_child(headgate)
	if not moving and service.council.outings.panels:
		if not enamel:
			enamel = Enamel.new()
			scenery.add_child(enamel)
			scenery.depot_only.append(enamel)
			enamel.visible = not scenery.cut_open
		enamel.mount(service.council)
	if not moving and service.council.midnight.visits:
		if not wire_lamps:
			wire_lamps = preload("res://wire_lamps.gd").new()
			scenery.add_child(wire_lamps)
			scenery.depot_only.append(wire_lamps)
			wire_lamps.visible = not scenery.cut_open
		wire_lamps.hang(service.council.midnight)
	if not moving and service.parcels.total():
		for town in [1,2]:
			var places: Array = service.parcels.gifts(service.parcels.ledger,town)
			if not places: continue
			if not bluff_tables[town]:
				bluff_tables[town] = BluffTable.new()
				add_child(bluff_tables[town])
			bluff_tables[town].settle(places,town)
	if not moving and (service.churn[0] or service.churn[1]) and (not cream_cart or cream_cart.stock!=service.churn):
		if cream_cart: cream_cart.free()
		cream_cart = Cart.new()
		add_child(cream_cart)
		cream_cart.build(service.churn)
	if not moving and service.meadow.max()>=0: plant_bank()
	if street and not moving: street.dress_fair(service.fair.flags)
	if not moving: scenery.counter.punch(service.register)
	if not moving and service.register.proof.printed:
		if not timetable:
			timetable = Timetable.new()
			add_child(timetable)
		timetable.display(service.register.proof)
		if not scenery.penny_whistle and service.register.proof.press.dates.size()==3:
			scenery.penny_whistle = PennyWhistle.new()
			scenery.add_child(scenery.penny_whistle)
			scenery.penny_whistle.build(service.register.proof)
			scenery.penny_whistle.visible = not scenery.cut_open
	if not moving and (street_flowers or service.seeds.lamps.size()):
		if not street_flowers:
			street_flowers = preload("res://street_flowers.gd").new()
			town.add_child(street_flowers)
		street_flowers.grow(service.seeds.lamps)
	var dates: Array = service.players.dates
	if not moving and dates.max() and (not playbill or playbill.last_day!=dates.max()):
		if not playbill:
			playbill = Playbill.new()
			town.add_child(playbill)
		playbill.display(dates,dates.find(dates.max()))
	if not moving and (service.stamps[2] or service.charter.held[2]):
		if not bend_stop:
			bend_stop = Bend.new()
			add_child(bend_stop)
			bend_stop.build(self)
		bend_stop.settle(service,evening)
		ambience.spring_at(bend_stop.stage,camera.position)
	if not moving and (service.stamps[1] or service.charter.held[1]):
		if not cottonwood:
			cottonwood = Cottonwood.new()
			add_child(cottonwood)
			cottonwood.build(quality)
		cottonwood.settle(service,evening)
		if cottonwood.stage>0: SiteWork.install(self,3)
		if not east and cottonwood.stage>=2:
			east = East.new()
			add_child(east)
			east.build(self)
		if east and not flats and service.orchard.count()==6:
			flats = Flats.new()
			add_child(flats)
			flats.build(self)
			flats.fit_tower(camera,pixels_at_unit_depth)
	if not moving and east and service.little.count() and (not music_box or music_box.cars!=service.little.count()):
		if music_box: music_box.free()
		music_box = Clockwork.new()
		east.add_child(music_box)
		music_box.build(service.little.count())
	var staffed: bool = service.stamps[0]>0
	var stakes: bool = staffed or service.charter.held[0]==service.charter.GOODS
	if not moving and service.level<2 and stakes and (not survey or survey_staffed!=staffed):
		if survey: survey.queue_free()
		survey_staffed = staffed
		survey = Bluff.survey(survey_staffed)
		add_child(survey)
		SiteWork.install(self,0)
	if not moving and service.level<2 and Bluff.Ortega.progress(service)!=0:
		if not homestead:
			homestead = Bluff.new()
			add_child(homestead)
			homestead.homestead(self)
		homestead.settle_home(service,evening)
	if not bluff and service.level>=2:
		if homestead:
			homestead.free()
			homestead = null
		if survey:
			survey.queue_free()
			survey = null
		bluff = Bluff.new()
		add_child(bluff)
		bluff.build(self)
		SiteWork.install(self,0)
		scenery.scatter.open_west()
	if not moving and service.ferry.dates.size()==4 and not landing:
		landing = preload("res://ferry_landing.gd").new()
		add_child(landing)
		landing.mount(self)
		if service.ferry.crossing.best.size()==3: landing.launch()
	if landing and landing.boat and not (desk.switch_panel and desk.switch_panel.puzzle):
		service.ferry.market.display(landing.boat,service.day)
	if bluff and not moving:
		if service.council.winter.swing_line>=0 and not bluff.swing:
			bluff.swing = preload("res://porch_swing.gd").new()
			bluff.add_child(bluff.swing)
			bluff.swing.build()
			bluff.swing.visible = not bluff.open
		elif service.council.winter.swing_line<0 and bluff.swing:
			bluff.swing.free()
			bluff.swing = null
		if service.stamps[0]>=3: bluff.set_press()
		bluff.settle_home(service,evening)
		bluff.populate(service.bluff_street,evening,service.mailbag.orders.mask(),service.parcels)
		bluff.fit_yard(camera.position)
		bluff.mount_halt(service,evening)
	if not moving:
		var book = service.register.proof.press.copy_61
		display_homework(book.room)
		if book.room.days:
			if not paper_porch:
				paper_porch = PaperPorch.new()
				add_child(paper_porch)
			paper_porch.install(service.register.proof,evening)
			paper_porch.visible = paper_porch.host!=0 or not bluff.open
		elif paper_porch:
			paper_porch.free()
			paper_porch = null
	if not moving and not service.parcels.ledger.is_empty():
		if not scenery.parcel_tray:
			scenery.parcel_tray = ParcelTray.new()
			scenery.add_child(scenery.parcel_tray)
		scenery.parcel_tray.mount(service.parcels)
		scenery.parcel_tray.visible = not scenery.cut_open
	paint_boxcar()
	paint_coach()
	if not moving:
		cars[1].bunker.decorate(service.relay.inlays())
		cars[1].bunker.sign_service(service.council)
		cars[1].bunker.fit_plates(service.council.iron.fitted)
	var received: int = 9-service.keepsakes.dates.count(0)
	if received:
		if not scenery.porter_line:
			scenery.porter_line = PorterLine.new()
			scenery.add_child(scenery.porter_line)
		if scenery.porter_line.guests.size()!=received or scenery.porter_line.punched!=9-service.keepsakes.visits.count(0):
			scenery.porter_line.mount(service.keepsakes)
		scenery.porter_line.visible = not scenery.cut_open
	if not moving:
		var book = service.register
		if book.leaves[book.WINDFALL]:
			if not scenery.pips:
				scenery.pips = preload("res://planters.gd").new()
				scenery.add_child(scenery.pips)
			if scenery.pips.sprout(book.pips,service.basket.fruit):
				fit_garden()
			scenery.pips.visible = not scenery.cut_open
		elif scenery.pips:
			scenery.pips.free()
			scenery.pips = null
			fit_garden()
	if service.supper.menu>=0:
		if not scenery.supper_table:
			scenery.supper_table = SupperTable.new()
			scenery.add_child(scenery.supper_table)
		scenery.supper_table.set_table(service.supper)
		scenery.supper_table.visible = not scenery.cut_open
	elif scenery.supper_table:
		scenery.supper_table.free()
		scenery.supper_table = null
	if HomeNote.total(service)==9:
		if not scenery.note_bundle:
			scenery.note_bundle = NoteBundle.new()
			scenery.add_child(scenery.note_bundle)
		scenery.note_bundle.mount(HomeNote.style(service))
		scenery.note_bundle.visible = not scenery.cut_open
	elif scenery.note_bundle:
		scenery.note_bundle.free()
		scenery.note_bundle = null
	if service.sketchbook.pages.size()==3:
		if not scenery.depot_copy:
			scenery.depot_copy = DepotCopy.new()
			scenery.add_child(scenery.depot_copy)
		scenery.depot_copy.mount(service)
		scenery.depot_copy.visible = not scenery.cut_open
	elif scenery.depot_copy:
		scenery.depot_copy.free()
		scenery.depot_copy = null
	if service.charter.tales.printed:
		if not scenery.evening_book:
			scenery.evening_book = EveningBook.new()
			scenery.add_child(scenery.evening_book)
		scenery.evening_book.mount(service)
		scenery.evening_book.visible = not scenery.cut_open
	var play = service.register.theatre
	if not moving and play.dates.size()==6:
		if not scenery.theatre:
			scenery.theatre = Theatre.new()
			scenery.add_child(scenery.theatre)
		var staged: Array = play.on_stage()
		if scenery.theatre.picks!=staged: scenery.theatre.mount(staged,play.bills.size())
		scenery.theatre.visible = not scenery.cut_open
	elif play.dates.size()!=6 and scenery.theatre:
		scenery.theatre.free()
		scenery.theatre = null
	if not service.spares.replies.is_empty() or scenery.replies:
		if not scenery.replies:
			scenery.replies = Replies.new()
			scenery.add_child(scenery.replies)
		if scenery.replies.keys.size()!=service.spares.replies.size():
			scenery.replies.mount(service.spares)
		scenery.replies.visible = not scenery.cut_open
	if service.charter.tiles:
		if not scenery.tiles:
			scenery.tiles = Tiles.new()
			scenery.add_child(scenery.tiles)
		if scenery.tiles.mask!=service.charter.tiles:
			scenery.tiles.mount(service)
		scenery.tiles.visible = not scenery.cut_open
	if service.letters.count() and (not scenery.pins or scenery.pins.count!=service.letters.count()):
		if not scenery.pins:
			scenery.pins = PinCase.new()
			scenery.add_child(scenery.pins)
		scenery.pins.mount(service.letters)
		scenery.pins.visible = not scenery.cut_open
	sync_platform()
	desk.update()

func lighting():
	if night_office: night_office.light(evening)
	if paper_porch: paper_porch.light(evening)
	if room_mask or porch_page(): fit_edition()
	cars[0].crew.light_windows(evening)
	if bluff: bluff.light_windows(evening)
	elif homestead: homestead.home.panes.set_shader_parameter("dusk",evening)
	if cottonwood: cottonwood.light_windows(evening)
	if bend_stop: bend_stop.light_windows(evening)
	woodsmoke.set_shader_parameter("dusk",evening)
	mechanism.smoke.vapor.set_shader_parameter("dusk",evening)
	if ambience.enabled:
		ambience.mix_at(evening,true)
	scenery.glass.set_shader_parameter("dusk",evening)
	scenery.light_goods(evening)
	scenery.counter.paint.set_shader_parameter("dusk",evening)
	for i in [2,3]:
		cars[i].boxes.mesh.material.set_shader_parameter("dusk",evening)
	if street and street.glass:
		street.glass.set_shader_parameter("dusk",evening)
	var env := camera.environment
	env.background_color = Color("35221e").lerp(Color("241932"),evening)
	tabletop.set_shader_parameter("dusk",evening)
	tabletop.set_shader_parameter("backdrop",env.background_color)
	tabletop.set_shader_parameter("bounce",Color("624132").lerp(Color("533954"),evening))
	env.ambient_light_color = Color("d6e1ff").lerp(Color("94aaff"),evening)
	env.ambient_light_energy = lerpf(0.38,0.51,evening)
	sun.light_color = Color("ffe4b7").lerp(Color("ff9464"),evening)
	sun.light_energy = lerpf(1.11,0.28,evening)
	sun.rotation_degrees.x = lerpf(-29,-12,evening)
	for lamp in lamps:
		lamp.visible = evening>0.01
		lamp.light_energy = 1.62*evening

const NightTrain = preload("res://night_train.gd")

func night_train(ride := -1, ticket := -1):
	if special or moving:
		return
	var lines: Array
	if ride==-1 and desk.page=="finale":
		lines = service.charter.memories(service,desk.night_picks)
	elif ride==service.charter.DAY_OFF and desk.page=="finale":
		lines = service.charter.day_off(service)
	elif ride==service.picnic.HOMEWARD and desk.page=="picnic":
		lines = service.picnic.homeward(service)
	elif ride==service.picnic.HOMEWARD and desk.page=="tickets" and ticket>=0:
		lines = service.picnic.homeward(service,ticket)
	elif ride>=0 and desk.page=="specials":
		lines = service.introductions.program(service,ride)
	if lines.is_empty():
		return
	chime.silence()
	engine_bell.stow()
	special = NightTrain.new()
	special.begin(self,lines,ride,ticket)

func _unhandled_input(event):
	if visit_dock:
		if not (event is InputEventKey and (event.meta_pressed or event.ctrl_pressed or event.alt_pressed)): visit_dock.handle(event)
		return
	if apple_dock:
		if not (event is InputEventKey and (event.meta_pressed or event.ctrl_pressed or event.alt_pressed)): apple_dock.handle(event)
		return
	if rosa:
		rosa.handle(event)
		return
	if stage_drive:
		if event is InputEventKey and event.pressed and not event.echo and not event.is_command_or_control_pressed():
			stage_drive.key(event.keycode)
		return
	# Leave system shortcuts such as Command-H and Command-M alone.
	if event is InputEventKey and (event.meta_pressed or event.ctrl_pressed):
		var edit_move: bool = event.keycode==KEY_Z and event.is_command_or_control_pressed() and not event.alt_pressed
		if edit_move and desk.switch_panel and desk.switch_panel.puzzle:
			if event.pressed and not event.echo: desk.switch_panel.puzzle.back()
			return
		if not edit_move or desk.page!="yard" or projection or special or darkroom.visible:
			return
	if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed:
		if desk.page=="winter" and event.keycode==KEY_G and not event.shift_pressed:
			if service.council.winter.swing_line>=0: service.council.winter.porch(desk)
			elif service.council.winter.fiddle_line>=0: service.council.winter.stage(desk)
			else: service.council.winter.breakfast.garden(desk)
			return
		if pantry_dock and not event.shift_pressed:
			if event.keycode==KEY_G and pantry_dock.garden and pantry_dock.garden.visible:
				pantry_dock.depart(true)
				return
			if event.keycode==KEY_C and pantry_dock.meal.gifts:
				pantry_dock.coaches()
				return
			if event.keycode in [KEY_1,KEY_2,KEY_3]:
				pantry_dock.select(event.keycode-KEY_1)
				return
			if event.keycode==KEY_SPACE:
				pantry_dock.depart()
				return
		if desk.page=="" and event.shift_pressed and event.keycode==KEY_5 and desk.chapter.offer_button.is_visible_in_tree():
			desk.chapter.offer.open(desk)
			return
		if desk.page=="clock_delivery" and not event.is_command_or_control_pressed():
			desk.chapter.offer.delivery.key(desk,event.keycode)
			return
		if desk.page=="freight_offer":
			if event.keycode==KEY_ESCAPE: desk.close()
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: desk.chapter.offer.drive(desk)
			elif event.keycode in range(KEY_1,KEY_4+1): desk.chapter.offer.pick(desk,event.keycode-KEY_1)
			return
	if reunion_box and event is InputEventKey and not event.alt_pressed and reunion_box.handles(event.keycode):
		if event.pressed and not event.echo: reunion_box.choose(event.keycode)
		return
	if event is InputEventKey and event.keycode==KEY_D and event.pressed and not event.echo and not event.alt_pressed and service.council.dispatcher.next_button:
		service.council.dispatcher.toggle_drive()
		return
	if event is InputEventKey and event.keycode==KEY_ESCAPE and event.pressed and not event.echo and service.council.dispatcher.banner:
		service.council.dispatcher.cancel()
		return
	if event is InputEventKey and event.keycode==KEY_F11 and event.pressed and not event.echo:
		display.toggle(self)
		return
	if mesa_line and mesa_line.postbox and mesa_line.postbox.box_ui:
		if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed and not event.is_command_or_control_pressed():
			mesa_line.postbox.key(event.keycode)
		return
	if mesa_line and mesa_line.yard:
		if event is InputEventMouseButton: mesa_line.yard.click(event)
		if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed: mesa_line.yard.key(event.keycode)
		return
	if mesa_line and mesa_line.trip>=0:
		if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: mesa_line.arrive(self)
			elif mesa_line.local_run and not event.is_command_or_control_pressed() and not event.shift_pressed: mesa_line.local_run.key(event.keycode)
			elif event.keycode==KEY_SPACE and mesa_line.passenger: mesa_line.paused = not mesa_line.paused
		return
	if site_work:
		site_work.handle(event)
		return
	if rounds:
		rounds.handle(event)
		return
	if works:
		works.handle(event)
		return
	if driver and desk.page=="":
		driver.handle(event)
		return
	if curtain_call:
		curtain_call.handle(event)
		return
	if conductor:
		conductor.handle(event)
		return
	if desk.cups:
		desk.cups.handle(event)
		return
	if desk.switch_panel:
		desk.switch_panel.handle(event)
		return
	if projection:
		projection.handle(event)
		return
	if special:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_ESCAPE:
				special.finish()
			elif event.keycode==KEY_V and special is NightTrain:
				special.toggle_towns()
			elif event.keycode==KEY_SPACE:
				special.toggle_reading()
			elif event.keycode==KEY_M:
				toggle_sound()
		return
	if darkroom.exposing:
		return
	if darkroom.visible and event is InputEventKey:
		camera_key(event)
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_ENTER,KEY_KP_ENTER: darkroom.expose()
				KEY_ESCAPE: darkroom.skip()
				KEY_R: darkroom.frame()
				KEY_L: darkroom.light()
		return
	if desk.logbook and event is InputEventKey and event.pressed:
		desk.logbook.page_key(event.keycode)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if desk.page=="" and tender_mode and cars[1].bunker.click(self,event): return
		if desk.page=="" and enamel_hint and enamel.click(self,event): return
		if desk.page=="" and stage_stop and stage_stop.watching and stage_stop.click(self,event): return
		if desk.page=="" and post_portrait() and not moving and service.council.clocks.active>=0:
			if exchange_clock.click(camera,event): desk.open("keeper")
			if exchange_clock.pressed!=Vector2.INF or desk.page=="keeper": return
		if desk.page=="" and at_garden():
			if headgate.toys.selected>=0 and not at_visitors() and not at_cabinet() and headgate.toys.click(desk,event): return
			if at_toys(): return
			if headgate.cabinet.selected>=0 and not at_visitors() and headgate.cabinet.click(desk,event): return
			if at_cabinet(): return
			var down: Vector2 = headgate.pressed
			headgate.pressed = Vector2.INF
			var town: int = headgate.bed(camera,event.position)
			if town>=0:
				if event.pressed: headgate.pressed = event.position
				elif down.distance_to(event.position)<5. and headgate.bed(camera,down)==town: service.council.ditch.read_bed(desk,town)
				return
		if night_office:
			var point: Vector2 = night_office.pressed
			night_office.pressed = Vector2.INF
			if desk.page=="" and at_night_office() and night_office.letters.covers(camera,event.position):
				if event.pressed: night_office.pressed = event.position
				elif point.distance_to(event.position)<5. and night_office.letters.covers(camera,point):
					service.council.midnight.letters.read(desk,night_office.letters.current,true)
				return
			var wide: bool = visiting==night_office.host and works_portrait() and service.council.finished()
			if desk.page=="" and (wide or at_night_office()) and night_office.hit(camera,event.position):
				if event.pressed: night_office.pressed = event.position
				elif point.distance_to(event.position)<5.:
					var plate: int = night_office.plate_at(camera,event.position)
					var key_index: int = night_office.keys.pick(night_office,camera,event.position)
					var reply: int = night_office.letters.pick(night_office,camera,event.position)
					if wide: service.council.mail.visit(desk)
					elif reply>=0 and reply==night_office.letters.pick(night_office,camera,point): night_office.letters.show_letter(self,reply)
					elif key_index>=0 and key_index==night_office.keys.pick(night_office,camera,point): night_office.keys.ring(self,key_index)
					elif plate>=0 and night_office.plate_at(camera,point)==plate: night_office.inspect(self,plate)
					else: desk.open("autumn_mail")
				return
		if at_route_sign() or order_at_site():
			var down_at := sign_press
			sign_press = Vector2.INF
			var site = landmarks[visiting]
			if site.hit_carving(camera,event.position):
				if event.pressed: sign_press = event.position
				elif down_at.distance_to(event.position)<5. and site.hit_carving(camera,down_at): desk.open("evening_carving")
				return
			if site.hit_route(camera,event.position):
				if event.pressed: sign_press = event.position
				elif down_at.distance_to(event.position)<5. and site.hit_route(camera,down_at): read_route_sign()
				return
			if order_at_site() and site.hit_sign(camera,event.position):
				if event.pressed: sign_press = event.position
				elif down_at.distance_to(event.position)<5. and site.hit_sign(camera,down_at): service.council.orders.offer(desk,visiting)
				return
		if desk.page=="" and at_porch() and paper_porch.loads==7:
			var start := paper_porch.pressed
			paper_porch.pressed = Vector2.INF
			var spine := paper_porch.pick_book(camera,event.position)
			if spine>=0:
				if event.pressed: paper_porch.pressed = event.position
				elif start.distance_to(event.position)<5. and paper_porch.pick_book(camera,start)==spine:
					service.register.proof.press.copy_61.room.read_book(desk,spine)
				return
			if paper_porch.hit(camera,event.position):
				if event.pressed: paper_porch.pressed = event.position
				elif start.distance_to(event.position)<5.: inspect_paper()
				return
		if desk.page=="" and at_timetable():
			var key := Timetable.pick(camera,event.position)
			var down := timetable.pressed
			timetable.pressed = Vector2.INF
			if key>=0:
				if event.pressed: timetable.pressed = event.position
				elif down.distance_to(event.position)<5. and Timetable.pick(camera,down)==key: read_square(key)
				return
		if desk.page=="" and reading_issue():
			var copy: PennyWhistle = scenery.penny_whistle
			var origin := copy.pressed
			copy.pressed = Vector2.INF
			if copy.hit(camera,event.position):
				if event.pressed: copy.pressed = event.position
				elif origin.distance_to(event.position)<5.:
					if copy.letter: turn_reply()
					else: read_issue()
				return
		var start := recipe_press
		recipe_press = Vector2.INF
		if desk.page=="" and reading_lunch() and recipe_hit(event.position):
			if event.pressed: recipe_press = event.position
			elif start.distance_to(event.position)<5.: turn_recipe()
			return
	if event is InputEventMouseMotion and tender_mode and cars[1].bunker.pressed!=Vector2.INF and cars[1].bunker.pressed.distance_to(event.position)>=5.:
		cars[1].bunker.pressed = Vector2.INF
	if event is InputEventMouseMotion and enamel_hint and enamel.pressed!=Vector2.INF and enamel.pressed.distance_to(event.position)>=5.:
		enamel.pressed = Vector2.INF
	if event is InputEventMouseMotion and paper_hint and scenery.penny_whistle.pressed.distance_to(event.position)>=5.:
		scenery.penny_whistle.pressed = Vector2.INF
	if event is InputEventMouseMotion and timetable and timetable.pressed.distance_to(event.position)>=5.:
		timetable.pressed = Vector2.INF
	if event is InputEventMouseMotion and recipe_press!=Vector2.INF and recipe_press.distance_to(event.position)>=5.:
		recipe_press = Vector2.INF
	if desk.guide.handle(event):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if not event.is_command_or_control_pressed() and not event.alt_pressed:
			if desk.page=="" and enamel and enamel.here(self) and event.keycode==KEY_ESCAPE:
				desk.chapter.board.choose(desk,-32)
				return
			if desk.page=="evening_carving":
				if event.keycode==KEY_ESCAPE: desk.close()
				return
			if event.keycode==KEY_E and event.shift_pressed and at_route_sign() and landmarks[visiting].evening>=0:
				desk.open("evening_carving")
				return
			if desk.page=="evening_preview":
				desk.chapter.board.evenings.key(desk,event.keycode)
				return
			if desk.page in ["order_offer","freight_links"] and event.keycode==KEY_P and service.council.built.size()==9:
				desk.chapter.board.evenings.open(desk)
				return
			if desk.page=="work_orders" and event.keycode==KEY_X and service.council.orders.guests:
				service.council.orders.Lists.clear(desk)
				return
			if desk.page=="invitation_plan":
				desk.chapter.board.planner.invitations.key(desk,event.keycode)
				return
			if desk.page in ["works_plan","delivery_plan"] and event.keycode==KEY_P:
				desk.chapter.board.planner.invitations.open(desk)
				return
			if desk.page=="delivery_plan":
				desk.chapter.board.planner.deliveries.key(desk,event.keycode)
				return
			if desk.page in ["works_plan","order_offer"] and event.keycode==KEY_D and service.council.built.size()<9:
				desk.chapter.board.planner.deliveries.open(desk)
				return
			if desk.page=="order_offer" and event.keycode==KEY_ESCAPE and desk.chapter.board.order_link>=0:
				service.council.orders.Links.back(desk)
				return
			if desk.page=="order_offer" and event.keycode==KEY_A and desk.sheet.has_node("TradeForecast"):
				desk.sheet.get_node("TradeForecast").preview(desk)
				return
			if desk.page=="order_offer" and event.keycode==KEY_W and service.council.first.seals:
				desk.chapter.board.order_crews.begin(desk)
				return
			if desk.page=="order_crews":
				desk.chapter.board.order_crews.key(desk,event.keycode)
				return
			if desk.page=="autumn_mail" and event.keycode==KEY_F and service.council.mail.job<0 and service.council.mail.Partners.options(service.council):
				desk.open("mail_partners")
				return
			if desk.page=="mail_partners":
				service.council.mail.Partners.key(desk,event.keycode)
				return
			if desk.page=="freight_links":
				service.council.orders.Links.key(desk,event.keycode)
				return
			if desk.page=="work_orders" and event.keycode==KEY_F and desk.sheet.has_node("PairedOrder"):
				desk.sheet.get_node("PairedOrder").pressed.emit()
				return
			if desk.page=="work_orders" and event.keycode==KEY_L and service.CabSchool.eligible(service):
				desk.open("cab_school")
				return
			if desk.page=="feeders":
				if event.keycode==KEY_ESCAPE: desk.open("cab_school")
				elif event.keycode in range(KEY_1,KEY_4): service.CabSchool.Feeder.drive(desk,event.keycode-KEY_1)
				return
			if desk.page in ["cab_school","work_orders"] and event.keycode==KEY_R and service.CabSchool.Feeder.available(service):
				desk.open("feeders")
				return
			if desk.page=="cab_school":
				if event.keycode==KEY_ESCAPE: desk.open("work_orders")
				elif event.keycode in range(KEY_1,KEY_4): service.CabSchool.drive(desk,event.keycode-KEY_1)
				return
			if desk.page in ["works_ledger","founders_shift"] and event.keycode==KEY_S and service.council.shift.shop.owner>=0:
				desk.open("company_store")
				return
			if desk.page=="company_store":
				if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_ESCAPE]:
					desk.sheet.get_node("StoreCounter").select([KEY_1,KEY_2,KEY_3,KEY_ESCAPE].find(event.keycode))
				return
			if wagon_visit.car and not desk.page:
				if event.keycode==KEY_W:
					wagon_visit.close = not wagon_visit.close
					wagon_visit.show_load(self)
					return
				if event.keycode in [KEY_1,KEY_2,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
					wagon_visit.action(desk,0 if event.keycode==KEY_1 else 2 if event.keycode==KEY_ESCAPE else 1)
					return
			if stage_stop and (desk.page=="town_plans" or (not desk.page and stage_stop.watching)) and event.keycode==KEY_D:
				take_reins()
				return
			if desk.page=="town_plans" and stage_stop and event.keycode==KEY_V and not event.is_command_or_control_pressed():
				stage_stop.visit(self)
				return
			if desk.page=="" and stage_stop and stage_stop.watching:
				if event.keycode==KEY_B:
					desk.chapter.read_plate()
					return
				if event.keycode in [KEY_ESCAPE,KEY_2]:
					stage_stop.leave(self)
					return
				if event.keycode in [KEY_1,KEY_ENTER,KEY_KP_ENTER]:
					stage_stop.visit(self,not stage_stop.close)
					return
			if desk.page=="" and cistern_visit>=0:
				if event.keycode in [KEY_LEFT,KEY_RIGHT]:
					for k in [1,2,3]:
						var site := posmod(cistern_visit+(k if event.keycode==KEY_RIGHT else -k),3)
						if cisterns[site]:
							visit_cistern(site)
							break
					return
				if event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
					leave_cistern()
					return
			if desk.page=="school_pairs":
				service.council.markets.pals.key(desk,event.keycode)
				return
			if desk.page=="school_routes":
				service.council.markets.comparison.key(desk,event.keycode)
				return
			if desk.page=="spring_album":
				service.council.outings.cards.browse(desk,event.keycode)
				return
			if event.keycode==KEY_A and (desk.page=="spring_cards" or (desk.page=="excursions" and service.council.outings.host<0)):
				service.council.outings.cards.album(desk)
				return
			if desk.page=="spring_cards" and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_M,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
				service.council.outings.cards.key(desk,event.keycode)
				return
			if desk.page=="spring_plan" and event.keycode in [KEY_M,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_ESCAPE,KEY_P,KEY_D,KEY_C,KEY_H,KEY_Z,KEY_X]:
				service.council.outings.plan.key(desk,event.keycode)
				return
			if desk.page in ["sunday_book","valley_hospital","market_days"] and event.keycode==KEY_N and service.council.markets.Register.ready(service.council):
				desk.open("night_register")
				return
			if desk.page=="valley_hospital":
				if event.keycode==KEY_R:
					service.council.markets.hospital.compare(desk)
					return
				if event.keycode==KEY_T and headgate:
					headgate.toys.house.visit(desk)
					return
				if event.keycode==KEY_ESCAPE: desk.open("founders_week")
				elif event.keycode in range(KEY_1,KEY_7): service.council.markets.hospital.start(desk,event.keycode-KEY_1)
				return
			if desk.page in ["founders_week","sunday_book","market_days"] and event.keycode==KEY_V:
				var market = service.council.markets
				if market.job<0 and market.hospital.unlocked(market): desk.open("valley_hospital")
				return
			if desk.page=="founders_week":
				if event.keycode==KEY_ESCAPE: desk.open("sunday_book")
				elif event.keycode==KEY_T and headgate: headgate.toys.village.visit(desk)
				elif event.keycode in range(KEY_1,KEY_7): service.council.markets.week.start(desk,event.keycode-KEY_1)
				return
			if desk.page=="mesa_connections":
				service.council.connections.keypress(desk,event.keycode)
				return
			if desk.page=="mixed_shift":
				service.council.markets.mixed.keypress(desk,event.keycode)
				return
			if desk.page=="night_register" and event.keycode==KEY_M:
				desk.open("mixed_shift")
				return
			if desk.page=="night_register" and event.keycode==KEY_ESCAPE:
				desk.open("sunday_book")
				return
			if desk.page=="sunday_book" and event.keycode==KEY_F:
				desk.open("founders_week")
				return
			if desk.page=="sunday_book" and event.keycode==KEY_ESCAPE:
				desk.open("council")
				return
			if desk.page=="market_story" or (desk.page=="" and at_garden() and at_toys()):
				if desk.page=="market_story" and headgate.toys.reading and event.keycode in [KEY_D,KEY_F]:
					headgate.toys.key(desk,event.keycode)
					return
				if event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_R,KEY_G] or event.keycode-KEY_1 in range(6):
					headgate.toys.key(desk,event.keycode)
					return
			if desk.page=="keepsakes" or (desk.page=="" and at_garden() and at_cabinet()):
				var cabinet = headgate.cabinet
				if event.keycode==KEY_F and cabinet.lamps:
					var reading: bool = desk.page=="keepsakes" and cabinet.fair_page
					cabinet.read_entry(desk,mini(cabinet.selected,cabinet.lamps.size()-1),not reading)
					return
				if event.keycode==KEY_D and desk.page=="keepsakes":
					cabinet.drive(desk)
					return
				if event.keycode in range(KEY_1,KEY_8):
					cabinet.read_entry(desk,event.keycode-KEY_1)
					return
				if event.keycode in [KEY_LEFT,KEY_RIGHT]:
					cabinet.turn(desk,-1 if event.keycode==KEY_LEFT else 1)
					return
				if event.keycode==KEY_ESCAPE and desk.page=="keepsakes":
					cabinet.visit(desk)
					return
			if desk.page=="council" and service.council.finished() and event.keycode in range(KEY_1,KEY_9):
				var index := int(event.keycode-KEY_1)
				const Year = preload("res://railway_year.gd")
				if Year.unlocked(service.council)[index]: desk.open(Year.PAGES[index])
				return
			if desk.page=="town_clocks" and event.keycode==KEY_K and service.council.clocks.active>=0 and service.council.plans.host>=0:
				desk.open("keeper")
				return
			if desk.page=="keeper" and event.keycode==KEY_ESCAPE:
				desk.open("town_clocks")
				return
			if desk.page=="town_plans" and event.keycode==KEY_S and not event.is_command_or_control_pressed() and not event.alt_pressed:
				service.council.plans.sisters.begin(desk)
				return
			if desk.page=="council" and event.keycode==KEY_J and event.shift_pressed:
				if preload("res://sister_quote.gd").route(service)>=0: desk.open("sister_quote")
				return
			if desk.page=="" and event.keycode==KEY_M and event.shift_pressed and desk.chapter.mesa.is_visible_in_tree():
				desk.chapter.ride_mesa()
				return
			if desk.page=="" and event.keycode==KEY_B and event.shift_pressed and desk.chapter.review.is_visible_in_tree():
				desk.open("works_choice")
				return
			if desk.page=="spring_sites":
				if not event.is_command_or_control_pressed(): desk.sheet.get_node("SpringSites").key(event.keycode)
				return
			if desk.page=="works_choice":
				if not event.shift_pressed and not event.is_command_or_control_pressed(): desk.sheet.get_node("WorksChoice").key(event.keycode)
				return
			if desk.page=="sister_quote":
				if desk.sheet.has_node("SisterQuote"): desk.sheet.get_node("SisterQuote").key(event.keycode)
				return
			if desk.page=="sister_plan" and not event.is_command_or_control_pressed() and not event.alt_pressed:
				service.council.plans.sisters.key(desk,event.keycode)
				return
			if desk.page=="town_plans" and event.keycode==KEY_F and service.council.plans.partner<0 and service.council.built.size()<9:
				service.council.plans.choices.begin(desk)
				return
			if desk.page=="freight_choices":
				service.council.plans.choices.key(desk,event.keycode)
				return
			if desk.page=="exchange" and event.keycode==KEY_P:
				service.council.plans.change_target(desk)
				return
			if desk.page=="winter" and event.keycode==KEY_N and not event.is_command_or_control_pressed() and preload("res://snow_train.gd").eligible(service.council):
				desk.open("snow_train")
				return
			if desk.page=="snow_train":
				if event.keycode==KEY_ESCAPE: desk.open("winter")
				elif event.keycode in [KEY_1,KEY_2,KEY_3]: preload("res://snow_train.gd").choose(desk,event.keycode-KEY_1)
				return
			if desk.page in ["exchange","winter"] and event.keycode==KEY_W and service.council.plans.partner>=0 and service.council.winter.job<0 and not service.council.winter.supplied:
				desk.open("clock_study")
				return
			if desk.page=="" and event.keycode==KEY_G and service.council.winter.fiddle_line>=0 and service.council.winter.viewing(self)==2:
				service.council.winter.stage(desk)
				return
			if desk.page=="" and event.keycode in [KEY_TAB,KEY_SPACE] and not event.shift_pressed and service.council.winter.team_key(self,event.keycode): return
			if desk.page=="" and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and not event.shift_pressed and service.council.winter.viewing(self)>=0:
				desk.open("winter")
				return
			if desk.page=="winter" and event.keycode in [KEY_7,KEY_8,KEY_9] and service.council.winter.job<0:
				service.council.winter.visit(desk,event.keycode-KEY_7)
				return
			if desk.page=="winter" and event.keycode==KEY_B and service.council.winter.can_assign(service.council):
				desk.open("builder_roster")
				return
			if desk.page=="builder_roster":
				desk.sheet.get_node("BuilderRoster").choose(event.keycode)
				return
			if desk.page=="clock_study":
				desk.sheet.get_node("ClockStudy").input_key(event.keycode)
				return
			if desk.page=="express_trials" and event.keycode in [KEY_ESCAPE,KEY_1,KEY_2,KEY_3]:
				if event.keycode==KEY_ESCAPE: desk.open("winter")
				else: service.council.winter.trials.choose(desk,event.keycode-KEY_1)
				return
			if desk.page=="winter" and event.keycode==KEY_E and service.council.winter.supplied.size()==3:
				desk.open("express_trials")
				return
			if desk.page=="town_stories":
				desk.chapter.board.planner.stories.key(desk,event.keycode)
				return
			if event.keycode==KEY_T and (desk.page=="works_plan" or (desk.page=="winter" and service.council.winter.job<0)):
				desk.chapter.board.planner.stories.open(desk)
				return
			if desk.page in ["works_plan","winter"] and event.keycode==KEY_E:
				desk.chapter.board.planner.express.open(desk)
				return
			if desk.page=="brigade_forecast":
				desk.sheet.get_node("BrigadeForecast").key(event.keycode)
				return
			if desk.page=="express_forecast" and event.keycode in [KEY_ESCAPE,KEY_B,KEY_R,KEY_S,KEY_W,KEY_N,KEY_1,KEY_2,KEY_3]:
				desk.chapter.board.planner.express.key(desk,event.keycode)
				return
			if desk.page=="mesa_survey":
				desk.chapter.board.planner.survey.key(desk,event.keycode)
				return
			if desk.page=="works_plan" and event.keycode==KEY_V:
				desk.chapter.board.planner.survey.open(desk)
				return
			if desk.page=="atlas" and service.council.home>=0 and service.celebrated:
				if event.keycode==KEY_M and mesa_line:
					desk.sheet.find_child("MesaTimetable",true,false).grab_focus()
					mesa_line.open(desk)
					return
				if service.council.built.size()<9 and (event.keycode==KEY_V or (event.keycode==KEY_M and not mesa_line)):
					desk.sheet.find_child("MesaReview",true,false).grab_focus()
					desk.chapter.board.planner.survey.open(desk)
					return
			if desk.page=="works_plan" and event.keycode==KEY_Y:
				desk.open("yard_practice")
				return
			if desk.page=="yard_practice":
				desk.sheet.get_node("YardPractice").key(event.keycode)
				return
			if desk.page=="works_plan" and event.keycode==KEY_W:
				desk.chapter.board.planner.wire.open(desk)
				return
			if desk.page=="wire_practice":
				desk.chapter.board.planner.wire.key(desk,event.keycode)
				return
			if desk.page=="works_plan" and event.keycode==KEY_G:
				desk.chapter.board.planner.supply.open(desk)
				return
			if desk.page=="supply_plan":
				desk.chapter.board.planner.supply.key(desk,event.keycode)
				return
			if desk.page=="first_work" and event.keycode==KEY_G:
				service.council.first.challenge(desk)
				return
			if desk.page=="works_plan" and event.keycode==KEY_F:
				desk.chapter.board.planner.pairs.begin(desk)
				return
			if desk.page=="founding_pairs" and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_A,KEY_B,KEY_C,KEY_D,KEY_Z,KEY_X,KEY_H,KEY_ESCAPE]:
				desk.chapter.board.planner.pairs.key(desk,event.keycode)
				return
			if desk.page=="works_plan" and event.keycode==KEY_M:
				desk.chapter.board.planner.freight.open(desk)
				return
			if desk.page=="market_forecast" and event.keycode in [KEY_N,KEY_L,KEY_R]:
				desk.chapter.board.planner.freight.preview(desk,[KEY_N,KEY_L,KEY_R].find(event.keycode))
				return
			if desk.page=="market_forecast" and (event.keycode==KEY_ESCAPE or event.keycode in range(KEY_1,KEY_7+1)):
				desk.chapter.board.planner.freight.apply(desk,-1 if event.keycode==KEY_ESCAPE else event.keycode-KEY_1)
				return
			if desk.page=="works_plan" and event.keycode==KEY_N:
				desk.open("special_plans")
				return
			if desk.page=="works_plan" and event.keycode==KEY_S:
				desk.open("service_plans")
				return
			if desk.page in ["service_plans","tour_plans"] and event.keycode==KEY_T:
				desk.open("tour_plans" if desk.page=="service_plans" else "service_plans")
				return
			if desk.page in ["service_plans","special_plans","tour_plans"] and (event.keycode==KEY_ESCAPE or event.keycode in range(KEY_1,KEY_9+1)):
				desk.chapter.board.planner.services.apply(desk,-1 if event.keycode==KEY_ESCAPE else event.keycode-KEY_1)
				return
		if event.keycode==KEY_C and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if desk.page=="works_plan":
				desk.chapter.board.planner.preview(desk)
				return
			if desk.page=="excursions" and service.council.outings.host<0 and service.council.outings.terminal(service.council)>=0:
				desk.open("spring_coaches")
				return
		if desk.page in ["spring_coaches","coach_forecast"] and event.keycode==KEY_T and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.open("town_special" if desk.page=="spring_coaches" else "special_forecast")
			return
		if desk.page in ["town_special","special_forecast"] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE:
				desk.open("spring_coaches" if desk.page=="town_special" else "coach_forecast")
				return
			if desk.page=="town_special" and event.shift_pressed and event.keycode==KEY_W:
				desk.view(tender_view.bind(true))
				return
			if desk.page=="town_special" and event.keycode==KEY_V:
				enamel_view()
				return
			if desk.page=="town_special" and event.keycode in range(KEY_1,KEY_3+1):
				var spring = service.council.outings
				spring.start(desk,event.keycode-KEY_1,spring.Special.ID)
				return
		if desk.page=="spring_coaches" and event.keycode in range(KEY_4,KEY_6+1) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var council = service.council
			if council.winter.breakfast.gifts and council.outings.host<0:
				council.outings.start(desk,event.keycode-KEY_4,council.outings.Meal.BASE+council.winter.breakfast.gifts)
			return
		if desk.page=="spring_coaches" and event.keycode in range(KEY_1,KEY_3+1) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var outing = service.council.outings
			var returns: int = outing.Returns.route(service.council)
			if returns>=0 and outing.host<0: outing.start(desk,event.keycode-KEY_1,returns)
			return
		if desk.page=="joint_service" and not event.is_command_or_control_pressed() and not event.alt_pressed and (event.keycode in [KEY_ESCAPE,KEY_F,KEY_T,KEY_V,KEY_K] or event.keycode in range(KEY_1,KEY_9+1)):
			desk.chapter.board.joint.key(desk,event.keycode)
			return
		if desk.page=="school_forecast" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.chapter.board.planner.schools.key(desk,event.keycode)
			return
		if desk.page=="coach_forecast" and event.keycode==KEY_S and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.chapter.board.planner.schools.open(desk)
			return
		if event.keycode==KEY_ESCAPE and desk.page in ["spring_coaches","coach_forecast"]:
			desk.open("works_plan" if desk.page=="coach_forecast" else "excursions")
			return
		if desk.page=="market_days" and (event.keycode in range(KEY_1,KEY_6+1) or event.keycode in [KEY_H,KEY_W,KEY_P,KEY_Z,KEY_X,KEY_C,KEY_D,KEY_G,KEY_B,KEY_S,KEY_F,KEY_R]) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.markets.key(desk,event.keycode)
			return
		if desk.page in ["garden_shuttle","brigade_coach"] and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode in [KEY_ESCAPE,KEY_G,KEY_B]: desk.open("last_coach")
			elif event.keycode-KEY_0 in range(4): service.council.coach.shuttle.choose(desk,event.keycode-KEY_0,desk.page=="brigade_coach")
			return
		if desk.page=="lantern_fair" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.coach.fair.key(desk,event.keycode)
			return
		if desk.page=="works_evenings" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.coach.works.key(desk,event.keycode)
			return
		if desk.page=="last_coach" and (event.keycode in range(KEY_1,KEY_6+1) or event.keycode in [KEY_T,KEY_F,KEY_B,KEY_G,KEY_H,KEY_R,KEY_P,KEY_C,KEY_Z,KEY_X,KEY_D]) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.coach.key(desk,event.keycode)
			return
		if desk.page=="builders_train" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.Builders.key(desk,event.keycode)
			return
		if desk.page=="council" and event.keycode==KEY_B and not event.is_command_or_control_pressed() and not event.alt_pressed and service.celebrated and service.council.home>=0 and service.council.built.size()<9:
			desk.open("builders_train")
			return
		if desk.page=="wire_letter" and event.keycode in [KEY_ESCAPE,KEY_1,KEY_2,KEY_3,KEY_LEFT,KEY_RIGHT] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.midnight.letters.key(desk,event.keycode)
			return
		if desk.page=="midnight_wire" and event.keycode==KEY_P and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.midnight.letters.read(desk,service.council.mail.delivered.front())
			return
		if desk.page=="midnight_wire" and event.keycode==KEY_L and not event.alt_pressed:
			service.council.midnight.read_lamps(desk)
			return
		if desk.page=="midnight_wire" and event.keycode in [KEY_1,KEY_2,KEY_3] and not event.alt_pressed:
			var wire = service.council.midnight
			var town_index := int(event.keycode-KEY_1)
			wire.start(desk,town_index,wire.next(town_index))
			return
		if desk.page=="parcel_routes" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.mail.parcels.key(desk,event.keycode)
			return
		if desk.page=="crew_roster" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.mail.riders.roster.key(desk,event.keycode)
			return
		if desk.page=="autumn_mail" and event.keycode==KEY_R and service.council.mail.job<0 and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.mail.riders.roster.offer(desk)
			return
		if desk.page=="post_riders" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.mail.riders.key(desk,event.keycode)
			return
		if desk.page=="mail_covers" and event.keycode in [KEY_ESCAPE,KEY_K]:
			desk.open("autumn_mail")
			return
		if desk.page=="autumn_mail" and event.keycode==KEY_K and service.council.mail.covers.max()>=0 and not event.is_command_or_control_pressed():
			desk.open("mail_covers")
			return
		if desk.page=="autumn_mail" and service.council.mail.job>=0 and event.keycode in [KEY_F,KEY_R,KEY_H,KEY_P,KEY_D,KEY_C,KEY_Z,KEY_1,KEY_2,KEY_3] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.mail.key(desk,event.keycode)
			return
		if desk.page=="acequia" and event.keycode==KEY_N and not event.alt_pressed and service.council.ditch.job<0 and service.council.ditch.count()>=3:
			desk.open("night_gates")
			return
		if desk.page=="night_gates" and not event.alt_pressed:
			if event.keycode in [KEY_ESCAPE,KEY_N]: desk.open("acequia")
			elif event.keycode-KEY_1 in range(3): service.council.ditch.start(desk,9+event.keycode-KEY_1)
			return
		if desk.page=="acequia" and service.council.ditch.job>=0 and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_G,KEY_H,KEY_Z,KEY_M] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.ditch.key(desk,event.keycode)
			return
		if desk.page in ["water_trains","meter_forecast","fire_drills","road_cisterns"] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var water = service.council.water
			if desk.page=="road_cisterns":
				if event.keycode==KEY_ESCAPE: desk.open("water_trains")
				elif event.keycode==KEY_V: visit_cistern(water.wells.best.find_custom(func(n):return n>0))
				elif event.keycode in range(KEY_1,KEY_4): water.start(desk,6+event.keycode-KEY_1)
				return
			if desk.page=="water_trains" and event.keycode==KEY_R and water.job<0 and water.served.size()==3 and service.council.plans.links:
				desk.open("road_cisterns")
				return
			if desk.page=="fire_drills":
				if event.keycode==KEY_ESCAPE: desk.open("water_trains")
				elif event.keycode in range(KEY_1,KEY_4): water.start(desk,3+event.keycode-KEY_1)
				return
			if event.keycode==KEY_F and water.job<0 and water.served.size()==3:
				desk.open("fire_drills")
				return
			if desk.page=="meter_forecast":
				if event.keycode==KEY_ESCAPE: desk.open("water_trains")
				elif event.keycode in range(KEY_1,KEY_4): water.start(desk,event.keycode-KEY_1)
				return
			if event.keycode==KEY_A and water.job<0 and not water.served:
				desk.open("meter_forecast")
				return
		if desk.page=="water_trains" and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_H,KEY_Z,KEY_M,KEY_B] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.water.key(desk,event.keycode)
			return
		if desk.page=="return_tickets" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: desk.open("excursions")
			elif event.keycode==KEY_B and service.council.outings.tickets.earned: inspect_brakes()
			elif event.keycode in range(KEY_1,KEY_4): service.council.outings.tickets.choose(desk,event.keycode-KEY_1)
			return
		if desk.page=="excursions" and service.council.outings.host<0 and event.keycode==KEY_R and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.council.tour.reunions.open(desk,true)
			return
		if desk.page=="excursions" and service.council.outings.host<0 and event.keycode in [KEY_7,KEY_8,KEY_9] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var town_index: int = event.keycode-KEY_7
			var o = service.council.outings
			if o.Thanks.crew(service.council,town_index)>=0: o.start(desk,town_index,o.Thanks.ID)
			return
		if desk.page=="excursions" and service.council.outings.host<0 and service.council.outings.tickets.earned and event.keycode==KEY_B and not event.is_command_or_control_pressed() and not event.alt_pressed:
			inspect_brakes()
			return
		if desk.page=="excursions" and service.council.outings.host>=0 and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var outing = service.council.outings
			if event.keycode==KEY_S and outing.charter==outing.PIONEER:
				desk.chapter.board.planner.schools.book(desk)
				return
			if event.keycode==KEY_P:
				desk.open("spring_plan")
				return
			if event.keycode==KEY_R:
				desk.open("return_tickets")
				return
			if event.keycode==KEY_H:
				outing.advise(desk)
				return
			if event.keycode>=KEY_1 and event.keycode<=KEY_6:
				var line: int = event.keycode-KEY_1
				if outing.riders(service.council,outing.at,line): outing.drive(desk,line)
				return
		if desk.page=="yard_timetable" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.sheet.get_node("YardTimetable").choose(event.keycode)
			return
		if desk.page=="winter_post" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.sheet.get_node("WinterPost").key(event.keycode)
			return
		if desk.page=="winter_workshop" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.sheet.get_node("Workshop").choose(event.keycode)
			return
		if desk.page=="switch_engine" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.sheet.get_node("SwitchEngine").input_key(event.keycode)
			return
		if desk.page=="winter" and desk.sheet.has_node("WinterBoard") and event.keycode in [KEY_F,KEY_T,KEY_A,KEY_R,KEY_W,KEY_J,KEY_K,KEY_B,KEY_C,KEY_S,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_H,KEY_Z,KEY_X] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_F: desk.sheet.get_node("WinterBoard").follow_tag()
			else: desk.sheet.get_node("WinterBoard").key(event.keycode)
			return
		if desk.page=="council" and service.council.home>=0 and not service.council.built and event.keycode==KEY_F and not event.alt_pressed and not event.is_command_or_control_pressed():
			service.council.first.train_home(desk)
			return
		if desk.page=="council" and service.council.built.size() in range(1,9) and event.keycode==KEY_F and not event.alt_pressed:
			desk.open("founders_shift")
			return
		if desk.page=="council" and event.keycode==KEY_J and service.council.peddler.towns(service.council) and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.open("peddler")
			return
		if desk.page=="works_ledger" and event.keycode==KEY_B and not event.alt_pressed:
			desk.chapter.board.freight_case(desk)
			return
		if desk.page=="works_ledger" and event.keycode==KEY_V and not event.alt_pressed:
			desk.chapter.board.visit_vane(desk)
			return
		if desk.page in ["peddler","works_ledger"] and mesa_line and event.keycode==KEY_M and not event.alt_pressed:
			mesa_line.open(desk)
			return
		if desk.page=="mesa_line" and mesa_line:
			if event.keycode==KEY_ESCAPE: mesa_line.leave(desk)
			elif event.keycode==KEY_O and mesa_line.postbox and not event.is_command_or_control_pressed() and not event.alt_pressed: mesa_line.postbox.visit(desk)
			elif event.keycode==KEY_R and not event.is_command_or_control_pressed() and not event.alt_pressed: mesa_line.local_train(desk)
			elif not event.alt_pressed and event.keycode in [KEY_F,KEY_G,KEY_T,KEY_N]: mesa_line.freight(desk,[KEY_F,KEY_G,KEY_T,KEY_N].find(event.keycode))
			elif not event.alt_pressed and event.keycode==KEY_P and service.council.connections.ready(service.council): desk.open("mesa_connections")
			elif not event.alt_pressed and event.keycode==KEY_X: mesa_line.release_job(desk)
			elif not event.alt_pressed: mesa_line.take_car(desk,event.keycode-KEY_1)
			return
		if desk.page in ["peddler","trade_circuit","circuit_tour"] and not event.alt_pressed and not event.is_command_or_control_pressed():
			service.council.peddler.keypress(desk,event.keycode)
			return
		if desk.page=="wagon_deck" and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.sheet.get_node("WagonBoard").key(event.keycode)
			return
		if desk.page=="reunion_train" and not event.alt_pressed and not event.is_command_or_control_pressed():
			service.council.tour.reunions.key(desk,event.keycode)
			return
		if desk.page=="tour_loads" and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.chapter.board.loads.key(desk,event.keycode)
			return
		if desk.page=="tour_routes" and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.chapter.board.dispatch_map.key(desk,event.keycode)
			return
		if desk.page=="wagon_school" and not event.alt_pressed and not event.is_command_or_control_pressed():
			service.council.shift.school.key(desk,event.keycode)
			return
		if desk.page=="founders_shift" and not event.alt_pressed and not event.is_command_or_control_pressed():
			service.council.shift.key(desk,event.keycode)
			return
		if desk.page=="works_bids" and not event.is_command_or_control_pressed() and not event.alt_pressed and event.keycode in [KEY_P,KEY_ESCAPE,KEY_X,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]:
			desk.chapter.board.bids.key(desk,event.keycode)
			return
		if desk.page in ["works_plan","home_preview"] and event.keycode==KEY_I and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.chapter.board.planner.inspect_sites(desk)
			return
		if desk.page=="works_plan" and not event.is_command_or_control_pressed() and not event.alt_pressed and event.keycode in [KEY_ESCAPE,KEY_Z,KEY_B,KEY_L,KEY_R,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]:
			desk.chapter.board.planner.key(desk,event.keycode)
			return
		if desk.page=="four_trains" and not event.is_command_or_control_pressed():
			desk.chapter.board.guide.contest.key(desk,event.keycode)
			return
		if desk.page=="council" and service.council.home<0 and event.keycode==KEY_F and not event.alt_pressed:
			desk.chapter.board.guide.contest.begin(desk)
			return
		if desk.page=="council" and service.council.home<0 and event.keycode==KEY_C and not event.alt_pressed:
			desk.chapter.board.guide.compare_starts(desk)
			return
		if desk.page=="project_pair" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if not event.shift_pressed: desk.chapter.board.guide.pair_key(desk,event.keycode)
			return
		if desk.page=="six_starts" and not event.alt_pressed:
			desk.chapter.board.guide.start_key(desk,event.keycode)
			return
		if desk.page=="opening_pair" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.chapter.board.guide.pair.key(desk,event.keycode)
			return
		if event.keycode==KEY_P and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if (desk.page=="home_preview" and service.council.home<0) or (desk.page=="council" and service.council.built.size()==1):
				desk.chapter.board.guide.pair.open(desk)
				return
		if desk.page=="sister_schedule" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.sheet.get_node("SisterSchedule").key(event.keycode)
			return
		if desk.page=="home_preview" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_J and desk.chapter.board.guide.Sisters.available(desk):
				desk.open("sister_schedule")
				return
			if event.keycode==KEY_D and not event.shift_pressed:
				desk.chapter.board.guide.drive_project(desk)
				return
			if event.keycode==KEY_F and service.council.home<0:
				desk.chapter.board.guide.edit(desk,KEY_TAB)
				return
			if event.keycode==KEY_ESCAPE:
				desk.chapter.board.guide.back(desk)
				return
			if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_H,KEY_Z,KEY_X,KEY_T]:
				desk.chapter.board.guide.edit(desk,event.keycode)
				return
		if desk.page=="supply_contract" and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode in [KEY_ESCAPE,KEY_G]: desk.open("council")
			elif event.keycode in [KEY_1,KEY_2]: service.council.Contract.drive(desk,event.keycode-KEY_1)
			return
		if desk.page=="council" and event.keycode==KEY_G and not event.alt_pressed and not event.is_command_or_control_pressed() and service.council.Contract.available(service):
			desk.open("supply_contract")
			return
		if desk.page=="council" and desk.chapter.board.Early.active(service) and event.keycode==KEY_P and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.chapter.board.guide.replan(desk)
			return
		if desk.page=="council" and desk.chapter.board.Early.active(service) and event.keycode in range(KEY_1,KEY_7) and not event.alt_pressed:
			desk.chapter.board.Early.drive(desk,event.keycode-KEY_1)
			return
		if desk.page=="council" and desk.sheet.has_node("TourBoard") and event.keycode in [KEY_1,KEY_2,KEY_H,KEY_Z,KEY_X,KEY_C,KEY_L,KEY_F,KEY_R,KEY_W,KEY_B] and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.sheet.get_node("TourBoard").key(event.keycode)
			return
		if desk.page=="works_job":
			var work = desk.chapter.board.job
			if event.keycode>=KEY_1 and event.keycode<KEY_1+work.cells.size():
				work.tap(event.keycode-KEY_1)
				return
			if event.keycode==KEY_H:
				work.show_hint()
				return
			if event.keycode==KEY_Z:
				work.back()
				return
		if desk.page=="relief":
			if not event.alt_pressed and not event.is_command_or_control_pressed(): desk.sheet.get_node("Relief").key(event.keycode)
			return
		if desk.page=="" and desk.chapter.relief_button.is_visible_in_tree() and event.keycode==KEY_R and event.shift_pressed and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.open("relief")
			return
		if desk.page=="" and desk.chapter.bay_button.is_visible_in_tree() and event.keycode==KEY_1 and event.shift_pressed and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.open("spare_bay")
			return
		if desk.page=="freight_school" and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.sheet.get_node("FreightSchool").key(event.keycode)
			return
		if desk.page=="spring_survey" and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.sheet.get_node("SpringSurvey").key(event.keycode)
			return
		if desk.page=="bay_survey" and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.sheet.get_node("BaySurvey").key(event.keycode)
			return
		if desk.page=="road_survey" and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_ESCAPE: desk.open("spare_bay")
			elif event.keycode==KEY_P and desk.chapter.Survey.options(desk): desk.open("spring_survey")
			elif event.keycode==KEY_T and desk.chapter.Survey.options(desk): desk.open("freight_school")
			elif event.keycode==KEY_X: desk.chapter.Survey.pin(desk,-1)
			elif event.keycode in range(KEY_1,KEY_6+1): desk.chapter.Survey.pin(desk,event.keycode-KEY_1)
			return
		if desk.page=="spare_bay" and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_ESCAPE: desk.close()
			elif event.keycode==KEY_S and desk.chapter.crossroads(): service.council.plans.sisters.begin(desk)
			elif event.keycode==KEY_M and desk.chapter.Flags.loan(service): desk.open("bay_survey")
			elif event.keycode==KEY_M and desk.chapter.Survey.options(desk): desk.open("road_survey")
			elif event.keycode in [KEY_1,KEY_2]: desk.chapter.book_bay(event.keycode-KEY_1)
			return
		if desk.page=="" and desk.chapter.is_visible_in_tree() and event.keycode in [KEY_1,KEY_2] and not event.shift_pressed and not event.alt_pressed and not event.is_command_or_control_pressed():
			desk.chapter.choose(event.keycode-KEY_1)
			return
		if desk.page=="siding":
			desk.sheet.get_child(-1).key(event.keycode)
			return
		if desk.page in ["","freight"] and event.keycode==KEY_2 and (event.shift_pressed or desk.page=="freight") and not moving and desk.controls.visible and service.siding.open(service):
			desk.open("siding")
			return
		if desk.page in ["","bookplate"] and at_porch() and event.keycode==KEY_R and not event.alt_pressed and not event.is_command_or_control_pressed() and paper_porch.volumes:
			if event.shift_pressed: paper_porch.play_trio(self)
			else: paper_porch.toggle(self,true)
			return
		if desk.page=="" and at_porch() and not event.is_command_or_control_pressed() and not event.alt_pressed and not event.shift_pressed:
			if event.keycode==KEY_Z and paper_porch.volumes:
				inspect_bindings()
				return
			if at_bindings() and event.keycode in range(KEY_1,KEY_6+1):
				var slot := int(event.keycode-KEY_1)
				if slot<paper_porch.volumes.size(): service.register.proof.press.copy_61.room.read_book(desk,slot)
				return
		if desk.page=="bookplate":
			var shelf_room = service.register.proof.press.copy_61.room
			match event.keycode:
				KEY_ESCAPE: desk.close()
				KEY_BRACKETLEFT: shelf_room.read_book(desk,desk.volume-1)
				KEY_BRACKETRIGHT: shelf_room.read_book(desk,desk.volume+1)
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
					if event.keycode-KEY_1<shelf_room.shelf.size(): shelf_room.read_book(desk,event.keycode-KEY_1)
			return
		if event.keycode==KEY_K and desk.page=="" and not event.alt_pressed and not moving and post_portrait() and service.council.clocks.active>=0:
			desk.open("keeper")
			return
		if event.keycode==KEY_L and desk.page=="" and not event.alt_pressed and not event.shift_pressed and not event.is_command_or_control_pressed() and at_night_office():
			night_office.letters.cycle(self)
			return
		if event.keycode==KEY_K and desk.page=="" and not event.alt_pressed and not event.is_command_or_control_pressed() and at_night_office() and night_office.keys.earned:
			night_office.keys.ring(self,night_office.keys.next())
			return
		if event.keycode==KEY_R and desk.page=="" and not event.alt_pressed and not event.shift_pressed and at_night_office():
			if night_office.examining(self): service.council.mail.visit(desk)
			else: night_office.inspect(self,0)
			return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and not event.alt_pressed and not event.shift_pressed and not event.is_command_or_control_pressed() and desk.page=="" and (at_night_office() or at_garden()):
			if at_night_office() and night_office.letters.current>=0: service.council.midnight.letters.read(desk,night_office.letters.current,true)
			elif at_cabinet(): headgate.cabinet.read_entry(desk,headgate.cabinet.selected)
			elif at_garden(): service.council.ditch.read_bed(desk,headgate.visitors.focus if at_visitors() else service.council.ditch.hub)
			else: desk.open("autumn_mail")
			return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.shift_pressed and not event.alt_pressed and not event.is_command_or_control_pressed() and at_route_sign():
			read_route_sign()
			return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and not event.alt_pressed and not event.shift_pressed and order_at_site():
			service.council.orders.offer(desk,visiting)
			return
		if desk.page=="" and at_porch() and event.keycode==KEY_B and paper_porch.volumes and not event.alt_pressed and not event.shift_pressed:
			service.register.proof.press.copy_61.room.read_book(desk,-1)
			return
		if desk.page=="" and at_porch() and event.keycode in [KEY_U,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_U: desk.open("reading_room")
			elif event.keycode==KEY_SPACE: paper_porch.toggle(self)
			else: inspect_paper()
			return
		if desk.page=="" and reading_issue() and event.keycode in [KEY_U,KEY_SPACE] and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_SPACE: turn_reply()
			else: read_issue()
			return
		if desk.page=="" and at_timetable() and not event.alt_pressed and not event.shift_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_SPACE:
				timetable.toggle(self)
				return
			if event.keycode==KEY_U and desk.PassTrips.available(service):
				desk.open("proof")
				return
			if event.keycode in range(KEY_1,KEY_9+1):
				read_square(event.keycode-KEY_1)
				return
		if desk.page=="" and event.keycode in [KEY_SPACE,KEY_U] and with_pia() and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_U: desk.open("window_trains")
			elif bend_stop.descent>=4.4: bend_stop.replay(self)
			return
		if desk.page=="" and event.keycode in [KEY_SPACE,KEY_U] and visiting_child() and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_U: desk.open("joinery")
			else: flats.lunch.visitor.wave()
			return
		if desk.page=="" and event.keycode in [KEY_SPACE,KEY_U] and reading_lunch() and not event.alt_pressed:
			if event.keycode==KEY_U: desk.open("sandwich")
			else: turn_recipe()
			return
		if desk.page=="" and event.keycode in [KEY_SPACE,KEY_U] and print_side() and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_U: desk.open("tags")
			elif print_side()>0: receipt_view()
			else: print_view()
			return
		if desk.page=="" and event.keycode in [KEY_SPACE,KEY_U] and at_concert() and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_U: desk.open("calls")
			else: play_calls()
			return
		if desk.page=="" and event.keycode in [KEY_SPACE,KEY_U] and at_puppy() and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_U:
				desk.open("badge")
			else:
				play_effect(preload("res://audio/porter_call.wav"))
				bluff.party.visit(bluff.party.CALL)
			return
		if desk.page=="" and at_theatre() and event.keycode in [KEY_SPACE,KEY_U] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_U: desk.open("shadow_play")
			else: scenery.theatre.toggle(self)
			return
		if event.keycode==KEY_U and desk.page=="" and at_board() and not event.alt_pressed:
			service.yard.openings.atlas.read(desk,cottonwood.board.leaf)
			return
		if event.keycode==KEY_SPACE and desk.page=="" and desk.guide.at_posters() and not event.is_command_or_control_pressed() and not event.alt_pressed:
			play_polka()
			return
		if event.keycode==KEY_SPACE and desk.page=="" and focus==desk.guide.seal_center(9) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			play_nocturne()
			return
		if desk.page in ["shadow_play","review","canyon","canyon_bag","canyon_letter","harvest","flyer"] and event.keycode==KEY_M and not event.is_command_or_control_pressed() and not event.alt_pressed:
			toggle_sound()
			var origin := desk.map_return
			desk.open(desk.page)
			desk.map_return = origin
			return
		if desk.page=="harvest" and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
			service.seeds.score().toggle(desk,event.keycode-KEY_1)
			return
		if desk.page=="last_light" and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			porch_music.light.toggle(desk,event.keycode-KEY_1)
			return
		if desk.page=="" and event.keycode==KEY_L and event.shift_pressed and desk.controls.visible and not moving:
			desk.open("last_light")
			return
		if desk.fiddle and event.keycode in [KEY_M,KEY_L]:
			if event.keycode==KEY_M: toggle_sound()
			elif not muted: desk.play_fiddle()
			return
		if desk.page=="home_edition":
			if event.keycode==KEY_ESCAPE:
				if desk.guide.reading: desk.close()
				else: desk.open("papers")
				return
			if event.keycode in [KEY_LEFT,KEY_RIGHT]:
				desk.papers.turn_lead(desk,-1 if event.keycode==KEY_LEFT else 1)
				return
		if desk.page=="songbook" and event.keycode==KEY_D and not event.is_command_or_control_pressed():
			desk.open("duets")
			return
		if desk.page=="mandolin":
			if event.keycode==KEY_M:
				toggle_sound()
				return
			if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
				desk.mandolin.strike(event.keycode-KEY_1)
				return
			if event.keycode==KEY_L:
				desk.mandolin.listen()
				return
			if event.keycode==KEY_D and not event.is_command_or_control_pressed():
				desk.mandolin.toggle_duet()
				return
			if event.keycode==KEY_ESCAPE:
				desk.mandolin.leave()
				return
		if desk.mending and not event.alt_pressed:
			desk.mending.key(event.keycode)
			return
		if desk.page=="sounder" and event.keycode in [KEY_PERIOD,KEY_MINUS]:
			desk.send_mark("." if event.keycode==KEY_PERIOD else "-")
			return
		if desk.page in ["passengers","freight"] and event.keycode in [KEY_M,KEY_4,KEY_B] and not event.alt_pressed and not event.shift_pressed and not event.is_command_or_control_pressed():
			var form = desk.sheet.get_child(-1)
			if form.get_script()==desk.BookingPreview:
				if event.keycode==KEY_M: form.cycle_map()
				elif event.keycode==KEY_B: form.depart(true,true)
				else: form.depart()
				return
		if desk.page in ["passengers","freight"] and event.keycode==KEY_L and not event.is_command_or_control_pressed() and not event.alt_pressed and not service.celebrated and service.level<4:
			desk.line_plan.start(desk)
			return
		if desk.page=="line_plan" and event.keycode in range(KEY_1,KEY_3+1) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.line_plan.select(desk,event.keycode-KEY_1)
			return
		if desk.page in ["passengers","freight"] and event.keycode==KEY_P:
			desk.toggle_loading()
			return
		if desk.page=="" and moving and event.keycode==KEY_A and event.shift_pressed and not event.alt_pressed:
			desk.ride_map.toggle_tour()
			return
		if desk.page=="" and event.keycode==KEY_H:
			desk.controls.visible = not desk.controls.visible
			return
		if desk.page=="" and not desk.controls.visible and event.keycode==KEY_ESCAPE:
			desk.controls.show()
			return
		if desk.page=="cover":
			return
		if desk.page=="" and homework_at()>=0 and not event.is_command_or_control_pressed() and not event.alt_pressed and not event.shift_pressed:
			if event.keycode==KEY_SPACE and homework[homework_at()].sheet_id:
				toggle_print_song(homework_at())
				return
			if event.keycode==KEY_F and service.register.proof.press.copy_61.room.post.prints:
				stop_print_song()
				homework[homework_at()].turn(service.register.proof.press.copy_61.room.post.prints)
				desk_sound(LEAF)
				desk.update()
				return
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				stop_print_song()
				desk.open("rail_school")
				return
			if event.keycode in range(KEY_1,KEY_3+1):
				homework_view(event.keycode-KEY_1)
				return
		if desk.page=="post_album" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var mail = service.register.proof.press.copy_61.room.post
			match event.keycode:
				KEY_ESCAPE: desk.open("picture_post")
				KEY_F: mail.browse(desk,desk.post_leaf,not desk.post_reverse)
				KEY_BRACKETLEFT: mail.browse(desk,desk.post_leaf-1,desk.post_reverse)
				KEY_BRACKETRIGHT: mail.browse(desk,desk.post_leaf+1,desk.post_reverse)
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
					if event.keycode-KEY_1<mail.days.size(): mail.browse(desk,event.keycode-KEY_1,desk.post_reverse)
			return
		if desk.page=="picture_post" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: desk.open("rail_school")
			elif event.keycode==KEY_A: service.register.proof.press.copy_61.room.post.browse(desk,-1)
			elif event.keycode in range(KEY_1,KEY_6+1): service.register.proof.press.copy_61.room.post.choose(desk,event.keycode-KEY_1)
			return
		if desk.page=="rail_school" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: desk.open("keeps")
			elif event.keycode==KEY_P and service.register.proof.press.copy_61.room.lessons.size()==3: desk.open("picture_post")
			elif event.keycode in range(KEY_1,KEY_3+1) and service.register.proof.press.copy_61.room.lessons.size()==3:
				service.register.proof.press.copy_61.room.inspect_class(desk,event.keycode-KEY_1)
			elif event.keycode in range(KEY_1,KEY_6+1): service.register.proof.press.copy_61.room.plan_class(desk,event.keycode-KEY_1)
			return
		if desk.page=="keeps" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: desk.open("shelf")
			elif event.keycode==KEY_S and service.register.proof.press.copy_61.room.keeps.size()==3: desk.open("rail_school")
			elif event.keycode in [KEY_1,KEY_2]: service.register.proof.press.copy_61.room.choose_keep(desk,event.keycode-KEY_1)
			return
		if desk.page=="shelf" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: desk.open("reading_room")
			elif event.keycode==KEY_K and service.register.proof.press.copy_61.room.shelf.size()==6: desk.open("keeps")
			elif event.keycode in range(KEY_1,KEY_3+1): service.register.proof.press.copy_61.room.lend(desk,event.keycode-KEY_1)
			return
		if desk.page in ["pepper","reading_room"] and event.keycode==KEY_B and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if service.register.proof.press.copy_61.room.bylines.size()==3: desk.open("shelf")
			return
		if desk.page=="pepper" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_ESCAPE: desk.open("reading_room")
			return
		if desk.page=="reading_room" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var room = service.register.proof.press.copy_61.room
			if event.keycode==KEY_ESCAPE: desk.open("copy_61")
			elif event.keycode==KEY_P and room.days.size()==3: desk.open("pepper")
			elif not room.days and event.keycode in range(KEY_1,KEY_3+1): room.pick(desk,event.keycode-KEY_1)
			return
		if desk.page=="copy_61" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode==KEY_R and service.register.proof.press.copy_61.days.size()==3:
				desk.open("reading_room")
				return
			var circuit = service.register.proof.press.copy_61
			if event.keycode==KEY_ESCAPE: desk.open("press_run")
			elif not circuit.days and event.keycode in range(KEY_1,KEY_6+1): circuit.pick(desk,event.keycode-KEY_1)
			return
		if desk.page=="press_run" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var press = service.register.proof.press
			if event.keycode in range(KEY_1,KEY_9+1): press.pick(desk,event.keycode-KEY_1)
			elif event.keycode==KEY_C and press.dates.size()==3: desk.open("copy_61")
			elif event.keycode==KEY_H: press.hint(desk)
			elif event.keycode==KEY_ESCAPE: desk.open("proof")
			return
		if desk.page=="proof" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if event.keycode in range(KEY_1,KEY_9+1): service.register.proof.pick(desk,event.keycode-KEY_1)
			elif event.keycode==KEY_N and service.register.proof.count()==9: desk.open("press_run")
			elif event.keycode==KEY_H: service.register.proof.suggest(desk)
			elif event.keycode==KEY_ESCAPE: desk.close()
			return
		if desk.page=="pass_trips" and event.keycode==KEY_ESCAPE and service.register.crossings.size()==9:
			var press = service.register.proof.press
			if desk.shelf_trip and desk.pass_key==press.copy_61.room.post.today(press.copy_61.room,service.day): desk.open("picture_post")
			elif desk.shelf_trip and desk.pass_key in press.copy_61.room.lesson_options(): desk.open("rail_school")
			elif desk.shelf_trip: desk.open("keeps" if desk.pass_key in press.copy_61.room.return_options() else "shelf")
			elif desk.pass_key>=0 and press.copy_61.room.today(press.copy_61,service.day)==desk.pass_key: desk.open("reading_room")
			elif press.copy_61.due(desk.pass_key): desk.open("copy_61")
			else: desk.open("press_run" if press.solved else "proof")
			return
		if desk.page=="line_stories":
			if event.keycode==KEY_ESCAPE: desk.notes.stories.back(desk)
			elif event.keycode==KEY_P and not event.is_command_or_control_pressed() and not event.alt_pressed:
				desk.notes.stories.pin_focused(desk)
			elif event.keycode in range(KEY_1,KEY_7+1) and not event.is_command_or_control_pressed() and not event.alt_pressed:
				desk.notes.stories.choose(desk,event.keycode-KEY_1)
			return
		if event.keycode==KEY_G and event.shift_pressed and not event.is_command_or_control_pressed() and not event.alt_pressed and not moving and (desk.page=="notes" or (desk.page=="" and desk.controls.visible)):
			if desk.notes.stories.rows(desk): desk.open("line_stories")
			return
		if desk.page=="yard" and not event.alt_pressed:
			if event.keycode==KEY_H and not event.shift_pressed and not event.is_command_or_control_pressed():
				desk.yard_help()
				return
			if event.keycode==KEY_Z and event.is_command_or_control_pressed():
				if event.shift_pressed: desk.yard_redo()
				else: desk.yard_undo()
				return
		if desk.page=="sandwich" and event.keycode in range(KEY_1,KEY_3+1) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			service.packing.book.cycle(desk,event.keycode-KEY_1)
			return
		if desk.page=="table_track":
			desk.tabletop.handle(event)
			return
		if desk.page in ["birds","window_trains","bird_case"] and event.keycode in range(KEY_1,KEY_4+1) and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if desk.page=="bird_case": service.birds.turn(desk,event.keycode-KEY_1)
			elif desk.page=="birds": service.birds.swap(desk,event.keycode-KEY_1)
			else: service.birds.pia.choose(desk,event.keycode-KEY_1)
			return
		if desk.page=="casks" and event.keycode in range(KEY_1,KEY_5+1):
			service.packing.casks.move(desk,event.keycode-KEY_1)
			return
		if desk.page=="yard" and event.keycode in [KEY_1,KEY_2,KEY_3]:
			desk.pick_siding(event.keycode-KEY_1)
			return
		if event.keycode==KEY_ESCAPE:
			if desk.page=="rail_growth":
				desk.open("town")
				return
			if desk.map_return!="":
				desk.open(desk.map_return)
				return
			if desk.page=="garden_letters":
				desk.close()
				return
			if desk.page in ["seed_letters","harvest","lamp_gardens"]:
				desk.open("flyer")
				return
			if desk.page=="trade_order":
				desk.open("canyon_letter")
				return
			if desk.page=="arroyo_letters":
				desk.open("hill_post")
				return
			if desk.page in ["hill_post","canyon_bag","canyon_letter"]:
				desk.open("canyon_bag" if desk.page=="canyon_letter" else "canyon")
				return
			if desk.page in ["playbill","reviews","review"]:
				desk.open({"playbill":"branch_jobs","reviews":"playbill","review":"reviews"}[desk.page])
				return
			if desk.page in ["bird_notes","window_trains","bird_case"]:
				desk.open("birds")
				return
			if desk.page=="birds":
				service.birds.picked = -1
				desk.open("bend")
				return
			if desk.page=="first_change":
				desk.resume_first()
				return
			if desk.page=="line_plan":
				desk.open(desk.line_plan.back)
				return
			if desk.page in ["branch_jobs","job_ticket"]:
				desk.open(desk.branch_jobs.origin if desk.page=="branch_jobs" else desk.branch_jobs.ticket_origin)
				return
			if desk.page=="atlas_music":
				desk.open("atlas")
				return
			if desk.page in ["school_book","school_note"]:
				desk.open("little" if desk.page=="school_book" else "school_book")
				return
			if desk.page in ["little","clockwork","limited_music"]:
				desk.open("little" if desk.page=="clockwork" else "limited")
				return
			if desk.page in ["sundays","sunday_guest","chair_music","joinery"]:
				desk.open("sandwich" if desk.page=="sundays" else "sundays")
				return
			if desk.page in ["packing_story","casks","sandwich"]:
				desk.open("packing")
				return
			if desk.page=="reel":
				desk.open("school_music")
				return
			if desk.page in ["packing","school_music"]:
				desk.open("east")
				return
			if desk.page=="field_note":
				desk.open("crossing")
				return
			if desk.page in ["orchard","apple","crossing"]:
				desk.open("east" if desk.page=="orchard" else "orchard")
				return
			if desk.page=="parcel_music":
				desk.open("parcels")
				return
			if desk.page in ["parcel_reply","parcels"] and desk.guide.reading:
				desk.close()
				return
			if desk.page=="call_book":
				desk.open("calls")
				return
			if desk.page in ["halt","halt_note","badge","tags","tag_book","calls"]:
				desk.open("west" if desk.page=="halt" else "halt")
				return
			if desk.page in ["pipes","pipe_letter"]:
				desk.open("pipes" if desk.page=="pipe_letter" else "bluff_book")
				return
			if desk.page in ["bluff_letter","bluff_book","parcels"]:
				desk.open("bluff_book" if desk.page=="bluff_letter" else "west")
				return
			if desk.page=="options":
				desk.leave_settings()
				return
			if desk.page in ["tomorrow","estimate","compare"]:
				desk.open("planner")
				return
			if desk.page=="papers" or (desk.page=="route_pass" and not desk.guide.reading):
				desk.open("register")
				return
			if desk.page=="sunday":
				desk.open("keepsake")
				return
			if desk.page=="local_news" and desk.guide.reading:
				desk.close()
				return
			if desk.page=="local_news" and desk.papers:
				desk.open("papers")
				return
			if desk.page in ["local_news","requests"]:
				desk.spare_slip(desk.scale_index)
				return
			if desk.page=="lending":
				desk.open(desk.lending_return)
				return
			if desk.page=="class_book":
				desk.open("class_map")
				return
			if desk.page=="class_map":
				desk.open("openings")
				return
			if desk.page=="openings":
				if desk.opening_return=="": desk.close()
				else: desk.open(desk.opening_return)
				return
			if desk.page=="repairs":
				desk.open(desk.repair_return)
				return
			if desk.page in ["yard","spares"]:
				desk.open("scales")
				return
			if desk.page=="practice_plan":
				desk.open("practice_receipt")
				return
			if desk.page in ["practice","practice_receipt"]:
				desk.open("welcome")
				return
			if desk.page=="fair_train":
				desk.open("planner")
				return
			if desk.page=="errand_pick" or (desk.page=="planner" and desk.notes.trains.return_key>=0):
				desk.open("errands")
				return
			if desk.page=="planner" and desk.planner.return_page:
				desk.open(desk.planner.return_page)
				return
			if desk.page=="paper_bills":
				desk.open("shadow_play")
				return
			if desk.page=="shadow_play":
				desk.open(service.register.theatre.back(service))
				return
			if desk.page=="errand_week":
				desk.open("register")
				return
			if desk.page=="errands":
				desk.notes.trains.back(desk)
				return
			if desk.cover.visible:
				desk.cover.return_to_cover()
				return
			if desk.guide.reading:
				desk.close()
			elif desk.page=="craft":
				desk.open("catalog")
			elif desk.page in ["stall","catalog"]:
				desk.open("makers")
			elif desk.page=="notes":
				desk.open("menu")
			elif desk.page=="bunting":
				desk.open(desk.flag_return)
			elif desk.page=="gazette_score":
				desk.open("tales")
			elif desk.page=="postscripts":
				desk.open("tale_index")
			elif desk.page in ["first_lamp","tales","tale_index"]:
				desk.open("finale")
			elif desk.page=="finale":
				if desk.dedication_ticket.reverse: desk.dedication_ticket.flip()
				else: desk.leave_dedication()
			elif desk.page=="receipts":
				desk.open("lost")
			elif desk.page=="charts":
				desk.open("stars" if desk.s.stars.chart>=0 else "projects")
			elif desk.page=="scales":
				desk.leave_scales()
			elif desk.page=="round_letter":
				desk.open("round_letters")
			elif desk.page=="round_letters":
				desk.open("postmarks")
			elif desk.page=="postcard":
				desk.open("postmarks")
			elif desk.page=="postmarks":
				desk.open("mail")
			elif desk.page=="blend":
				desk.open("pitcher")
			elif desk.page=="supper" and not service.supper.active():
				desk.open("menus")
			elif desk.page in ["pitcher","menus","supper"]:
				desk.open("tastings")
			elif desk.page=="tastings":
				desk.open("orders")
			elif desk.page=="orders":
				desk.open("cider")
			elif desk.page in ["basket","basket_note"]:
				desk.open("basket" if desk.page=="basket_note" else "pips")
			elif desk.page in ["pips","relay"]:
				desk.open("notebook")
			elif desk.page=="notebook":
				desk.leave_notebook()
			elif desk.page=="cab_index":
				desk.leave_cab_index()
			elif desk.page=="favorites":
				desk.open("views")
			elif desk.page=="duets":
				desk.open("songbook")
			elif desk.page in ["tickets","songbook"]:
				desk.open("picnic")
			elif desk.page=="picnic_guest":
				desk.leave_picnic_guest()
			elif desk.page=="picnic":
				desk.leave_picnic()
			elif desk.page=="specials":
				desk.open(desk.special_return)
			elif desk.page in ["passenger_book","pairs"]:
				desk.open("planner")
			elif desk.page=="carriage":
				if desk.seat_return=="": desk.close()
				elif desk.seat_return in ["pairs","register"]: desk.leave_seat()
				else: desk.open("seat")
			elif desk.page=="keepsake":
				desk.open("seat")
			elif desk.page=="sketchbook":
				desk.open("porter_round")
			elif desk.page=="note_index" and desk.notes_from_barrel:
				desk.close()
			elif desk.page in ["tag_due","porter_round","note_index"]:
				desk.open("tag_album")
			elif desk.page=="home_note":
				desk.leave_note()
			elif desk.page=="freight_tag":
				desk.leave_tag()
			elif desk.page=="seat":
				desk.leave_seat()
			elif desk.page=="answer":
				desk.open("letters")
			elif desk.page=="workroom":
				desk.open("guest")
			elif desk.page=="guest":
				desk.open("hotel")
			elif desk.page in ["clipping","extra"]:
				desk.open("gazette")
			elif desk.page in ["letters","gazette","waybill"]:
				desk.open("town")
			elif desk.page=="":
				desk.open("menu")
			else:
				desk.close()
			return
		if desk.page=="gazette_score" and not event.alt_pressed:
			desk.gazette_score.key(event.keycode)
			return
		if event.keycode==KEY_P and desk.page in ["tale_index","tales"] and not event.alt_pressed:
			desk.show_postscripts()
			return
		if event.keycode==KEY_I and desk.page in ["finale","tales","postscripts"] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.open("tale_index")
			return
		if desk.page=="finale" and not event.alt_pressed:
			if event.keycode==KEY_V:
				desk.dedication_ticket.visit()
				return
			if event.keycode==KEY_N and not event.is_command_or_control_pressed():
				desk.dedication_ticket.fill_seats()
				return
			if event.keycode==KEY_F:
				desk.dedication_ticket.flip()
				return
			if event.keycode==KEY_P and desk.dedication_ticket.reverse:
				desk.dedication_ticket.mark()
				return
		if desk.page=="finale" and event.keycode>=KEY_1 and event.keycode<=KEY_9 and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.dedication_ticket.pick(event.keycode-KEY_1)
			return
		if not event.is_command_or_control_pressed() and not event.alt_pressed:
			if desk.page=="planner" and event.keycode==KEY_U:
				desk.planner.invite(desk)
				return
			if desk.page=="planner" and event.keycode==KEY_F:
				desk.open("compare")
				return
			if desk.page=="compare":
				var action := [KEY_A,KEY_D,KEY_J,KEY_N].find(event.keycode)
				if action>=0: desk.fare_book.choose(desk,action)
				return
		if event.keycode==KEY_B and desk.page=="planner" and service.level<4 and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.open("estimate")
			return
		if event.keycode==KEY_B and desk.page=="tomorrow" and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.planner.toggle_project(desk)
			return
		if event.keycode==KEY_T and desk.page=="planner" and service.level<4 and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.open("tomorrow")
			return
		if desk.page in ["planner","tomorrow"] and event.keycode in [KEY_1,KEY_2,KEY_3] and not event.is_command_or_control_pressed() and not event.alt_pressed:
			desk.planner.connect_town(desk,event.keycode-KEY_1)
			return
		if event.keycode==KEY_O and desk.page in ["","planner"] and not moving and desk.controls.visible and service.postmarks.mask==511 and not event.is_command_or_control_pressed() and not event.alt_pressed:
			var book = service.postmarks.rounds
			var current: int = book.current(service.day)
			if current>=0: book.read(desk,current)
			else: desk.open("round_letters")
			return
		if event.keycode==KEY_C and desk.page=="planner" and service.celebrated:
			desk.open("cab_index")
			return
		if event.keycode==KEY_W and desk.page=="planner":
			desk.open_passenger_book()
			return
		if event.keycode==KEY_I and event.shift_pressed and desk.page in ["","planner","picnic"] and not moving and desk.controls.visible and service.introductions.punched==7:
			desk.open("songbook")
			return
		if event.keycode==KEY_I and desk.page in ["","planner"] and not moving and desk.controls.visible and service.introductions.punched==7:
			desk.open("picnic")
			return
		if event.keycode==KEY_G and (desk.log_button.is_visible_in_tree() or (desk.chapter.is_visible_in_tree() and service.register.entries)):
			if desk.page=="register":
				desk.close()
			elif desk.page=="":
				desk.open("register")
			return
		if desk.page=="" and desk.books_button.is_visible_in_tree() and event.keycode==KEY_K:
			desk.open("library")
			return
		if desk.plan_button.is_visible_in_tree() or (desk.chapter.is_visible_in_tree() and service.day>1):
			if event.keycode==KEY_J and desk.page in ["","planner","library","almanac","garden","stars","signals","lost","receipts","quilts","glassworks","makers","stall","catalog","craft","charts","wire","exhibition","album","hotel","guest","mail","gazette","town","cider","fair","letters","answer","waybill"]:
				desk.open("projects")
				return
			if event.keycode==KEY_R and desk.page in ["","projects"]:
				desk.open("planner")
				return
		if event.keycode==KEY_Y and desk.controls.visible and desk.page in ["","freight"] and not moving:
			if event.shift_pressed: desk.open("tag_album")
			else: desk.open_scales()
			return
		if desk.page=="" and event.keycode==KEY_X and not event.alt_pressed:
			if event.shift_pressed: engine_bell.pull()
			else: whistle(true)
			return
		if desk.page=="" and event.keycode==KEY_A and event.shift_pressed and not event.alt_pressed and desk.first_button.is_visible_in_tree():
			desk.ride_offers()
			return
		if event.keycode==KEY_A and not event.alt_pressed and desk.map_button.is_visible_in_tree():
			desk.toggle_map()
			return
		if desk.page=="" and desk.controls.visible and event.keycode==KEY_V:
			if event.shift_pressed and desk.site_button.is_visible_in_tree(): desk.fit_tag()
			else: desk.open("views")
			return
		if desk.page=="" and event.keycode in [KEY_6,KEY_7,KEY_8,KEY_9] and event.shift_pressed and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_9: headlamp_view(not link_mode)
			elif event.keycode==KEY_8: joint_view()
			elif event.keycode==KEY_6: rods_view(rod_view%(ROD_FOCUS.size()-1)+1)
			else: cycle_domes()
			return
		if desk.page=="" and event.keycode in [KEY_7,KEY_8,KEY_9] and not event.shift_pressed and not event.alt_pressed:
			view_book.recall(event.keycode-KEY_7,self)
			return
		if desk.page=="" and event.keycode==KEY_6 and desk.neighbors_button.is_visible_in_tree():
			desk.neighbors_train()
			return
		if desk.page=="" and desk.controls.visible and event.keycode==KEY_6 and desk.west_button.visible:
			desk.open("west")
			return
		if desk.page=="" and desk.controls.visible and event.keycode==KEY_3 and desk.drive_button.visible:
			drive()
			return
		if desk.page=="" and desk.controls.visible and event.keycode>=KEY_1 and event.keycode<=KEY_5:
			if event.keycode==KEY_4 and event.shift_pressed:
				if desk.routes_button.visible and not event.is_command_or_control_pressed() and not event.alt_pressed:
					desk.open("departures")
				return
			desk.choose(event.keycode-KEY_1)
			return
	if desk.page!="":
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_S:
		postcard_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_D:
		if event.shift_pressed: sorting_view()
		else: depot_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_C:
		if event.shift_pressed: wick_view()
		else: clock_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_W and not event.is_command_or_control_pressed():
		if event.shift_pressed: tender_view(tender_mode and not underframe_view)
		else: water_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q:
		if not event.is_command_or_control_pressed() and not moving and desk.controls.visible:
			if Driving.available(service): drive(true)
			elif wildflowers: flower_view()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B:
		if event.shift_pressed and bend_stop and not moving: desk.open("bend")
		elif event.shift_pressed and bend_stop and branch_line() and branch_line() in [bend_stop,flyer,canyon]:
			reset_view()
			focus = bend_stop.lift.GEAR
			distance = 1.29
			pitch = .05
			yaw = PI+.68
			update_view()
		else: cycle_bridge()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		if event.shift_pressed and not moving: desk.open("east")
		else: tunnel_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T:
		if event.shift_pressed: cycle_goods()
		else: cycle_street()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_P:
		if event.shift_pressed and not moving:
			counter_view()
		elif platform_mode:
			reset_view()
		elif not moving:
			platform_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_N:
		if event.shift_pressed:
			switch_crew()
		else:
			cycle_engine()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F:
		if event.shift_pressed: coach_view()
		elif coach_shot>=0: engine_view()
		elif follow:
			reset_view()
		else:
			engine_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_M:
		toggle_sound()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L:
		toggle_dusk()
	if event is InputEventKey:
		camera_key(event)
		if event.pressed and event.keycode==KEY_HOME: whole_line()
	elif event is InputEventMagnifyGesture and event.factor>0 and is_finite(event.factor):
		zoom_by(1.0/event.factor)
	elif event is InputEventPanGesture:
		pan(event.delta*7)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and not event.shift_pressed:
			orbit(event.relative)
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_LEFT):
			pan(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_by(0.9)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_by(1.1)

func camera_key(event: InputEventKey):
	# Keep arrows for keyboard focus until the player hides the controls.
	if desk.controls.visible or not event.pressed or event.alt_pressed: return
	var step := Vector2.ZERO
	match event.keycode:
		KEY_LEFT: step = Vector2.LEFT
		KEY_RIGHT: step = Vector2.RIGHT
		KEY_UP: step = Vector2.UP
		KEY_DOWN: step = Vector2.DOWN
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: zoom_by(1.0/1.05)
		KEY_MINUS,KEY_KP_SUBTRACT: zoom_by(1.05)
	if step==Vector2.ZERO: return
	if event.shift_pressed:
		pan(step*16)
	else:
		orbit(step*6)

func orbit(amount: Vector2):
	desk.ride_map.stop_tour()
	# Keep the depot open throughout a platform inspection.
	if distance>=6.0 and not platform_mode and porch<0:
		street_mode = false
	yaw -= amount.x*0.006
	var floor_angle := 0.02 if distance<3.5 or cab_view or running_gear or porch>=0 else (0.07 if street_mode else 0.16)
	pitch = clampf(pitch+amount.y*0.005,minf(pitch,floor_angle),1.3)

func zoom_by(scale_factor: float):
	desk.ride_map.stop_tour()
	var nearest := 3.5 if running_gear or street_mode or platform_mode or not town.visible or focus in [CLOCK_FOCUS,OFFICE_FOCUS,SPOUT] else 6.0
	if rod_view or tender_mode or cab_view or coach_shot>=0 or (porch>=0 and is_equal_approx(focus.z,-0.96)) or watching_return or focus in [APPROACH,SORTING_FOCUS,LANTERN_FOCUS,Tiles.FOCUS,PinCase.FOCUS,scenery.platform.FACE,KEEPER_FOCUS,BAGGAGE_FOCUS,view_book.WICK_FOCUS,Model.Labels.FOCUS]:
		nearest = 0.95
	# A close-up may already be inside the ordinary orbit limit, even
	# after a pan changes the focus. Never push it back on an inward pinch.
	if not follow and (desk.ride_map.near_dock(focus,desk.ride_map.WEST) or desk.ride_map.near_dock(focus,desk.ride_map.EAST)):
		nearest = 2.1
	if distance<3.5:
		nearest = 0.95
	elif distance<nearest:
		nearest = 3.5
	if bell_mode: nearest = .60
	if reading_lunch(): nearest = .55
	if at_theatre(): nearest = .65
	if focus.is_equal_approx(Counter.PASS_FOCUS): nearest = .42
	if reading_issue(): nearest = .30
	var limit := 84. if cottonwood else 65.
	if west_land() or cottonwood: limit = maxf(limit,board_distance())
	distance = clampf(distance*scale_factor,nearest,maxf(distance,limit))

func pan(amount: Vector2):
	if amount.is_zero_approx() or not amount.is_finite(): return
	desk.ride_map.stop_tour()
	if follow:
		# The ride camera uses train-relative yaw and rises over the cut.
		# Keep the actual view direction when handing control to the player.
		update_view()
		var offset: Vector3 = (camera.position-focus).normalized()
		yaw = atan2(offset.x,offset.z)
		pitch = asin(clampf(offset.y,-1.,1.))
		follow = false
	watching_return = false
	focus -= Basis(Vector3.UP,yaw)*Vector3(amount.x,0,amount.y)*distance*0.001
	focus = focus.clamp(Vector3(-36 if west_land() else -16,0,-19 if bend_stop else -11),Vector3(52 if flats else (36 if cottonwood else 16),6,11))

func toggle_dusk():
	sunset = not sunset

func switch_crew():
	if not cab_view:
		beside_cab(true)
		return
	fireman_view = not fireman_view
	yaw = wrapf(PI-yaw,-PI,PI)
	update_view()

func beside_cab(fireman := false):
	engine_view()
	cab_view = true
	fireman_view = fireman
	distance = 1.86
	yaw = -PI+0.58 if fireman else -0.58
	pitch = 0.105
	update_view()

func rods_view(spot: int):
	engine_view()
	running_gear = true
	rod_view = spot
	distance = [1.38,1.74,1.04,1.16,.96][spot-1]
	yaw = [-.17,.21,.43,-.56,-.38][spot-1]
	pitch = [.16,.16,.115,.17,.144][spot-1]
	update_view()

func cycle_engine():
	if running_gear:
		beside_cab()
		return
	if not pilot_mode:
		number_seven()
		return
	engine_view()
	running_gear = true
	distance = 3.56
	yaw = -0.095
	pitch = 0.32
	update_view()

func coach_view(shot := -1):
	var next := (coach_shot+1)%3 if shot<0 else shot
	engine_view()
	pilot_mode = true
	coach_shot = next
	distance = 4.42 if next==0 else 1.21
	pitch = .085 if next==0 else .043
	yaw = -.12 if next==0 else (.08 if next==1 else -.08)
	update_view()

func engine_view():
	coach_shot = -1
	desk.ride_map.stop_tour()
	dome_mode = false
	lamp_mode = false
	tender_mode = false
	fireman_view = false
	cab_view = false
	pilot_mode = false
	running_gear = false
	end_cutaway()
	street_mode = false
	follow = true
	distance = 10
	pitch = 0.27
	yaw = -0.44

func tender_view(low := false):
	engine_view()
	pilot_mode = true
	tender_mode = true
	underframe_view = low
	distance = 3.52 if low else 3.06
	pitch = .15 if low else .42
	yaw = -.34 if low else .42
	update_view()

const DOME_FOCUS := Vector3(-.1525,1.812,0.)

const VALVE_FOCUS := Vector3(.194,2.11,.093)

const BELL_FOCUS := Vector3(-.81,1.766,0)
const STACK_FOCUS := Vector3(-1.18,2.023,0.)

func cycle_domes():
	dome_view(dome_mode and not valve_mode and not stack_mode and not bell_mode,valve_mode,stack_mode)

func dome_view(valve := false, stack := false, bell := false):
	engine_view()
	pilot_mode = true
	dome_mode = true
	valve_mode = valve
	stack_mode = stack
	bell_mode = bell
	distance = 1.18 if valve else 1.65
	pitch = .14 if valve else .21
	yaw = -.49 if valve else -.19
	if stack:
		distance = 1.38
		pitch = .55
		yaw = -.35
	if bell:
		distance = .87
		pitch = .32
		yaw = .4
	update_view()

func headlamp_view(link := false):
	engine_view()
	pilot_mode = true
	lamp_mode = true
	link_mode = link
	distance = 2.48 if link else 1.69
	pitch = .155 if link else .115
	yaw = -1.29 if link else -1.22
	update_view()

func number_seven():
	engine_view()
	pilot_mode = true
	distance = 6.6
	pitch = 0.11
	yaw = -1.03
	update_view()

const DEPOT_FOCUS := Vector3(-2.0,1.21,5.22)
const CLOCK_FOCUS := Vector3(-1.85,1.09,5.97)
const SORTING_FOCUS := Vector3(-4.42,1.32,4.1)
const OFFICE_FOCUS := Vector3(-3.64,1.28,4.55)

func grow_garden():
	if not scenery.pots:
		scenery.pots = preload("res://planters.gd").new()
		scenery.add_child(scenery.pots)
	scenery.pots.grow(service.garden)
	fit_garden()
	scenery.pots.visible = not scenery.cut_open

const LANTERN_FOCUS := Vector3(0.83,1.61,6.059)

func lantern_view():
	reset_view()
	focus = LANTERN_FOCUS
	distance = 1.39
	yaw = 0.95
	pitch = 0.035
	update_view()

func pip_view():
	garden_view()
	focus = preload("res://planters.gd").PIPS+Vector3.UP*.21
	distance = 1.03
	yaw = .55
	pitch = .78
	update_view()

func basket_view():
	garden_view()
	focus = preload("res://planters.gd").PIPS+Vector3(.075,.09,.138)
	distance = .93
	yaw = .47
	pitch = .98
	update_view()

func garden_view():
	street_view()
	scenery.cutaway(false)
	focus = Vector3(3.05,0.9,5.61)
	distance = 3.55
	pitch = 0.24
	yaw = -0.18
	update_view()

func postcard_view():
	reset_view()
	focus = Vector3(-1.7,1.52,4.43)
	yaw = -0.66
	pitch = 0.17
	distance = 16.3
	update_view()

func tile_view(chosen := -1):
	reset_view()
	var slot: int = maxi(0,service.charter.lamp_guest)
	for i in 9:
		if not (service.charter.tiles & (1<<i)):
			slot = i
			break
	desk.guide.select(chosen if chosen in range(9) else slot)
	focus = Tiles.FOCUS
	distance = 1.4
	pitch = 0.075
	yaw = -PI/2
	update_view()

func pin_view(slot := -1):
	reset_view()
	if slot<0:
		slot = service.letters.draft/2 if service.letters.draft>=0 else 0
		if service.letters.draft<0:
			for i in 9:
				if service.letters.available(service,i):
					slot = i
					break
	desk.guide.select(slot)
	focus = PinCase.FOCUS
	distance = 1.29
	pitch = 0.075
	yaw = -PI/2
	update_view()

func western_clock() -> Vector3:
	return bluff.halt_model.to_global(bluff.halt_model.HUB+Vector3.BACK*.082)

func nearby_dial() -> Vector3:
	if bluff and bluff.halt_model and bluff.halt_model.hands>=0:
		var west := western_clock()
		if camera.position.distance_squared_to(west)<144: return west
	return scenery.platform.FACE

func near_clock() -> bool:
	return ambience.enabled and not muted and not band.playing and camera.position.distance_squared_to(nearby_dial())<144

const KEEPER_FOCUS := Vector3(-1.51,1.216,6.06)

const BAGGAGE_FOCUS := preload("res://view_book.gd").BAGGAGE_FOCUS

func wick_view():
	reset_view()
	focus = view_book.WICK_FOCUS
	distance = 0.96
	pitch = 0.05
	yaw = -0.39
	update_view()

func clock_view():
	if not moving and focus==KEEPER_FOCUS:
		street_view()
		scenery.cutaway(false)
		focus = BAGGAGE_FOCUS
		distance = 1.63
		pitch = 0.19
		yaw = 0.21
		update_view()
		return
	var keeper: bool = focus==scenery.platform.FACE
	reset_view()
	focus = KEEPER_FOCUS if keeper else scenery.platform.FACE
	distance = 0.96 # On the platform side of the coach, clear of its window posts.
	pitch = 0.06
	yaw = -0.34 if keeper else -0.16
	update_view()

func play_nocturne():
	if nocturne:
		if porch_music.stream==nocturne.tune: porch_music.silence()
		nocturne.sync(self)
		return
	if moving or porch_music.unavailable(self) or not service.postmarks.rounds.count(): return
	seal_view()
	nocturne = preload("res://nocturne.gd").new(service.postmarks.rounds)
	porch_music.begin(self,nocturne.tune)
	nocturne.sync(self)

func seal_view():
	reset_view()
	focus = desk.guide.seal_center(9)
	distance = .97
	pitch = .02
	yaw = -1.55
	update_view()

func sorting_view():
	reset_view()
	focus = SORTING_FOCUS
	desk.guide.select(desk.guide.next_seal(-1,1))
	distance = 2.27
	yaw = -1.23
	pitch = 0.055
	update_view()

func porter_view(i: int):
	street_view()
	scenery.cutaway(false)
	desk.guide.select(scenery.porter_line.guests.find(i))
	focus = PorterLine.FOCUS
	yaw = -0.045
	pitch = 0.048
	distance = 1.46
	update_view()

func evening_view():
	reset_view()
	desk.guide.select(0)
	focus = EveningBook.FOCUS
	yaw = -1.43
	pitch = 1.08
	distance = 0.98
	update_view()

func tray_view():
	reset_view()
	focus = ParcelTray.FOCUS
	desk.guide.select(scenery.parcel_tray.slots[0])
	yaw = 1.31
	pitch = 1.1
	distance = .91
	update_view()

func bundle_view():
	reset_view()
	focus = NoteBundle.FOCUS
	yaw = .32
	pitch = 1.02
	distance = .94
	update_view()

func copy_view():
	reset_view()
	desk.guide.select(0)
	focus = DepotCopy.FOCUS
	yaw = -1.58
	pitch = 1.04
	distance = .91
	update_view()

func pass_view(index := 0, reverse := false):
	scenery.counter.end_song(self)
	scenery.counter.turn_pass(reverse)
	reset_view()
	focus = Counter.PASS_FOCUS
	distance = .61
	pitch = 1.21
	yaw = -PI/2+.055
	update_view()
	desk.guide.select(index)

func counter_view():
	reset_view()
	focus = Counter.FOCUS
	distance = 1.29 if scenery.counter.punched else 1.
	pitch = .92
	yaw = -PI/2
	update_view()
	desk.guide.select(0 if service.manifest[0]<0 else (2 if service.manifest[1]<0 else 1))

func depot_view():
	if scenery.pins and not follow and focus==OFFICE_FOCUS:
		pin_view()
		return
	if scenery.tiles and not follow and focus in [OFFICE_FOCUS,PinCase.FOCUS]:
		tile_view()
		return
	if scenery.evening_book and not follow and focus in [OFFICE_FOCUS,PinCase.FOCUS,Tiles.FOCUS]:
		evening_view()
		return
	if scenery.depot_copy and not follow and focus in [OFFICE_FOCUS,PinCase.FOCUS,Tiles.FOCUS,EveningBook.FOCUS]:
		copy_view()
		return
	if scenery.note_bundle and not follow and focus in [OFFICE_FOCUS,PinCase.FOCUS,Tiles.FOCUS,EveningBook.FOCUS,DepotCopy.FOCUS]:
		bundle_view()
		return
	var close_up := not follow and focus==DEPOT_FOCUS and distance==10.8
	var office := not follow and focus==CLOCK_FOCUS and distance==5.9
	reset_view()
	if office:
		focus = OFFICE_FOCUS
		distance = 4.65
		pitch = 0.114
		yaw = -1.23
	elif close_up:
		focus = CLOCK_FOCUS
		distance = 5.9
		pitch = 0.13
		yaw = -0.16
	else:
		focus = DEPOT_FOCUS
		distance = 10.8
		pitch = 0.20
		yaw = -0.57
	update_view()

const SPOUT := Vector3(0.64,1.98,7.03)
const TANK := Vector3(3.3,2.43,4.35)

const MILL := Vector3(7.7,2.38,0)
const SAILS := Vector3(7.7,3.85,0.48)

func water_view():
	var previous := focus
	reset_view()
	match previous:
		SPOUT:
			focus = TANK
			distance = 8.65
			yaw = 0.88
			pitch = 0.34
		TANK:
			focus = MILL
			distance = 10.7
			yaw = 0.52
			pitch = 0.18
		MILL:
			focus = SAILS
			distance = 5.75
			yaw = -0.36
			pitch = 0.11
		_:
			focus = SPOUT
			distance = 4.95
			yaw = -0.16
			pitch = 0.42
	update_view()

const TRESTLE := Vector3(-11.36,0.27,2.37)
const CREEK := Vector3(-11.8,0.36,2.25)

const APPROACH := Vector3(-6.82,0.23,6.41)

# Centre the camera on the sunlit side of the nearest fishplate.
func joint_view():
	var step: float = path.get_baked_length()/scenery.tie_indices.size()
	var interval: int = scenery.track.JOINT_INTERVAL
	var at := path.get_closest_offset(APPROACH)/step
	var joint := roundf((at-.5)/interval)*interval+.5
	var frame := path.sample_baked_with_rotation(joint*step)
	var target := frame*Vector3(-.38,.146,0.)
	var low := not follow and focus.is_equal_approx(target) and pitch>.5
	reset_view()
	focus = target
	distance = .96
	pitch = .19 if low else .83
	yaw = frame.basis.get_euler().y-PI*.5-.36
	update_view()

func cycle_bridge():
	if follow or focus not in [TRESTLE,CREEK]:
		bridge_view()
		return
	var approach := focus==CREEK
	reset_view()
	focus = APPROACH if approach else CREEK
	distance = 4.25 if approach else 8.05
	pitch = 0.57 if approach else 0.32
	yaw = -0.64 if approach else 2.39
	update_view()

func signal_view(i: int):
	reset_view()
	var frame: Transform3D = semaphores.posts[i]
	focus = frame*Vector3(0.06,1.46,0)
	yaw = frame.basis.get_euler().y+(-0.72 if i==0 else 0.42)
	pitch = 0.17
	distance = 7.3
	update_view()

func bridge_view():
	reset_view()
	focus = TRESTLE
	distance = 10.5
	pitch = 0.54
	yaw = -0.46
	update_view()

func tunnel_view():
	reset_view()
	focus = Vector3(11.85,1.84,-0.46)
	distance = 13.7
	yaw = -0.38
	pitch = 0.19
	update_view()

func row_view():
	reset_view()
	focus = Vector3(0,1.32,-4.72)
	distance = 12.1
	pitch = 0.62
	yaw = PI
	update_view()

const MAIL_FOCUS := Vector3(2.57,.79,5.58)
const RETURN_FOCUS := Vector3(2.7,0.94,5.57)

const Theatre = preload("res://window_theatre.gd")

func at_theatre() -> bool:
	return focus==Theatre.FOCUS and scenery.theatre and not follow and not moving

func theatre_view():
	goods_view()
	focus = Theatre.FOCUS
	yaw = PI-.18
	pitch = .07
	distance = 1.01
	update_view()

const GOODS_FOCUS := Vector3(-.6,1.55,3.6)

func cycle_goods():
	var letters = scenery.replies
	var pinned: bool = letters!=null and not letters.keys.is_empty()
	if not town.visible and scenery.theatre and (focus==Replies.FOCUS or (not pinned and focus==GOODS_FOCUS)):
		theatre_view()
		return
	if town.visible or at_theatre() or not pinned or focus==Replies.FOCUS:
		goods_view()
		return
	desk.guide.select(letters.keys.size()-1)
	focus = Replies.FOCUS
	distance = 2.72
	pitch = 0.082
	yaw = PI-0.09
	update_view()

func supper_view():
	goods_view()
	focus = SupperTable.FOCUS
	for p in 3:
		if service.supper.served==7 or not (service.supper.served & (1<<p)):
			desk.guide.select(p)
			break
	yaw = PI+0.13
	pitch = 0.55
	distance = 2.78 if service.supper.gifts & 6 else 2.28
	update_view()

func goods_view():
	reset_view()
	town.hide()
	focus = GOODS_FOCUS
	pitch = 0.28
	distance = 8.4
	yaw = PI-0.35
	update_view()

func platform_view(kind := -1):
	desk.ride_map.stop_tour()
	town.show()
	street_mode = false
	follow = false
	platform_mode = true
	watching_return = kind==2
	platform_light.show()
	scenery.cutaway(true)
	focus = Vector3(2.63,1.12,6.48)
	distance = 6.8
	pitch = 0.41
	yaw = PI+0.15
	if kind==2 and cargo.packet>=0:
		focus = MAIL_FOCUS
		distance = 1.75
		pitch = .78
		yaw = PI-.33
	elif kind==2:
		focus = RETURN_FOCUS
		distance = 2.32
		pitch = 0.34
		yaw = PI-0.23
	elif kind>=0:
		focus = Vector3(0.61 if kind==0 else 3.88,0.98 if kind==0 else 0.66,6.41)
		distance = 3.7 if kind==0 else 4.12
		pitch = 0.29 if kind==0 else 0.33
		yaw = PI+(-0.36 if kind==0 else 0.50)
	update_view()

func end_cutaway():
	town.show()
	if platform_mode:
		platform_mode = false
		watching_return = false
		platform_light.hide()
		scenery.cutaway(false)

func play_waltz(solo := -1):
	if waltz:
		waltz.stop(self)
		return
	if moving or not service.fair.opened or service.fair.flags.count()<6 or muted or not porch_music.level: return
	if band.playing: band.stop()
	if porch_music.unavailable(self): return
	waltz = preload("res://pennant_waltz.gd").new(service.fair.flags,solo)
	porch_music.begin(self,waltz.tune)
	waltz.show_bar(self,0.)

func pennant_view(town: int, guest := 0):
	street_view()
	focus = street.bunting.target(town)
	var first: int = street.bunting.step(town*6+guest*3-1,1)
	if first/6!=town: first = street.bunting.step(town*6-1,1)
	desk.guide.select(first)
	yaw = .16
	pitch = .075
	distance = 3.08
	update_view()

func cider_view():
	street_view()
	desk.guide.select(maxi(0,service.cider.filled()-1))
	focus = Model.CIDER_FOCUS
	yaw = -0.16
	pitch = 0.135
	distance = 4.35
	update_view()

func bottle_view():
	window_view(1)
	focus = Model.STORE_WINDOW
	desk.guide.select(0)
	yaw = 0.
	pitch = 0.
	distance = 2.02
	update_view()

func blend_view():
	street_view()
	focus = Model.BLEND_FOCUS
	yaw = -0.07
	pitch = 0.09
	distance = 2.1
	desk.guide.select(6+desk.guide.next_blend(-1,1))
	update_view()

const ENCORES = [preload("res://audio/glass.wav"), preload("res://audio/mistake.wav")]

func concert(encore := -1):
	street_view()
	focus = Vector3(3.01,0.91,1.61)
	yaw = -0.35
	pitch = 0.11
	distance = 4.35
	update_view()
	if not muted:
		start_waltz(encore)

func start_waltz(encore := -1):
	band.stream = ENCORES[encore] if encore>=0 else preload("res://audio/fair.wav")
	chime.silence()
	band_latency = AudioServer.get_output_latency()
	band.play()

func sync_concert():
	if not street or not street.musicians:
		return
	var performers = street.musicians
	if performers.visible and band.playing and camera.position.distance_squared_to(performers.global_position)<576:
		var cursor := band.get_playback_position()+AudioServer.get_time_since_last_mix()
		performers.conduct(maxf(0,cursor-band_latency),ENCORES.find(band.stream))
	elif performers.beat>=0:
		performers.conduct(-1)

func front_page_view():
	if not street or not street.press or street.press.headline<0: return
	street_view()
	focus = street.press.to_global(street.press.rack(street.press.headline/15))
	yaw = 0.
	pitch = 0.59
	distance = 1.04
	update_view()

func press_view():
	street_view()
	focus = preload("res://press.gd").FOCUS
	desk.guide.select(9+desk.edition)
	yaw = -0.12
	pitch = 0.086
	distance = 4.45
	update_view()

func wire_view():
	street_view()
	focus = preload("res://wire_office.gd").BASE+Vector3(0,1.224,0.17)
	distance = 3.65
	yaw = 0.23
	pitch = 0.122
	update_view()

func library_view():
	wire_view()
	yaw = 0.20
	pitch = 0.46
	focus.y = 1.08
	update_view()

func pole_view():
	wire_view()
	distance = 9.4
	pitch = 0.37
	yaw = -0.6
	focus += Vector3.BACK*1.2
	update_view()

func window_view(i: int):
	street_view()
	porch = i
	street.show_fair(false)
	focus = Vector3(Model.SHOP_X[i],1.273,-0.96)
	yaw = -0.18
	pitch = 0.045
	distance = 1.82
	update_view()

func quilt_view(i: int):
	street_view()
	if i==1:
		porch = 2
		street.show_fair(false)
	var display = street.quilts[i]
	focus = display.position+Vector3.UP*0.12
	yaw = display.rotation.y+[-0.23,0.13,-0.18][i]
	pitch = [0.145,0.091,0.14][i]
	distance = 3.65
	update_view()

func gallery_view():
	street_view()
	focus = Vector3(gallery.X-0.06,1.22,gallery.Z+0.18)
	yaw = -0.325
	pitch = 0.082
	distance = 3.55
	update_view()

func crate_view(index := -1):
	if index<0:
		index = desk.scale_index if desk.scale_index>=0 else 0
	desk.guide.select(index)
	street_view()
	porch = 0
	street.show_fair(false)
	focus = Model.Labels.FOCUS
	distance = 2.65
	if street.toy:
		focus.y += 0.13
		distance = 2.97
	yaw = 0.19
	pitch = 0.21 if street.toy else 0.32
	update_view()

func pottery_view():
	street_view()
	porch = 1
	street.show_fair(false)
	focus = street.pottery.position+Vector3.UP*0.595
	distance = 1.84
	yaw = -0.09
	pitch = 0.197
	update_view()

func loan_view():
	street_view()
	porch = 0
	street.show_fair(false)
	focus = street.loans.FOCUS
	desk.guide.select(service.yard.lending.returned.back())
	distance = 1.52
	yaw = .09
	pitch = .069
	update_view()

func play_polka():
	if polka:
		polka.stop(self)
		return
	if moving or not street or not street.posters or porch_music.unavailable(self): return
	if not desk.guide.at_posters(): poster_view()
	polka = preload("res://wall_polka.gd").new(service.yard.openings)
	porch_music.begin(self,polka.tune)
	polka.sync(self)

func poster_view():
	street_view()
	porch = 0
	street.show_fair(false)
	focus = street.posters.FOCUS
	desk.guide.select(desk.opening_town if desk.opening_town in street.posters.towns else street.posters.towns[0])
	distance = 2.36
	yaw = -PI/2+.09
	pitch = .104
	update_view()

func toy_view():
	crate_view()
	focus = street.toy.focus()
	desk.guide.select(0)
	distance = 1.65 if street.toy.pieces>=3 else 1.18
	yaw = 0.23 if street.toy.pieces>=3 else -0.29
	pitch = 0.065 if street.toy.signals else 0.16
	update_view()

func keepsake_view(room: int):
	street_view()
	focus = Model.Keepsakes.focus(room)
	desk.guide.select(desk.guide.next_picture(room*3-1,1))
	distance = 1.68
	yaw = 0.045*(1-room)
	pitch = 0.055
	update_view()

func playbill_view(index: int):
	if not playbill or not service.players.dates[index]: return
	street_view()
	porch = 2
	street.show_fair(false)
	playbill.display(service.players.dates,index)
	focus = Playbill.FOCUS
	distance = 3.02
	yaw = -.105
	pitch = .055
	desk.guide.select(index%2)
	update_view()
	desk.guide.sync()

func hotel_view():
	street_view()
	focus = Vector3(3.01,3.02,-0.4)
	distance = 6.0
	yaw = 0.14
	pitch = 0.09
	update_view()

var letter_band

func play_letters(tune: AudioStream, voices: int):
	if moving or porch_music.unavailable(self): return
	desk.close()
	mail_view()
	if not letter_band:
		letter_band = preload("res://letter_band.gd").new()
		add_child(letter_band)
	letter_band.arrange(voices)
	letter_band.tune = tune
	letter_band.latency = AudioServer.get_output_latency()
	letter_band.show()
	focus = letter_band.position+Vector3.UP*.574
	pitch = .11
	yaw = -.53 if voices==1 else -.19
	distance = 3.22 if voices==7 else (2.42 if voices in [1,2,4] else 2.74)
	update_view()
	porch_music.begin(self,tune)
	letter_band.sync(porch_music)

func mail_view():
	street_view()
	scenery.cutaway(false)
	focus = Vector3(0.78,0.98,5.85)
	yaw = -0.19
	pitch = 0.17
	distance = 3.55
	update_view()

const STREET_CENTER := Vector3(-1.07,1.82,0)

func leave_porch():
	if porch>=0:
		street.rest()
		porch = -1
		street.show_fair(true)

func cycle_street():
	if not street_mode or (porch<0 and focus!=STREET_CENTER) or porch+1>=mini(3,service.level):
		street_view()
		return
	porch += 1
	street.greet(porch,false)
	street.show_fair(false)
	focus = Vector3(Model.SHOP_X[porch],2.23 if porch==2 else 1.53,-0.519)
	# Look back from the mercantile once the western telegraph poles go up.
	yaw = [0.13 if service.wire.built() else -0.208,0.19,-0.155][porch]
	pitch = 0.147
	distance = [6.41,6.97,8.68][porch]
	update_view()

func street_view():
	desk.ride_map.stop_tour()
	leave_porch()
	end_cutaway()
	street_mode = true
	scenery.cutaway(true,false)
	follow = false
	focus = STREET_CENTER
	distance = 14.85
	if service.council.clocks.active>=0 or service.council.clocks.awards:
		distance = 17.7
	pitch = 0.235
	yaw = 0.0
	update_view()

var reunion_box
var pantry_dock
const FreightCase = preload("res://freight_case.gd")
var visit_dock
var apple_dock
var apple

func fit_apple():
	var meal = service.council.winter.breakfast
	var stage: int = -1 if meal.seed_train<0 else 0 if meal.plot<0 else 1+meal.plot+2*int(meal.watered)
	if apple and apple.stage==stage: return
	if apple:
		apple.free()
		apple = null
	if stage>=0:
		apple = preload("res://apple_fence.gd").new()
		apple.build(meal.plot,meal.watered)
		add_child(apple)

func leave_pantry():
	if apple_dock:
		apple_dock.dismiss()
		apple_dock = null
	if pantry_dock:
		pantry_dock.dismiss()
		pantry_dock = null

func put_away_box():
	if visit_dock:
		visit_dock.dismiss()
		visit_dock = null
	leave_pantry()
	if not reunion_box: return
	reunion_box.free()
	reunion_box = null
	camera.attributes.dof_blur_near_distance = distance*.74

func reset_view():
	put_away_box()
	stop_print_song()
	desk.ride_map.stop_tour()
	clear_dance()
	end_cutaway()
	street_mode = false
	follow = false
	focus = Vector3(0,1,1)
	distance = 48.5
	pitch = 0.59
	yaw = -0.31

var receipt_hint := 0
var concert_hint := false
var puppy_hint := false
var theatre_hint := false
var board_hint := false
var reading_hint := Vector3.ZERO
var visitor_hint := false
var pia_hint := false

func with_pia() -> bool:
	return not moving and not follow and focus.is_equal_approx(Bend.PIA) and bend_stop and service.birds.pia.days.size()==4

var last_journey := -1.0
var last_focus := Vector3.INF
var last_angles := Vector2.INF
var last_distance := -1.0
var last_hud := false

func clear_water_stop():
	if scenery.crane.elapsed>=0.:
		cars[0].metalwork.charge(0.,-1.,null)
	scenery.crane.clear_track(scenery.platform.parts)

func silence_train():
	mechanism.silence()
	rail_sound.silence()
	if bluff: bluff.rail.silence()
	if east: east.rail.silence()
	if flats: flats.rail.silence()
	if through: through.rail.silence()
	engine_bell.stop()

func position_train():
	last_journey = journey
	scenery.platform.set_time(service.day-int(moving),journey)
	if bluff and bluff.halt_model: bluff.halt_model.set_minute(scenery.platform.minute)
	var west := westbound()
	var branch := branch_line()
	var line := branch.route if branch else path
	var length := line.get_baked_length()
	var progress := branch.mileage(journey) if branch else length*smoothstep(0,1,journey)
	var metres := progress-travelled
	# A short reverse on the flag local is not a lap of the circuit.
	if metres<0. and not (driver and not branch and driver.flags.second_bay and metres>=-(Driving.BACK_LIMIT+.01)):
		metres += length
	# Skip jumps from cinematic cuts and large simulation steps.
	var audible := (persist or record_train) and not muted and absf(metres)<=1.0
	mechanism.advance(metres,audible)
	if colours: colours.roll(metres)
	cars[0].crew.salute(journey)
	if audible and metres<0.:
		rail_sound.advance(progress,travelled)
	elif audible and metres>0:
		if branch: branch.rail.advance(travelled,progress)
		else: rail_sound.advance(travelled,progress)
	travelled = progress
	if not semaphores.posts.is_empty(): semaphores.advance(branch.local_offset(progress,PARKED) if branch else progress)
	for i in cars.size():
		var offset := fposmod(PARKED-CAR_OFFSETS[i]+progress,length)
		cars[i].transform = line.sample_baked_with_rotation(offset,true).rotated_local(Vector3.UP,-PI/2)

	if tail_car():
		var elapsed: float = journey*branch.duration-branch.arrival if branch else 0.
		if market_car and market_car.returning and elapsed>=0.: market_exchange()
		tail_car().place(line,PARKED-CAR_OFFSETS[3]+progress,elapsed,cars[3].transform)
	if spare_car and spare_car.sleeve: spare_car.greet(progress)
	if return_car and return_car.arms:
		return_car.greet(progress-return_start,camera.position)
	if transfer_car and transfer_car.arms:
		transfer_car.greet(progress,camera.position)
	if west and bluff.neighbors: bluff.neighbors.pass_train(cars[0].position)
	if west and bluff.juniper and bluff.party:
		bluff.party.arrival(journey*bluff.duration-bluff.arrival)
	if branch and (branch==bend_stop or branch==canyon or branch==flyer):
		var pool = branch.rail if audible else null
		var at := journey*branch.duration
		if branch==flyer: unload_at(east,at-branch.second,pool)
		if branch==canyon: unload_at(bluff,at-branch.arrival,pool)
		bend_stop.lift.transfer(loading[bend_stop.car-2],at-(canyon.second if branch==canyon else branch.arrival),pool)
	elif branch and not (west and bluff.juniper):
		var pool = branch.rail if audible else null
		if branch==through:
			unload_at(bluff,journey*through.duration-through.arrival,pool)
			unload_at(east,journey*through.duration-through.second,pool)
		else:
			unload_at(branch,journey*branch.duration-branch.arrival,pool)

	if class_windows and loading[0].landed>=loading[0].EMPTY_AT: class_windows.hide()

func unload_at(line: Branch, seconds: float, pool):
	if line.car==2: loading[0].disembark(seconds,pool,line.dock_x)
	else: loading[1].unload(seconds,pool,line.deck,line.dock_x)

# Project both depth faces of the print envelope onto a plane just
# inside the solid depot wall. Only skip the layer if every corner falls
# inside. The wall runs from -3.8 to 1.8 and up to 1.95 at z=5.15.
static func behind_depot(eye: Vector3) -> bool:
	if eye.z<5.3 or eye.y<0: return false
	var lo := Model.PRINT_BOUNDS.position
	var hi := Model.PRINT_BOUNDS.end
	for i in 2:
		var t := (eye.z-5.12)/(eye.z-(lo.z if i==0 else hi.z))
		if lerpf(eye.x,lo.x,t)< -3.77 or lerpf(eye.x,hi.x,t)>1.77:
			return false
		if lerpf(eye.y,hi.y,t)>1.93: return false
	return true

var driver_pixels := 0.
var pixels_at_unit_depth := 0.

# These procedural cylinders are the only meshes with alternate indices.
# Godot also selects detail independently for shadow passes. Protect both
# passes on close-ups and high-resolution displays, including after resize.
func fit_rings(view_distance: float):
	var coarse := view_distance>=60. and pixels_at_unit_depth<=view_distance*16.
	get_viewport().mesh_lod_threshold = 1. if coarse else 0.

# The Silver Bend edition fills the frame against a solid backing.
# Other sites receive light and shadows from outside the porch.
var room_mask := 0

func fit_edition():
	var isolate := (porch_page() and at_porch() and paper_porch.host==2
		and paper_porch.is_visible_in_tree() and evening==1. and not desk.controls.visible
		and distance==PaperPorch.PAGE_DISTANCE and pitch==PaperPorch.PAGE_PITCH
		and absf(angle_difference(yaw,paper_porch.rotation.y))<.00001
		and get_viewport().get_visible_rect().size.aspect()<=16./9.+.00001)
	if isolate and not room_mask:
		room_mask = camera.cull_mask
		camera.cull_mask = PaperPorch.PORCH_LAYER
	elif not isolate and room_mask:
		camera.cull_mask = room_mask
		room_mask = 0

func scale_view():
	if enamel_hint: fit_backdrop()
	# Preserve the bench close-ups in narrow windows.
	if at_pepper() or at_bindings() or homework_at()>=0 or coach_shot==1: update_view()
	if room_mask or porch_page(): fit_edition()
	if not follow and not whole_shot.is_empty() and whole_shot==[focus,distance,pitch,yaw]:
		distance = board_distance()
		whole_shot[1] = distance
		update_view()
	if desk.page=="options" and is_instance_valid(desk.scale_button): display.refresh(desk)
	if bluff and bluff.portrait: bluff.portrait.fit_faces(camera.get_camera_transform().origin)
	scenery.scatter.frame(camera)
	scenery.valley.frame(camera,last_distance)
	var viewport := get_viewport()
	pixels_at_unit_depth = viewport.size.y*viewport.scaling_3d_scale*0.5/tan(deg_to_rad(camera.fov*0.5))
	fit_rings(last_distance if last_distance>0. else distance)
	driver_pixels = pixels_at_unit_depth*(2.*mechanism.RADIUS)
	fit_drivers()
	fit_band()
	fit_displays()
	fit_garden()
	if landing: landing.fit(camera.position)
	if bluff and bluff.party: bluff.party.fit_puppy(camera.position)
	if flats: flats.fit_tower(camera,pixels_at_unit_depth)

var garden_contact := Vector3.ZERO

func fit_garden():
	if wildflowers: wildflowers.fit(camera,pixels_at_unit_depth)
	# Fade before entering each mesh's visibility hysteresis range.
	var weight := Vector3.ZERO
	if scenery.pots:
		scenery.pots.fit(camera,pixels_at_unit_depth)
		weight.x = 1.-smoothstep(19.,23.,camera.position.distance_to(scenery.pots.position))
	if scenery.pips:
		scenery.pips.fit(camera,pixels_at_unit_depth)
		weight.y = 1.-smoothstep(6.,7.5,camera.position.distance_to(scenery.pips.position))
		if not scenery.pips.packed_fruit.is_empty(): weight.z = weight.y
	if garden_contact!=weight:
		garden_contact = weight
		scenery.mail_batch.mesh.material.set_shader_parameter("garden_contact",weight)

func fit_displays():
	if not street: return
	if street.toy: street.toy.fit_display(camera,pixels_at_unit_depth)
	if street.pottery: street.pottery.fit_display(camera,pixels_at_unit_depth)
	if street.loans: street.loans.fit_display(camera,pixels_at_unit_depth)

func fit_band():
	# The stage is fixed. Only a camera or viewport change needs this
	# check. Allow for the outer players and the full reach of a horn.
	if not street or not street.musicians: return
	var trio = street.musicians
	var center: Vector3 = trio.global_position+Vector3.UP*.53
	var depth := (camera.position-center).dot(camera.basis.z)
	trio.select_detail(depth-1.2,pixels_at_unit_depth)

func fit_drivers():
	# The four hubs lie within 0.65 units of their midpoint. Use
	# camera depth to keep tires near the frame edges detailed too.
	var center: Vector3 = cars[0].transform*Vector3(0.545,0.60,0.)
	var depth := (camera.position-center).dot(camera.basis.z)
	mechanism.drivers.select_detail(depth-0.65,driver_pixels)
	mechanism.fit_gear(depth-1.1,pixels_at_unit_depth)
	cars[0].metalwork.select_detail(mechanism.drivers.small,depth-2.95,pixels_at_unit_depth)
	# The tender follows a different arc. Bound the coal separately
	# so zooming in from behind the engine keeps the full load.
	var pile: Vector3 = cars[1].transform*Vector3(-0.33,1.55,0)
	var trucks: Vector3 = cars[1].transform*Vector3(0,.38,0)
	cars[1].bunker.select_detail((camera.position-pile).dot(camera.basis.z)-.82,pixels_at_unit_depth,
		(camera.position-trucks).dot(camera.basis.z)-1.04)

	# Bound both outer journals even when looking along the train.
	for i in range(2,4):
		var axles: Vector3 = cars[i].transform*Vector3(0,0.42,0)
		cars[i].fit_trucks((camera.position-axles).dot(camera.basis.z)-1.5,pixels_at_unit_depth)
	if tail_car():
		var tank: Vector3 = tail_car().transform*Vector3(0,.8,0)
		tail_car().select_detail((camera.position-tank).dot(camera.basis.z)-1.85,pixels_at_unit_depth)

# Include the overhang, porch posts and their lamps. The platform edge
# and boardwalk stay in place when the depot lifts away.
const DEPOT_OBSTRUCTION := AABB(Vector3(-4.65,.30,2.2),Vector3(6.85,2.55,4.0))

func update_view():
	if wagon_visit.car and (moving or follow or distance>10. or not focus.is_equal_approx(wagon_visit.aim())):
		wagon_visit.clear()
		desk.update()
	if stage_stop and stage_stop.watching and (moving or follow or distance>9. or not focus.is_equal_approx(stage_stop.aim())):
		stage_stop.watching = false
		stage_stop.fill.hide()
		desk.update()
	var stage_wide: bool = stage_stop and stage_stop.watching and not stage_stop.close and not stage_stop.reading
	camera.fov = 54. if stage_wide else 37.
	# Stay inside the platform crowd while reading the depot panels.
	var viewing_enamel: bool = enamel!=null and enamel.here(self)
	if viewing_enamel: camera.fov = 105. if enamel.chosen<0 else 76.
	if viewing_enamel!=enamel_hint:
		enamel_hint = viewing_enamel
		desk.chapter.sync()
	# Fit two waving guests between the platform and the parked coach.
	if not follow and moving and bluff and bluff.juniper and bluff.companion>=0 and is_equal_approx(focus.x,-34.76) and distance<1.:
		camera.fov = 101.
	if cistern_visit>=0 and (moving or follow or not cisterns[cistern_visit] or not focus.is_equal_approx(cisterns[cistern_visit].centre()) or distance>9.):
		cistern_visit = -1
		desk.chapter.sync()
	if visiting>=0 and (moving or follow or not focus.is_equal_approx(visit_focus) or distance>17.):
		visiting = -1
		sign_press = Vector2.INF
		desk.chapter.sync()
	# Leave stationary stock alone while the windmill and steam animate.
	var train_changed := journey != last_journey
	if train_changed:
		position_train()
		if desk.ride_map.visible: desk.ride_map.sync()
	# Lift the mountain away for an unobstructed ride through the cut.
	tunnel.visible = not follow
	if west_land(): west_land().ridge.visible = not follow and not (focus.x< -17. and focus.z<0. and cos(yaw)< -.3)
	var heading := yaw
	var limited := through!=null and through.active
	if bend_stop and not conductor: bend_stop.lift.visible = not (limited and follow)
	var mail := canyon!=null and canyon.active
	var west_t := through.west_time(journey) if limited else (canyon.west_time(journey) if mail else journey)
	var bend_t := (journey*canyon.duration-canyon.second+bend_stop.arrival)/bend_stop.duration if mail else journey
	var east_t := through.east_time(journey) if limited else journey
	var flying := flyer!=null and flyer.active
	if flying:
		bend_t = journey*flyer.duration/bend_stop.duration
		east_t = flyer.east_time(journey)
	var watering := flats!=null and flats.active
	if watering: east_t = (journey*flats.duration-flats.arrival+east.arrival)/east.duration
	if follow:
		if running_gear:
			# Follow the nearer bank of cylinders when orbiting across the track.
			var target: Vector3 = ROD_FOCUS[rod_view]
			target.z *= 2.*smoothstep(-.47,.47,cos(yaw))-1.
			focus = cars[0].transform*target
		else:
			focus = cars[0].position + Vector3.UP*1.25
		var bearing: float = cars[0].rotation.y
		var branch := branch_line()
		if branch and not running_gear and not pilot_mode and not cab_view:
			# The engine is around the bend when the van reaches the dock.
			# Ease the bearing as well as the target onto the booked car.
			var line := branch
			var clock := journey
			if flying:
				line = bend_stop if journey*flyer.duration<(flyer.arrival+flyer.DWELL+flyer.second)*.5 else east
				clock = bend_t if line==bend_stop else east_t
			elif mail:
				line = bluff if journey*canyon.duration<(canyon.arrival+canyon.DWELL+canyon.second)*.5 else bend_stop
				clock = west_t if line==bluff else bend_t
			elif limited:
				line = bluff if journey<.5 else east
				clock = west_t if line==bluff else east_t
			var weight := line.stop_weight(clock)
			var docked: Node3D = cars[line.car]
			focus = cars[0].position.lerp(docked.position,weight)+Vector3.UP*1.25
			bearing = lerp_angle(bearing,docked.rotation.y,weight)
		if coach_shot>=0:
			var side := 2.*smoothstep(-.45,.45,cos(yaw))-1.
			var x: float = [0.,-.855,.85][coach_shot]
			if class_windows and coach_shot==2: x = .76
			if driver and driver.spring_view: x = driver.spring_view.center
			focus = cars[2].transform*Vector3(x,1.27 if not coach_shot else 1.47,.54*side)
			if driver and driver.spring_view and (driver.spring_view.painting or (driver.spring_view.garden and driver.spring_view.reading_pin)):
				focus = cars[2].transform*driver.spring_view.sill_focus()
			bearing = cars[2].rotation.y
		elif tender_mode:
			# The tender pivots independently of the cab on curves.
			focus = cars[1].transform*(Vector3(0,.85,.37) if underframe_view else Vector3(-.08,1.23,0))
			bearing = cars[1].rotation.y
		elif bell_mode:
			focus = cars[0].transform*BELL_FOCUS
		elif dome_mode:
			focus = cars[0].transform*(STACK_FOCUS if stack_mode else (VALVE_FOCUS if valve_mode else DOME_FOCUS))
		elif lamp_mode:
			focus = cars[0].transform*(PILOT_FOCUS if link_mode else Vector3(-1.794,1.65,0.))
		if cab_view:
			focus = cars[0].transform*Vector3(0.935,1.431,-0.551 if fireman_view else 0.551)
		heading += bearing
	# Rise gently over the high bank along the back curve without altering
	# the player's chosen orbit for the rest of the circuit.
	var elevation := pitch
	if follow:
		var back := smoothstep(3.2,6.9,-focus.z)
		# The outer banks rise sooner than the rail bed on the two ends.
		# Leave the low angle alone when looking across from inside the oval.
		var outer := smoothstep(0.0,0.62,signf(focus.x)*sin(heading))
		var bend := smoothstep(7.8,11.25,absf(focus.x))*(1.0-smoothstep(1.25,5.5,focus.z))
		elevation = lerpf(pitch,maxf(pitch,0.78 if running_gear else 0.62),maxf(back,bend*outer))
	var view_distance := distance
	if driver and driver.watching_wagon and tail_car() and not driver.booking.visiting:
		focus = tail_car().transform*Vector3(0,1.,0)
		heading = tail_car().rotation.y+.32
		elevation = .49+.39*smoothstep(3.,8.,-focus.z)
		if spare_car:
			heading += PI
			elevation = .44
		view_distance = 4.73
		if driver.first_load and driver.first_load.coupled:
			# Leave the wheels above the extra exchange controls.
			focus.y -= .28
			view_distance = 5.32
	elif driver and driver.booking.visiting:
		focus = cars[2].transform*Vector3(.76,1.47,.54)
		heading = cars[2].rotation.y
		elevation = .025
	elif driver and driver.inspecting() and not driver.at_stage():
		var wagon: Node3D = driver.flags.wagon
		focus = wagon.transform*Vector3(0,1.09,-.55)
		heading = wagon.rotation.y-(1.27 if driver.preview_index>=0 else 2.30)
		elevation = .365
		view_distance = 4.86
		if driver.flags.hand:
			focus = wagon.transform*Vector3(0,1.06,-.105)
	elif driver and driver.inspecting():
		var post: Node3D = driver.flags.stage_post
		focus = post.transform*Vector3(0,1.05,.03)
		heading = post.rotation.y-1.22
		elevation = .19
		view_distance = 4.88
	elif driver and driver.flags.lead!=0. and follow and not (pilot_mode or running_gear or cab_view):
		var lead: float = driver.flags.lead
		focus = path.sample_baked(PARKED+driver.metres+lead,true)+Vector3.UP*1.25
		view_distance += absf(lead)*maxf(.95,2.9/get_viewport().get_visible_rect().size.aspect()-1.)
		elevation = maxf(elevation,lerpf(pitch,.53,smoothstep(0.,6.,lead)))
		if lead<0.:
			view_distance += absf(lead)*1.15
			elevation = lerpf(elevation,maxf(elevation,1.02),smoothstep(0.,1.45,-lead))
	if bluff:
		var stopped := bluff.unloading(west_t) and follow and not (pilot_mode or cab_view or running_gear)
		var dock := stopped and not bluff.juniper
		if stopped and bluff.juniper:
			focus = Vector3(-34.35,1.28,0.)
			heading = PI*.5+yaw+.06
			elevation = maxf(.62,pitch)
			if bluff.party:
				focus = Vector3(-34.85,1.1,0.)
				heading = yaw+.615
				elevation = maxf(.23,pitch)
				view_distance = maxf(2.1,distance*.61)
		var dock_view := not follow and desk.ride_map.near_dock(focus,desk.ride_map.WEST) and distance<12. and cos(yaw)<-.1
		var halt_viewing := not follow and focus.x< -33. and distance<12. and sin(yaw)>.3
		bluff.cutaway(dock or dock_view or at_delivery_door() or halt_viewing)
		if homework[0] and homework[0].visible==bluff.open: homework[0].visible = not bluff.open
		if paper_porch and paper_porch.host==0 and paper_porch.visible==bluff.open: paper_porch.visible = not bluff.open
		if dock:
			focus = Vector3(-24.8,.79,4.46) if bluff.car==2 else Vector3(-24.62,.81,4.26)
			heading = PI+yaw+.21
			elevation = pitch if bluff.car==2 else minf(1.3,pitch+.16)
			view_distance = maxf(2.1,distance*.47)
	if bend_stop and bend_stop.active and follow and not (pilot_mode or cab_view or running_gear):
		var at := bend_t*bend_stop.duration-bend_stop.arrival
		var weight := smoothstep(-2.8,0.,at)*(1.-smoothstep(4.94,6.14,at))
		var rise := smoothstep(2.12,3.46,at)
		var walk := smoothstep(3.49,5.14,at)
		focus = focus.lerp(Vector3(1.54,1.48+rise*1.42,-8.78-walk*3.18),weight)
		heading = lerp_angle(heading,PI+yaw+.21 if at<3.65 else yaw-.34,weight)
		elevation = lerpf(elevation,.94-.45*rise if at<3.65 else .84,weight)
		view_distance = lerpf(distance,5.26 if at<3.65 else 6.05,weight)
	var riding_east := east!=null and east.active and follow and not (pilot_mode or cab_view or running_gear)
	if east:
		var at_dock := not follow and desk.ride_map.near_dock(focus,desk.ride_map.EAST) and distance<12.
		east.landing_light.visible = (riding_east or at_dock) and east.unloading(east_t)
	if riding_east:
		# Clear the high bank over the creek, then ease down to the platform.
		var rim := smoothstep(26.,31.,focus.x)
		elevation = lerpf(elevation,maxf(.57,elevation),rim)
		var weight := east.stop_weight(east_t)
		focus = focus.lerp(Vector3(23.7,1.02,5.55),weight)
		heading = lerp_angle(heading,yaw+.24,weight)
		elevation = lerpf(elevation,maxf(.36,pitch),weight)
		view_distance = lerpf(view_distance,maxf(3.,distance*.94),weight)
		# The near platform roof hides the wheels on the final approach.
		# Ease over it from either direction, leaving the unloading shot intact.
		if driver and coach_shot<0:
			var roof := 1.-smoothstep(2.,8.,focus.distance_to(Vector3(23.7,1.25,5.45)))
			elevation = lerpf(elevation,maxf(.73,elevation),roof)
		if east.unloading(east_t):
			focus = Vector3(22.63,.76,4.21)
			heading = PI+yaw+.72
			elevation = clampf(pitch+.16,.35,1.3)
			view_distance = clampf(distance*.424,2.1,4.24)
		if watering:
			var at := journey*flats.duration-flats.refill
			var approach := smoothstep(-2.6,0.,at)*(1.-smoothstep(3.,5.4,at))
			focus = focus.lerp(Flats.FOCUS,approach)
			heading = lerp_angle(heading,PI+yaw+.23,approach)
			elevation = lerpf(elevation,.36,approach)
			view_distance = lerpf(view_distance,8.35,approach)
	if flying and riding_east and cargo.seed_job>=0:
		var north := bend_stop.car==3
		var seconds := journey*flyer.duration-(flyer.arrival if north else flyer.second)
		var watch := smoothstep(.36,1.22,seconds)*(1.-smoothstep(2.74 if north else 2.16,3.49 if north else 2.93,seconds))
		if watch>0.:
			focus = focus.lerp(cargo.lead_center,watch)
			heading = lerp_angle(heading,PI+yaw+(.37 if north else .63),watch)
			elevation = lerpf(elevation,.72 if north else .53,watch)
			view_distance = lerpf(view_distance,1.95,watch)
		# Hold the arriving gardener in frame as the lift rises or the
		# school party reaches the platform. Release before the bridge turns.
		var lift := not north
		var at := journey*flyer.duration-(flyer.arrival if lift else flyer.second)
		var visit := smoothstep(.79 if lift else 1.12,1.61 if lift else 1.96,at)*(1.-smoothstep(2.78 if lift else 2.52,3.5 if lift else 3.06,at))
		if visit>0.:
			var feet := Vector3(2.41,bend_stop.lift.height,-8.796) if lift else Vector3(east.dock_x+.07,.34,3.75)
			focus = focus.lerp(feet+Vector3(.1,.43 if lift else .51,0),visit)
			heading = lerp_angle(heading,PI+yaw+(.96 if lift else .75),visit)
			elevation = lerpf(elevation,.74-.34*smoothstep(2.12,3.46,at) if lift else .22,visit)
			view_distance = lerpf(view_distance,2.23 if lift else 2.65,visit)
	if paper_hint!=reading_issue():
		paper_hint = reading_issue()
		if scenery.penny_whistle:
			scenery.penny_whistle.pressed = Vector2.INF
			if not paper_hint: scenery.penny_whistle.shelve()
		desk.update()
	if paper_hint:
		if scenery.penny_whistle.index>=0:
			view_distance *= (.91 if desk.controls.visible else .67)*maxf(1.,1.7/get_viewport().get_visible_rect().size.aspect())
		elif desk.controls.visible: view_distance *= 1.47
	if scenery.penny_whistle and not follow and focus.is_equal_approx(Counter.FOCUS):
		# Keep both ends of the sill reachable on narrower Mac displays.
		var aspect := get_viewport().get_visible_rect().size.aspect()
		view_distance *= clampf(1.86/aspect,1.,1.85)
	if timetable_hint!=at_timetable():
		timetable_hint = at_timetable()
		if timetable:
			timetable.pressed = Vector2.INF
			if not timetable_hint: timetable.stop(self)
		desk.update()
	if timetable_hint and desk.controls.visible:
		# Keep the bottom row clear of the platform barrel.
		heading -= .21
		view_distance *= 1.40
	if at_pepper() or at_bindings() or homework_at()>=0:
		var size := get_viewport().get_visible_rect().size
		view_distance *= maxf(1.,1.56*size.y/maxf(1.,size.x))
	if at_porch() and desk.controls.visible: view_distance *= 1.35 if porch_page() else 1.15
	if desk.controls.visible and rod_view==3: view_distance *= 1.32
	if desk.controls.visible and rod_view==5: view_distance *= 1.36
	if desk.controls.visible and at_concert(): view_distance *= 1.12
	if desk.controls.visible and not follow and post_portrait(): view_distance *= 1.26
	if driver and driver.peaches:
		focus = cars[3].transform*driver.Peaches.Crate.CENTER
		heading = cars[3].rotation.y
		elevation = 1.50
		view_distance = 3.18
	if driver and driver.crane and follow and coach_shot<0 and not (pilot_mode or running_gear or cab_view):
		var catcher = driver.crane
		var gap: float = catcher.AT+catcher.offset()-driver.metres
		var blend := 1.-smoothstep(1.6,4.8 if gap>0 else 2.9,absf(gap))
		var rig: Vector3 = cars[2].transform*Vector3(-clampf(gap*.5,-.7,1.45),1.58,1.09)
		var direction: float = cars[2].rotation.y
		if catcher.front:
			# Let the coach roll out of frame while the boxcar comes to the post.
			var pan := smoothstep(0.,1.35,driver.metres-catcher.AT)
			var back: Vector3 = cars[3].transform*Vector3(-clampf(gap*.5,-.7,1.45),1.58,1.09)
			rig = (cars[2].transform*Vector3(.7*pan,1.58,1.09)).lerp(back,pan)
			direction = lerp_angle(direction,cars[3].rotation.y+.17,pan)
			if gap>0.: blend = 1.
		focus = focus.lerp(rig,blend)
		heading = lerp_angle(heading,direction+.35,blend)
		elevation = lerpf(elevation,.12,blend)
		view_distance = lerpf(view_distance,5.45,blend)
	var aim := focus
	if pia_hint!=with_pia():
		pia_hint = with_pia()
		if pia_hint: bend_stop.replay(self)
		elif bend_stop and bend_stop.pia: bend_stop.clear_pia()
		desk.update()
	if pia_hint:
		var rise: float = bend_stop.lift.height-bend_stop.lift.LOW
		aim.y += rise
		view_distance += rise*.81
		if desk.controls.visible:
			aim.y -= .135
			view_distance *= 1.32
	var angles := Vector2(heading,elevation)
	if focus==last_focus and angles==last_angles and view_distance==last_distance and desk.controls.visible==last_hud:
		if room_mask and not at_porch(): fit_edition()
		if train_changed: fit_drivers()
		return
	if garden_hint!=at_garden():
		garden_hint = at_garden()
		if not garden_hint and headgate: headgate.visitors.rest(headgate)
		desk.chapter.sync()
	if night_office and night_office.letters.current>=0 and not night_office.letters.here(self):
		night_office.letters.put_away(night_office)
		desk.chapter.sync()
	if night_office and night_office.keys.current>=0 and not night_office.at_key(self):
		night_office.keys.stop(night_office)
		desk.chapter.sync()
	if night_office and night_office.selected>=0 and not night_office.examining(self):
		night_office.select(-1)
		desk.chapter.sync()
	if night_office_hint!=at_night_office():
		night_office_hint = at_night_office()
		desk.chapter.sync()
	if receipt_hint!=print_side():
		receipt_hint = print_side()
		desk.update()
	if concert_hint!=at_concert():
		concert_hint = at_concert()
		if not concert_hint: stop_calls()
		desk.update()
	if puppy_hint!=at_puppy():
		puppy_hint = at_puppy()
		desk.update()
	if theatre_hint!=at_theatre():
		theatre_hint = at_theatre()
		desk.update()
	if visitor_hint!=visiting_child():
		visitor_hint = visiting_child()
		desk.update()
		if visitor_hint: flats.lunch.visitor.wave()
	var lunch_target := focus if reading_lunch() else Vector3.ZERO
	if reading_hint!=lunch_target:
		reading_hint = lunch_target
		desk.update()
	if porch_hint!=at_porch():
		porch_hint = at_porch()
		if not porch_hint and paper_porch and paper_porch.tune: paper_porch.stop(self)
		else: desk.update()
	if board_hint!=at_board():
		board_hint = at_board()
		desk.update()
	fit_rings(view_distance)
	frame_shadows()
	last_focus = focus
	last_angles = angles
	last_distance = view_distance
	last_hud = desk.controls.visible
	camera.position = aim+Basis(Vector3.UP,heading)*Vector3(0,sin(elevation),cos(elevation))*view_distance
	if bluff and bluff.shops:
		bluff.fit_yard(camera.position)
		# The storefronts behind the press can fill the frame after the street grows.
		var across_street := not follow and view_distance<=7.5 and PRESS_BOUNDS.has_point(focus) and camera.position.z<-.72
		bluff.shops.visible = at_delivery_door() or (not bluff.open and not across_street)
	if cab_view or tender_mode or running_gear or coach_shot>=0:
		var blocked := DEPOT_OBSTRUCTION.intersects_segment(focus,camera.position)!=null
		if blocked!=scenery.cut_open: scenery.cutaway(blocked)
	camera.look_at(aim)
	if visit_dock and not camera.global_transform.is_equal_approx(visit_dock.frame): put_away_box()
	if apple_dock and not camera.global_transform.is_equal_approx(apple_dock.frame): leave_pantry()
	if pantry_dock and not camera.global_transform.is_equal_approx(pantry_dock.frame): leave_pantry()
	if reunion_box and not camera.global_transform.is_equal_approx(reunion_box.frame): put_away_box()
	if wire_lamps: wire_lamps.fit(camera.position)
	if night_office: night_office.fit_rail(camera.position)
	if valley_far or enamel_hint or homework[2] or coach_shot==1: fit_backdrop()
	fit_drivers()
	fit_band()
	fit_displays()
	fit_garden()
	if landing: landing.fit(camera.position)
	if bluff and bluff.party: bluff.party.fit_puppy(camera.position)
	if flats: flats.fit_tower(camera,pixels_at_unit_depth)
	var horizon := (1.0-smoothstep(0.25,0.52,elevation))*(1.0-smoothstep(17.0,34.0,distance))
	tabletop.set_shader_parameter("scenery",horizon)
	camera.v_offset = -view_distance*0.054 if desk.controls.visible else -view_distance*0.015
	if street_mode and focus==STREET_CENTER and (service.council.clocks.active>=0 or service.council.clocks.awards):
		camera.v_offset = .34
	if driver and driver.peaches: camera.v_offset = -view_distance*.067
	elif site_work is FutureWorks: camera.v_offset = -view_distance*.094
	elif site_work is SurveyVisit: camera.v_offset = -view_distance*.155
	elif site_work is SewingClass: camera.v_offset = -view_distance*.065
	elif site_work is WireVisit or site_work is RainVisit or site_work is FountainVisit or site_work is RanchVisit: camera.v_offset = -view_distance*.084
	elif driver and driver.inspecting(): camera.v_offset = -view_distance*.084
	elif driver and coach_shot>=0: camera.v_offset = -view_distance*(.082 if coach_shot==0 else .058)
	if desk.controls.visible and (paper_hint or timetable_hint or rod_view in [3,5]): camera.v_offset = -view_distance*.029
	if desk.controls.visible and concert_hint: camera.v_offset = view_distance*.016
	if bluff and bluff.portrait: bluff.portrait.fit_faces(camera.get_camera_transform().origin)
	scenery.scatter.frame(camera)
	scenery.valley.frame(camera,last_distance)
	if bend_stop: ambience.spring_at(bend_stop.stage,camera.position)
	var prints := scenery.cut_open or not behind_depot(camera.get_camera_transform().origin)
	fit_edition()
	if not room_mask and camera.get_cull_mask_value(Model.PRINT_LAYER)!=prints:
		camera.set_cull_mask_value(Model.PRINT_LAYER,prints)
	desk.guide.sync()
	camera.attributes.dof_blur_far_distance = view_distance*1.15
	camera.attributes.dof_blur_near_distance = view_distance*(.18 if visit_dock is FreightCase else .42 if reunion_box else .74)
	if street and street.cider_steam:
		var plume := street.cider_steam
		var near_stall := street_mode and porch<0 and camera.position.distance_squared_to(plume.global_position)<81
		if near_stall!=plume.visible:
			plume.visible = near_stall
			plume.emitting = near_stall

func stop_events(branch: Branch, previous: float, seconds: float, duration: float, onward: bool):
	var at := seconds/duration
	var leave := (seconds+branch.DWELL)/duration
	if previous<at and journey>=at and journey<leave:
		var site = landmarks[2 if branch==bend_stop else 1 if branch==east else 0]
		if site and site.vane and not (branch==bluff and bluff.juniper): site.vane.gust(site)
		if branch==bend_stop:
			bend_stop.settle(service,evening)
			if landmarks[2]: landmarks[2].ring()
			if bend_stop.tram: bend_stop.tram.send()
			ambience.spring_at(bend_stop.stage,camera.position)
			desk.actions[3].text = "Silver Bend\n"+("Freight" if branch.car==3 else "Passengers")
		elif branch==east:
			cottonwood.settle(service,evening,true)
			desk.actions[3].text = "Cottonwood\n"+("Freight" if east.car==3 else "Passengers")
		elif bluff.juniper:
			bluff.mount_halt(service,evening)
			desk.actions[3].text = "Juniper\nHalt"
		else:
			bluff.populate(service.bluff_street,evening,service.mailbag.orders.mask(),service.parcels)
			bluff.fit_yard(camera.position)
			if bluff.rack: bluff.rack.ring(false)
			desk.actions[3].text = "Red Bluff\n"+("Freight" if bluff.car==3 else "Passengers")
		if branch==bend_stop and site and site.chimes and service.council.winter.arrival_call and branch_line()==(canyon if site.concert_line==4 else flyer):
			site.chimes.start(site,self)
		elif branch!=bluff or bluff.juniper or not bluff.rack: play_effect(preload("res://audio/bell.wav"))
	if previous<leave and journey>=leave and journey<1.:
		desk.actions[3].text = ("To Silver Bend" if canyon and canyon.active else "To Cottonwood") if onward else "Returning"
		engine_bell.pull(true)

func advance_light(delta: float):
	if evening != float(sunset):
		evening = move_toward(evening,float(sunset),delta*0.45)
		lighting()

func _process(delta):
	if visit_dock: visit_dock.advance(delta)
	if landmarks[2] and landmarks[2].chimes and landmarks[2].chimes.notes: landmarks[2].chimes.advance(landmarks[2],self,delta)
	if rosa:
		rosa.advance(delta)
		return
	if stage_drive:
		stage_drive.advance(delta)
		return
	# The stage and fixed window close-ups pause travel. Only their
	# occupants need to move. Keep the normal clock for the wide coach.
	if driver and driver.spring_view and (driver.spring_view.road or (driver.spring_view.seats and driver.spring_view.chosen!=-2 and coach_shot==1)):
		driver.spring_view.wave(delta)
		return
	if mesa_line and mesa_line.postbox and mesa_line.postbox.box_ui:
		mesa_line.postbox.advance(delta)
		return
	if mesa_line and mesa_line.yard:
		mesa_line.yard.advance(delta)
		return
	if mesa_line and mesa_line.trip>=0:
		mesa_line.advance(self,delta)
		return
	if wagon_visit.car: wagon_visit.wave(self,delta)
	if stage_stop and stage_stop.watching: stage_stop.greet(delta)
	for stop in cisterns:
		if stop and stop.clock>0.: stop.advance(delta)
	if exchange_clock and exchange_clock.turning>0.: exchange_clock.advance(delta)
	if night_office and night_office.letters.current>=0 and night_office.letters.elapsed<.58:
		night_office.letters.advance(delta)
	if night_office and night_office.keys.wait>0.: night_office.keys.advance(self,delta)
	if cream_cart and camera.position.distance_squared_to(Cart.CENTER)<144.: cream_cart.greet(delta)
	if wildflowers and camera.position.distance_squared_to(Bank.CENTER)<324.:
		wildflowers.flutter(scenery.valley,delta)
	if street and street.visiting>=0: street.advance(delta)
	if bluff: bluff.stand.advance(delta)
	if headgate and camera.position.distance_squared_to(headgate.position)<32.*32.:
		var garden_distance := camera.position.distance_squared_to(headgate.position)
		headgate.toys.detail(headgate,garden_distance<100.,garden_distance<36.)
		headgate.wheel.rotation.z -= delta*.55
		if at_garden(): headgate.visitors.greet(headgate,delta)
	if landmarks[2] and landmarks[2].swing>0.: landmarks[2].advance_bell(delta)
	if desk.switch_panel and (desk.switch_panel.ringing or desk.switch_panel.puzzle): desk.switch_panel.advance(delta)
	if flats:
		flats.stand.advance(delta)
		if camera.position.x>15.: flats.wind.pump.advance(delta)
	if persist and not visit_dock: porch_music.advance(self,delta)
	if print_song and (homework_at()!=print_site or not porch_music.playing or porch_music.stream!=print_song or porch_music.unavailable(self)):
		stop_print_song()
		if desk.page=="": desk.update()
	if nocturne: nocturne.sync(self)
	if scenery.theatre and scenery.theatre.tune: scenery.theatre.sync(self)
	if polka: polka.sync(self)
	if waltz: waltz.sync(self)
	if scenery.counter.song: scenery.counter.sync_song(self)
	if timetable and timetable.tune: timetable.sync(self)
	if paper_porch and paper_porch.tune: paper_porch.sync(self)
	if service.relay.performance: service.relay.sync(porch_music,cars[1].bunker)
	if special is FirstBells:
		special.advance(delta)
		return
	if bend_stop:
		bend_stop.sync(self)
		if bend_stop.mobile and camera.position.distance_squared_to(bend_stop.mobile.position)<196.: bend_stop.mobile.flutter(self,delta)
	if cottonwood and cottonwood.stage>=2: cottonwood.plots.players.sync(cottonwood.plots,porch_music,camera)
	if conductor:
		advance_light(delta)
		conductor.advance()
		return
	if scenery.counter.remaining>0.: scenery.counter.advance(delta)
	if music_box: music_box.sync(porch_music)
	if dance: dance.sync(porch_music)
	if chime.remaining>0:
		chime.advance(delta)
	if special:
		special.advance(delta)
		return
	if darkroom.visible or darkroom.exposing:
		update_view()
		return
	sync_concert()
	if letter_band and letter_band.visible:
		if not street_mode or scenery.cut_open:
			letter_band.hide()
			letter_band.tune = null
		elif letter_band.tune: letter_band.sync(porch_music)
	if desk.cups: desk.cups.advance(delta)
	if rounds: rounds.advance(delta)
	if works: works.advance(delta)
	if desk.page=="cover":
		desk.cover.animate(delta)
		advance_steam(delta)
		return
	if desk.page!="":
		return
	if pia_hint and with_pia(): bend_stop.lower(self,delta)
	if bluff and bluff.rack and bluff.rack.elapsed>=0.: bluff.rack.advance(self,delta)
	var audible := (persist or record_train) and not muted
	engine_bell.advance(delta,audible)
	if bend_stop and bend_stop.tram: bend_stop.tram.follow_parcel(self,delta)
	var filling: float = scenery.crane.elapsed
	if filling>=0.:
		scenery.crane.advance(scenery.platform.parts,delta)
		cars[0].metalwork.charge(filling,scenery.crane.elapsed,rail_sound if audible else null)
	for sequence in loading:
		sequence.advance(delta,false,rail_sound if audible else null)
	if watching_return and (cargo.belonging>=0 or cargo.packet>=0):
		var seconds: float = loading[1].elapsed
		if loading[1].finished:
			seconds = 3.54
		# Ease across the platform ahead of the cart, then rise with the load.
		var across := smoothstep(1.46,2.61,seconds)
		var climb := smoothstep(2.19,3.19,seconds)
		focus = (MAIL_FOCUS if cargo.packet>=0 else RETURN_FOCUS)+Vector3(1.67*across,0.39*climb,0.18*across+0.92*climb)
	scenery.pump.advance(delta)
	desk.progress.value = journey*100
	advance_light(delta)
	if driver and driver.junction:
		driver.approach(delta)
		advance_steam(delta)
		return
	if moving and not "--bench" in args:
		var previous := journey
		var branch := branch_line()
		if driver: journey = driver.advance(delta)
		else: journey += delta*(3. if service.council.dispatcher.banner else 1.)/(branch.duration if branch else 14.0)
		var slot: int = service.album.selected
		var photo: bool = slot>=0 and journey>=service.album.SECONDS[slot]/14.0
		if photo:
			journey = service.album.SECONDS[slot]/14.0
		if branch:
			if branch is Through:
				stop_events(bend_stop if branch==flyer else bluff,previous,branch.arrival,branch.duration,true)
				stop_events(bend_stop if branch==canyon else east,previous,branch.second,branch.duration,false)
			else:
				if branch==flats:
					var at := journey*branch.duration
					flats.advance_water(self,previous*branch.duration,at)
					if previous*branch.duration<flats.refill and at>=flats.refill:
						flats.furnish(service.packing.dates.size())
						flats.set_lunch(service.packing.casks.dates.size(),service.packing.book.dates.size(),service.packing.chair.keys)
					if previous*branch.duration<flats.refill and at>=flats.refill and at<flats.refill+branch.DWELL:
						desk.actions[3].text = "Cider Flats\nWater"
					if previous*branch.duration<flats.refill+branch.DWELL and at>=flats.refill+branch.DWELL:
						desk.actions[3].text = "To Cottonwood"
						engine_bell.pull(true)
				stop_events(east if branch==flats else branch,previous,branch.arrival,branch.duration,false)
		if previous<0.5 and journey>=0.5 and journey<1.0 and near_clock():
			chime.position = nearby_dial()
			chime.strike(1,ambience.level,true)
		scenery.crane.indicate(scenery.platform.parts,0.5+0.5*smoothstep(0.,1.,journey))
		if photo:
			darkroom.begin()
			advance_steam(delta)
			return
		if journey >= 1:
			if branch:
				# Map the last axle interval back to local mileage before wrapping.
				travelled = maxf(0.,travelled-branch.extra)
				if branch==flats:
					east.active = false
					flats.stand.west = false
				if branch==bend_stop or branch==canyon or branch==flyer:
					bend_stop.active = false
					cars[bend_stop.car].slide_outer(0.)
					bend_stop.lift.raise_to(bend_stop.lift.LOW)
					bend_stop.lift.extend_bridge(0.)
				if branch is Through:
					for seq in loading: seq.return_home(scenery.mail_batch.mesh.material)
					if branch.east: east.active = false
					if branch.west: bluff.active = false
				elif branch!=bluff or not bluff.juniper:
					loading[branch.car-2].return_home(scenery.mail_batch.mesh.material)
				branch.active = false
			if branch and (branch==bluff or branch==through or branch==canyon):
				if bluff.neighbors: bluff.neighbors.stop_visit()
				if bluff.party: bluff.party.stop_visit()
				bluff.juniper = false
				bluff.stand.west = false
			journey = 0
			moving = false
			if class_windows:
				class_windows.queue_free()
				class_windows = null
			if return_car:
				return_car.queue_free()
				return_car = null
			if spare_car:
				spare_car.queue_free()
				spare_car = null
			if water_wagon:
				water_wagon.queue_free()
				water_wagon = null
			service.seats.roadside = -1
			if service.mail_open:
				scenery.show_mail(service.replies_count(),service.postmarks.mask,service.postmarks.rounds.stars())
			if service.fair.built[2]:
				scenery.crane.start()
			scenery.show_lamps(service.stars)
			semaphores.install(path,service.line.built)
			if planting:
				grow_garden()
				planting = false
			if construction:
				build_shop(service.level)
				construction = false
			else:
				if street:
					fit_glass()
					if service.council.clocks.active>=0:
						street.wind_hands(service.council.clocks)
						if exchange_clock: exchange_clock.wind(service.council.clocks)
					street.display_pottery(service.makers.catalog)
					street.display_blends(service.cider.tasted)
				if street and street.press:
					street.press.update_issues(service.district.printed,service.spares)
				if gallery:
					gallery.hang(service.album,service.show.mounted())
			if branch and branch==canyon and service.mailbag.motif and porch_music.level and not muted:
				porch_music.begin(self,service.mailbag.bells(service.mailbag.motif))
			elif near_clock():
				chime.position = nearby_dial()
				chime.strike(scenery.platform.hour_for(service.day),ambience.level)
			else:
				play_effect(preload("res://audio/bell.wav"))
			sunset = false
			refresh()
			var receipt: int = service.parcels.latest(service.day)
			if receipt>=0:
				tray_view()
				desk.guide.select(receipt)
				desk.instruction.text = service.TOWNS[receipt/5+1]+" wrote back    /    Return   Read the reply for "+service.bluff_street.OWNERS[receipt%5]
			if PaperRound.offered(service): bluff_view(service.bluff_street.latest(service.day))
			if first_visit>=0:
				show_first_site(first_visit)
				var change := "Marta marked the canyon road" if first_visit==0 else "Tomás built the corral"
				var next := "4   Take Tomás home" if first_visit==0 else "4   Bring Marta her stakes"
				if service.register.entries[0].pair in [[0,2],[1,2]]:
					if first_visit==2: change = "Mr. Bell opened the bandstand"
					next = "Shift 1    Compare roads"
				if not desk.neighbors_button.visible: desk.instruction.text = change+"    /    "+next
				first_visit = -1
			if desk.BandTrain.offer(service)==desk.BandTrain.OPEN_SQUARE:
				match WireVisit.latest(service):
					1:
						ortega_view()
						distance = 8.7
					4:
						school_view()
						distance = 11.6
			if desk.BandTrain.offer(service) in [desk.BandTrain.CONDUCT,desk.BandTrain.GUEST]:
				bend_stop.watch(self,persist or record_train)
			elif service.rain.harvest==service.day-1 and receipt<0 and bend_stop:
				bend_stop.watch(self,false)
				desk.instruction.text = "Mr. Bell    •    “One apiece. For once we all finished together.”"
			if new_pennant>=0:
				pennant_view(new_pennant/6,new_pennant/3%2)
				desk.guide.select(new_pennant)
				play_waltz(new_pennant)
				new_pennant = -1
			if stop_report!="":
				desk.instruction.text = stop_report+"    /    "+desk.instruction.text
				stop_report = ""
			if bend_stop and bend_stop.meet_diaz:
				bend_stop.meet_diaz = false
				if desk.page=="":
					if service.stamps[2]==2: FountainVisit.open_pool(desk)
					elif service.birds.unlocked(service): desk.open("birds")
			if service.birds.open_rail:
				service.birds.open_rail = false
				if desk.page=="" and service.birds.count()==4: desk.open("birds")
			if noon_arrival>=0:
				if desk.page=="":
					service.council.clocks.view(desk,noon_arrival)
					play_effect(preload("res://audio/clock.wav"))
					var music = porch_music
					music.begin(self,[music.WEST[2],music.LOCAL[0],music.BEND][noon_arrival])
				noon_arrival = -1
			if service.council.midnight.celebration:
				service.council.midnight.celebration = false
				if desk.page=="":
					service.council.midnight.visit(desk)
					desk.instruction.text = service.council.midnight.ANSWERS[service.council.midnight.visits.back()]
			if service.council.dispatcher.banner: service.council.dispatcher.next_leg(desk)
	if "--bench" in args:
		benchmark()
	if moving and desk.ride_map.touring: desk.ride_map.advance_tour()
	update_view()
	advance_steam(delta)

func advance_steam(delta: float):
	mechanism.smoke.advance(delta,cars[0].transform,mechanism.phase,(moving or special!=null) and journey<0.12)
	var smoke = mechanism.smoke
	if smoke.clock<smoke.busy_until or smoke.lever:
		var turn: float = smoke.valve_angle()
		if turn!=smoke.lever:
			smoke.lever = turn
			cars[0].metalwork.set_instance_shader_parameter("valve_pose",Vector2.from_angle(turn))
	woodsmoke.set_shader_parameter("clock",smoke.clock)

# The project is read-only inside an exported app. Keep developer
# captures in build/ and packaged captures beside the player's save.
func save_capture(filename: String):
	# Complete the render pass even on a write failure. Very early
	# shutdown can stall Mesa during Vulkan startup on Linux.
	if capture_failed: return
	var folder := "res://build" if OS.has_feature("editor") else "user://captures"
	var path := ProjectSettings.globalize_path(folder.path_join(filename))
	var result := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if result==OK:
		result = get_viewport().get_texture().get_image().save_png(path)
	if result!=OK:
		push_error("Capture failed at %s (%s)"%[path,error_string(result)])
		capture_failed = true
		return
	print("Captured ",path)

func benchmark():
	frame += 1
	if frame==1:
		for i in 4:
			act(i)
	var t := clampf((frame-12)/90.0,0,1)
	yaw = -0.31+t*1.5
	distance = 46-26*sin(t*PI)
	focus.z = 1+6*sin(t*PI)
	journey = t*0.4
	var now := Time.get_ticks_usec()
	if frame==12:
		# Read before the first optional PNG write. Keep startup cost
		# separate from the 90-frame trip and its percentile samples.
		warmup_ms = Time.get_ticks_msec()
		warmup_draws = int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
	if frame>12:
		times.append((now-last)/1000.0)
		peak_calls = maxi(peak_calls,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		peak_faces = maxi(peak_faces,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	last = now
	if frame in [12,57,102] and "--capture" in args:
		save_capture("view-%d-%d.png"%[quality,frame])
		last = Time.get_ticks_usec()
	if frame==102:
		times.sort()
		var draws := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
		print("BENCH preset=%d aa=%s GPU=%s resolution=%s warmup_ms=%d warmup_draw_pipelines=%d trip_draw_pipelines=%d median_ms=%.2f p95_ms=%.2f peak_calls=%d peak_primitives=%d" % [
			quality,display.filter_for(quality).replace(" ",""),RenderingServer.get_video_adapter_name(),get_viewport().size,warmup_ms,
			warmup_draws,draws-warmup_draws,times[45],times[85],peak_calls,peak_faces])
		get_tree().quit(int(capture_failed))
