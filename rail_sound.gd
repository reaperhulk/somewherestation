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

func build(path: Curve3D, track, parked: float, offsets: Array, branch = null, east = null):
	length = path.get_baked_length()
	if branch:
		length += branch.extra+(east.extra if east else 0.)
		section(branch.section,branch.track,parked,offsets,branch.departure)
	if east:
		section(east.section,east.track,parked,offsets,east.departure+branch.extra)
	section(path,track,parked,offsets,0.,branch,east)

func section(path: Curve3D, track, parked: float, offsets: Array, start: float, branch = null, east = null, spur = null):
	var stock := preload("res://model.gd")
	var ties: PackedByteArray = track.trestles
	for i in range(0,ties.size(),track.JOINT_INTERVAL):
		var joint := path.get_baked_length()*(i+0.5)/ties.size()
		var point := path.sample_baked(joint)+Vector3.UP*0.18
		# The shared rails retain their original joints. Skip the local
		# curve between turnouts and shift downstream mileage only.
		if east and joint>=east.departure:
			if joint<east.departure+east.section.get_baked_length()-east.extra: continue
			joint += east.extra
		if branch and joint>=branch.departure:
			if joint<branch.departure+branch.section.get_baked_length()-branch.extra: continue
			joint += branch.extra
		joint += start
		if spur and joint>=spur.departure:
			if joint<spur.departure+spur.section.get_baked_length()-spur.extension: continue
			joint += spur.extension
		for car in offsets.size():
			var wheels: Array = stock.TENDER_AXLES if car==1 else stock.AXLES if car==0 else stock.CAR_AXLES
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
	contact(positions[i],WOOD if timber[i] else IRON,pitches[i],-12 if timber[i] else -16)

# Reuse the idle axle voices for the platform while the train is parked.
func contact(point: Vector3, sample: AudioStream, pitch: float, db: float):
	if next==voices.size():
		var source := AudioStreamPlayer3D.new()
		source.unit_size = 8
		source.max_db = -9
		source.panning_strength = 0.82
		add_child(source)
		voices.append(source)
	var voice := voices[next]
	next = (next+1)%VOICES
	voice.position = point
	voice.stream = sample
	voice.pitch_scale = pitch
	voice.volume_db = db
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
	if valve: valve.stop()
	if wall: wall.stop()
	for voice in voices:
		voice.stop()

# The valve moves with the engine. The return stays on the sandstone
# wall where the sound was sent, even if the train rounds the bend.
var valve: AudioStreamPlayer3D
var wall: AudioStreamPlayer3D

func fit_whistle(engine: Node3D):
	valve = AudioStreamPlayer3D.new()
	wall = AudioStreamPlayer3D.new()
	engine.add_child(valve)
	valve.position = preload("res://metalwork.gd").WHISTLE
	valve.unit_size = 12
	valve.volume_db = -12
	valve.max_db = -11
	valve.panning_strength = 0.82
	add_child(wall)
	wall.unit_size = 24
	wall.volume_db = -23
	wall.max_db = -21
	wall.panning_strength = 0.92

func whistle(short_call: bool):
	# A departure takes priority over a greeting. Ignore extra pulls
	# during a call and reuse the two voices across the entire trip.
	if short_call and valve.playing: return
	valve.stream = preload("res://audio/greeting.wav") if short_call else preload("res://audio/whistle.wav")
	wall.stream = preload("res://audio/greeting_echo.wav") if short_call else preload("res://audio/whistle_echo.wav")
	var origin := valve.global_position
	wall.global_position = Vector3(-12.0 if origin.x<0 else 12.0,4.1,-8.4)
	valve.play()
	wall.play()
