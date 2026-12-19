extends Node3D

# Each event is a distance around the loop, measured from the parked engine.
# Precompute once. A seek or mute never creates a backlog of missed strikes.
const IRON := preload("res://audio/joint.wav")
const WOOD := preload("res://audio/trestle.wav")
const VOICES := 8
var voices: Array[AudioStreamPlayer3D] = []
var next := 0
var distances := PackedFloat64Array()
var positions := PackedVector3Array()
var timber := PackedByteArray()
var pitches := PackedFloat32Array()
var length := 0.

func build(path: Curve3D, track, parked: float, offsets: Array):
	length = path.get_baked_length()
	var stock := preload("res://model.gd")
	var ties: PackedByteArray = track.trestles
	for i in range(0,ties.size(),track.JOINT_INTERVAL):
		var joint := length*(i+0.5)/ties.size()
		var point := path.sample_baked(joint)+Vector3.UP*0.18
		for car in offsets.size():
			var wheels: Array = stock.TENDER_AXLES if car==1 else stock.AXLES
			for axle in wheels.size():
				# Timber carries every axle. On gravel, bring out just
				# the leading and trailing wheels of the coach and van.
				if not ties[i] and (car<2 or axle in [1,2]): continue
				var at := fposmod(joint-parked+offsets[car]+wheels[axle],length)
				var j := distances.bsearch(at)
				distances.insert(j,at)
				positions.insert(j,point)
				timber.insert(j,ties[i])
				pitches.insert(j,0.89+0.047*car+0.028*axle+0.021*(i/track.JOINT_INTERVAL%3))

func strike(i: int):
	if next==voices.size():
		var source := AudioStreamPlayer3D.new()
		source.unit_size = 8
		source.max_db = -9
		source.panning_strength = 0.82
		add_child(source)
		voices.append(source)
	var voice := voices[next]
	next = (next+1)%VOICES
	voice.position = positions[i]
	voice.stream = WOOD if timber[i] else IRON
	voice.pitch_scale = pitches[i]
	voice.volume_db = -12 if timber[i] else -16
	voice.play()

func advance(previous: float, current: float):
	if previous>current:
		advance(previous,length)
		previous = 0.
	var i := distances.bsearch(previous,false)
	while i<distances.size() and distances[i]<=current:
		strike(i)
		i += 1

func silence():
	for voice in voices:
		voice.stop()
