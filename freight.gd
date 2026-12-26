extends "res://model.gd"

# All loads share the same batches. Repack it only when the
# manifest changes, including an amended booking while the ramp is down.
var winter_load := []
var winter_ids := []
var previewing := false
var packing := ""
var barrel_mark := 0
var parcel := -1
var packet := -1
var seed_job := -1
var lead_center := Vector3.ZERO
var cider := -1
const ADDRESS := 41
const TIN_LOAD := 66
var belonging := -1
var rolling := false
var lines := []
const RADIUS := Ramp.RADIUS
const AXLE := 0.186
const DECK := 0.21
const Turn = preload("res://cart_turn.gd")
var approaches: Array[Turn] = [null,null,null]
var swivels: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY]
const PIVOT := 0.28+DECK-RADIUS

# Outside bays clear the ramp. A third truck with a returned belonging
# can park straight ahead of the boxcar door.
const BAYS := [.21,-2.02,-.91]
var dock_x := -23.7
var docked := false
var boardwalk: ShaderMaterial
var weights := Vector3.ZERO
const CONTACTS := [&"cart_a",&"cart_b",&"cart_c"]

func bind_platform(surface: ShaderMaterial):
	boardwalk = surface
	visibility_changed.connect(sync_shade)

func sync_shade():
	boardwalk.set_shader_parameter("contact_weight",weights if visible else Vector3.ZERO)

func shade(i: int, center: Vector3, across: Vector3, weight: float):
	if not boardwalk: return
	if weight:
		boardwalk.set_shader_parameter(CONTACTS[i],Vector4(center.x,center.z,across.x,across.z))
	if weights[i]!=weight:
		weights[i] = weight
		sync_shade()

func baggage():
	prepare("")

func part_mesh(shape: int) -> Mesh:
	var mesh := super.part_mesh(shape)
	if shape==0:
		mesh.material.set_shader_parameter("signs",Labels.PRINT)
		mesh.material.set_shader_parameter("rolled",preload("res://art/rolled_steel.png"))
	return mesh

static func style_for(request: String) -> String:
	var style := "case"
	match request:
		"Slate and chalk": style = "slates"
		"Telescope lenses": style = "lenses"
		"Grafting knives": style = "knives"
		"Honeybee boxes": style = "hives"
		"Red lanterns": style = "lantern"
		"Clock springs": style = "spring"
		"Brass sounder": style = "sounder"
		"Glass insulators": style = "glass"
		"Copper wire": style = "copper"
		"Survey stakes": style = "stakes"
		"Maple blanks","Stage boards","Fence posts": style = "timber"
		"Roofing tin": style = "tin"
		"Sheet music","Music paper","Botany journals","Star charts": style = "paper"
		"Apple saplings","Orange seedlings": style = "trees"
		"School desks": style = "desk"
		"Water pipes": style = "pipe"
		"Apple barrels","Wildflower honey": style = "barrel"
		"Printer’s ink": style = "ink"
		"Medical supplies": style = "medicine"
		"Dried red chiles": style = "chiles"
		"Winter pears": style = "pears"
		"Peach baskets": style = "peaches"
		"Glass plates","Indigo cloth": style = "trunk"
		"A printing press": style = "press"
		"Hand press": style = "printshop"
		"Type cases": style = "type"
		"Cider mill": style = "mill"
		"Brass instruments": style = "band"
	return style

func prepare(request: String, book := -1, item := -1, order := -1, letter := -1, seed_order := -1, winter := [], numbers := []):
	var style := style_for(request)
	var mark := 2 if request=="Wildflower honey" else (1 if style=="barrel" else 0)
	var carts := request!="" or not winter.is_empty()
	var preview: bool = request=="" and carts
	if preview==previewing and winter_load==winter and winter_ids==numbers and barrel_mark==mark and packing==style and parcel==book and belonging==item and rolling==carts and cider==order and packet==letter and seed_job==seed_order:
		return
	packet = letter
	seed_job = seed_order
	cider = order
	parcel = book
	belonging = item
	barrel_mark = mark
	packing = style
	actors.clear()
	weights = Vector3.ZERO
	lines.clear()
	rolling = carts
	winter_load = winter
	winter_ids = numbers
	previewing = preview
	var trucks := [4.07,3.32] if rolling else [3.99,3.3]
	if rolling and (item>=0 or packet>=0):
		trucks.append(2.57)
	for x in trucks:
		var pos := Vector3(x,Ramp.PLATFORM+0.28+DECK,5.58) if rolling else Vector3(x,0.63,5.86)
		shade(actors.size(),pos,Vector3.RIGHT,1. if rolling else -1.)
		var first := [groups[0].size(),groups[1].size(),groups[2].size()]
		if actors.size()==2:
			var base := pos-Vector3.UP*.28
			if item>=0: return_tray(base,item)
			if packet>=0:
				var town := preload("res://canyon_letters.gd").destination(packet/4,packet%4)
				preload("res://mail_tray.gd").build(self,base,packet,town,item>=0)
		elif seed_job>=0 and actors.is_empty():
			preload("res://seed_tray.gd").build(self,pos-Vector3.UP*.28,seed_job)
		elif cider>=0 and actors.size()==1:
			cider_cask(pos-Vector3.UP*0.28,cider,parcel)
		elif parcel>=0 and actors.size()==1:
			book_crate(pos,parcel)
		elif actors.size()<winter_load.size():
			preload("res://winter_loads.gd").build(self,pos-Vector3.UP*.28,winter_load[actors.size()],winter_ids[actors.size()] if winter_ids else [])
		else:
			load_parts(pos,request)
		var wheels := truck(pos) if rolling else []
		var pieces := []
		for shape in 3:
			for j in range(first[shape],groups[shape].size()):
				var pose: Transform3D = groups[shape][j][0]
				pose.origin -= pos
				var wheel: bool = rolling and shape<2 and j>=wheels[shape]
				pieces.append([shape,j,pose,4 if wheel else 0])
		actors.append([pos,1.0,pieces])
		if rolling:
			lines.append(groups[0].size())
			part(pos,Vector3.ONE*0.001,"d09b52")
	repack()

