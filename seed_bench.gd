extends "res://planters.gd"

# Keep the garden independent of the plaza and school batches. A new
# delivery changes just one small surface at each stop.
const CLINIC := Vector3(2.66,2.25,-13.19)
const SCHOOL := Vector3(24.74,-.012,1.56)
var stage := 0

func settle(town: Node3D, count: int, clinic: bool):
	if count==stage: return
	stage = count
	if not stage:
		mesh = null
		return
	if not get_parent(): town.add_child(self)
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for z in [-.138,.138]:
			plank(Vector3(side*.663,.153,z),Vector3(.082,.33,.075),"774329")
		plank(Vector3(0,.248,side*.134),Vector3(1.44,.086,.038),"985633")
		plank(Vector3(0,.33,side*.11),Vector3(1.61,.065,.212),"c78046")
	for i in 5:
		var p := Vector3((i-2)*.307,.363,.044*sin(5.*i))
		tin(p,i,clinic)
		if stage==1 and (clinic or i%2): continue
		var sunflower := i%2==int(clinic)
		var root := p+Vector3.UP*.187
		var angle := i*2.4+int(clinic)
		var size: float = [.0,.17,.31,.72,1.][stage]*(.84+.16*cos(angle))
		var tip := root+Vector3(.057*(i-2),1.02 if sunflower else .69,.058*cos(angle))*size
		stalk(root,tip,angle,size*1.19)
		if stage<3: continue
		if sunflower:
			if stage==4: sun(tip,.46*sin(angle),i)
			else: lathe(tip,[[-.061,.01],[.0,.059],[.04,0]],["628432","a2aa37"],8)
		else:
			for n in 3:
				var bud := root.lerp(tip,.49+.21*n)
				var end := bud+Vector3(.084*cos(angle+3*n),.046,.073)
				stalk(bud,end,angle,.22)
				if n==2 or stage==3:
					flower(end,.34*sin(angle),0,Color("ef4929" if clinic else "f68a32"))
				else:
					lathe(end,[[-.21,0],[-.162,.022],[-.04,.029],[0,.011]],["86a633","65902c","427033"],5)
	mount(finish(),CLINIC if clinic else SCHOOL,21.)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	name = "Seed bench"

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

func tin(p: Vector3, i: int, clinic: bool):
	var stripe: String = ["196069","a8351d","ce842e"][(i+int(clinic))%3]
	lathe(p,[[0,.104],[.013,.114],[.025,.109],[.043,.109],[.057,.109],[.152,.109],
		[.167,.109],[.196,.109],[.202,.116],[.216,.116],[.216,.101],[.187,.101],[.187,0]],
		["514540","a99e87","736454",stripe,"f2d699",stripe,"a19880","605449","d6c7a7","fff5cd","635342","442817"],12)
	var mark := p+Vector3(0,.103,.111)
	face(mark+Vector3.LEFT*.03,mark+Vector3.UP*.037,mark+Vector3.RIGHT*.03,Color(stripe))
	face(mark+Vector3.LEFT*.03,mark+Vector3.DOWN*.037,mark+Vector3.RIGHT*.03,Color(stripe))

func sun(p: Vector3, angle: float, index: int):
	var tilt := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,1.13+.17*cos(index))
	for j in 20:
		var axis := tilt*Basis(Vector3.UP,j*TAU/20)
		var rim := p+axis.x*.068
		var tip := p+axis*Vector3(.148+.015*sin(7*j),.021+.023*(j%2),0)
		var mid := rim.lerp(tip,.48)-axis.y*.009
		for side in [-1,1]:
			var edge: Vector3 = mid+axis.z*side*.025+axis.y*.019
			face(rim,edge,mid,Color("d9710d"))
			face(edge,tip,mid,Color("ffbd16" if side==1 else "ffdb35"))
		var next := p+(tilt*Basis(Vector3.UP,(j+1)*TAU/20)).x*.068
		face(p+tilt.y*.033,rim,next,Color("55260f" if j%2 else "6c3712"))
