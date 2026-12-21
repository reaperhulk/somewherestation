extends "res://model.gd"

# The inside of the western bend, clear of the mercantile steps and
# the rear of Bluff Street. The door and porch face the outbound train.
const SITE := Vector3(-29.58,0,1.37)
const CENTER := SITE+Vector3(0,1.19,.49)
const TURQUOISE := "246568"
const CREAM := "e5bc80"
const CEDAR := "75402a"
const TIN := preload("res://freight.gd").TIN_LOAD
var stage := -1
var panes: ShaderMaterial

static func progress(s) -> int:
	if s.stamps[0]>=2: return s.charter.COMPLETE
	return s.charter.held[0] if s.stamps[0]==1 else s.charter.EMPTY

func build(s):
	stage = progress(s)
	position = SITE
	# Lime plaster over a dark stone footing, with projecting vigas.
	part(Vector3(0,.09,0),Vector3(2.37,.3,1.7),"885032",Vector3.ZERO,0,3)
	part(Vector3(0,1.21,0),Vector3(2.28,1.96,1.61),"e0aa74",Vector3.ZERO,0,3)
	part(Vector3(0,2.198,0),Vector3(2.36,.089,1.68),"ac5b39",Vector3.ZERO,0,3)
	for side in [-1,1]:
		part(Vector3(1.091*side,2.264,0),Vector3(.17,.174,1.685),"df9960",Vector3.ZERO,0,3)
	for i in 7:
		part(Vector3((i-3)*.322,2.086,.865),Vector3(.105,.105,.206),CEDAR)
	part(Vector3(.68,2.495,-.39),Vector3(.34,.54,.33),"b96140",Vector3.ZERO,0,3)
	part(Vector3(.68,2.773,-.39),Vector3(.414,.087,.42),"864530")
	part(Vector3(.68,2.82,-.39),Vector3(.238,.012,.202),"302423",Vector3.ZERO,5)
	# Recessed panels and a transom behind the painted lintel.
	part(Vector3(-.542,.912,.831),Vector3(.734,1.39,.085),CEDAR)
	part(Vector3(-.542,.885,.885),Vector3(.613,1.293,.042),TURQUOISE)
	for y in [.536,1.067]:
		part(Vector3(-.542,y,.911),Vector3(.49,.455,.02),"163d41",Vector3.ZERO,5)
		part(Vector3(-.542,y,.924),Vector3(.438,.402,.019),"357676",Vector3.ZERO,5)
	part(Vector3(-.542,1.409,.912),Vector3(.492,.149,.022),"d0ae75",Vector3.ZERO,5,14)
	part(Vector3(-.302,.85,.935),Vector3(.049,.068,.062),BRASS,Vector3.ZERO,5)
	part(Vector3(.499,1.091,.832),Vector3(.823,.844,.085),TURQUOISE)
	for side in [-1,1]:
		part(Vector3(.499+.189*side,1.088,.885),Vector3(.351,.731,.036),CREAM,Vector3.ZERO,5,15)
		part(Vector3(.499+.509*side,1.083,.865),Vector3(.185,.767,.047),"326967",Vector3.ZERO,5)
		for i in 6:
			part(Vector3(.499+.509*side,.808+i*.11,.899),Vector3(.158,.043,.04),TURQUOISE,Vector3(.33,0,0),5)
	part(Vector3(.499,.665,.896),Vector3(.966,.065,.212),CEDAR)
	# Leave an open span above the supper table until the tin arrives.
	part(Vector3(0,.095,1.265),Vector3(2.54,.258,.906),"a96336",Vector3.ZERO,0,DECKING,19)
	part(Vector3(-.533,.052,1.817),Vector3(.89,.131,.229),"a85c36",Vector3.ZERO,0,DECKING,7)
	for side in [-1,1]:
		var column := Vector3(1.105*side,0,1.57)
		part(column+Vector3.UP*.946,Vector3(.104,1.45,.104),TURQUOISE)
		for y in [.37,1.481]:
			part(column+Vector3.UP*y,Vector3(.141,.07,.141),CREAM,Vector3.ZERO,5)
		part(column+Vector3(-.124*side,1.519,0),Vector3(.051,.34,.075),CEDAR,Vector3(0,0,.785*side),5)
	part(Vector3(0,1.696,1.57),Vector3(2.58,.105,.122),CEDAR)
	part(Vector3(0,1.848,.854),Vector3(2.52,.108,.106),CEDAR)
	for i in 4:
		part(Vector3(-1.245+.83*i,1.819,1.304),Vector3(.053,.088,1.053),CEDAR,Vector3(.207,0,0),5)
	for i in 3:
		var x := (i-1)*.86
		if stage==s.charter.COMPLETE:
			part(Vector3(x,1.896,1.304),Vector3(.859,.067,1.063),"9ba5a6",Vector3(.207,0,0),0,TIN)
		elif i!=1:
			part(Vector3(x,1.896,1.304),Vector3(.859,.067,1.063),"995637",Vector3(.207,0,0),0,4,5)
	if stage==s.charter.GOODS:
		for z in [1.055,1.481]:
			part(Vector3(.44,.254,z),Vector3(.87,.06,.081),CEDAR)
		part(Vector3(.44,.403,1.27),Vector3(.829,.238,.808),"9ba5a6",Vector3.ZERO,0,TIN)
		for z in [1.055,1.481]:
			part(Vector3(.44,.526,z),Vector3(.835,.012,.052),IRON,Vector3.ZERO,5)
	if stage & s.charter.PEOPLE:
		supper(stage==s.charter.COMPLETE)
	finish(true)
	batches[0].mesh.material.set_shader_parameter("rolled",preload("res://art/rolled_steel.png"))
	panes = batches[5].mesh.material
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 42. if child.multimesh==batches[0] else 23.
			child.visibility_range_end_margin = 1.

func supper(done: bool):
	for x in [.32,.814]:
		part(Vector3(x,.418,1.312),Vector3(.068,.388,.35),CEDAR)
	part(Vector3(.567,.622,1.312),Vector3(.675,.053,.443),"ba773e")
	for x in [.379,.755]:
		part(Vector3(x,.66,1.337),Vector3(.163,.023,.163),CREAM,Vector3.ZERO,1)
		part(Vector3(x,.69,1.337),Vector3(.093,.037,.091),"a84e20",Vector3.ZERO,1)
	# Move the bucket out from under the hole and fill it with peaches.
	var at := Vector3(.96 if done else -.046,.224,1.464)
	part(at+Vector3.UP*.107,Vector3(.204,.214,.204),"84502b",Vector3.ZERO,1)
	for y in [.036,.19]:
		part(at+Vector3.UP*y,Vector3(.215,.026,.215),IRON,Vector3.ZERO,1)
	part(at+Vector3.UP*.215,Vector3(.177,.007,.177),"281e1a",Vector3.ZERO,1)
	if done:
		for i in 4:
			part(at+Vector3(.047*sin(i*2.),.231 if i<3 else .276,.047*cos(i*2.) if i<3 else 0.),Vector3(.077,.078,.077),"ee822f" if i%2 else "d65b2f",Vector3.ZERO,2)