# A felt-lined case keeps even the smallest keepsakes visible above the truck.
func return_tray(base: Vector3, item: int):
	part(base+Vector3.UP*0.103,Vector3(0.55,0.206,0.5),"773821")
	part(base+Vector3.UP*0.21,Vector3(0.568,0.032,0.518),"cc8849")
	part(base+Vector3.UP*0.227,Vector3(0.52,0.023,0.47),"214843")
	for side in [-1,1]:
		part(base+Vector3(0.216*side,0.103,0),Vector3(0.046,0.206,0.51),BRASS)
	part(base+Vector3(0,0.107,-0.255),Vector3(0.232,0.106,0.018),"f7d099")
	for y in [0.09,0.123]:
		part(base+Vector3(0,y,-0.267),Vector3(0.14,0.012,0.008),IRON)
	var p := base+Vector3.UP*0.238
	var silver := "c1b5a2"
	var face := Vector3(PI/2,0,0)
	match item:
		0: # Tinned pail with a copper repair on the bail
			part(p+Vector3.UP*0.15,Vector3(0.35,0.3,0.35),silver,Vector3.ZERO,1)
			for y in [0.018,0.184,0.268]:
				part(p+Vector3.UP*y,Vector3(0.362,0.022,0.362),IRON,Vector3.ZERO,1)
			part(p+Vector3.UP*0.305,Vector3(0.38,0.034,0.38),silver,Vector3.ZERO,1)
			for side in [-1,1]:
				part(p+Vector3(side*0.16,0.332,0),Vector3(0.024,0.27,0.024),IRON,Vector3(0,0,side*0.39))
			part(p+Vector3.UP*0.452,Vector3(0.244,0.027,0.027),IRON)
			part(p+Vector3.UP*0.452,Vector3(0.064,0.168,0.064),"b0703c",Vector3(0,0,PI/2),1)
		1: # Thimble
			for j in 4:
				var d := 0.311-j*0.019
				part(p+Vector3.UP*(0.045+0.071*j),Vector3(d,0.09,d),silver,Vector3.ZERO,1)
			part(p+Vector3.UP*0.052,Vector3(0.328,0.045,0.328),"254b86",Vector3.ZERO,1)
			for j in 3:
				for k in 7:
					var a := (k-3)*0.38+0.13*(j%2)
					part(p+Vector3(sin(a)*(0.147-0.0095*j),0.124+j*0.063,-cos(a)*(0.147-0.0095*j)),Vector3(0.022,0.019,0.008),IRON,Vector3(0,-a,0))
		2: # Compass with a painted needle
			p.y += 0.212
			part(p,Vector3(0.428,0.12,0.428),BRASS,face,1)
			part(p+Vector3.FORWARD*0.06,Vector3(0.357,0.02,0.357),"f9e6b3",face,1)
			for k in 8:
				var a := k*PI/4
				part(p+Vector3(-sin(a)*0.14,cos(a)*0.14,-0.072),Vector3(0.016,0.051,0.008),IRON,Vector3(0,0,a))
			for side in [-1,1]:
				part(p+Vector3(0.041*side,0.063*side,-0.089),Vector3(0.05,0.15,0.016),"ab301e" if side>0 else IRON,Vector3(0,0,-0.58))
			part(p+Vector3.FORWARD*0.104,Vector3(0.05,0.02,0.05),BRASS,face,1)
		3: # Bow tied around a parcel
			part(p+Vector3.UP*0.164,Vector3(0.434,0.328,0.334),"e9bd7f")
			part(p+Vector3.UP*0.164,Vector3(0.072,0.334,0.342),"234999")
			for side in [-1,1]:
				part(p+Vector3(0.066*side,0.138,-0.185),Vector3(0.084,0.21,0.018),"244899",Vector3(0,0,side*0.46))
				part(p+Vector3(0.115*side,0.242,-0.192),Vector3(0.205,0.147,0.094),"3465ca",Vector3(0,0,side*0.26),2)
			part(p+Vector3(0,0.22,-0.216),Vector3(0.093,0.104,0.084),"152f68")
		4: # Brass key pinned to a newspaper cutting
			part(p+Vector3.UP*0.195,Vector3(0.4,0.39,0.042),"efce96")
			for j in 6:
				part(p+Vector3(0,0.06+j*0.053,-0.022),Vector3(0.32,0.009,0.005),"916447")
			for j in 12:
				var angle := j*TAU/12
				part(p+Vector3(-0.077+0.08*cos(angle),0.273+0.08*sin(angle),-0.049),Vector3(0.035,0.052,0.04),BRASS,Vector3(0,0,angle))
			part(p+Vector3(0.052,0.135,-0.049),Vector3(0.04,0.244,0.04),BRASS,Vector3(0,0,0.75))
			for j in 2:
				part(p+Vector3(0.063+j*0.04,0.065-j*0.04,-0.049),Vector3(0.09,0.032,0.04),BRASS,Vector3(0,0,0.75))
		5: # Carved bird
			for side in [-1,1]:
				part(p+Vector3(side*0.049,0.067,0),Vector3(0.023,0.134,0.025),WOOD)
			part(p+Vector3(0,0.19,0),Vector3(0.335,0.248,0.213),"b35a26",Vector3(0,0,-0.25),2)
			part(p+Vector3(-0.114,0.306,0),Vector3.ONE*0.196,"d38339",Vector3.ZERO,2)
			part(p+Vector3(-0.219,0.305,0),Vector3(0.084,0.044,0.058),BRASS)
			part(p+Vector3(-0.143,0.332,-0.089),Vector3.ONE*0.04,IRON,Vector3.ZERO,2)
			part(p+Vector3(0.164,0.237,0),Vector3(0.2,0.052,0.127),"783621",Vector3(0,0,0.53))
			part(p+Vector3(0.05,0.197,-0.083),Vector3(0.21,0.138,0.068),"f0b34a",Vector3(0,0,0.28),2)

func cider_cask(base: Vector3, order: int, book: int):
	var flavor := order/3
	var ribbon: String = ["b82a18","ebb331","678839"][flavor]
	var height := 0.49 if book>=0 else 0.62
	var center := base+Vector3.UP*(height*0.5)
	cask(center,0.51,height,"b27538",0.26,1)
	# A ribbon at the neck identifies the recipe. The board faces the
	# platform and carries the town masthead from the freight labels.
	part(base+Vector3.UP*(height*0.81),Vector3(0.481,0.063,0.481),ribbon,Vector3(0,0.26,0),1)
	part(center+Vector3.FORWARD*0.256,Vector3(0.429,0.128,0.031),BRASS)
	part(center+Vector3.FORWARD*0.276,Vector3(0.405,0.096,0.014),WOOD,Vector3.ZERO,0,ADDRESS,order%3)
	if book>=0:
		bound_volume(base+Vector3.UP*(height-0.322),book)
		for side in [-1,1]:
			part(base+Vector3(0,0.654,side*0.105),Vector3(0.46,0.018,0.035),ribbon)
			part(base+Vector3(side*0.229,0.553,0),Vector3(0.015,0.207,0.238),WOOD)

