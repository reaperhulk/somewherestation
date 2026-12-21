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

const PLATE := BASE+Vector3(-.42,.657,-.081)

# A pair of halves cut on the slant. Each slice shares the table surface.
# The cut and the outer crust have different finishes, even on one slice.
func half_slice(c: Vector3, width: float, depth: float, h: float, tag: int, side: int):
	var x := Vector3.RIGHT*width*side
	var z := Vector3.BACK*depth*side
	var loop := [x-z,-x+z,-x-z]
	var up := Vector3.UP*h
	var corners := [0,1,2,0,2,3]
	surface.set_uv(Vector2(-tag,1))
	for j in [0,1,2]:
		surface.set_normal(Vector3.UP)
		surface.add_vertex(c+loop[j]+up)
	# Only the underside of the bottom slice is exposed.
	if tag==1:
		surface.set_normal(Vector3.DOWN)
		for j in [0,2,1]: surface.add_vertex(c+loop[j])
	for i in 3:
		var a: Vector3 = loop[i]
		var b: Vector3 = loop[(i+1)%3]
		var quad := [a,b,b+up,a+up]
		surface.set_normal(Vector3.UP.cross(b-a).normalized())
		surface.set_uv(Vector2(-tag,-1 if i==0 else 0))
		for j in corners: surface.add_vertex(c+quad[j])

func sandwich(c: Vector3):
	surface.set_color(Color.WHITE)
	for side in [-1,1]:
		var cut := c-Vector3(.006*side,0,.007*side)
		half_slice(cut,.068,.082,.024,1,side)
		half_slice(cut+Vector3.UP*.024,.073,.085,.026,2,side)
		half_slice(cut+Vector3.UP*.05,.071,.088,.012,3,side)
		half_slice(cut+Vector3.UP*.062,.068,.082,.026,4,side)
	surface.set_uv(Vector2.ZERO)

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

const SPINE := Vector3(.535,.613,.222)
const BOOK := BASE+SPINE
var recipes := 0
var spread := 0
var turn: Tween

func bind_book():
	surface.set_uv(Vector2.ZERO)
	plank(SPINE-Vector3.UP*.019,Vector3(.422,.01,.258),"582215")
	plank(SPINE-Vector3.UP*.009,Vector3(.396,.014,.236),"d9a561")
	plank(SPINE+Vector3(.119,-.012,.129),Vector3(.028,.003,.034),"197465")
	# The two visible halves and both sides of one turning leaf.
	# Use the same material as the chairs, checks and place settings.
	surface.set_color(Color.WHITE)
	for tag in [2,3,4]:
		surface.set_uv(Vector2(tag,0))
		surface.set_normal(Vector3.DOWN if tag==4 else Vector3.UP)
		for j in range(-6 if tag==2 else 0,6):
			for k in ([0,2,1,1,2,3] if tag==4 else [0,1,2,1,3,2]):
				var x := (j+float(k%2))*.2/6.
				surface.add_vertex(SPINE+Vector3(x,0.,.12 if k>=2 else -.12))

func flip() -> bool:
	if recipes<2 or (turn and turn.is_running()): return false
	turn = create_tween()
	turn.tween_method(bend,0.,1.,.56).set_trans(Tween.TRANS_SINE)
	turn.tween_callback(settle)
	return true

func bend(amount: float):
	mesh.surface_get_material(0).set_shader_parameter("leaf",Vector3(spread,(spread+1)%recipes,amount))

func settle():
	spread = (spread+1)%recipes
	bend(0.)

const SMALL := BASE+Vector3(0,.793,-.53)
var parts := []
var visitor

func little_chair():
	surface.set_uv(Vector2(0,1))
	var tint := OAK if parts.size()==1 else ("e29b19" if parts[1]==3 else "3266b2")
	for side in [-1,1]:
		var x: float = side*.141
		for z in [-.785,-.465]:
			var h := .912 if z<-.6 else .444
			plank(Vector3(x,h*.5,z),Vector3(.038,h,.038),tint)
		plank(Vector3(x,.18,-.625),Vector3(.025,.027,.32),OAK)
		lathe(Vector3(x,.912,-.785),[Vector2(.018,0),Vector2(.026,.021),Vector2(0,.047)],["b06b32","ffbf4f"],8)
	plank(Vector3(0,.18,-.465),Vector3(.282,.024,.047),OAK)
	for j in 4:
		plank(Vector3(0,.46,-.76+j*.09),Vector3(.334,.039,.086),"cf8848")
	plank(Vector3(0,.877,-.785),Vector3(.245,.065,.033),tint)
	plank(Vector3(0,.877,-.767),Vector3(.216,.009,.004),"ffdb83")
	if parts[0]==1:
		for y in [.647,.746]:
			plank(Vector3(0,y,-.785),Vector3(.245,.048,.023),tint)
	else:
		for j in range(-1,2):
			lathe(Vector3(j*.068,.478,-.785),[Vector2(.012,0),Vector2(.014,.174),Vector2(.022,.206),Vector2(.012,.238),Vector2(.012,.368)],[tint,"ce8438","f7ba56",tint],8)
	if parts.size()==3:
		surface.set_uv(Vector2.ZERO)
		cup(Vector3(0,.589,-.204),1,tint)

func set_places(n: int, count := 0, pieces := []):
	if n==guests and count==recipes and parts==pieces: return
	if turn: turn.kill()
	var adding := guests==3 and recipes>0 and count>0 and parts==pieces
	parts = pieces.duplicate()
	recipes = count
	spread = maxi(0,count-1)
	if adding:
		bend(0.)
		return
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
	if recipes: bind_book()
	if parts: little_chair()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://gingham.gdshader")
	paint.set_shader_parameter("crumb",preload("res://art/grit.png"))
	paint.set_shader_parameter("served",recipes>0)
	paint.set_shader_parameter("wood",preload("res://art/timber.png"))
	if recipes: paint.set_shader_parameter("paper",preload("res://art/sandwich_book.svg"))
	surface.set_material(paint)
	surface.index()
	mesh = surface.commit()
	if recipes: bend(0.)
	surface = null
	if visitor and parts.size()!=3:
		visitor.free()
		visitor = null
	if not visitor and parts.size()==3:
		visitor = preload("res://lunch_guest.gd").new()
		add_child(visitor)
