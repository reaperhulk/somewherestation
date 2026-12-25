extends "res://branch.gd"

# A flag stop on the back curve. The train uses the existing rails,
# axle sounds and signals for the entire trip.
const STOP := Vector3(0,0,-7.8)
const Plaza = preload("res://silver_plaza.gd")
var stage := -1
const Bench = preload("res://seed_bench.gd")
var bench: Bench
const Gifts = preload("res://clinic_gifts.gd")
var gifts: Gifts
const Counter = preload("res://post_counter.gd")
var post: Counter
const Tram = preload("res://arroyo_tram.gd")
var tram: Tram
var post_days := []
var waiting := -1
var guests := 0
var town: Plaza
var mobile

const PIA := Vector3(1.61,1.37,-8.796)
var pia
var descent := 0.

func meet_pia(game):
	game.reset_view()
	game.focus = PIA
	game.yaw = -.19
	game.pitch = .13
	game.distance = 1.93
	if game.pia_hint: replay(game)

func replay(game):
	if not pia:
		pia = preload("res://lunch_guest.gd").new(true)
		lift.add_child(pia)
	pia.show()
	descent = 0.
	lift.extend_bridge(0.)
	lower(game,0.)
	game.desk_sound(preload("res://audio/lift.wav"))

func lower(game,delta: float):
	if descent>=4.4: return
	var before := descent
	descent = minf(4.4,descent+delta)
	lift.raise_to(lerpf(lift.LOW,lift.HIGH,1.-smoothstep(.32,1.92,descent)))
	pia.position = Vector3(0,lift.height,.58)
	pia.pose(maxf(0.,descent-2.))
	if before<1.92 and descent>=1.92: game.desk_sound(preload("res://audio/clack.wav"),.82)

func clear_pia():
	pia.hide()
	lift.raise_to(lift.LOW)


func bird_view(game):
	game.reset_view()
	game.focus = mobile.position+Vector3.DOWN*.15
	game.distance = 1.66
	game.pitch = .11
	game.yaw = -.18
	game.porch_music.begin(game,load(mobile.song))

var lift := preload("res://silver_lift.gd").new()

func build(game):
	track.free()
	rail.free()
	track = game.scenery.track
	rail = game.rail_sound
	route = game.path
	duration = 14.+DWELL
	var ground := Plaza.new()
	add_child(ground)
	ground.shelf()
	game.scenery.mesas.open_passes(game.east!=null,true)
	add_child(lift)
	lift.build()

var meet_diaz := false
var boat

func place_boat(s):
	if not s.boat_ports: return
	if not boat:
		boat = preload("res://timetable_boat.gd").new()
		add_child(boat)
		boat.make()
	boat.sail(boat.PORTS[s.boat_ports])
	boat.show()
	if town: town.watch_pool(boat.position)

var peaches: Node3D

func paint_pool(choice: int):
	if town and town.fountain:
		town.fountain.set_instance_shader_parameter("pipe_mark",choice)

func settle(s, dusk: float):
	place_boat(s)
	if s.rain.harvest and not peaches:
		peaches = preload("res://peach_crate.gd").new()
		add_child(peaches)
		peaches.hamper()
	if not mobile and s.birds.dates[4]:
		mobile = preload("res://clinic_birds.gd").new()
		add_child(mobile)
		mobile.build(s.birds.order)
	var office = s.mailbag.post
	if post_days!=office.dates:
		post_days = office.dates.duplicate()
		if post: post.free()
		if tram: tram.free()
		if post_days.size():
			post = Counter.new()
			add_child(post)
			post.build(office)
			tram = Tram.new()
			add_child(tram)
			tram.build(office)
	if not bench and s.seeds.dates.size(): bench = Bench.new()
	if bench: bench.settle(self,s.seeds.dates.size(),true)
	if not gifts and office.letters.choices.max()>=0:
		gifts = Gifts.new()
		add_child(gifts)
	if gifts: gifts.settle(office.letters.choices)
	if stage==s.stamps[2] and waiting==s.charter.held[2] and guests==s.exchange.lineup(): return
	guests = s.exchange.lineup()
	stage = s.stamps[2]
	waiting = s.charter.held[2]
	if town: town.free()
	town = Plaza.new()
	add_child(town)
	town.populate(stage,waiting,guests)
	paint_pool(s.tags.choices[7])
	if boat: town.watch_pool(boat.position)
	town.display_score(s.concert)
	light_windows(dusk)