func book_crate(pos: Vector3, book: int):
	var base := pos-Vector3.UP*0.28
	part(base+Vector3.UP*0.152,Vector3(0.55,0.30,0.51),WOOD)
	part(base+Vector3.UP*0.303,Vector3(0.57,0.038,0.52),"cd8950")
	bound_volume(base,book)
	for side in [-1,1]:
		part(base+Vector3(0.15*side,0.241,0),Vector3(0.032,0.486,0.522),"eabc79")
		part(base+Vector3(0.15*side,0.245,-0.267),Vector3(0.053,0.061,0.013),BRASS)

func bound_volume(base: Vector3, book: int):
	var cover: String = preload("res://library.gd").COVERS[book]
	part(base+Vector3.UP*0.401,Vector3(0.42,0.115,0.36),"ffe5ab")
	for y in [0.337,0.467]:
		part(base+Vector3.UP*y,Vector3(0.456,0.026,0.382),cover)
	part(base+Vector3(0,0.401,-0.186),Vector3(0.456,0.152,0.021),cover)

func load_parts(pos: Vector3, request: String):
	var p := pos-Vector3.UP*0.28
	var oak := "c28244"
	# The leading piece also travels alone when a library parcel takes the second slot.
	var leading := actors.is_empty()
	match packing:
		"slates": slates(p,leading)
		"lenses": lens(p,leading)
		"knives": grafting_tools(p,leading)
		"hives": beehive(p,leading)
		"lantern": red_lantern(p)
		"spring": clock_spring(p,leading)
		"press","printshop":
			if leading:
				hand_press(p)
			elif packing=="printshop":
				ink_kit(p)
			else:
				type_case(p)
		"type": type_case(p)
		"ink": ink_kit(p)
		"mill":
			if leading:
				cider_mill(p)
			else:
				mill_basket(p)
		"band":
			if leading:
				cornet(p)
			else:
				drum(p)
		"copper":
			part(pos,Vector3(0.426,0.461,0.426),"cb612e",Vector3.ZERO,1,2)
			for i in 9:
				part(pos+Vector3.UP*(i-4)*0.048,Vector3(0.448,0.032,0.448),"ee8945",Vector3.ZERO,1,2)
			for side in [-1,1]:
				part(pos+Vector3.UP*side*0.238,Vector3(0.554,0.052,0.554),oak,Vector3.ZERO,1)
			part(pos+Vector3.UP*0.268,Vector3(0.104,0.016,0.104),IRON,Vector3.ZERO,1)
		"glass","sounder":
			part(p+Vector3.UP*0.13,Vector3(0.54,0.26,0.51),WOOD)
			for y in [0.046,0.241]:
				part(p+Vector3.UP*y,Vector3(0.574,0.067,0.54),oak)
			if packing=="glass":
				for i in 6:
					var at := p+Vector3((i%3-1)*0.173,0.349,0.127*(2*(i/3)-1))
					part(at,Vector3(0.143,0.151,0.143),"429c89",Vector3.ZERO,1,2)
					part(at+Vector3.UP*0.077,Vector3(0.16,0.044,0.16),"80c6ab",Vector3.ZERO,1,2)
					part(at+Vector3.UP*0.12,Vector3(0.113,0.064,0.113),"50b8a2",Vector3.ZERO,1,2)
			else:
				part(p+Vector3.UP*0.296,Vector3(0.452,0.052,0.31),IRON)
				for x in [-0.13,0.014]:
					part(p+Vector3(x,0.402,0),Vector3(0.125,0.167,0.125),"b84c26",Vector3.ZERO,1,2)
					for y in [0.332,0.493]:
						part(p+Vector3(x,y,0),Vector3(0.139,0.026,0.139),BRASS,Vector3.ZERO,1)
				part(p+Vector3(0.152,0.431,0),Vector3(0.049,0.218,0.05),BRASS)
				part(p+Vector3(0,0.547,0),Vector3(0.392,0.03,0.054),IRON)
		"tin": roofing_tin(p)
		"stakes","timber","pipe":
			var metal := packing=="pipe"
			var rows := 3
			var cols := 4
			for row in rows:
				for col in cols:
					var w := 0.52/cols
					var h := 0.39/rows
					var at := p+Vector3((col+0.5)*w-0.26,(row+0.5)*h+0.01,0)
					var paint := ["c28149","e9ba77","b86d39"][(row+col)%3] as String
					if packing=="pipe":
						part(at,Vector3(0.126,0.61,0.126),"795335",Vector3(PI/2,0,0),1)
						part(at-Vector3.BACK*0.307,Vector3(0.093,0.008,0.093),"171415",Vector3(PI/2,0,0),1)
					elif packing=="stakes":
						at.z += 0.023*sin(row*2+col*4)
						part(at-Vector3.BACK*.253,Vector3(w-.013,h-.011,.104),"c0341b",Vector3.ZERO,0,67)
						part(at+Vector3.BACK*.052,Vector3(w-.013,h-.011,.506),paint)
					else:
						part(at,Vector3(w-0.013,h-0.011,0.61),paint)
			for side in [-1,1]:
				# Thin bands wrap the stack without filling the pipe interiors.
				for edge in [-1,1]:
					part(p+Vector3(0,0.205+edge*0.198,side*0.16),Vector3(0.53,0.018,0.048),BRASS if metal else IRON)
					part(p+Vector3(edge*0.259,0.205,side*0.16),Vector3(0.014,0.4,0.048),BRASS if metal else IRON)
		"barrel":
			cask(pos,0.535,0.559,"be8046",0.67,barrel_mark)
		"paper":
			for i in 4:
				var center := p+Vector3(0,0.056+i*0.114,0)
				part(center,Vector3(0.48,0.107,0.47),"f2d79d")
				part(center,Vector3(0.491,0.112,0.034),"993224")
				part(center,Vector3(0.037,0.113,0.476),"993224")
		"desk":
			for side in [-1,1]:
				for z in [-0.17,0.17]:
					part(p+Vector3(side*0.225,0.21,z),Vector3(0.053,0.42,0.05),WOOD)
			part(p+Vector3.UP*0.36,Vector3(0.51,0.085,0.41),WOOD)
			part(p+Vector3.UP*0.45,Vector3(0.57,0.058,0.49),oak)
			part(p+Vector3(0,0.48,-0.18),Vector3(0.32,0.014,0.035),IRON)
		"trees","peaches","pears","chiles":
			part(p+Vector3.UP*0.118,Vector3(0.49,0.227,0.39),"59371e")
			for i in 3:
				for side in [-1,1]:
					part(p+Vector3(0,0.048+i*0.092,side*0.211),Vector3(0.55,0.072,0.036),oak)
			for side in [-1,1]:
				part(p+Vector3(side*0.256,0.14,0),Vector3(0.044,0.28,0.407),WOOD)
			if packing=="trees":
				for i in 3:
					# Five alternating leaves around a slender leader. The two
					# crates carry six trees for the six holes beside the creek.
					var stem := p+Vector3(.144*(i-1),.22,.069*cos(i*3))
					var length := .385+.048*sin(i*2.1+(.4 if leading else 2.2))
					part(stem+Vector3.UP*(length*.5),Vector3(.019,length,.019),WOOD)
					for j in 5:
						var angle := 2.4*j+i*1.5+(.6 if leading else .1)
						var slope := .27+.085*j
						var blade := Vector3(.162-j*.012,.031,.081-j*.005)
						var root := stem+Vector3.UP*(length*(.38+j*.145))
						var rot := Vector3(.33*sin(i+j),angle,slope)
						var tip := Basis.from_euler(rot).x*blade.x
						part(root+tip*.46,blade,["507030","7c942c","4f7d31","99aa40","b3b449"][j],rot,2)
					part(stem+Vector3(0,.101,.008),Vector3(.038,.035,.04),"ca9b60")
				part(p+Vector3(.05,.15,-.234),Vector3(.19,.09,.014),"eed297",Vector3(0,0,-.08))
				part(p+Vector3(.05,.15,-.244),Vector3(.047,.047,.009),"b63b21",Vector3(0,0,.74))
			else:
				produce(p,leading)
		_:
			var trunk := packing=="trunk"
			part(pos,Vector3(0.56,0.56,0.53),"35454b" if trunk else "d9944e")
			for side in [-1,1]:
				part(pos+Vector3(0.207*side,0,0),Vector3(0.045,0.57,0.55),BRASS if trunk else WOOD)
				if packing=="case":
					part(pos+Vector3(0,0,-0.27),Vector3(0.039,0.659,0.025),WOOD,Vector3(0,0,0.67*side))
			if trunk:
				part(pos+Vector3.UP*0.118,Vector3(0.57,0.035,0.554),BRASS)
				part(pos+Vector3(0,0.079,-0.283),Vector3(0.108,0.152,0.025),IRON)
			if packing=="medicine":
				part(pos+Vector3(0,0,-0.271),Vector3(0.35,0.35,0.018),"fff0d2")
				for i in 2:
					part(pos+Vector3(0,0,-0.282),Vector3(0.075,0.269,0.01),"225168",Vector3(0,0,i*PI/2))

