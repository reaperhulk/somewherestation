extends "res://turned_mesh.gd"

# Returned miniatures over the freight clerk's window. One surface,
# rebuilt only on a return or when the town itself is rebuilt.
const ORIGIN := Vector3(-4.175,1.531,-0.763)
const FOCUS := ORIGIN+Vector3.UP*0.085
const GOLD := "e3a443"
const LIGHT := "ffdb85"
const DARK := "40252a"
const CREAM := "fff2cd"
const CENTERS := [Vector3(-.37,.147,0),Vector3(0,.114,0),Vector3(.37,.071,0)]
var mask := 0

func pick(camera: Camera3D, screen: Vector2) -> int:
	var ray := camera.project_ray_normal(screen)
	if ray.z>=0: return -1
	var eye := camera.project_ray_origin(screen)-position
	var hit := eye-ray*(eye.z/ray.z)
	for i in 3:
		if not (mask & (1<<i)): continue
		if absf(hit.x-CENTERS[i].x)<.178 and hit.y>=-.012 and hit.y<=[.25,.257,.165][i]: return i
	return -1

# A profile starts on the axis and travels up the outside. Skip the
# collapsed half of each triangle pair on the two flat ends.
func turn(base: Vector3, axis: Basis, profile: Array, colors: Array, sides: int):
	for band in colors.size():
		var a: Vector2 = profile[band]
		var b: Vector2 = profile[band+1]
		var slope := (b-a).normalized()
		surface.set_color(Color(colors[band]).srgb_to_linear())
		var corners := [2,1,3] if a.x==0 else ([0,1,2] if b.x==0 else [0,1,2,2,1,3])
		for i in sides:
			for j in corners:
				var angle: float = TAU*(i+j/2)/sides
				var radial := Vector3(sin(angle),0,cos(angle))
				var p := b if j%2 else a
				surface.set_normal(axis*(radial*slope.y-Vector3.UP*slope.x))
				surface.add_vertex(base+axis*(radial*p.x+Vector3.UP*p.y))

func telescope():
	var center: Vector3 = CENTERS[0]
	plank(center+Vector3(0,-.133,0),Vector3(.223,.028,.13),"793825")
	plank(center+Vector3(0,-.097,0),Vector3(.193,.048,.089),"ac5732")
	plank(center+Vector3(0,-.055,0),Vector3(.033,.078,.033),GOLD)
	var axis := Basis(Vector3.UP,-.47)*Basis(Vector3.BACK,-1.255)
	turn(center-axis.y*.155,axis,[
		Vector2(0,0),Vector2(.029,0),Vector2(.029,.025),Vector2(.018,.025),
		Vector2(.018,.095),Vector2(.039,.095),Vector2(.039,.114),Vector2(.038,.114),
		Vector2(.038,.252),Vector2(.048,.252),Vector2(.048,.311),Vector2(.04,.311),
		Vector2(.04,.304),Vector2(0,.304)],
		[DARK,GOLD,LIGHT,GOLD,DARK,LIGHT,GOLD,"81371d",LIGHT,GOLD,LIGHT,DARK,"286588"],12)

func hive():
	plank(Vector3.UP*.011,Vector3(.252,.022,.23),"86512e")
	for i in 3:
		var y := .054+i*.065
		plank(Vector3(0,y,0),Vector3(.228,.063,.204),["dd9637","f2b74d","f5c766"][i])
		plank(Vector3(0,y,.103),Vector3(.083,.013,.005),DARK)
		plank(Vector3(0,y+.007,.109),Vector3(.093,.01,.017),CREAM)
	plank(Vector3(0,.226,0),Vector3(.268,.024,.232),"215142")
	plank(Vector3(0,.242,0),Vector3(.256,.009,.225),"498675")
	plank(Vector3(0,.025,.12),Vector3(.15,.007,.04),"ac5732")
	plank(Vector3(0,.032,.104),Vector3(.129,.01,.006),DARK)

func tub():
	var blue := "357cac"
	turn(Vector3(.37,0,0),Basis.IDENTITY,[
		Vector2(0,0),Vector2(.10,0),Vector2(.11,.013),Vector2(.117,.046),
		Vector2(.119,.055),Vector2(.134,.121),Vector2(.142,.124),Vector2(.142,.136),
		Vector2(.124,.136),Vector2(.101,.023),Vector2(0,.023)],
		[DARK,"1f4164",blue,CREAM,blue,"204265",blue,CREAM,"82c4d5","4989b1"],20)
	for side in [-1,1]:
		plank(Vector3(.37+side*.145,.108,0),Vector3(.054,.012,.079),GOLD)

func mount(bits: int):
	if bits==mask: return
	mask = bits
	position = ORIGIN
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 6.
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	plank(Vector3(0,-.023,0),Vector3(1.123,.046,.329),"a85a30")
	plank(Vector3(0,-.018,.165),Vector3(1.139,.019,.009),"e1994c")
	for side in [-1,1]:
		plank(Vector3(side*.468,-.089,-.132),Vector3(.049,.097,.178),"5a3924")
		plank(Vector3(side*.468,-.02,.171),Vector3(.019,.019,.006),LIGHT)
	if bits&1: telescope()
	if bits&2: hive()
	if bits&4: tub()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .43
	surface.set_material(finish)
	surface.index()
	mesh = surface.commit()
	surface = null
