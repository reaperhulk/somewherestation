extends RefCounted

# Each direction has its own story. The home school never sends to itself.
const TITLES := ["","Peach seedling","Miners’ flag","Mule’s tag","","Ribbon tree","Tin whistle","Wooden peach",""]
const NOTES := [
	"",
	"The cook punched a hole in the pail for drainage. One morning there was a root in the saucer.",
	"On Friday we waved twice. The band struck up before the last ore car crossed the bridge.",
	"He ate the string. His name is on the stable door now, just above his ears.",
	"",
	"By spring the ribbon wouldn’t reach around the trunk. The teacher let us put the first knot in her sewing box.",
	"We blew once from the bridge. Two short whistles came back from the cut, then two more from the canyon wall.",
	"The doll has had the same peach in her lap all winter. The paint is wearing off where we pass it round.",
	""
]
const WHITE := "ffe6ae"
const LEAF := "60992a"
const BLUE := "245497"
const GOLD := "ffb529"
const DARK := "402224"
const RED := "c52e22"
const FACE := Vector3(PI/2,0,0)

# Measurements are in thousandths of a model unit. Keep the plinth
# clear of the cargo and the envelope seals on the front rail.
static func build(m,origin: Vector3,id: int,paint: String):
	var piece := func(x,y,z,w,h,d,color,shape:=0,turn:=Vector3.ZERO):
		m.part(origin+Vector3(x,y,z)*.001,Vector3(w,h,d)*.001,color,turn,shape)
	piece.call(0,3,-19,62,6,44,paint)
	piece.call(0,4,0,78,8,70,paint,1)
	piece.call(0,9,0,72,3,65,WHITE,1)
	match id:
		1:
			piece.call(0,30,0,49,39,49,"49889a",1)
			for h in [14,48]: piece.call(0,h,0,54,5,54,WHITE,1)
			piece.call(0,51,0,44,3,44,DARK,1)
			piece.call(0,71,0,5,42,5,"784536",1)
			for side in [-1,1]:
				piece.call(side*14,78+side*7,0,38,14,21,LEAF if side>0 else "94be39",2,Vector3(0,0,.54*side))
				piece.call(side*24,38,0,6,8,8,m.BRASS,2)
			piece.call(0,29,24,14,4,14,RED,1,FACE)
		2:
			piece.call(-26,57,0,6,95,6,m.WOOD,1)
			piece.call(-26,107,0,13,13,13,m.BRASS,2)
			piece.call(5,78,0,57,37,5,BLUE)
			for y in [60,96]: piece.call(5,y,0,57,3,6,WHITE)
			for n in 5:
				var a := n*TAU/5
				piece.call(4-5*sin(a),78+5*cos(a),4,6,17,2,GOLD,0,Vector3(0,0,a))
		3:
			piece.call(0,34,0,53,48,39,"915337",2)
			for side in [-1,1]:
				piece.call(side*14,84,0,14,43,12,"855134",2,Vector3(0,0,-side*.25))
				piece.call(side*14,84,4,7,32,7,"ea9874",2,Vector3(0,0,-side*.25))
			piece.call(0,62,0,51,49,40,"a3643a",2)
			piece.call(0,51,15,46,23,29,"f5cb8a",2)
			for side in [-1,1]:
				piece.call(side*10,68,18,6,8,5,DARK,2)
				piece.call(side*10-1,69,20,2,2,2,WHITE,2)
				piece.call(side*9,53,28,4,5,4,DARK,2)
			piece.call(0,31,0,55,8,41,RED,1)
			piece.call(0,26,22,14,4,14,m.BRASS,1,FACE)
			piece.call(0,26,24,5,2,5,DARK,1,FACE)
			for n in [-1,0,1]: piece.call(n*5,82,11,7,16,8,DARK,2,Vector3(0,0,.32))
		5:
			piece.call(0,37,0,11,54,11,m.WOOD,1)
			for side in [-1,1]:
				piece.call(side*16,65,0,43,43,42,LEAF,2)
				piece.call(side*19,64,20,11,12,10,RED,2)
				piece.call(side*8,38,7,21,10,8,GOLD,2,Vector3(0,0,side*.45))
				piece.call(side*6,29,7,6,21,3,GOLD,0,Vector3(0,0,side*.48))
			piece.call(0,84,0,45,44,46,"99b533",2)
			piece.call(-5,83,22,13,13,12,RED,2)
		6:
			piece.call(0,23,0,41,25,41,RED,1)
			piece.call(0,59,0,33,48,33,"76aabb",1)
			for y in [36,77,101]: piece.call(0,y,0,44,5,44,m.BRASS,1)
			piece.call(0,89,0,12,21,12,DARK,1)
			piece.call(0,97,0,36,10,36,"76aabb",1)
			piece.call(0,106,0,13,8,13,RED,1)
			for y in [48,60]: piece.call(0,y,16,7,4,7,DARK,1,FACE)
		7:
			piece.call(0,16,0,53,11,53,BLUE,1)
			for side in [-1,1]:
				piece.call(9*side,48,0,54,61,56,"ffab38" if side<0 else "ef5b25",2,Vector3(0,0,-.16*side))
			piece.call(1,82,0,7,22,7,m.WOOD,1,Vector3(0,0,.3))
			piece.call(16,86,0,37,11,20,LEAF,2,Vector3(0,0,.4))
