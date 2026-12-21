extends "res://model.gd"

# The inside of the western bend, clear of the mercantile steps and
# the rear of Bluff Street. The door and porch face the outbound train.
const SITE := Vector3(-29.58,0,1.37)
const CENTER := SITE+Vector3(0,1.19,.49)
const TURQUOISE := "246568"
const CREAM := "e5bc80"
const CEDAR := "75402a"
const TIN := preload("res://freight.gd").TIN_LOAD
const STEP := Vector3(-.54,.236,1.49)
const STOVE := Vector3(.499,1.223,.49)
var crop := 0
var tinwork := -1
var tile := -1
var stage := -1
var panes: ShaderMaterial

static func progress(s) -> int:
	if s.stamps[0]>=2: return s.charter.COMPLETE
	return s.charter.held[0] if s.stamps[0]==1 else s.charter.EMPTY

func build(s, preview := []):
	stage = progress(s)
	tile = preview[0] if preview else s.seats.choices[1]
	tinwork = preview[1] if preview else s.tags.choices[1]
	position = SITE
	# Lime plaster over a dark stone footing, with projecting vigas.
	part(Vector3(0,.09,0),Vector3(2.37,.3,1.7),"885032",Vector3.ZERO,0,3)
	if tile==1:
		kitchen()
	else:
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
	if tile!=1: part(Vector3(.499,1.091,.832),Vector3(.823,.844,.085),TURQUOISE)
	for side in [-1,1]:
		if tile!=1: part(Vector3(.499+.189*side,1.088,.885),Vector3(.351,.731,.036),CREAM,Vector3.ZERO,5,15)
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
	if tile==0: blue_tile(STEP,true)
	if stage==s.charter.GOODS:
		for z in [1.055,1.481]:
			part(Vector3(.44,.254,z),Vector3(.87,.06,.081),CEDAR)
		part(Vector3(.44,.403,1.27),Vector3(.829,.238,.808),"9ba5a6",Vector3.ZERO,0,TIN)
		for z in [1.055,1.481]:
			part(Vector3(.44,.526,z),Vector3(.835,.012,.052),IRON,Vector3.ZERO,5)
	if stage & s.charter.PEOPLE:
		supper(stage==s.charter.COMPLETE)
	if stage==s.charter.COMPLETE:
		crop = s.rain.planted
		if crop: flower_boxes()
		if tinwork==0: gutter()
		if tinwork==1: rooster()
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

# A glazed eight-point star. Keep all the inlay in the existing detail batch.
func blue_tile(at: Vector3, flat: bool):
	var angle := -PI/2 if flat else 0.
	var axis := Basis(Vector3.RIGHT,angle)
	var scale_factor := 1.18 if flat else 1.
	for i in 6:
		var width: float = [.368,.336,.297,.18,.18,.107][i]*scale_factor
		var paint: String = ["143366","f8da89","247acf","ffefbe","ffefbe","174385"][i]
		part(at+axis.z*.004*i,Vector3(width,width,.023),paint,Vector3(angle,0,PI/4 if i>=4 else 0.),5)
	for x in [-1,1]:
		for y in [-1,1]:
			part(at+axis*Vector3(.112*x*scale_factor,.112*y*scale_factor,.016),Vector3(.042,.042,.015),CREAM,Vector3(angle,0,PI/4),5)

func kitchen():
	# Recess the wall behind the open sash. The stove sits just inside the sill.
	part(Vector3(0,1.21,-.166),Vector3(2.28,1.96,1.278),"e0aa74",Vector3.ZERO,0,3)
	for side in [-1,1]:
		var width := .26 if side==1 else 1.258
		part(Vector3(side*(1.14-width*.5),1.21,.639),Vector3(width,1.96,.332),"e0aa74",Vector3.ZERO,0,3)
		part(Vector3(.499+.382*side,1.091,.836),Vector3(.064,.845,.085),TURQUOISE)
	for y in [.473,1.83]:
		part(Vector3(.499,y,.639),Vector3(.762,.486 if y<1 else .72,.332),"e0aa74",Vector3.ZERO,0,3)
	for y in [.717,1.47]:
		part(Vector3(.499,y,.836),Vector3(.7,.088,.085),TURQUOISE)
	blue_tile(STOVE,false)
	part(Vector3(.499,.819,.629),Vector3(.62,.244,.244),IRON,Vector3.ZERO,5)
	part(Vector3(.499,.947,.628),Vector3(.662,.033,.272),"484045",Vector3.ZERO,5)
	part(Vector3(.773,1.207,.584),Vector3(.094,.528,.094),IRON,Vector3.ZERO,1)
	part(Vector3(.303,1.018,.646),Vector3(.179,.109,.179),"bd5923",Vector3.ZERO,1)
	part(Vector3(.303,1.077,.646),Vector3(.196,.018,.196),BRASS,Vector3.ZERO,1)
	part(Vector3(.303,1.102,.646),Vector3(.046,.032,.046),IRON,Vector3.ZERO,1)
	# Reuse the transom's dusk response behind a cast iron grate.
	part(Vector3(.483,.835,.758),Vector3(.306,.151,.013),"614235",Vector3.ZERO,5,15)
	for i in 5:
		part(Vector3(.483+.048*(i-2),.836,.768),Vector3(.016,.119,.011),IRON,Vector3.ZERO,5)
	part(Vector3(.678,.837,.766),Vector3(.065,.021,.031),BRASS,Vector3.ZERO,5)

