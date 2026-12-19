extends AudioStreamPlayer3D

const INTERVAL := 0.6
var remaining := 0
var delay := 0.0

func _init():
	stream = preload("res://audio/clock.wav")
	max_polyphony = 3
	unit_size = 3.0
	max_distance = 21
	panning_strength = 0.78

func silence():
	stop()
	remaining = 0

func strike(count: int, level: int, half := false):
	silence()
	if not level:
		return
	pitch_scale = 1.5 if half else 1.0
	var trim := (-7 if level==1 else 0) - (3 if half else 0)
	volume_db = -12+trim
	max_db = -9+trim
	remaining = count-1
	delay = INTERVAL
	play()

func advance(delta: float):
	delay -= delta
	if delay<=0:
		# Never compress missed strokes into a burst after a stall.
		delay = maxf(INTERVAL+delay,INTERVAL*0.8)
		remaining -= 1
		play()