# Two battens seat the tin on the deck. Folded edges share one box
# so the gaps between layers cannot leak sky through a moving load.
func roofing_tin(base: Vector3):
	part(base+Vector3.UP*.210,Vector3(.506,.364,.61),"9ba5a6",Vector3.ZERO,0,TIN_LOAD)
	for z in [-.16,.16]:
		var foot := base+Vector3(0,0,z)
		part(foot+Vector3.UP*.014,Vector3(.546,.028,.072),"995222")
		for side in [-1,1]:
			part(foot+Vector3(.261*side,.21,0),Vector3(.016,.364,.044),"474144")
		part(foot+Vector3.UP*.401,Vector3(.538,.018,.044),"474144")
		part(foot+Vector3(.11,.417,0),Vector3(.067,.014,.056),BRASS)

# The short side of the crate faces the ramp. Keep the second cart's
# load slightly different without consuming any scenery random numbers.
func produce(p: Vector3, leading: bool):
	var turn := 1. if leading else -1.
	if packing=="chiles":
		# Two ranks of dried pods. The narrow ends curl back over the stems.
		for i in 8:
			var flip := turn if i%2 else -turn
			var pod := p+Vector3((i%4-1.5)*0.113,0.277+(i%3)*0.009,(i/4-0.5)*0.172)
			var tint: String = ["a92112","d43b16","922316","be2511"][i%4]
			part(pod,Vector3(0.085,0.080,0.134),tint,Vector3(0.21*flip,0.08,0),2)
			part(pod+Vector3(0.018,0.019,-0.064*flip),Vector3(0.044,0.049,0.093),tint,Vector3(0.42*flip,-0.52*flip,0),2)
			part(pod+Vector3(0,0.008,0.065*flip),Vector3(0.022,0.022,0.060),"7b8a2d",Vector3(-0.62*flip,0,0))
		return
	for i in 6:
		var center := p+Vector3((i%3-1)*0.147,0.29,(i/3-0.5)*0.17)
		var tilt := turn*(0.29 if i%2 else -0.32)
		if packing=="pears":
			var tint: String = ["9fa740","d8bd48","b8bc57"][i%3]
			var axis := Vector3.UP.rotated(Vector3.BACK,tilt)
			part(center,Vector3(0.14,0.14,0.146),tint,Vector3(0,i,tilt),2)
			part(center+axis*0.063,Vector3(0.089,0.12,0.096),tint,Vector3(0,0,tilt),2)
			part(center+axis*0.128,Vector3(0.014,0.056,0.014),"604020",Vector3(0,0,tilt*1.48))
		else:
			# A red cheek and a leaf at the cleft of each peach.
			var along := Vector3.RIGHT.rotated(Vector3.UP,tilt)
			for side in [-1,1]:
				part(center+along*0.022*side,Vector3(0.105,0.142,0.152),"ec993c" if side<0 else "df5932",Vector3(0,tilt,0.13*side),2)
			part(center+Vector3(tilt*0.067,0.074,0),Vector3(0.089,0.025,0.048),"537135",Vector3(0,i,tilt),2)
	if packing=="pears":
		# Pale folds of the Gazette tucked between the pears.
		for column in [-1,1]:
			part(p+Vector3(0.074*column,0.291,0),Vector3(0.009,0.122,0.374),"f7dfb0",Vector3(0.068*column,0,0))
			part(p+Vector3(0.084*column,0.351,0),Vector3(0.028,0.009,0.374),"c6b596",Vector3(0.068*column,0,-0.34*column))
	else:
		# Bent ash handle fastened to both end boards.
		for side in [-1,1]:
			part(p+Vector3(0.252*side,0.338,0),Vector3(0.029,0.19,0.046),"cb8741")
			part(p+Vector3(0.20*side,0.477,0),Vector3(0.029,0.153,0.046),"daa355",Vector3(0,0,side*PI/4))
		part(p+Vector3(0,0.529,0),Vector3(0.31,0.03,0.046),"d4a45b")

