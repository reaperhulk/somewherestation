extends "res://planters.gd"

# Each town keeps a single surface until it gets a new first delivery.
const SITES := [Vector3.ZERO,Vector3(20.18,-.012,1.94),Vector3(-2.12,2.25,-13.13)]
var places := []

func settle(items: Array, town: int):
	if items==places: return
	places = items
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := "236459" if town==1 else "ae4127"
	for side in [-1,1]:
		for z in [-.265,.265]:
			plank(Vector3(side*.837,.32,z),Vector3(.1,.66,.092),"744026")
		plank(Vector3(0,.53,side*.268),Vector3(1.67,.131,.065),"90502a")
		plank(Vector3(side*.84,.18,0),Vector3(.084,.087,.53),"ac6130")
	plank(Vector3(0,.18,0),Vector3(1.7,.07,.07),"753922")
	for j in 5:
		plank(Vector3(0,.631,(j-2)*.154),Vector3(2.06,.071,.151),["ca8146","bf7036","d99252"][j%3])
	# A striped runner hangs over the front until the third gift earns
	# a full checked tablecloth and the supper lantern.
	var feast := places.size()>=3
	var n := 17 if feast else 5
	for x in n:
		for z in 9:
			var ink: String = [trim,"ffedbe","d29b6a"][(x%2+z%2) if feast else int(x!=0 and x!=4)]
			# Only the upper face and the hanging edge are visible.
			var q := Vector3((x-(n-1)*.5)*.12,.675,(z-3)*.11)
			var a := Vector3.BACK*.055
			var b := Vector3.RIGHT*.06
			var dye := Color(ink).lightened(.13)
			if z>=7:
				q = Vector3(q.x,.62-(z-7)*.11,.385)
				a = Vector3.DOWN*.055
				dye = Color(ink)
			face(q-a-b,q-a+b,q+a+b,dye)
			face(q-a-b,q+a+b,q+a-b,dye)
	for i in places.size():
		var p := Vector3((i-(places.size()-1)*.5)*.359,.675,.076)
		match places[i]:
			0: chart(p)
			1: oats(p)
			2: cups(p,trim)
			3: books(p)
			4: rolls(p)
	if feast: lamp(Vector3(-.83,.675,-.247))
	mount(finish(),SITES[town],18.)
	name = "Supper table"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func chart(p: Vector3):
	plank(p,Vector3(.33,.014,.39),"ffe4a1")
	for j in 18:
		var x := .058*sin(j*.53)
		plank(p+Vector3(x,.009,(j-8)*.02),Vector3(.037,.003,.022),"368690")
		if j%2: plank(p+Vector3(x+.076,.009,(j-8)*.02),Vector3(.016,.003,.012),"923a21")
	for side in [-1,1]:
		plank(p+Vector3(.15*side,.018,0),Vector3(.031,.046,.39),"e7bd7a")

func oats(p: Vector3):
	lathe(p,[[0,.088],[.169,.13],[.17,.14],[.205,.141],[.205,.118],[.178,.117],[.178,0]],["ba5733","ffe4ac","df8348","f9b36b","913919","532b19"],12)
	for j in 11:
		var a := j*2.4
		var root := p+Vector3(.045*cos(a),.177,.045*sin(a))
		var tip := root+Vector3(.093*cos(a),.18+.097*cos(j*3.),.093*sin(a))
		stalk(root,tip,a,.36)
		lathe(tip,[[-.03,.006],[.022,.018],[.063,0]],["dba730","ffde68"],5)

func cups(p: Vector3, trim: String):
	for i in 2:
		var q := p+Vector3(.046 if i else -.052,0,.116 if i else -.11)
		lathe(q,[[0,.083],[.16,.094],[.16,.101],[.177,.101],[.177,.084],[.042,.078],[.042,0]],["b8cdd2",trim,trim,trim,"8ba7ae","5b727c"],14)
		for y in [.04,.135]: plank(q+Vector3(.112,y,0),Vector3(.071,.014,.024),trim)
		plank(q+Vector3(.144,.087,0),Vector3(.014,.105,.024),trim)

func books(p: Vector3):
	for i in 3:
		var q := p+Vector3(.018*sin(i*4),.034+i*.068,.019*i)
		var ink: String = ["74321c","194f50","bd3c24"][i]
		plank(q,Vector3(.25,.053,.32),"f5d59b")
		for y in [-.03,.03]: plank(q+Vector3.UP*y,Vector3(.27,.008,.34),ink)
		plank(q+Vector3(0,0,.163),Vector3(.27,.066,.015),ink)
		for x in [-.1,.1]: plank(q+Vector3(x,0,.172),Vector3(.013,.061,.005),"feb94c")
	plank(p+Vector3(0,.21,-.04),Vector3(.158,.008,.086),"fce499")

func rolls(p: Vector3):
	lathe(p,[[0,.109],[.056,.173],[.062,.163],[.024,.103],[.024,0]],["ad5127","2e8382","f7deb3","f9dfba"],16)
	for i in 3:
		var q := p+Vector3(.083*cos(i*TAU/3),.034,.083*sin(i*TAU/3))
		lathe(q,[[0,.047],[.031,.071],[.073,.059],[.09,0]],["b75b1e","e48630","f4ac4a"],10)
		plank(q+Vector3.UP*.089,Vector3(.066,.008,.013),"ffdda0")

func lamp(p: Vector3):
	lathe(p,[[0,.089],[.064,.101],[.105,.054],[.217,.073],[.298,.051],[.3,.104],[.36,.058],[.396,.059],[.396,0]],["5e2922","af4021","ffac29","fff2a0","6e3020","773422","442520","482717"],12)
	for side in [-1,1]: plank(p+Vector3(side*.084,.18,0),Vector3(.018,.255,.021),"693426")
