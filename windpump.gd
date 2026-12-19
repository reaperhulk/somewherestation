extends MeshInstance3D

# The sails, rims and crank turn together. A single shader moves the
# pitman and pump rod too, keeping the whole machine in one draw.
const HUB := Vector3(7.7,3.85,0)
const THROW := 0.147
const LINK := 0.98
const WHEEL := 0.65
const RED := "ac3c25"
const DARK := "382e29"
const ZINC := "b4ab95"
const FIXED := 0
const ROTOR := 1
const ROD := 2
const PITMAN := 3
var phase := 0.
var clock := 0.
var finish := ShaderMaterial.new()
var surface := SurfaceTool.new()
var index := 0

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: String,motion: int):
	surface.set_color(Color(paint).srgb_to_linear())
	surface.set_normal((b-a).cross(d-a).normalized())
	for point in [a,b,c,d]:
		surface.set_uv(Vector2(motion,0))
		surface.add_vertex(point)
	for n in [0,2,1,0,3,2]:
		surface.add_index(index+n)
	index += 4

func bar(a: Vector3,b: Vector3,r: float,paint: String,motion := FIXED):
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.BACK if absf(axis.z)<0.9 else Vector3.UP).normalized()*r
	var v := axis.cross(u)
	var ring := [u+v,v-u,-u-v,u-v]
	for i in 4:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i+1)%4]
		quad(a+p,a+q,b+q,b+p,paint,motion)

func disc(radius: float,z: float,depth: float,paint: String):
	for j in 12:
		var a := Vector3.UP.rotated(Vector3.BACK,j*TAU/12)*radius
		var b := Vector3.UP.rotated(Vector3.BACK,(j+1)*TAU/12)*radius
		var p := Vector3.BACK*z
		var q := Vector3.BACK*(z+depth)
		quad(p+a,p+b,q+b,q+a,paint,ROTOR)
		# Close the face with a fan from the first rim vertex.
		if j%2==1 and j<10:
			var c := Vector3.UP.rotated(Vector3.BACK,(j+2)*TAU/12)*radius
			quad(q+Vector3.UP*radius,q+a,q+b,q+c,paint,ROTOR)

func sail(radius: float,t: float,angle: float) -> Vector3:
	# Pitch across the chord with a shallow concave windward face.
	return Vector3(radius*0.123*t,radius,WHEEL+radius*(0.065*t+0.025*t*t)).rotated(Vector3.BACK,angle)

func wheel():
	for i in 18:
		var angle := i*TAU/18
		for j in 3:
			var t := j*2./3.-1.
			var u := (j+1)*2./3.-1.
			quad(sail(0.46,t,angle),sail(0.46,u,angle),sail(1.18,u,angle),sail(1.18,t,angle),ZINC,ROTOR)
		if i%3==0:
			bar(Vector3(0,0,WHEEL-0.06),Vector3(0,1.08,WHEEL-0.06).rotated(Vector3.BACK,angle),0.019,DARK,ROTOR)
	for radius in [0.5,1.065]:
		for j in 36:
			var a := Vector3.UP.rotated(Vector3.BACK,(j-0.5)*TAU/36)
			var b := Vector3.UP.rotated(Vector3.BACK,(j+0.5)*TAU/36)
			var z: Vector3 = Vector3.BACK*(WHEEL-radius*0.056)
			quad(z+a*(radius-0.017),z+a*(radius+0.017),z+b*(radius+0.017),z+b*(radius-0.017),DARK,ROTOR)
	disc(0.158,0.53,0.21,RED)
	disc(0.069,0.74,0.045,"dba45c")

# The piston runs inside a single stepped casting. Share the wheel's
# surface and leave an opening in the top for the square rod.
const BARREL := [
	Vector2(-0.065,0.135),Vector2(0.125,0.115),
	Vector2(0.595,0.115),Vector2(0.63,0.135),
	Vector2(0.665,0.115),Vector2(0.765,0.115),
	Vector2(0.815,0.135),Vector2(0.815,0.039)
]
const FINISHES := [DARK,"295743",DARK,"aa6434","295743",DARK,"c08848"]

func barrel():
	var foot := Vector3(0,-HUB.y,0.135)
	for i in 8:
		var a := Vector3.BACK.rotated(Vector3.UP,i*TAU/8)
		var b := Vector3.BACK.rotated(Vector3.UP,(i+1)*TAU/8)
		for j in FINISHES.size():
			var low: Vector3 = foot+Vector3.UP*BARREL[j].x
			var high: Vector3 = foot+Vector3.UP*BARREL[j+1].x
			var r: float = BARREL[j].y
			var t: float = BARREL[j+1].y
			quad(low+a*r,low+b*r,high+b*t,high+a*t,FINISHES[j],FIXED)

func build():
	position = HUB
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	wheel()
	barrel()
	# Iron axle, crank and fork above the sliding rod.
	bar(Vector3(0,0,-0.23),Vector3(0,0,0.55),0.056,DARK)
	disc(0.2,0.014,0.07,RED)
	bar(Vector3(THROW,0,0.065),Vector3(THROW,0,0.18),0.043,"d69a46",ROTOR)
	bar(Vector3(0,-LINK,0.135),Vector3(0,0,0.135),0.033,"cb955b",PITMAN)
	bar(Vector3(0,-LINK,0.135),Vector3(0,-3.42,0.135),0.022,DARK,ROD)
	bar(Vector3(0,-LINK-0.06,0.135),Vector3(0,-LINK+0.06,0.135),0.058,RED,ROD)
	# A tapered tail behind the bearing.
	var tail := Vector3(0.72,0,-0.694)
	bar(Vector3(0,0,-0.19),tail*1.91+Vector3(0,0,-0.19),0.037,DARK)
	for i in 4:
		var a := 1.05+i*0.25
		var b := a+0.25
		var p := tail*a+Vector3(0,0,-0.19)
		var q := tail*b+Vector3(0,0,-0.19)
		quad(p-Vector3.UP*a*0.18,q-Vector3.UP*b*0.18,q+Vector3.UP*b*0.18,p+Vector3.UP*a*0.18,RED if i==2 else "e1cb96",FIXED)
	finish.shader = preload("res://windpump.gdshader")
	finish.set_shader_parameter("lengths",Vector2(THROW,LINK))
	finish.set_shader_parameter("grit",preload("res://art/grit.png"))
	surface.set_material(finish)
	mesh = surface.commit()
	surface = null
	custom_aabb = AABB(Vector3(-1.25,-3.93,-1.7),Vector3(2.85,5.18,2.55))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	advance(0)

func stroke(angle: float) -> Vector4:
	var c := cos(angle)
	var s := sin(angle)
	var x := c*THROW
	var y := s*THROW
	return Vector4(c,s,x,y-sqrt(LINK*LINK-x*x))

func advance(delta: float):
	clock = fmod(clock+delta,TAU/0.61)
	phase = fmod(phase+delta*(0.71+0.18*sin(clock*0.61)),TAU)
	finish.set_shader_parameter("stroke",stroke(phase))