# North Row supplies. The presentation face points toward the loading
# platform (-Z). Each pair keeps its signature piece on the first cart.
func slates(p: Vector3, leading: bool):
	for i in 3:
		var center := p+Vector3(0,0.224,0.14-0.09*i)
		part(center,Vector3(0.517,0.446,0.079),"ca9052" if i==2 else WOOD)
		part(center+Vector3.FORWARD*0.042,Vector3(0.452,0.381,0.012),"223839")
	var chalk := "f8ebc4"
	var face := p+Vector3(0,0.24,-0.094)
	for i in (4 if leading else 3):
		part(face+Vector3((i-1.5)*0.07,0,0),Vector3(0.013,0.177,0.007),chalk,Vector3(0,0,0.08))
	if leading:
		part(face,Vector3(0.013,0.341,0.008),chalk,Vector3(0,0,1.93))
	part(p+Vector3(0,0.06,-0.16),Vector3(0.462,0.12,0.194),"94512d")
	for i in 6:
		part(p+Vector3((i-2.5)*0.069,0.104,-0.16),Vector3(0.043,0.158+0.042*sin(i),0.043),chalk,Vector3(0,0,0.085*cos(i)),1)

func lens(p: Vector3, leading: bool):
	var axis := Vector3(-PI/2,0,0)
	var center := p+Vector3(0,0.342,0)
	part(p+Vector3.UP*0.054,Vector3(0.55,0.108,0.47),WOOD)
	for side in [-1,1]:
		part(p+Vector3(0.199*side,0.152,0),Vector3(0.078,0.156,0.329),"b37641")
	part(center,Vector3(0.476,0.25,0.476),"28413d",axis,1)
	for side in [-1,1]:
		part(center+Vector3.BACK*side*0.112,Vector3(0.503,0.063,0.503),BRASS,axis,1)
	part(center+Vector3.FORWARD*0.145,Vector3(0.44,0.017,0.44),IRON,axis,1)
	part(center+Vector3.FORWARD*0.155,Vector3(0.399,0.014,0.399),"427988" if leading else "508978",axis,1,27)
	for i in 6:
		var a := TAU*i/6
		part(center+Vector3(0.234*cos(a),0.234*sin(a),-0.147),Vector3(0.022,0.016,0.022),IRON,axis,1)

func grafting_tools(p: Vector3, leading: bool):
	part(p+Vector3.UP*0.066,Vector3(0.55,0.132,0.496),WOOD)
	part(p+Vector3(0,0.319,0.118),Vector3(0.54,0.438,0.083),"c4874c")
	part(p+Vector3(0,0.319,0.069),Vector3(0.493,0.39,0.022),"224737")
	for i in 3:
		var x := (i-1)*0.145
		part(p+Vector3(x,0.232,0.02),Vector3(0.065,0.169,0.064),"ad4c22" if leading else "e2b26c")
		for y in [0.189,0.264]:
			part(p+Vector3(x,y,-0.017),Vector3.ONE*0.019,BRASS)
		part(p+Vector3(x,0.319,0.02),Vector3(0.078,0.035,0.073),BRASS)
		part(p+Vector3(x,0.39,0.02),Vector3(0.059,0.111,0.024),"c1b5a2")
		part(p+Vector3(x+0.019,0.458,0.02),Vector3(0.043,0.071,0.024),"c1b5a2",Vector3(0,0,-0.65))
	for side in [-1,1]:
		var spool := p+Vector3(side*0.129,0.195,-0.129)
		part(spool,Vector3(0.153,0.115,0.153),"ead298",Vector3.ZERO,1)
		for y in [-0.057,0.057]:
			part(spool+Vector3.UP*y,Vector3(0.181,0.014,0.181),"bd834c",Vector3.ZERO,1)

func beehive(p: Vector3, leading: bool):
	part(p+Vector3.UP*0.024,Vector3(0.545,0.048,0.55),WOOD)
	part(p+Vector3(0,0.076,-0.215),Vector3(0.411,0.053,0.022),IRON)
	part(p+Vector3(0,0.073,0.023),Vector3(0.469,0.057,0.427),"ab6530")
	for i in 3:
		var tier := p+Vector3.UP*(0.163+0.129*i)
		part(tier,Vector3(0.494,0.123,0.46),"efb63c" if leading else "eac787")
		part(tier+Vector3.FORWARD*0.231,Vector3(0.177,0.036,0.014),"6c381d")
		part(tier+Vector3(0,0.026,-0.248),Vector3(0.212,0.025,0.051),"ad6029")
	part(p+Vector3.UP*0.499,Vector3(0.54,0.043,0.508),"265b50")
	for side in [-1,1]:
		part(p+Vector3(0.191*side,0.282,0),Vector3(0.028,0.531,0.523),"693325")

func red_lantern(p: Vector3):
	var red := "a52c1d"
	for ring in [[0.047,0.094,0.394,red],[0.109,0.046,0.346,BRASS],
			[0.251,0.244,0.281,"cf2416"],[0.39,0.049,0.362,red],
			[0.434,0.046,0.251,IRON],[0.473,0.038,0.203,red]]:
		part(p+Vector3.UP*ring[0],Vector3(ring[2],ring[1],ring[2]),ring[3],Vector3.ZERO,1)
	for y in [0.156,0.332]:
		part(p+Vector3.UP*y,Vector3(0.296,0.016,0.296),BRASS,Vector3.ZERO,1)
	for side in [-1,1]:
		part(p+Vector3(0.185*side,0.255,0),Vector3(0.033,0.346,0.048),red)
		part(p+Vector3(0.124*side,0.512,0),Vector3(0.024,0.269,0.024),IRON,Vector3(0,0,side*0.514))
		for depth in [-1,1]:
			part(p+Vector3(side*0.087,0.252,depth*0.127),Vector3(0.015,0.256,0.015),IRON)
	part(p+Vector3.UP*0.626,Vector3(0.154,0.025,0.025),WOOD)

