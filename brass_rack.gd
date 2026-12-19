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

func build(sequence: Array):
	order = sequence
	position = CENTER
	for side in [-1,1]:
		var p := Vector3(.527*side,0,0)
		part(p+Vector3.DOWN*.235,Vector3(.093,1.87,.11),GREEN)
		part(p+Vector3.DOWN*1.07,Vector3(.17,.2,.25),IRON)
		part(p+Vector3.UP*.72,Vector3(.138,.09,.15),BRASS)
		part(p+Vector3(.0,.58,-.075),Vector3(.045,.045,.04),BRASS,Vector3(PI/2,0,0),1)
	part(Vector3.UP*.58,Vector3(1.26,.14,.135),"983e25")
	part(Vector3.UP*.654,Vector3(1.3,.032,.165),"ecc587")
	# Brass studs and a painted lozenge above each hanging point.
	for k in range(-1,2):
		var center := Vector3(k*.31,.58,-.072)
		part(center,Vector3(.086,.086,.012),"f2c374",Vector3(0,0,PI/4))
		part(center+Vector3.FORWARD*.008,Vector3(.051,.051,.014),"20665d",Vector3(0,0,PI/4))
		for side in [-1,1]:
			part(center+Vector3(.096*side,0,0),Vector3(.058,.012,.012),BRASS)
	for i in sequence:
		var pivot := Vector3((1-i)*.31,.513,0)
		var length: float = [1.18,.94,.78][i]
		var index: int = groups[1].size()
		part(pivot+Vector3.DOWN*.074,Vector3(.023,.15,.023),IRON,Vector3.ZERO,1)
		part(pivot+Vector3.DOWN*(.14+length*.5),Vector3(.123,length,.123),BRASS,Vector3.ZERO,1)
		for h in [.18,.14+length-.05]:
			part(pivot+Vector3.DOWN*h,Vector3(.137,.038,.137),"99521e",Vector3.ZERO,1)
		part(pivot+Vector3.DOWN*(.14+length),Vector3(.094,.009,.094),IRON,Vector3.ZERO,1)
		part(pivot+Vector3.DOWN*(.18+length),Vector3(.028,.08,.028),IRON,Vector3.ZERO,1)
		part(pivot+Vector3.DOWN*(.23+length),Vector3(.076,.068,.076),"ab301e",Vector3.ZERO,1)
		pivots[i] = [pivot,index,groups[1].size()]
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
	var pivot: Vector3 = pivots[i][0]
	var rot := Basis(Vector3.BACK,angle)
	var swing := Transform3D(rot,pivot-rot*pivot)
	for j in range(pivots[i][1],pivots[i][2]):
		batches[1].set_instance_transform(j,swing*resting[j])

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