func light_windows(dusk: float):
	if town.lantern:
		town.glass.set_shader_parameter("dusk",dusk)
		town.lantern.light_energy = lerpf(.59,1.26,dusk)
	if town.batches.has(5): town.batches[5].mesh.material.set_shader_parameter("dusk",dusk)

const SENDERS := ["Mr. Bell","the Diaz brothers","Dr. Chen"]
const PROJECTS := ["Bandstand","Fountain","Clinic"]
const NOTES := [
	["“Could you take the band and our sheet music up the valley? We can play the first eight bars from memory. The ninth is anybody’s guess.”",
	"“The band made it. Please send the music before the boys decide that eight bars is a whole march.”",
	"“The music is here. Will you bring the players? So far the only one turning the pages is the wind.”"],
	["“We found the spring. Bring us and the pipes up on the lift and we’ll have water dancing in the square.”",
	"“We’ve dug the trench. Please send the pipes before the children turn it into a road for their wooden carts.”",
	"“Our pipes made it up the lift. Save two seats for us. We’d like to hear the fountain before the band does.”"],
	["“I’ve found a room beside the square. Can the nurses and I travel with our supplies? There’s a baby due across the way.”",
	"“The nurses have made up the beds. Could you send our crate? We’re down to the last roll of gauze.”",
	"“The crate arrived safely. Now we need coach seats for the nurses and me. Please tell the band we like the quiet numbers.”"]
]

# Decide before dispatch clears the manifest and awards the stamp.
var lullaby := false

static func quiet_train(s, p: int, f: int) -> bool:
	if s.stamps[2]==2: return s.charter.after(s,2,p,f)==s.charter.COMPLETE
	return s.stamps[2]>=3 and p==2 and f==2

static func invitation(s) -> Dictionary:
	var step: int = s.stamps[2]
	if step>=3: return {}
	var work: String = ["Open the Silver Bend stop","Start the fountain","Open the clinic"][step]
	var ticket: Dictionary = s.charter.invitation(s,2,work,"bend" if step else "local")
	if ticket:
		ticket.sender = SENDERS[step]
		ticket.note = NOTES[step][s.charter.held[2]]
		ticket.hint = "The local opens the stop once the band and music arrive." if not step else "Listen for the cornets in The Fountain Steps. They pause for the bell as the lift arrives."
		if quiet_train(s,ticket.key/3,ticket.key%3):
			ticket.hint = "The band puts away its horns for Window Light, a lullaby for the first baby at the clinic."
	return ticket

static func eligible(s) -> bool:
	return s.stamps[2]>0 and s.done==7 and s.album.selected<0 and 2 in s.manifest

func start(game):
	active = true
	lullaby = quiet_train(game.service,game.service.manifest[0],game.service.manifest[1])
	car = 3 if game.service.manifest[1]==2 else 2
	stop = route.get_closest_offset(STOP)+game.CAR_OFFSETS[car]-game.PARKED
	arrival = 14.*stop/route.get_baked_length()

func local_offset(progress: float, _parked: float) -> float:
	return progress

const SCORE = preload("res://fountain_cues.gd")
var performing := false

func fountain_view(game):
	game.reset_view()
	game.focus = town.fountain.position+Vector3.UP*(.82 if stage>=2 or waiting==1 else .56)
	game.distance = 5.38 if stage>=2 or waiting==1 else 6.5
	game.pitch = .386 if stage>=2 or waiting==1 else .56
	game.yaw = -.32

func clinic_view(game):
	game.reset_view()
	game.focus = game.view_book.CLINIC_FOCUS
	game.distance = 7.18
	game.pitch = .375
	game.yaw = -.235
	game.porch_music.begin(game,load(game.porch_music.CLINIC))

func watch(game, play_music := true):
	game.reset_view()
	game.focus = Plaza.SQUARE+Vector3(0,1.14,.42)
	game.distance = 3.62 if peaches else 3.14
	game.pitch = .28 if peaches else .17
	game.yaw = -.11
	if play_music: game.porch_music.begin(game,game.porch_music.BEND)

# Follow actual playback through a pause or a skipped frame. Only the
# three resident players take part. Guests belong to the conducting game.
func sync(game):
	if post and not post.hits.is_empty(): post.sync_stamp(game)
	if game.conductor or (game.driver and game.driver.echo): return
	var music = game.porch_music
	if stage<1 or not music.playing or music.stream!=music.BEND or game.camera.position.distance_squared_to(Plaza.SQUARE)>225.:
		if performing: rest()
		return
	var cursor: float = music.get_playback_position()+AudioServer.get_time_since_last_mix()-game.band_latency
	phrase(maxf(cursor,0.))