func clock_spring(p: Vector3, leading: bool):
	var axis := Vector3(-PI/2,0,0)
	var center := p+Vector3(0,0.319,0)
	part(p+Vector3.UP*0.042,Vector3(0.549,0.084,0.507),WOOD)
	part(center,Vector3(0.509,0.181,0.509),BRASS,axis,1)
	part(center+Vector3.FORWARD*0.092,Vector3(0.467,0.015,0.467),IRON,axis,1,28)
	part(center+Vector3.FORWARD*0.118,Vector3(0.081,0.07,0.081),BRASS,axis,1)
	part(center+Vector3.FORWARD*0.16,Vector3.ONE*0.029,IRON)
	for side in [-1,1]:
		part(p+Vector3(0.202*side,0.134,0),Vector3(0.086,0.109,0.364),"b87941")
	var key := p+Vector3(0.127 if leading else -0.127,0.111,-0.19)
	part(key,Vector3(0.142,0.037,0.038),BRASS)
	part(key+Vector3.UP*0.052,Vector3(0.033,0.101,0.033),BRASS)

func hand_press(p: Vector3, motion: Variant = null):
	var enamel := "20433c"
	part(p+Vector3.UP*0.045,Vector3(0.55,0.09,0.48),WOOD)
	part(p+Vector3.UP*0.104,Vector3(0.51,0.046,0.41),IRON)
	for side in [-1,1]:
		var foot := p+Vector3(0.209*side,0,0.034)
		part(foot+Vector3.UP*0.35,Vector3(0.057,0.47,0.088),enamel)
		for y in [0.157,0.542]:
			part(foot+Vector3.UP*y,Vector3(0.081,0.047,0.11),BRASS)
		part(foot+Vector3(0,0.199,-0.09),Vector3(0.041,0.235,0.049),enamel,Vector3(0.76,0,0))
	part(p+Vector3(0,0.594,0.034),Vector3(0.51,0.089,0.123),enamel)
	part(p+Vector3(0,0.59,-0.034),Vector3(0.24,0.032,0.014),BRASS)
	part(p+Vector3(0,0.215,-0.049),Vector3(0.35,0.066,0.43),IRON)
	part(p+Vector3(0,0.259,-0.058),Vector3(0.31,0.024,0.393),"ffe4b4")
	part(p+Vector3(0,0.395,0.034),Vector3(0.32,0.061,0.31),enamel)
	part(p+Vector3(0,0.504,0.034),Vector3(0.085,0.178,0.085),IRON,Vector3.ZERO,1)
	part(p+Vector3(0,0.444,0.034),Vector3(0.151,0.041,0.151),BRASS,Vector3.ZERO,1)
	if motion!=null:
		for key in [[0,-1],[1,-2],[1,-1]]:
			var row: Array = groups[key[0]]
			motion.append([key[0],row.size()+key[1],row[key[1]][0]])
	part(p+Vector3(0,0.483,-0.084),Vector3(0.048,0.284,0.048),BRASS,Vector3(PI/2,0,0),1)
	part(p+Vector3(0,0.483,-0.229),Vector3(0.108,0.064,0.108),"973521",Vector3(PI/2,0,0),1)

func type_case(p: Vector3):
	part(p+Vector3.UP*0.167,Vector3(0.548,0.334,0.452),WOOD)
	for i in 3:
		var drawer := p+Vector3(0,0.064+i*0.1,-0.235)
		part(drawer,Vector3(0.503,0.087,0.022),"bb6733")
		for side in [-1,1]:
			part(drawer+Vector3(0.15*side,0,-0.023),Vector3(0.081,0.032,0.032),BRASS)
	for i in 5:
		part(p+Vector3((i-2)*0.134,0.365,0),Vector3(0.018,0.076,0.461),"cf9250")
	for j in 4:
		part(p+Vector3(0,0.365,(j-1.5)*0.148),Vector3(0.55,0.076,0.018),"cf9250")
	for i in 12:
		var tray := p+Vector3((i%4-1.5)*0.134,0.355,(i/4-1)*0.148)
		part(tray,Vector3(0.103,0.051,0.103),"938a7b" if i%3 else "46434a",Vector3.ZERO,0,2)

func cider_mill(p: Vector3):
	part(p+Vector3.UP*0.041,Vector3(0.57,0.082,0.48),WOOD)
	for side in [-1,1]:
		part(p+Vector3(side*0.24,0.314,0),Vector3(0.062,0.49,0.104),"9a321d")
		part(p+Vector3(side*0.24,0.556,-0.061),Vector3(0.036,0.035,0.036),BRASS)
	part(p+Vector3.UP*0.559,Vector3(0.568,0.076,0.108),"9a321d")
	part(p+Vector3.UP*0.247,Vector3(0.348,0.33,0.348),WOOD,Vector3.ZERO,1)
	for i in 12:
		var a := i*TAU/12
		part(p+Vector3(0.177*sin(a),0.248,0.177*cos(a)),Vector3(0.086,0.33,0.024),"d48d48",Vector3(0,a,0))
	for h in [0.137,0.356]:
		part(p+Vector3.UP*h,Vector3(0.398,0.036,0.398),IRON,Vector3.ZERO,1)
	part(p+Vector3.UP*0.423,Vector3(0.335,0.036,0.335),"eabc76",Vector3.ZERO,1)
	part(p+Vector3.UP*0.544,Vector3(0.064,0.21,0.064),IRON,Vector3.ZERO,1)
	part(p+Vector3.UP*0.635,Vector3(0.41,0.035,0.035),BRASS)
	part(p+Vector3(0,0.108,-0.223),Vector3(0.078,0.046,0.118),IRON)

