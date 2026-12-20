extends RefCounted

const LENGTH := 4.
const CODA := 6
const VOICES := ["Hammered strings","Flute","Cornet"]
var order := []
var captions := []
var tune := AudioStreamWAV.new()
var active := -1

func _init(days):
	for job in CODA:
		if days.dates[job]: order.append(job)
	order.sort_custom(func(a,b): return days.dates[a]<days.dates[b])
	order.append(CODA)
	var recording: AudioStreamWAV = load("res://audio/west_wall.wav")
	assert(recording.stereo and recording.mix_rate==24000 and recording.format==AudioStreamWAV.FORMAT_16_BITS)
	var master := recording.data
	var stride := int(recording.mix_rate*LENGTH)*4
	assert(master.size()==stride*(CODA*2+1))
	var mix := PackedByteArray()
	for job in order:
		var section: int = CODA*2
		if job==CODA:
			captions.append("All three together")
		else:
			var town: int = job%3
			var choice: int = days.choice(town)
			section = job*2+choice
			var guest: int = days.guests[town]
			var voice: int = guest if job<3 else 3-town-guest
			var title: String = days.EVENTS[town] if job<3 else days.GIFTS[town][choice]
			captions.append(title+"    •    "+VOICES[voice])
		mix.append_array(master.slice(section*stride,(section+1)*stride))
	tune.format = recording.format
	tune.mix_rate = recording.mix_rate
	tune.stereo = true
	tune.data = mix

func light(seconds: float) -> Vector2:
	if seconds<0 or seconds>=LENGTH*order.size():
		active = -1
		return Vector2.ZERO
	active = int(seconds/LENGTH)
	var phase := fposmod(seconds,LENGTH)
	var beat := 1.-smoothstep(.04,.45,fposmod(phase,.5))
	return Vector2(order[active],(.56+.44*beat)*smoothstep(0.,.06,phase)*(1.-smoothstep(3.67,4.,phase)))

func stop(game):
	var player = game.porch_music
	if player.stream==tune:
		player.silence()
		player.stream = player.porch
	game.polka = null
	if game.street and game.street.posters:
		game.street.posters.material_override.set_shader_parameter("phrase",Vector2.ZERO)
	game.desk.update()

func sync(game):
	var player = game.porch_music
	if not player.playing or player.stream!=tune or game.moving or game.desk.page!="" or not game.desk.guide.at_posters():
		stop(game)
		return
	var last := active
	game.street.posters.material_override.set_shader_parameter("phrase",light(player.get_playback_position()))
	if last!=active: game.desk.update()
