extends RefCounted

# Each painted miniature fits one 150 mm berth on the model. Build only
# selected loads and keep the three lists in skiff-local coordinates.
const CREAM := "ffedba"
const INK := "291916"
const RED := "b62319"
const LEAF := "345727"
const GOLD := "ffb332"
var recipes := {}
var parts: Array

func piece(p: Vector3, size: Vector3, paint: String, shape := 2, angles := Vector3.ZERO):
	var pose := Transform3D(Basis.from_euler(angles).scaled_local(size*.001),p*.001)
	var tint := Color(paint) if shape==2 else preload("res://model.gd").linear_paint(paint)
	parts[shape].append([pose,tint,Color(0.,pose.origin.x,pose.origin.z,1.)])

func rod(a: Vector3, b: Vector3, width: float, paint: String):
	var delta := b-a
	piece((a+b)*.5,Vector3(width,delta.length(),width),paint,0,Basis(Quaternion(Vector3.UP,delta.normalized())).get_euler())

func disc(y: float, width: float, height: float, paint: String):
	piece(Vector3(0,y,0),Vector3(width,height,width),paint,1)

func pet(kind: String):
	var coat: String = {"Fox":"da551d","Dog":"bd6e2f","Cat":"566071","Mouse":"968071","Goat":"f0dcc4"}[kind]
	var mark: String = {"Fox":INK,"Dog":"502c1e","Cat":CREAM,"Mouse":"e99181","Goat":"804528"}[kind]
	var mouse := kind=="Mouse"
	var goat := kind=="Goat"
	var head := Vector3(0,83 if mouse else (133 if goat else 107),16)
	var height := head.y
	# Silhouette of a sitting animal, with hindquarters behind the bib.
	piece(Vector3(0,height*.47,-10),Vector3(87,height*.89,82),coat)
	piece(Vector3(0,height*.47,17),Vector3(62,height*.74,46),CREAM)
	piece(head,Vector3(93,77,75),coat)
	for s in [-1,1]:
		piece(Vector3(26*s,12,26),Vector3(31,24,37),mark if not goat else INK)
		piece(head+Vector3(20*s,3,32),Vector3(11,13,9),INK)
		if goat:
			rod(head+Vector3(23*s,24,0),head+Vector3(31*s,61,-17),11,"a67d48")
			piece(head+Vector3(47*s,14,-2),Vector3(45,18,26),mark,2,Vector3(0,0,.43*s))
		elif mouse:
			piece(head+Vector3(33*s,29,0),Vector3(54,55,21),coat)
			piece(head+Vector3(33*s,29,7),Vector3(39,38,13),mark)
		elif kind=="Dog":
			piece(head+Vector3(43*s,-1,0),Vector3(26,70,47),mark,2,Vector3(0,0,.18*s))
		else:
			piece(head+Vector3(22*s,24,0),Vector3(38,38,22),coat,0,Vector3(0,0,.78))
			piece(head+Vector3(22*s,24,12),Vector3(19,19,3),mark,0,Vector3(0,0,.78))
	piece(head+Vector3(0,-14,31),Vector3(52,31,35),CREAM)
	piece(head+Vector3(0,-9,48),Vector3(17,12,10),mark if mouse else INK)
	if goat:
		piece(head+Vector3(0,-40,37),Vector3(21,40,14),mark)
	elif kind=="Fox":
		piece(Vector3(-43,52,-32),Vector3(36,89,41),coat,2,Vector3(-.21,0,.25))
		piece(Vector3(-53,80,-38),Vector3(31,40,33),CREAM)
	elif kind=="Dog":
		piece(Vector3(0,74,2),Vector3(85,19,76),RED)
		piece(Vector3(0,68,42),Vector3(16,16,7),GOLD)
	elif kind=="Cat":
		for x in [-13,0,13]: piece(head+Vector3(x,24,24),Vector3(7,22,9),INK)

