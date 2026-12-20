extends MeshInstance3D

# One local, unshadowed surface. All seed choices reuse the same pot profiles.
var tool: SurfaceTool

# Keep just the latest set across street rebuilds. Room occupancy, luggage
# and repeat visits change the hotel but leave the plants alone.
static var balcony_key := -1
static var balcony_mesh: ArrayMesh

func grow(garden):
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pots: Array = garden.pots()
	for i in 3:
		var foot := Vector3((i-1)*0.68,0,0)
		lathe(foot,[[0,0.155],[0.044,0.175],[0.28,0.224],[0.287,0.246],[0.353,0.246],[0.36,0.213],[0.318,0.209],[0.318,0]],["803d25","b25934","76361e","d27947","ed9560","793a21","493121"],16)
		for y in [0.082,0.25,0.32]:
			var r: float = 0.185 if y<0.1 else (0.22 if y<0.3 else 0.248)
			lathe(foot,[[y,r],[y+0.016,r+0.003]],["f5c68f" if y<0.3 else ["31546e","256557","7b3530"][i]],16)
		var key: int = pots[i]
		if key>=0 or garden.seed==i:
			for j in 5:
				var angle := j*2.4+i
				var base := foot+Vector3(0.12 if j else 0,0.32,0).rotated(Vector3.UP,angle)
				var growth := 1.0 if key>=0 else (0.57 if garden.helper>=0 else 0.23)
				var end := base+Vector3(0.125 if j else 0,0.67-j*0.077,0).rotated(Vector3.UP,angle)*growth
				stalk(base,end,angle,growth)
				if key>=0:
					flower(end,angle,i,Color(garden.COLORS[key]))
	mount(finish(),Vector3(3.03,0.341,5.52),26.0)

# The smaller hotel flowers share the platform garden's castings. Build
# at twice the scale so stalk, leaves and bloom shrink together.
func balcony(hotel):
	var key := 0
	for room in 3:
		if hotel.rooms[room]!=hotel.CLOSED:
			key |= (2 if hotel.stays[room] else 1) << (room*2)
	if key!=balcony_key:
		balcony_mesh = cast_balcony(hotel)
		balcony_key = key
	mount(balcony_mesh,Vector3.ZERO,23.)
	scale = Vector3.ONE*0.5

func cast_balcony(hotel) -> ArrayMesh:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for room in 3:
		if hotel.rooms[room]==hotel.CLOSED: continue
		var center := preload("res://keepsakes.gd").box(room)
		for j in 7:
			var angle := 2.4*j+room
			var base := center+Vector3((j-3)*0.119,0.104,0.03*cos(angle))
			var bud := base+Vector3(0.025*cos(angle),0.132+0.047*sin(j*4.2+room),0.033*sin(angle))
			stalk(base*2,bud*2,angle,1.06)
			if hotel.stays[room]:
				var color := Color(["ed422b","ffbf26","fff1cb"][room])
				flower(bud*2,0.76*sin(angle),room,color)
	return finish()

func finish() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.86
	tool.generate_normals()
	tool.index()
	tool.set_material(mat)
	var result := tool.commit()
	tool = null
	return result

func mount(plants: ArrayMesh, origin: Vector3, distance: float):
	name = "Planters"
	mesh = plants
	position = origin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = distance
	visibility_range_end_margin = 2.0

func face(a: Vector3,b: Vector3,c: Vector3,paint: Color):
	tool.set_color(paint.srgb_to_linear())
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

func lathe(pos: Vector3, rings: Array, colors: Array, steps: int):
	for j in steps:
		var a := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/steps)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/steps)
		for i in colors.size():
			var p := pos+Vector3.UP*float(rings[i][0])
			var q := pos+Vector3.UP*float(rings[i+1][0])
			var radius: float = rings[i][1]
			var rim: float = rings[i+1][1]
			var color := Color(colors[i])
			face(p+a*radius,p+b*radius,q+a*rim,color)
			if rim>0:
				face(q+a*rim,p+b*radius,q+b*rim,color)

