extends Node3D

const LEVELS := ["Off","Quiet","Full"]
var level := 1
var wind := AudioStreamPlayer.new()
var creek := AudioStreamPlayer3D.new()
var birds := AudioStreamPlayer3D.new()
var crickets := AudioStreamPlayer3D.new()
const Fountain = preload("res://fountain.gd")
var fountain := AudioStreamPlayer3D.new()
var fountain_near := false
var enabled := false

func _init():
	wind.stream = preload("res://audio/breeze.ogg")
	creek.stream = preload("res://audio/creek.ogg")
	birds.stream = preload("res://audio/birdsong.ogg")
	crickets.stream = preload("res://audio/crickets.ogg")
	fountain.stream = preload("res://audio/fountain.ogg")
	fountain.position = Fountain.CENTER+Vector3.UP*Fountain.POOL
	fountain.unit_size = 4
	fountain.max_distance = 12
	add_child(wind)
	for source in [creek,birds,crickets,fountain]:
		add_child(source)
		# Keep headroom when the listener comes right up to the bank.
		source.max_db = -15
		source.panning_strength = 0.74
	creek.position = Vector3(-11.36,0.27,2.37)
	creek.unit_size = 8
	birds.position = Vector3(4.5,3.7,4.5)
	crickets.position = Vector3(-6.8,0.3,5.9)

func mix_at(evening: float, audible: bool):
	enabled = audible and level!=0
	var trim := -7.0 if level==1 else 0.0
	layer(wind,-21+trim,1)
	layer(creek,-16+trim,1)
	layer(birds,-17+trim,1-evening)
	layer(crickets,-22+trim,evening)
	mix_fountain()

func spring_at(stage: int, eye: Vector3):
	var nearby := stage>=2 and eye.distance_squared_to(fountain.position)<fountain.max_distance**2
	if nearby!=fountain_near:
		fountain_near = nearby
		mix_fountain()

func mix_fountain():
	layer(fountain,-23 if level==1 else -16,float(fountain_near))

func layer(source, gain: float, weight: float):
	if not enabled or weight<=0:
		if source.playing:
			source.stop()
		return
	source.volume_db = gain+linear_to_db(weight)
	if not source.playing:
		source.play()
