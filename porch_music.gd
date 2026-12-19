extends AudioStreamPlayer

const LEVELS := ["Off","Quiet","Full"]
var level := 1
var rest := 0.

func _ready():
	stream = preload("res://audio/porch.ogg")
	finished.connect(func(): rest = 90.)

func silence():
	if playing:
		stop()
		rest = 90.

func advance(game, delta: float):
	if game.muted or not level or game.special or game.projection or game.band.playing or game.desk.fiddle or game.desk.page in ["mandolin","sounder","day_off"]:
		silence()
		return
	if playing: return
	if game.moving or game.desk.page not in ["cover","","options"]: return
	rest = maxf(0.,rest-delta)
	if not rest:
		volume_db = -19. if level==1 else -12.
		play()

func cycle(game):
	level = (level+1)%LEVELS.size()
	if not level: silence()
	else:
		rest = 0.
		volume_db = -19. if level==1 else -12.
		if game.persist: advance(game,0.)
	game.save_options()