func stalk(base: Vector3,end: Vector3,angle: float,size: float):
	for normal in [Vector3.RIGHT,Vector3.BACK]:
		var edge: Vector3 = normal*0.009
		face(base-edge,end-edge,end+edge,Color("577135"))
		face(base-edge,end+edge,base+edge,Color("577135"))
	for i in 6:
		var root := base.lerp(end,0.13+i*0.12)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.4)
		var mid := root+(axis*0.086+Vector3.UP*0.068)*size
		var tip := mid+(axis*0.081+Vector3.UP*0.013)*size
		for side in [-1,1]:
			var edge: Vector3 = mid+(axis.cross(Vector3.UP)*side*0.042-Vector3.UP*0.016)*size
			var green := Color("749443" if side==1 else "416539")
			face(root,mid,edge,green)
			face(mid,tip,edge,green)

func flower(pos: Vector3,angle: float,kind: int,paint: Color):
	var tilt := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,0.76)
	var count: int = [5,12,5][kind]
	for j in count:
		var axis := tilt*Basis(Vector3.UP,j*TAU/count)
		var width: float = [0.054,0.026,0.047][kind]
		var high: float = [0.067,0.024,0.033][kind]
		var mid := pos+axis*Vector3(0.065,0.009,0)
		var tip := pos+axis*Vector3(0.116,high,0)
		for side in [-1,1]:
			var edge := pos+axis*Vector3(0.074,high*0.75,side*width)
			var lip := pos+axis*Vector3(0.1,high,side*width*0.7)
			face(pos,mid,edge,paint.darkened(0.21))
			face(edge,mid,lip,paint)
			face(lip,mid,tip,paint.lightened(0.14))
		face(pos+tilt.y*0.032,pos+axis.x*0.034+tilt.y*0.01,pos+tilt.y*0.01+(tilt*Basis(Vector3.UP,(j+1)*TAU/count)).x*0.034,Color("683720" if kind==0 else "ffc736"))

func plank(p: Vector3, size: Vector3, paint: String):
	var c := Color(paint)
	for axis in 3:
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var h := Vector3.ZERO
		h[axis] = size[axis]*.5
		a[(axis+1)%3] = size[(axis+1)%3]*.5
		b[(axis+2)%3] = size[(axis+2)%3]*.5
		for side in [-1,1]:
			var q: Vector3 = p+h*side
			var color := c.lightened(.13) if axis==1 else c
			face(q-a-b,q-a+b,q+a+b,color)
			face(q-a-b,q+a+b,q+a-b,color)

# A pair of nursery pots between the porch and the first garden urn.
const PIPS := Vector3(1.835,.341,5.55)
var pip_mask := -1

var packed_fruit := []

func sprout(dates: Array, fruit: Array):
	var key := int(dates[0]>0)+2*int(dates[1]>0)
	if pip_mask==key and packed_fruit==fruit: return
	packed_fruit = fruit.duplicate()
	pip_mask = key
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var foot := Vector3((i-.5)*.214,0,0)
		var band := "af3823" if i==0 else "204968"
		lathe(foot,[[0,.062],[.125,.087],[.13,.096],[.14,.096],[.155,.096],[.159,.081],[.14,.08],[.14,0]],
			["ab582d","743518","efbb78",band,"e28448","804329","48291d"],16)
		lathe(foot,[[.035,.07],[.04,.071]],["f1b679"],16)
		for j in 27:
			var mote := Vector3(.012+j*.0023,.14,0).rotated(Vector3.UP,j*2.4)
			var edge := Vector3(.005,0,.002).rotated(Vector3.UP,j*1.3)
			face(foot+mote-edge,foot+mote+edge,foot+mote+Vector3(.003,.004,.004),Color("965c32"))
		if dates[i]:
			var stem := foot+Vector3.UP*.14
			apple_shoot(stem,i)
			if i==0:
				# A bent copper feed with a glass bead at its mouth.
				var pipe := foot+Vector3(.048,0,-.045)
				lathe(pipe,[[.139,.006],[.225,.006],[.229,.004],[.229,0]],["ad522b","eea055","814129"],8)
				plank(pipe+Vector3(0,.224,.024),Vector3(.011,.011,.048),"cc7236")
				lathe(pipe+Vector3.BACK*.046,[[.191,.002],[.197,.006],[.21,.003],[.21,.007],[.229,.007],[.229,0]],
					["82bdcb","b7ebee","6a321e","c66831","ffb575"],8)
			else:
				for j in 28:
					var axis := Vector3.RIGHT.rotated(Vector3.UP,2.4*j)
					var center := stem+axis*(.026+.002*(j%17))+Vector3.UP*(.002+.0004*j)
					var end := axis.cross(Vector3.UP)*.024
					var edge := axis*.004
					var hay := Color(["efb35e","c0883e","f6d485"][j%3])
					face(center-end,center+edge,center+end,hay)
					face(center-end,center+end,center-edge,hay)
	if fruit.size(): picking_basket(fruit)
	mount(finish(),PIPS,10.)

