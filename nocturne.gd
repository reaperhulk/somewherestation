extends RefCounted

const CODA := 6
const LENGTH := 3.
var order := []
var tune := AudioStreamWAV.new()
var active := -1

func _init(letters):
	for i in CODA:
		if letters.dates[i].size()==3: order.append(i)
	order.sort_custom(func(a,b): return letters.dates[a][2]<letters.dates[b][2])
	order.append(CODA)
	var master: AudioStreamWAV = load("res://audio/nocturne.wav")
	assert(master.format==AudioStreamWAV.FORMAT_16_BITS and master.stereo and master.mix_rate==24000)
	var data := master.data
	var stride := data.size()/(CODA+1)
	var pcm := PackedByteArray()
	for i in order: pcm.append_array(data.slice(i*stride,(i+1)*stride))
	tune.mix_rate = master.mix_rate
	tune.format = master.format
	tune.stereo = master.stereo
	tune.data = pcm

func light(seconds: float) -> Vector2:
	if seconds<0. or seconds>=order.size()*LENGTH:
		active = -1
		return Vector2.ZERO
	active = order[int(seconds/LENGTH)]
	var phase := fposmod(seconds,LENGTH)
	var pulse := 1.-smoothstep(.04,.62,fposmod(phase,.75))
	var gain := .61+.39*pulse if active!=CODA else .8
	return Vector2(active,gain*smoothstep(0.,.05,phase)*(1.-smoothstep(2.68,3.,phase)))

func sync(game):
	var player = game.porch_music
	if not player.playing or player.stream!=tune or game.moving or game.desk.page!="" or game.focus!=game.desk.guide.seal_center(9):
		if player.stream==tune: player.silence()
		game.nocturne = null
		game.scenery.glass.set_shader_parameter("nocturne",Vector2.ZERO)
		game.desk.update()
		return
	var previous := active
	game.scenery.glass.set_shader_parameter("nocturne",light(player.get_playback_position()))
	if previous!=active: game.desk.update()