func mill_basket(p: Vector3):
	part(p+Vector3.UP*0.176,Vector3(0.49,0.35,0.49),"c47c39",Vector3.ZERO,1)
	for y in [0.054,0.279,0.344]:
		part(p+Vector3.UP*y,Vector3(0.517,0.036,0.517),WOOD,Vector3.ZERO,1)
	for i in 8:
		var a := i*TAU/8
		part(p+Vector3(0.166*sin(a),0.369,0.166*cos(a)),Vector3.ONE*0.132,"b52f14" if i%3 else "e29322",Vector3.ZERO,2)
	for i in 3:
		var a := i*TAU/3
		part(p+Vector3(0.078*sin(a),0.444,0.078*cos(a)),Vector3.ONE*0.148,"d74312",Vector3.ZERO,2)

func cornet(p: Vector3):
	# Open traveling case with velvet lining, bell and three piston valves.
	part(p+Vector3.UP*0.113,Vector3(0.566,0.226,0.396),IRON)
	part(p+Vector3.UP*0.225,Vector3(0.535,0.027,0.365),"8d1c29")
	part(p+Vector3(0,0.384,0.181),Vector3(0.564,0.337,0.036),IRON)
	part(p+Vector3(0,0.384,0.159),Vector3(0.515,0.29,0.017),"802031")
	for side in [-1,1]:
		part(p+Vector3(0.206*side,0.181,-0.204),Vector3(0.039,0.073,0.02),BRASS)
	var axis := Vector3(0,0,PI/2)
	for y in [0.261,0.332]:
		part(p+Vector3(0.031,y,0),Vector3(0.037,0.358,0.037),BRASS,axis,1)
	part(p+Vector3(0.201,0.299,0),Vector3(0.047,0.105,0.047),BRASS,Vector3.ZERO,1)
	for i in 3:
		var valve := p+Vector3(i*0.061,0.334,0)
		part(valve,Vector3(0.046,0.165,0.046),BRASS,Vector3.ZERO,1)
		part(valve+Vector3.UP*0.091,Vector3(0.046,0.021,0.046),"fff0ce",Vector3.ZERO,1)
	for i in 5:
		var d := 0.064+0.008*i*i
		part(p+Vector3(-0.148-0.025*i,0.332,0),Vector3(d,0.027,d),BRASS,axis,1)
	part(p+Vector3(-0.263,0.332,0),Vector3(0.15,0.007,0.15),"693517",axis,1)

func drum(p: Vector3):
	part(p+Vector3.UP*0.193,Vector3(0.458,0.374,0.458),"9a271e",Vector3.ZERO,1,2)
	for y in [0.027,0.353]:
		part(p+Vector3.UP*y,Vector3(0.503,0.048,0.503),BRASS,Vector3.ZERO,1)
	part(p+Vector3.UP*0.381,Vector3(0.454,0.018,0.454),"f4d39b",Vector3.ZERO,1)
	for i in 12:
		var a := i*TAU/12
		part(p+Vector3(0.236*sin(a),0.189,0.236*cos(a)),Vector3(0.016,0.303,0.017),"ffe2ac",Vector3(0,a,0.382 if i%2 else -0.382))
	for side in [-1,1]:
		part(p+Vector3(0,0.402,0.065*side),Vector3(0.395,0.023,0.024),WOOD,Vector3(0,0.19*side,0))

func ink_kit(p: Vector3):
	part(p+Vector3.UP*0.094,Vector3(0.54,0.188,0.43),WOOD)
	for y in [0.036,0.172]:
		part(p+Vector3.UP*y,Vector3(0.569,0.052,0.458),"c5854d")
	for side in [-1,1]:
		var tin := p+Vector3(side*0.126,0.302,-0.069)
		part(tin,Vector3(0.218,0.234,0.218),IRON,Vector3.ZERO,1)
		part(tin,Vector3(0.221,0.128,0.221),"f6dfa6",Vector3.ZERO,1)
		part(tin+Vector3.UP*0.122,Vector3(0.23,0.028,0.23),BRASS,Vector3.ZERO,1)
		part(tin+Vector3.UP*0.14,Vector3(0.172,0.012,0.172),"a32c1b" if side==1 else IRON,Vector3.ZERO,1)
	var axle := p+Vector3(0,0.298,0.118)
	part(axle,Vector3(0.045,0.548,0.045),BRASS,Vector3(0,0,PI/2),1)
	part(axle,Vector3(0.138,0.353,0.138),"342528",Vector3(0,0,PI/2),1)
	for side in [-1,1]:
		part(axle+Vector3(0.212*side,-0.051,0),Vector3(0.037,0.122,0.054),IRON)

func truck(pos: Vector3) -> Array:
	var hub := pos-Vector3.UP*PIVOT
	part(hub+Vector3.UP*(DECK-RADIUS-0.026),Vector3(0.58,0.052,0.657),"b46534")
	for side in [-1,1]:
		part(hub+Vector3(0.304*side,0.096,0),Vector3(0.084,0.046,0.648),"822915")
	var wheels := [groups[0].size(),groups[1].size()]
	for side in [-1,1]:
		for end in [-1,1]:
			var wheel := hub+Vector3(Ramp.WIDTH*side,0,AXLE*end)
			part(wheel,Vector3(RADIUS*2,0.056,RADIUS*2),IRON,Vector3(0,0,PI/2),1)
			part(wheel+Vector3(side*0.031,0,0),Vector3(0.022,0.072,0.072),BRASS)
	return wheels

func ramp_progress(i: int, t: float) -> float:
	return Turn.eased(0.42,0.94,t) if i==2 else smoothstep(0.33,0.97,t)

func ramp_run(i: int, t: float) -> float:
	return lerpf(-0.26,1.32,ramp_progress(i,t))

# At first contact the truck is level. The rear reaches the toe and
# the front reaches the crest at full incline. It leaves the lip level.
const SPAN := AXLE*Ramp.RUN/Ramp.LENGTH
const JOINTS := [Ramp.TOE-AXLE,Ramp.TOE+SPAN,Ramp.CREST-SPAN,Ramp.RUN+AXLE]

func axle_sounds(pool, i: int, previous: float, current: float, car: Node3D, sill: Vector3):
	var start := ramp_run(i,previous)
	var end := ramp_run(i,current)
	for j in 4:
		if start<JOINTS[j] and JOINTS[j]<=end:
			var toe := sill-car.basis.z*Ramp.RUN-Vector3.UP*Ramp.RISE
			var pitch := 0.89+0.046*i+0.075*(j%2)
			pool.contact(toe if j<2 else sill,preload("res://audio/caster.wav"),pitch,-17 if j<2 else -19)