# Each apple leaf folds along a pale vein. Older leaves bow down
# while the smaller pair at the growing tip still point upwards.
func apple_shoot(base: Vector3, index: int):
	var height := .262-.036*index
	lathe(base,[[0,.008],[height*.5,.005],[height,.002]],["675128","749338"],7)
	for i in 6:
		var root := base+Vector3.UP*height*(.30+.14*i)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,index*PI+i*2.4)
		var wing := axis.cross(Vector3.UP)
		var reach := .117-.007*i
		var slope := .48+.13*i
		var skin := Color(["4b7635","5a8437","618f34","638c39","819d36","9cae3d"][i])
		var start := root
		var edges := [root,root]
		for step in range(1,7):
			var t := float(step)/6.
			var width := sin(PI*t)*reach*.29
			var mid := root+axis*reach*t+Vector3.UP*reach*t*(slope-.39*t)
			for j in 2:
				var edge := mid+(wing*(2*j-1)-Vector3.UP*.39)*width
				var color := skin if j else skin.darkened(.13)
				if step>1: face(start,edges[j],mid,color)
				if step<6: face(mid,edges[j],edge,color)
				edges[j] = edge
			start = mid
		var vein := root+(axis+Vector3.UP*(slope-.28))*reach*.72
		face(root-wing*.0015,root+wing*.0015,vein+Vector3.UP*.001,skin.lightened(.4))

# Keep the bentwood punnet and its contents in the nursery's single draw.
func picking_basket(fruit: Array):
	const Orchard = preload("res://orchard.gd")
	var c := Vector3(.093,0,.195)
	plank(c+Vector3.UP*.006,Vector3(.23,.012,.157),"894529")
	for side in [-1,1]:
		for j in 3:
			var y := .019+j*.017
			var wood := "cd8849" if j!=1 else "ae632f"
			plank(c+Vector3(0,y,.075*side),Vector3(.226,.015,.006),wood)
			plank(c+Vector3(.112*side,y,0),Vector3(.006,.015,.145),wood)
		for end in [-1,1]:
			plank(c+Vector3(.098*side,.036,.079*end),Vector3(.013,.065,.005),"e6b06d")
		plank(c+Vector3(0,.063,.076*side),Vector3(.234,.008,.009),"edd296")
	for j in fruit.size():
		var p := c+Vector3(.07*(j%3-1),.012,.068*(j/3-.5))
		var skin := Color(Orchard.COLOR[fruit[j]])
		lathe(p,[[0,.012],[.006,.022],[.026,.032],[.044,.033],[.056,.027],[.062,.013],[.056,0]],
			[skin.darkened(.3),skin.darkened(.12),skin,skin,skin.lightened(.14),skin.darkened(.28)],12)
		plank(p+Vector3.UP*.066,Vector3(.004,.018,.004),"51311d")
		var bud := p+Vector3.UP*.071
		var end := bud+Vector3(.026,.009,0).rotated(Vector3.UP,j*2.4)
		var mid := bud.lerp(end,.5)+Vector3.UP*.005
		var wing := (end-bud).cross(Vector3.UP)*.32
		face(bud,mid+wing,end,Color("688638"))
		face(bud,end,mid-wing,Color("819939"))
