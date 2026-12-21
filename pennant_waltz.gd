extends RefCounted

const BAR := 1.5
const VOICES := ["Hammered strings","Flute","Cornet"]
var order := []
var tune := AudioStreamWAV.new()
var active := -1
var town := -1
var caption := ""
var latency := AudioServer.get_output_latency()

func _init(flags, solo := -1):
	var groups := []
	var parts := []
	for group in 6:
		var row := []
		for index in range(group*3,group*3+3):
			if flags.dates[index]: row.append(index)
		row.sort_custom(func(a,b): return flags.dates[a]<flags.dates[b])
		parts.append(row)
		if row: groups.append(group)
	groups.sort_custom(func(a,b): return flags.dates[parts[a][0]]<flags.dates[parts[b][0]])
	for group in groups: order.append_array(parts[group])
	if solo>=0: order = [solo]
	order.append_array([18,19])
	var source: AudioStreamWAV = load("res://audio/pennants.wav")
	assert(source.stereo and source.format==AudioStreamWAV.FORMAT_16_BITS)
	var stride := int(source.mix_rate*BAR)*4
	var data := source.data
	assert(data.size()==20*stride)
	var pcm := PackedByteArray()
	for index in order: pcm.append_array(data.slice(index*stride,(index+1)*stride))
	tune.format = source.format
	tune.stereo = true
	tune.mix_rate = source.mix_rate
	tune.data = pcm

func stop(game):
	var player = game.porch_music
	if player.stream==tune:
		player.silence()
		player.stream = player.porch
	game.waltz = null
	if game.street and game.street.bunting:
		game.street.bunting.material_override.set_shader_parameter("solo",Vector2.ZERO)
	game.desk.guide.queue_redraw()

func sync(game):
	var player = game.porch_music
	if not player.playing or player.stream!=tune or game.moving or game.desk.page!="" or game.desk.guide.flag_town()!=town:
		stop(game)
		return
	show_bar(game,maxf(0.,player.get_playback_position()+AudioServer.get_time_since_last_mix()-latency))

func show_bar(game, seconds: float):
	var index: int = order[mini(int(seconds/BAR),order.size()-1)]
	var guide = game.desk.guide
	if index!=active:
		active = index
		if index<18:
			town = index/6
			if guide.flag_town()!=town: game.pennant_view(town)
			guide.select(index)
			caption = game.service.fair.GUESTS[town][index/3%2]+"    •    "+VOICES[index%3]
		else:
			caption = "Until the Stars Come Out    •    All together"
		guide.queue_redraw()
	var phase := fposmod(seconds,BAR)
	var glow := .4+.6*(1.-smoothstep(.035,.41,fposmod(phase,.5)))
	glow *= smoothstep(0.,.045,phase)*(1.-smoothstep(1.28,1.5,phase))
	game.street.bunting.material_override.set_shader_parameter("solo",Vector2(index,glow))