# A truck straddles each change of grade. Sample the two axle heights,
# then tilt the entire load about their midpoint, including tall saplings.
func truck_pose(i: int, t: float, car: Node3D, sill: Vector3) -> Transform3D:
	var start: Vector3 = actors[i][0]-Vector3.UP*PIVOT
	if docked: start = Vector3(dock_x+BAYS[i],Ramp.PLATFORM+RADIUS,3.76)
	var toe := sill-car.basis.z*Ramp.RUN
	toe.y = start.y
	var chord := toe-car.basis.z*0.26-start
	var turn := approaches[i]
	if not turn or not turn.chord.is_equal_approx(chord) or turn.yaw!=car.rotation.y:
		turn = Turn.new(chord,car.rotation.y,i==2,Ramp.WIDTH,AXLE,RADIUS)
		approaches[i] = turn
	var align := turn.progress(t)
	var run := ramp_run(i,t)
	var base := start+turn.offset(align)+car.basis.z*(run+0.26)
	# Project the rigid wheelbase onto the horizontal axis. Only the
	# transitions between grades need more than one correction.
	var span := AXLE
	for step in 7:
		var half_rise := (Ramp.lift(run+span)-Ramp.lift(run-span))*0.5
		var next := sqrt(AXLE*AXLE-half_rise*half_rise)
		if absf(next-span)<0.000001: break
		span = next
	var front := Ramp.lift(run+span)
	var back := Ramp.lift(run-span)
	var pitch := -atan2(front-back,2*span)
	base.y += (front+back)*0.5
	var basis := Basis(Vector3.UP,car.rotation.y*align)*Basis(Vector3.RIGHT,pitch)
	return Transform3D(basis,base+basis.y*PIVOT)

func hub_spin(run: float, pitch: float, offset: float) -> Basis:
	var z := run+offset*cos(pitch)
	var distance := Ramp.travel(z)-Ramp.travel(-0.26+offset)
	# Counteract the deck rotation. Both hubs on an axle share this turn.
	return Basis(Vector3.RIGHT,distance/RADIUS-pitch)

func roll(i: int, t: float, car: Node3D, sill: Vector3, inside := 0.):
	var frame := truck_pose(i,t,car,sill)
	if inside: frame.origin += car.basis.x*inside
	if i==0: lead_center = frame.origin
	var center := frame.origin-frame.basis.y*PIVOT
	var height := center.y-Ramp.PLATFORM-RADIUS
	shade(i,center,frame.basis.x,1.-smoothstep(0.,0.24,height))
	var run := ramp_run(i,t)
	var pitch := -asin(frame.basis.z.y)
	var lead := hub_spin(run,pitch,AXLE)
	var rear := hub_spin(run,pitch,-AXLE)
	var turn := approaches[i]
	var p := turn.progress(t)
	for slot in 4:
		var pivot := turn.centers[slot]-Vector3.UP*PIVOT
		var rotation := (rear if slot%2==0 else lead)*turn.caster(slot,t,p)
		swivels[slot] = Transform3D(rotation,pivot-rotation*pivot)
	for piece in actors[i][2]:
		var local: Transform3D = piece[2]
		if piece[3]==4:
			var slot := 2*int(local.origin.x>0)+int(local.origin.z>0)
			local = swivels[slot]*local
		batches[piece[0]].set_instance_transform(piece[1],frame*local)
	# Lead the rope along the right runner, clear of the goods.
	var eye := frame*Vector3(-0.291,-PIVOT+0.096,0.265)
	var guide := sill+car.basis*Vector3(-0.534,0.156,0.355)
	var rope := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.001),eye)
	if t>0.18 and t<0.79:
		var span := guide-eye
		var direction := Basis(Quaternion(Vector3.UP,span.normalized()))
		rope = Transform3D(direction.scaled_local(Vector3(0.026,span.length(),0.026)),(eye+guide)*0.5)
	batches[0].set_instance_transform(lines[i],rope)

# Move the line one bay each time a cart clears the ramp. The phase is
# measured from the instant this cart reaches the floor, so a frame skip
# or a rebooking can reconstruct the whole queue without a motion history.
const BAY_PITCH := .91
static func queue_offset(seconds: float, steps: int, spacing: float, duration := .32) -> float:
	var bays := 0.
	for j in steps:
		bays += smoothstep(0.,duration,seconds-j*spacing)
	return bays*BAY_PITCH

# Reverse the home ramp solution, including each caster swivel.
func unload(car: Node3D, sill: Vector3, previous: float, seconds: float, pool):
	var three := actors.size()==3
	var spacing := .79 if three else 1.03
	var run := 1.19 if three else 1.58
	for i in actors.size():
		var age: float = seconds-.21-spacing*i
		var shift := queue_offset(-age,i,spacing)
		if previous>=0. and age<0. and shift==queue_offset(.21+spacing*i-previous,i,spacing): continue
		if previous>=0. and previous-.21-spacing*i>=run: continue
		var t := clampf(1.-age/run,0.,1.)
		if pool and previous>=0. and seconds-previous<=.125:
			axle_sounds(pool,i,t,minf(1.,t+(seconds-previous)/run),car,sill)
		roll(i,t,car,sill,shift)

# The north lift is level with the van and its upper landing. Reuse
# the booked load and its casters, stowing the ramp rope under the deck.
func on_lift(i: int, feet: Vector3, travel: float):
	var frame := Transform3D(Basis.IDENTITY,feet+Vector3.UP*(DECK+.28))
	if i==0: lead_center = frame.origin
	shade(i,feet,Vector3.RIGHT,1.)
	var spin := Basis(Vector3.RIGHT,-travel/RADIUS)
	for piece in actors[i][2]:
		var local: Transform3D = piece[2]
		if piece[3]==4:
			var center := Vector3(signf(local.origin.x)*Ramp.WIDTH,-PIVOT,signf(local.origin.z)*AXLE)
			local = Transform3D(spin,center-spin*center)*local
		batches[piece[0]].set_instance_transform(piece[1],frame*local)
	batches[0].set_instance_transform(lines[i],Transform3D(Basis.from_scale(Vector3.ONE*.001),feet))
