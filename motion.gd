extends Node3D

const RADIUS := 0.42
const DRIVERS := [0.1,0.99]
const PER_SIDE := 6
const PARTS := 2*PER_SIDE
const ROD := 1.43
const THROW := 0.244
# Outboard of the leading wheel tires. Both covers and the sliding rod
# share this axis, with the stuffing box at the rear of the cylinder.
const BORE := preload("res://metalwork.gd").BORE
const BARREL := preload("res://metalwork.gd").BARREL
const SHAFT := 0.59
const GUIDE := Vector3(-.496,.683,.611)
const GUIDE_SIZE := Vector3(.574,.035,.058)
var simple := BoxMesh.new()
var machined := CylinderMesh.new()
var drivers := preload("res://driver.gd").new()
var gear := MultiMesh.new()
var exhaust: Array[AudioStreamPlayer3D] = []
var smoke := preload("res://plume.gd").new()
var last_beat := 0
var phase := 0.0

func _ready():
	add_child(drivers)
	var steel := ShaderMaterial.new()
	steel.shader = preload("res://linkage.gdshader")
	gear.transform_format = MultiMesh.TRANSFORM_3D
	simple.material = steel
	# Both meshes keep the same twelve transforms. The shader lays the
	# cylinder along each shaft and flattens the sides of the two bars.
	machined.height = 1.
	machined.radial_segments = 12
	machined.rings = 0
	var turned: ShaderMaterial = steel.duplicate()
	turned.set_shader_parameter("round_stock",true)
	turned.set_shader_parameter("rolled",preload("res://art/rolled_steel.png"))
	machined.material = turned
	gear.mesh = simple
	gear.instance_count = PARTS
	var running_gear := MultiMeshInstance3D.new()
	running_gear.multimesh = gear
	running_gear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(running_gear)
	pose()
	add_child(smoke)
	for clip in [preload("res://audio/exhaust.wav"),preload("res://audio/exhaust1.wav"),
			preload("res://audio/exhaust2.wav"),preload("res://audio/exhaust3.wav")]:
		var source := AudioStreamPlayer3D.new()
		source.stream = clip
		source.unit_size = 12
		source.volume_db = -9
		source.max_db = -6
		add_child(source)
		exhaust.append(source)

func fit_gear(depth: float, pixels: float):
	# At twelve pixels the pin's corner is less than 2.5 pixels wide.
	var detailed := gear.mesh==machined
	if depth*(10. if detailed else 13.)<pixels*.117:
		if not detailed: gear.mesh = machined
	elif detailed: gear.mesh = simple

func pose():
	var index := 0
	var wheel := 0
	for side in [-1,1]:
		# The cranks on opposite sides are offset by a quarter turn.
		var angle := phase+PI/2 if side>0 else phase
		var spin := Basis(Vector3.BACK,angle)
		if side<0:
			spin *= Basis(Vector3.RIGHT,PI)
		for x in DRIVERS:
			drivers.multimesh.set_instance_transform(wheel,Transform3D(spin,Vector3(x,0.60,side*0.465)))
			wheel += 1
		var crank := Vector3(THROW*cos(angle),THROW*sin(angle),0)
		# The front pin stops just beyond the coupling rod. The main rod
		# slides past it on the way to the longer rear pin.
		for axle in DRIVERS.size():
			var end := 0.643 if axle==0 else 0.694
			var pin_size := Vector3(0.117,0.117,end-0.506)
			var center := Vector3(DRIVERS[axle],0.60,side*(end+0.506)*0.5)
			gear.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(pin_size),crank+center))
			index += 1
		gear.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(0.93,0.073,0.049)),crank+Vector3(0.545,0.60,side*0.615)))
		index += 1
		# A fixed-length main rod drives the rear pin. Its other end must
		# slide on the cylinder axis even at the top and bottom of the stroke.
		var pin := crank+Vector3(DRIVERS[1],0.60,side*0.665)
		var reach := sqrt(ROD*ROD-crank.y*crank.y)
		var slide := Vector3(pin.x-reach,0.60,pin.z)
		var joint := Basis(Vector3.BACK,atan2(crank.y,reach))
		gear.set_instance_transform(index,Transform3D(joint.scaled_local(Vector3(ROD,0.055,0.04)),(pin+slide)*0.5))
		gear.set_instance_transform(index+1,Transform3D(Basis.IDENTITY.scaled(Vector3(0.115,0.13,0.125)),Vector3(slide.x,BORE.y,side*0.65)))
		gear.set_instance_transform(index+2,Transform3D(Basis.IDENTITY.scaled(Vector3(SHAFT,0.049,0.049)),Vector3(slide.x-SHAFT/2,BORE.y,side*BORE.z)))
		index += 3

func advance(metres: float, audible: bool):
	if metres<=0:
		return
	phase += metres/RADIUS
	var beat := floori(phase/(PI/2))
	if beat!=last_beat and audible:
		puff(beat)
	last_beat = beat
	pose()

func puff(beat: int):
	var source := exhaust[beat%4]
	source.pitch_scale = 0.95+0.014*((beat*7)%9)
	source.play()

func silence():
	for source in exhaust:
		source.stop()
