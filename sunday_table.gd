extends "res://turned_mesh.gd"

const BASE := Vector3(39.28,-.012,3.66)
const VIEWS := [BASE+Vector3(-.42,.56,-.62),BASE+Vector3(0,.56,-.62),BASE+Vector3(0,.575,-.13)]
const IVORY := "ffebbc"
const OAK := "9c532b"
const TRIM := ["23655e","ab3520"]
var guests := 0

func chair(x: float, color: String):
	surface.set_uv(Vector2(0,1))
	var c := Vector3(x,0,-.62)
	for side in [-1,1]:
		for z in [-.19,.19]:
			var h := .98 if z<0 else .36
			plank(c+Vector3(.196*side,h*.5,z),Vector3(.045,h,.045),color)
		plank(c+Vector3(.196*side,.135,0),Vector3(.029,.03,.38),OAK)
		plank(c+Vector3(.084*side,.645,-.19),Vector3(.045,.49,.025),color)
	for j in 4:
		plank(c+Vector3(0,.383,(j-1.5)*.111),Vector3(.46,.046,.107),"cf8940")
	plank(c+Vector3(0,.9,-.19),Vector3(.377,.13,.045),color)
	for y in [.856,.945]:
		plank(c+Vector3(0,y,-.165),Vector3(.351,.009,.006),"ffca66")
	for side in [-1,1]:
		lathe(c+Vector3(.196*side,.98,-.19),[Vector2(.027,0),Vector2(.037,.024),Vector2(0,.052)],["cd8740","ffc467"],8)

func trestle(c: Vector3, width: float, depth: float, height: float):
	surface.set_uv(Vector2(0,1))
	for side in [-1,1]:
		var x: float = side*(width*.5-.078)
		for z in [-1,1]:
			plank(c+Vector3(x,height*.5,z*(depth*.5-.064)),Vector3(.06,height,.06),OAK)
		plank(c+Vector3(x,.135,0),Vector3(.045,.045,depth-.09),"7b4223")
	plank(c+Vector3(0,.135,0),Vector3(width-.13,.043,.04),OAK)
	plank(c+Vector3(0,height-.045,0),Vector3(width-.081,.083,depth-.081),"834124")
	plank(c+Vector3(0,height+.024,0),Vector3(width,.048,depth),"d88038")

func sandwich(c: Vector3):
	surface.set_uv(Vector2.ZERO)
	for j in 5:
		plank(c+Vector3.UP*(.011+j*.018),Vector3(.14 if j!=1 else .154,.021,.176),["df933e","91a83d","b33c1b","f3af32","fac975"][j])
	plank(c+Vector3.UP*.092,Vector3(.125,.004,.158),IVORY)

func cup(c: Vector3, side: int, color: String):
	lathe(c,[Vector2(.048,0),Vector2(.058,.114),Vector2(.061,.124),Vector2(.052,.124),Vector2(.051,.106),Vector2(0,.106)],[IVORY,color,color,IVORY,"af4811"],14)
	for y in [.025,.095]:
		plank(c+Vector3(.072*side,y,0),Vector3(.047,.012,.019),color)
	plank(c+Vector3(.09*side,.06,0),Vector3(.012,.072,.019),color)

func lunch():
	trestle(Vector3.ZERO,2.05,.72,.531)
	surface.set_uv(Vector2(1,0))
	plank(Vector3(0,.584,0),Vector3(2.074,.01,.744),IVORY)
	for z in [-1,1]:
		plank(Vector3(0,.511,.367*z),Vector3(2.074,.15,.01),IVORY)
	surface.set_uv(Vector2.ZERO)
	for side in [-1,1]:
		var c := Vector3(side*.42,.589,-.081)
		var tint: String = TRIM[(side+1)/2]
		lathe(c,[Vector2(.112,0),Vector2(.162,.028),Vector2(.15,.029),Vector2(.123,.012),Vector2(0,.012)],[IVORY,tint,IVORY,IVORY],16)
		sandwich(c+Vector3.UP*.012)
		cup(c+Vector3(side*.24,0,.042),side,tint)
		plank(c+Vector3(side*.406,.004,.06),Vector3(.122,.008,.23),IVORY)
		plank(c+Vector3(side*.406,.014,.06),Vector3(.017,.012,.203),"8f9ea6")
	var pie := Vector3(0,.589,.113)
	lathe(pie,[Vector2(.16,0),Vector2(.198,.062),Vector2(.204,.079),Vector2(.177,.085),Vector2(.17,.07),Vector2(0,.07)],["455365","ac5118","efad42","d57928","9d3115"],24)
	for i in range(-3,4):
		var t := i*.049
		var span := 2.*sqrt(.031-t*t)
		plank(pie+Vector3(t,.074,0),Vector3(.025,.009,span),"f7b64c")
		plank(pie+Vector3(0,.083,t),Vector3(span,.009,.025),"ec9a35")

func set_places(n: int):
	if n==guests: return
	guests = n
	position = BASE
	visibility_range_end = 14.
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv(Vector2.ZERO)
	chair(-.42,TRIM[0])
	if n>=2: chair(.42,TRIM[1])
	if n==1: sandwich(Vector3(-.42,.406,-.62))
	if n==2:
		trestle(Vector3(0,0,-.55),.363,.39,.377)
		for side in [-1,1]: sandwich(Vector3(side*.081,.425,-.55))
	if n==3: lunch()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://gingham.gdshader")
	paint.set_shader_parameter("wood",preload("res://art/timber.png"))
	surface.set_material(paint)
	surface.index()
	mesh = surface.commit()
	surface = null
