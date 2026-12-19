extends AudioStreamPlayer3D

# The iron stays fixed to the boiler. Only the mouth and the pendulum
# move about the cross pin. Strike once at each reversal of the mouth.
const PIN := Vector3(-0.81,1.839,0)
const HALF_PERIOD := 0.48
const SWING := 0.44
const LAG := 0.11
var casting: MeshInstance3D
var strokes := 0
var elapsed := 0.
var hits := 0

func fit(engine):
	casting = engine.metalwork
	engine.add_child(self)
	position = PIN
	stream = preload("res://audio/engine_bell.wav")
	unit_size = 11
	max_db = -12
	volume_db = -16
	panning_strength = 0.84
	max_polyphony = 4

func pull(departure := false):
	if strokes:
		# Extend a greeting already in motion without snapping upright.
		if departure: strokes = maxi(strokes,hits+4)
		return
	strokes = 4 if departure else 2
	elapsed = 0.
	hits = 0

func advance(delta: float, audible: bool):
	if not strokes: return
	elapsed += delta
	var phase := elapsed/HALF_PERIOD
	var reached := mini(strokes,floori(phase+0.5))
	if reached>hits:
		hits = reached
		# Skip stale impacts after a seek, and consume muted ones in time.
		if audible and phase-hits+0.5<0.45: play()
	var motion := 0.
	if phase>=strokes+1:
		strokes = 0
	else:
		var envelope := smoothstep(0.,0.5,phase)*(1.-smoothstep(strokes-0.5,strokes+1.,phase))
		motion = sin(PI*phase)*envelope
	casting.set_instance_shader_parameter("bell_pose",Vector4(cos(SWING*motion),sin(SWING*motion),cos(LAG*motion),-sin(LAG*motion)))

func stow():
	stop()
	if strokes:
		strokes = 0
		casting.set_instance_shader_parameter("bell_pose",Vector4(1.,0.,1.,0.))
