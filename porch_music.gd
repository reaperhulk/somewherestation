extends AudioStreamPlayer

const LEVELS := ["Off","Quiet","Full"]
const PORCH = preload("res://audio/porch.ogg")
const JUNIPER = preload("res://audio/juniper.ogg")
const LIMITED = preload("res://audio/limited.ogg")
const EAST = preload("res://audio/schoolhouse.ogg")
const BEND = preload("res://audio/fountain_steps.ogg")
const WEST = [preload("res://audio/bluff_0.ogg"),preload("res://audio/bluff_1.ogg"),preload("res://audio/bluff_2.ogg")]
const LOCAL = [preload("res://audio/cottonwood.ogg"),preload("res://audio/silver_bend.ogg"),preload("res://audio/ten_letters.ogg")]
const TITLES := ["Cottonwood    /    Flute","Silver Bend    /    Hammered strings","Ten Letters    /    Duet"]
var towns := preload("res://town_tunes.gd").new()
var light := preload("res://last_light.gd").new()
var level := 1
var rest := 0.

func _ready():
	stream = PORCH
	finished.connect(func(): rest = 90.)

func silence():
	if playing:
		stop()
		rest = 90.

func unavailable(game) -> bool:
	return game.muted or not level or game.special or game.projection or game.band.playing or game.desk.fiddle or game.desk.page in ["mandolin","sounder","day_off"]

func depart(game, shops: int, halt := false):
	begin(game,JUNIPER if halt else WEST[2 if shops==5 else (1 if shops>=2 else 0)])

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

func advance(game, delta: float):
	if unavailable(game):
		silence()
		return
	if playing: return
	if game.moving or game.desk.page not in ["cover","","options"]: return
	rest = maxf(0.,rest-delta)
	if not rest:
		if game.sunset and game.desk.page!="cover":
			light.mix(game.service.level)
			begin(game,light)
		else:
			begin(game,PORCH)

func cycle(game):
	level = (level+1)%LEVELS.size()
	if not level: silence()
	else:
		rest = 0.
		volume_db = -19. if level==1 else -12.
		if game.persist: advance(game,0.)
	game.save_options()
