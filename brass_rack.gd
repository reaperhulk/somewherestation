extends "res://model.gd"

const CENTER := Vector3(-26.91,1.51,3.88)
const RANGE := 28.
const TONES = [preload("res://audio/dock_0.wav"),preload("res://audio/dock_1.wav"),preload("res://audio/dock_2.wav")]
# These are the twelve recorded blows in tests/brass_music.py.
const STRIKES := [1,2,3,7,8,9,19,20,21,31,32,33]
var accompaniment: AudioStreamPlayer
var score: AudioStream
var latency := 0.
var order := []
var strokes := []
var pivots := {}
var voices := {}
var resting := []
var elapsed := -1.
var beat := .54
var cursor := 0
var swinging := 0

# Distance down the hanging assembly and outer radius, in metres.
# Split normals at each change of slope and close the tip with a fan.
const PROFILE := [
	[0.,.011],[.119,.011],[.147,.069],
	[.175,.069],[.184,.061],[1.115,.061],[1.124,.069],
	[1.157,.057],[1.157,.013],[1.232,.013],[1.257,.039],[1.288,.031],[1.304,0.]
]

func part_mesh(shape: int) -> Mesh:
	if shape!=1: return super.part_mesh(shape)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 12
	for j in PROFILE.size()-1:
		var height: float = PROFILE[j+1][0]-PROFILE[j][0]
		var taper: float = PROFILE[j+1][1]-PROFILE[j][1]
		var offset := j*(SIDES+1)*2
		for k in SIDES+1:
			var phase := float(k)/SIDES
			var axis := Vector3(sin(TAU*phase),0.,cos(TAU*phase))
			var normal := (axis*height+Vector3.UP*taper).normalized()
			for h in [j,j+1]:
				var y: float = PROFILE[h][0]
				surface.set_normal(normal)
				surface.set_uv(Vector2(phase,y))
				surface.add_vertex(axis*float(PROFILE[h][1])+Vector3.DOWN*y)
			if k<SIDES:
				var i := offset+2*k
				for n in [i,i+2,i+1]: surface.add_index(n)
				if PROFILE[j+1][1]>0.:
					for n in [i+1,i+2,i+3]: surface.add_index(n)
	var finish_pipe := ShaderMaterial.new()
	finish_pipe.shader = preload("res://pipe_finish.gdshader")
	finish_pipe.set_shader_parameter("patina",noise_texture())
	surface.set_material(finish_pipe)
	return surface.commit()

func build(sequence: Array):
	order = sequence
	position = CENTER
	for side in [-1,1]:
		var p := Vector3(.527*side,0,0)
		part(p+Vector3.DOWN*.235,Vector3(.093,1.87,.11),GREEN)
		part(p+Vector3.DOWN*1.07,Vector3(.17,.2,.25),IRON)
		part(p+Vector3.UP*.72,Vector3(.138,.09,.15),BRASS)
		part(p+Vector3(.0,.58,-.075),Vector3(.045,.045,.04),BRASS,Vector3(0,0,PI/4))
		for y in [.45,-.97]:
			part(p+Vector3.UP*y,Vector3(.119,.042,.137),BRASS)
		part(p+Vector3(0,-.27,-.06),Vector3(.014,1.37,.012),"b99250")
	part(Vector3.UP*.58,Vector3(1.26,.14,.135),"983e25")
	part(Vector3.UP*.654,Vector3(1.3,.032,.165),"ecc587")
	# Brass studs and a painted lozenge above each hanging point.
	for h in [.525,.633]:
		part(Vector3(0,h,-.075),Vector3(1.23,.014,.015),"eabc73")
	for k in range(-1,2):
		var center := Vector3(k*.31,.58,-.072)
		part(center,Vector3(.086,.086,.012),"f2c374",Vector3(0,0,PI/4))
		part(center+Vector3.FORWARD*.008,Vector3(.051,.051,.014),"20665d",Vector3(0,0,PI/4))
		for side in [-1,1]:
			part(center+Vector3(.096*side,0,0),Vector3(.058,.012,.012),BRASS)
	for i in sequence:
		var pivot := Vector3((1-i)*.31,.513,0)
		var scale_y: float = [1.18,.94,.78][i]
		pivots[i] = groups[1].size()
		part(pivot,Vector3(1.,scale_y,1.),BRASS,Vector3.ZERO,1)
		var voice := AudioStreamPlayer.new()
		voice.stream = TONES[i]
		add_child(voice)
		voices[i] = voice
	for piece in groups[1]: resting.append(piece[0])
	finish(true)
	for node in get_children():
		if node is MultiMeshInstance3D: node.visibility_range_end = RANGE

func silence():
	for player in voices.values(): player.stop()

func tilt(i: int, angle: float):
	var slot: int = pivots[i]
	var pose: Transform3D = resting[slot]
	if angle!=0.: pose.basis = Basis(Vector3.BACK,angle)*pose.basis
	batches[1].set_instance_transform(slot,pose)

func perform(game):
	if order.size()!=3 or game.porch_music.unavailable(game): return
	stop()
	accompaniment = game.porch_music
	score = game.service.bluff_street.pipes.recording()
	latency = AudioServer.get_output_latency()
	strokes = order+[order[1],order[2],order[0],order[2],order[1],order[0]]+order
	cursor = 0
	elapsed = 0.
	beat = .52
	accompaniment.begin(game,score)

func onset(index: int) -> float:
	return (STRIKES[index] if score else index)*beat

func stop():
	if accompaniment and accompaniment.stream==score: accompaniment.silence()
	accompaniment = null
	score = null
	silence()
	for i in order:
		if swinging&(1<<i): tilt(i,0.)
	swinging = 0
	elapsed = -1.

func ring(recital: bool):
	stop()
	strokes = order.duplicate()
	if recital and order.size()==3:
		strokes.append_array([order[1],order[2],order[0]])
	cursor = 0
	elapsed = 0.
	beat = .49 if recital else .59

func advance(game, delta: float):
	if elapsed<0.: return
	if score:
		if not accompaniment.playing or accompaniment.stream!=score:
			stop()
			return
		elapsed = maxf(elapsed,accompaniment.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)
	else:
		elapsed += delta
	while cursor<strokes.size() and elapsed>=onset(cursor):
		if not score and elapsed-onset(cursor)<.25 and not game.muted and (game.persist or game.record_train):
			var player: AudioStreamPlayer = voices[strokes[cursor]]
			player.volume_db = -17. if game.moving else -11.
			player.play()
		cursor += 1
	# Keep sound and the strike clock live beyond the mesh range. A
	# two-unit margin covers both batches' bounds and the camera offset.
	var near: bool = game.camera.position.distance_squared_to(global_position)<(RANGE+2.)*(RANGE+2.)
	var active := 0
	for i in order:
		var angle := 0.
		if near:
			for j in cursor:
				if strokes[j]!=i: continue
				var age := elapsed-onset(j)
				if age<1.5:
					active |= 1<<i
					angle += .136*sin(12.*age)*exp(-3.3*age)
		# Write the rest transform exactly once after the last swing.
		if (active|swinging)&(1<<i): tilt(i,angle)
	swinging = active
	if not score and elapsed>=(strokes.size()-1)*beat+1.5: elapsed = -1.