func gutter():
	# A folded trough along the low edge with a short return to the jug.
	for side in [-1,1]:
		part(Vector3(0,1.731,1.826+side*.037),Vector3(2.57,.103,.012),"b7bcb9",Vector3(side*.78,0,0),5,2)
	part(Vector3(-.91,1.654,1.824),Vector3(.064,.11,.063),"939898",Vector3.ZERO,5,2)
	part(Vector3(-.91,1.547,1.717),Vector3(.061,.063,.262),"939898",Vector3(-.55,0,0),5,2)
	part(Vector3(-.91,1.421,1.613),Vector3(.062,.151,.063),"939898",Vector3.ZERO,5,2)
	for ring in [[.312,.176,.214,CREAM],[.364,.035,.218,"215297"],[.414,.044,.159,CREAM],
			[.453,.063,.102,CREAM],[.483,.024,.137,"215297"],[.496,.005,.107,"352329"]]:
		part(Vector3(-.91,ring[0],1.58),Vector3(ring[2],ring[1],ring[2]),ring[3],Vector3.ZERO,1)

func rooster():
	# Cut tin silhouette, facing west. Keep the tail clear of the chimney.
	var at := Vector3(-.53,2.62,.655)
	part(at+Vector3.DOWN*.376,Vector3(.198,.036,.147),IRON,Vector3.ZERO,5)
	part(at+Vector3.DOWN*.216,Vector3(.026,.324,.026),IRON,Vector3.ZERO,5)
	part(at+Vector3.DOWN*.226,Vector3(.69,.022,.021),BRASS,Vector3.ZERO,5)
	for side in [-1,1]:
		part(at+Vector3(-.317,-.226+side*.026,0),Vector3(.096,.022,.023),BRASS,Vector3(0,0,side*.61),5)
	var tin := "87432c"
	for disc in [[0.,0.,.29,tin,.0],[-.137,.156,.136,tin,.0],[.017,.015,.172,"e59a49",.016],[-.16,.172,.025,IRON,.016]]:
		part(at+Vector3(disc[0],disc[1],disc[4]),Vector3(disc[2],.019,disc[2]),disc[3],Vector3(PI/2,0,0),1,2)
	part(at+Vector3(-.107,.109,0),Vector3(.103,.137,.022),tin,Vector3(0,0,.31),5,2)
	part(at+Vector3(-.213,.155,0),Vector3(.064,.047,.02),BRASS,Vector3(0,0,.42),5)
	for i in 3:
		part(at+Vector3(-.173+i*.038,.226,0),Vector3(.035,.059,.017),"ae321b",Vector3(0,0,-.34),5,2)
		part(at+Vector3(.157+i*.028,.148-i*.056,-.004-i*.003),Vector3(.071,.264,.019),"287373",Vector3(0,0,-.48-i*.41),5,2)

# Plant along the porch edge so the boxes still clear the future depot.
func flower_boxes():
	peach_tree()
	for side in [-1,1]:
		var center := Vector3(side*1.372,0,1.114)
		part(center+Vector3.UP*.11,Vector3(.351,.25,1.05),"944428",Vector3.ZERO,0,3)
		part(center+Vector3.UP*.229,Vector3(.392,.065,1.098),"c26336",Vector3.ZERO,0,3)
		part(center+Vector3.UP*.265,Vector3(.309,.018,.996),"432e24")
		for i in 5:
			var stem := center+Vector3(.064*sin(i*4.),.274,(i-2)*.193)
			var height := (.57 if crop==1 else .279)+.106*sin(i*2.72+side)
			var head := stem+Vector3(.054*cos(i),height,.033)
			strut(stem,head,.018,"637126",0)
			for j in [-1,1]:
				part(stem.lerp(head,.45+.118*j)+Vector3(.048*j,0,0),Vector3(.149,.016,.062),"718335",Vector3(.35,i*.15,.47*j),5)
			var face := Basis(Vector3.RIGHT,-.39 if crop==1 else -.87)*Basis(Vector3.UP,.45*sin(i))
			var size := .084 if crop==1 else .062
			for j in 8:
				var basis := face*Basis(Vector3.BACK,j*PI/4.)
				part(head+basis.y*size*.66,Vector3(.62,1.14,.27)*size,"ffbf23" if crop==1 else "ed5422",basis.get_euler(),5)
			part(head+face.z*.016,Vector3(1.,1.,.6)*size,"532d16" if crop==1 else "ffc53c",Vector3.ZERO,2)

func peach_tree():
	var base := Vector3(-1.98,.047,1.32)
	for ring in [[.148,.35,.398,"bc6037"],[.299,.083,.452,"e59653"],[.343,.015,.358,"45291e"]]:
		part(base+Vector3.UP*ring[0],Vector3(ring[2],ring[1],ring[2]),ring[3],Vector3.ZERO,1)
	var fork := base+Vector3(-.07,1.03,0)
	strut(base+Vector3.UP*.34,fork,.068,"784022",0)
	for j in 5:
		var end := fork+Vector3(.29*sin(j*2.4),.28+.125*j,.24*cos(j*2.4))
		strut(fork,end,.037,"8b4b22",0)
		for i in 12:
			var a := j*2.4+i*2.43
			var tip := end+Vector3(.124*sin(a),.025*i-.116,.121*cos(a))
			part(tip,Vector3(.115,.038,.286),["48641f","88a341","699031","3e6c26"][i%4],Vector3(.49-.068*i,a,.36*sin(a)),2)
		if j%2==0: part(end+Vector3(.03,-.108,.103),Vector3(.138,.137,.126),"f69437",Vector3.ZERO,2)