func hen():
	piece(Vector3(0,49,-10),Vector3(106,88,102),CREAM)
	piece(Vector3(0,103,18),Vector3(68,84,64),"fff6d9")
	for side in [-1,1]:
		piece(Vector3(44*side,55,-8),Vector3(31,63,88),"d9934d",2,Vector3(-.51,0,0))
		piece(Vector3(20*side,109,42),Vector3(10,12,9),INK)
		piece(Vector3(19*side,7,24),Vector3(24,14,43),GOLD)
	for i in 3:
		piece(Vector3(0,143+6*(i%2),i*19),Vector3(18,32,23),RED)
	piece(Vector3(0,83,45),Vector3(19,31,18),RED)
	piece(Vector3(0,101,52),Vector3(28,15,25),GOLD,0,Vector3(0,.78,0))

func provisions(kind: String):
	match kind:
		"Grain":
			piece(Vector3(0,60,0),Vector3(122,120,118),"bf8750")
			disc(102,89,25,"dbad73")
			disc(96,94,7,"6a3b24")
			for i in 8:
				piece(Vector3(30*cos(TAU*i/8),114,30*sin(TAU*i/8)),Vector3(26,21,21),GOLD)
			piece(Vector3(0,118,0),Vector3(58,32,58),"fdd76d")
		"Cheese":
			disc(41,129,82,"f59c12")
			disc(82,128,6,"ffe070")
			for p in [Vector3(-30,54,54),Vector3(20,34,58),Vector3(19,84,36),Vector3(-22,84,-9)]:
				piece(p,Vector3(24,20,21),"b6600b")
		"Ants":
			# A sealed blue specimen tin with an enamel ant on the front.
			disc(55,108,110,"358483")
			disc(116,118,17,"c68736")
			piece(Vector3(0,56,52),Vector3(75,65,8),CREAM,0)
			for i in 3:
				var y := 40+16*i
				piece(Vector3(0,y,57),Vector3(19-i*3,17,6),INK)
				for s in [-1,1]: rod(Vector3(0,y,57),Vector3(24*s,y+(i-1)*8,57),4,INK)
		"Hat":
			disc(9,137,18,"d99a46")
			piece(Vector3(0,56,0),Vector3(90,98,88),"f2bd6b")
			disc(28,91,19,"63351b")
		"Map","Mail":
			var mail := kind=="Mail"
			piece(Vector3(0,51,0),Vector3(121,102,57),CREAM,0)
			if mail:
				for s in [-1,1]: rod(Vector3(57*s,102,31),Vector3(0,53,31),5,"ac764e")
				piece(Vector3(0,50,34),Vector3(29,29,9),RED)
			else:
				rod(Vector3(-37,7,31),Vector3(14,58,31),9,"28768d")
				rod(Vector3(14,58,31),Vector3(-7,100,31),9,"28768d")
				for s in [-1,1]: rod(Vector3(28+18*s,38,32),Vector3(28-18*s,14,32),6,RED)
		"Roses":
			disc(32,78,64,"9d4426")
			disc(61,91,14,"df7342")
			for i in 5:
				var p := Vector3(41*cos(i*TAU/5),106+14*(i%2),41*sin(i*TAU/5))
				rod(Vector3(0,58,0),p,10,LEAF)
				piece(p-Vector3.UP*16,Vector3(57,21,50),LEAF)
				piece(p,Vector3(46,43,44),RED if i%2 else "ec5342")
				piece(p+Vector3.UP*18,Vector3(22,11,22),GOLD)
		"Pie":
			disc(19,132,38,"697882")
			disc(42,141,15,"d78c32")
			disc(52,121,10,"912435")
			for i in [-1,0,1]:
				var span := 119 if i==0 else 93
				piece(Vector3(i*33,59,0),Vector3(14,9,span),"f3bd67",0)
				piece(Vector3(0,64,i*33),Vector3(span,8,14),"f3bd67",0)

func fetch(kind: String) -> Array:
	if not recipes.has(kind):
		parts = [[],[],[]]
		match kind:
			"Fox","Dog","Cat","Mouse","Goat": pet(kind)
			"Hen": hen()
			_: provisions(kind)
		recipes[kind] = parts
	return recipes[kind]
