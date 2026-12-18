extends Node3D

const RADIUS := 0.42
const DRIVERS := [0.1,0.99]
const SPOKES := 6
const PARTS := 2*(2*SPOKES+3)
var gear := MultiMesh.new()
var exhaust := AudioStreamPlayer3D.new()
var smoke := CPUParticles3D.new()
var last_beat := 0
var phase := 0.0

func _ready():
	var steel := StandardMaterial3D.new()
	steel.vertex_color_use_as_albedo = true
	steel.vertex_color_is_srgb = true
	steel.metallic = 0.47
	steel.roughness = 0.35
	gear.transform_format = MultiMesh.TRANSFORM_3D
	gear.use_colors = true
	gear.mesh = BoxMesh.new()
	gear.mesh.material = steel
	gear.instance_count = PARTS
	var running_gear := MultiMeshInstance3D.new()
	running_gear.multimesh = gear
	running_gear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(running_gear)
	for i in PARTS:
		gear.set_instance_color(i,Color("c64726" if i%(PARTS/2)<2*SPOKES else "eab971"))
	pose()
	steam()
	exhaust.stream = preload("res://audio/exhaust.wav")
	exhaust.max_polyphony = 4
	exhaust.unit_size = 12
	exhaust.volume_db = -7
	add_child(exhaust)

func steam():
	var cloud := GradientTexture2D.new()
	cloud.width = 48
	cloud.height = 48
	cloud.fill = GradientTexture2D.FILL_RADIAL
	cloud.fill_from = Vector2(0.5,0.5)
	cloud.fill_to = Vector2(0.96,0.5)
	cloud.gradient = Gradient.new()
	cloud.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var vapor := StandardMaterial3D.new()
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vapor.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	vapor.billboard_keep_scale = true
	vapor.vertex_color_use_as_albedo = true
	vapor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vapor.albedo_texture = cloud
	var sprite := QuadMesh.new()
	sprite.material = vapor
	smoke.mesh = sprite
	smoke.position = Vector3(-1.18,2.16,0)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.amount = 32
	smoke.lifetime = 1.9
	smoke.direction = Vector3.UP
	smoke.spread = 12
	smoke.gravity = Vector3(0.8,0.16,-0.13)
	smoke.initial_velocity_min = 0.89
	smoke.initial_velocity_max = 1.45
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0,0.22))
	smoke.scale_amount_curve.add_point(Vector2(1,1))
	smoke.scale_amount_max = 1.6
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(0.53,0.48,0.43,0.62),Color(0.95,0.92,0.86,0)])
	add_child(smoke)

func pose():
	var index := 0
	for side in [-1,1]:
		# The cranks on opposite sides are offset by a quarter turn.
		var angle := phase+PI/2 if side>0 else phase
		for x in DRIVERS:
			for spoke in SPOKES:
				var spin := Basis(Vector3.BACK,angle+PI*spoke/SPOKES)
				gear.set_instance_transform(index,Transform3D(spin.scaled_local(Vector3(0.70,0.042,0.028)),Vector3(x,0.60,side*0.56)))
				index += 1
		var crank := Vector3(0.244*cos(angle),0.244*sin(angle),0)
		for x in DRIVERS:
			gear.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(0.12,0.12,0.15)),crank+Vector3(x,0.60,side*0.60)))
			index += 1
		gear.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(0.93,0.073,0.055)),crank+Vector3(0.545,0.60,side*0.68)))
		index += 1

func advance(metres: float, audible: bool):
	if metres<=0:
		return
	phase += metres/RADIUS
	var beat := floori(phase/(PI/2))
	if beat!=last_beat and audible:
		exhaust.pitch_scale = [0.92,1.02,0.95,1.08][beat%4]
		exhaust.play()
	last_beat = beat
	pose()
