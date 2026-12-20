extends AudioStreamPlayer

const LEVELS := ["Off","Quiet","Full"]
const GAINS := [-10.,-8.,-12.]
var porch := AudioStreamSynchronized.new()
var levels := [0.,0.,0.]
const JUNIPER = preload("res://audio/juniper.ogg")
const SCHOOL := ["res://audio/school_coach.ogg","res://audio/school_freight.ogg","res://audio/schoolhouse.ogg"]
const SCHOOL_TITLES := ["Coach    /    Mandolin","Boxcar    /    Jug bass","Both cars    /    Duet"]
const CLINIC := "res://audio/window_light.ogg"
const BEND = preload("res://audio/fountain_steps.ogg")
const WEST = [preload("res://audio/bluff_0.ogg"),preload("res://audio/bluff_1.ogg"),preload("res://audio/bluff_2.ogg")]
const DOORS := ["Harmonica","Plucked bass","Tin whistle","Dulcimer","Cornet"]
const LOCAL = [preload("res://audio/cottonwood.ogg"),preload("res://audio/silver_bend.ogg"),preload("res://audio/ten_letters.ogg")]
const TITLES := ["Cottonwood    /    Flute","Silver Bend    /    Hammered strings","Ten Letters    /    Duet"]
var towns := preload("res://town_tunes.gd").new()
var light := preload("res://last_light.gd").new()
var level := 1
var rest := 0.

func _ready():
	porch.stream_count = 4
	porch.set_sync_stream(0,preload("res://audio/porch.ogg"))
	porch.set_sync_stream(1,preload("res://audio/porch_reed.ogg"))
	porch.set_sync_stream(2,preload("res://audio/porch_bass.ogg"))
	porch.set_sync_stream(3,preload("res://audio/porch_drops.ogg"))
	stream = porch
	finished.connect(func(): rest = 90.)

func silence():
	if playing:
		stop()
		rest = 90.

func unavailable(game) -> bool:
	return game.muted or not level or game.special or game.projection or game.band.playing or game.desk.fiddle or game.desk.page in ["mandolin","sounder","day_off"]

func school_edition() -> int:
	if stream.resource_path in preload("res://seed_reel.gd").TRACKS: return 2
	return SCHOOL.find(stream.resource_path)

func school(game, edition: int, compare := false):
	if unavailable(game): return
	var offset := 0.
	if compare and playing and stream.resource_path in SCHOOL:
		offset = get_playback_position()
		if offset>25.: offset = 0.
	begin(game,load(SCHOOL[edition]),offset)

func school_page(ui):
	ui.heading("The Schoolhouse Run")
	ui.copy("Ben blows across the mouth of a cider jug. The class picks out an answer on mandolin. They’ve agreed on one thing. When the school bell rings, everybody rests.")
	ui.copy("Switch cars to hear the same passage. Book both for Cottonwood to hear the duet on the ride.")
	var off := unavailable(ui.game)
	if off: ui.copy("Check Sound and Station music in Settings, or wait for the other players to finish.")
	for i in 3:
		ui.button(ui.sheet,SCHOOL_TITLES[i],school.bind(ui.game,i,true),ui.GREEN).disabled = off
	var views := HBoxContainer.new()
	ui.sheet.add_child(views)
	ui.button(views,"Visit the schoolhouse",ui.view.bind(ui.game.school_view),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(views,"Watch the players",ui.view.bind(ui.game.players_view)).disabled = off
	ui.button(ui.sheet,"Stop music",silence)
	if ui.s.seeds.dates.size()==4:
		ui.button(ui.sheet,"The Seed Tin Reel    /    %d of 3"%(3-ui.s.seeds.reel.dates.count(0)),ui.open.bind("reel"))
	ui.button(ui.sheet,"East line",ui.open.bind("east"),ui.INK)

func depart(game, shops: int, halt := false, shop := -1):
	if unavailable(game): return
	if halt:
		begin(game,JUNIPER)
		return
	var backing: AudioStream = WEST[2 if shops==5 else (1 if shops>=2 else 0)]
	if shop<0:
		begin(game,backing)
		return
	# Only the player whose shop is on the ticket joins the waltz.
	var waltz := AudioStreamSynchronized.new()
	waltz.stream_count = 2
	waltz.set_sync_stream(0,backing)
	waltz.set_sync_stream_volume(0,-1.)
	waltz.set_sync_stream(1,load("res://audio/door_%d.ogg"%shop))
	waltz.set_sync_stream_volume(1,-7.)
	begin(game,waltz)

func delivery(game):
	# Charter music follows the stamps earned on this particular train.
	# Keep playing the current track on a trip without a stamp or parcel.
	var mask := towns.departure(game.service)
	if mask:
		if not unavailable(game): begin(game,towns.score(mask))
		return
	var parcels = game.service.parcels
	if parcels.ledger.is_empty(): return
	var last: Array = parcels.ledger.back()
	if last[2]!=game.service.day-1: return
	begin(game,LOCAL[2 if parcels.total()==10 else last[3]-1])

func begin(game, tune: AudioStream, offset := 0.):
	if unavailable(game): return
	stream = tune
	volume_db = -19. if level==1 else -12.
	play(offset)

func song_page(ui):
	var game = ui.game
	ui.heading("Ten Letters")
	ui.copy("Edith slipped two sheets of music inside the back cover. Play either town’s melody or lay one page above the other to hear them together.")
	if game.muted or not level:
		ui.copy("Turn on Sound and Station music in Settings to hear the tunes.")
	elif game.band.playing:
		ui.copy("The band is still playing. Come back after the concert.")
	for i in 3:
		ui.button(ui.sheet,TITLES[i],begin.bind(game,LOCAL[i],2.),ui.RED).disabled = unavailable(game)
	ui.button(ui.sheet,"Stop music",silence)
	ui.button(ui.sheet,"Back to the letters",ui.open.bind("parcels"),ui.INK)

# Keep the same musical clock through booking, replanning and departure.
# Dispatch clears the manifest, so hold the departing mix until we return.
func prepare_train(done: int, delta: float, starting := false):
	for i in 3:
		var target := 1. if done & (1<<i) else 0.
		if not starting and levels[i]==target: continue
		levels[i] = move_toward(levels[i],target,delta*1.5)
		porch.set_sync_stream_volume(i+1,GAINS[i]+linear_to_db(levels[i]) if levels[i]>0. else -100.)

func advance(game, delta: float):
	if unavailable(game):
		silence()
		return
	if playing:
		if stream==porch: prepare_train(7 if game.moving else game.service.done,delta)
		return
	if game.moving or game.desk.page not in ["cover","","options"]: return
	rest = maxf(0.,rest-delta)
	if not rest:
		if game.sunset and game.desk.page!="cover":
			light.mix(game.service.level)
			begin(game,light)
		else:
			prepare_train(game.service.done,1.,true)
			begin(game,porch)

func cycle(game):
	level = (level+1)%LEVELS.size()
	if not level: silence()
	else:
		rest = 0.
		volume_db = -19. if level==1 else -12.
		if game.persist: advance(game,0.)
	game.save_options()