func rest():
	if not performing: return
	for i in 3: town.conduct(i,0.)
	performing = false

func phrase(seconds: float, horns := SCORE.HORNS):
	performing = true
	for i in 3:
		var lift := 0.
		var accent := 0.
		var note := -1
		for cue in horns[i]:
			var beat: float = seconds-cue[0]
			if beat<-.19: break
			if seconds>cue[1]+.21: continue
			if beat>=-.035 and seconds<cue[1]+.035: note = cue[2]
			lift = maxf(lift,smoothstep(-.19,0.,beat)*(1.-smoothstep(cue[1],cue[1]+.21,seconds)))
			accent = maxf(accent,smoothstep(-.06,.04,beat)*(1.-smoothstep(.04,.18,beat)))
		town.conduct(i,lerpf(.26,-.095,lift)-accent*.048,note)

func conduct(game):
	if game.conductor or game.moving or game.porch_music.unavailable(game): return
	rest()
	game.conductor = preload("res://bandstand.gd").new()
	game.conductor.start(game)

func timetable(ui):
	var s = ui.s
	ui.heading("Silver Bend    /    %d of 3"%stage)
	ui.copy(s.charter.story(s,2) if waiting else s.LETTERS[2][stage-1])
	var request := invitation(s)
	if request:
		ui.button(ui.sheet,"Note from "+request.sender+"    /    "+PROJECTS[stage],ui.branch_jobs.choose.bind(ui,request))
	if stage<3:
		ui.button(ui.sheet,"Plan the "+("fountain" if stage==1 else "clinic"),ui.preview_route.bind(s.charter.route(s,2)))
	if s.album.selected>=0: ui.copy("Take the local for your photograph.")
	elif not eligible(s): ui.copy("Book passengers or freight for Silver Bend, fill the other car and top up the tender.")
	else:
		var tune := "Window Light" if quiet_train(s,s.manifest[0],s.manifest[1]) else "The Fountain Steps"
		ui.copy("The "+("boxcar" if s.manifest[1]==2 else "coach")+" stops below the bandstand.    ♪ "+tune)
	ui.button(ui.sheet,"Stop at Silver Bend    •    17 seconds"+("    +$%d"%s.quote() if s.done==7 else ""),ui.game.run_bend,ui.RED).disabled = not eligible(s)
	if stage>0 and ui.game.bluff: ui.button(ui.sheet,"Canyon Mail    /    via Red Bluff",ui.open.bind("canyon"))
	if ui.s.celebrated and ui.game.east: ui.button(ui.sheet,"Orchard Flyer    /    to Cottonwood",ui.open.bind("flyer"))
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Visit the square",ui.view.bind(ui.game.bend_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if town.fountain:
		ui.button(row,"Visit the fountain",ui.view.bind(fountain_view.bind(ui.game))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stage>=2:
		ui.button(row,"Sail Ramón’s boat",ui.game.FountainVisit.open_pool.bind(ui)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stage>0:
		var button = ui.button(row,"Lead the band",conduct.bind(ui.game))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = ui.game.porch_music.unavailable(ui.game)
		if button.disabled: button.tooltip_text = "Enable sound and station music. Wait for any concert to finish."
	if stage>0:
		var replay := HBoxContainer.new()
		ui.sheet.add_child(replay)
		var watch_button = ui.button(replay,"Watch The Fountain Steps",ui.view.bind(watch.bind(ui.game)))
		watch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		watch_button.disabled = ui.game.porch_music.unavailable(ui.game)
		if s.birds.unlocked(s):
			ui.button(replay,"Four Little Birds",ui.open.bind("birds"))
		if stage>=3:
			var clinic = ui.button(replay,"Window Light at the clinic",ui.view.bind(clinic_view.bind(ui.game)))
			clinic.tooltip_text = "Dr. Chen writes, “A girl, seven pounds. We played it twice.” Book both cars here to hear it on the train."
		ui.button(replay,"Stop music",ui.game.porch_music.silence)
	if s.concert.size()==8:
		ui.button(row,"Guest musicians",ui.open.bind("guest_music")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back",ui.close,ui.INK)
