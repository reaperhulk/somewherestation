extends RefCounted

# Millimetres on the miniature sign. Each cut uses the coach's box batch.
const INK := "243a3f"
const CREAM := "ffe0a0"
const RED := "b72e21"
const LEAF := "6d9f42"
const WOOD := "b76b32"
const BLUE := "79c3d7"

static func cut(m,p,x,y,w,h,paint,turn := 0.,depth := 0):
	m.part(p+Vector3(x,y,depth*4)*.001,Vector3(w,h,5)*.001,paint,Vector3(0,0,turn))

static func mount(m,x: float,town: int,rank: int,loader: int,freight: bool):
	var p := Vector3(x,1.295,.627)
	cut(m,p,0,0,254,71,m.BRASS)
	cut(m,p,0,0,246,63,INK,0.,1)
	for side in [-1,1]:
		cut(m,p,side*95,0,39,4,m.BRASS,0.,2)
		cut(m,p,side*74,0,9,9,CREAM,PI/4,3)
	p.z += .009
	if not freight:
		cut(m,p,0,0,87,58,m.BRASS)
		cut(m,p,0,0,80,51,m.RIBBON[loader],0.,1)
		m.town_badge(p+Vector3.BACK*.011,loader,1.8)
		return
	match town:
		0: iron(m,p,rank)
		1: produce(m,p,rank)
		2: theatre(m,p,rank)

static func iron(m,p,rank):
	match rank:
		0: # Forge tongs
			for side in [-1,1]:
				cut(m,p,-13,0,94,6,CREAM,.28*side)
				cut(m,p,37,side*10,18,6,m.BRASS)
				cut(m,p,46,side*7,6,11,m.BRASS)
			cut(m,p,-13,0,10,10,RED,PI/4,1)
		1:
			cut(m,p,0,-18,90,9,m.BRASS)
			cut(m,p,0,3,43,38,CREAM)
			cut(m,p,0,3,17,17,RED,PI/4,1)
		2,4:
			for side in [-1,1]:
				cut(m,p,0,side*13,88,9,CREAM)
				for end in [-1,1]:
					if end==side or rank==4:
						cut(m,p,end*44,side*13,17,17,m.BRASS,PI/4)
						cut(m,p,end*44,side*13,7,7,INK,PI/4,1)
		3:
			cut(m,p,0,0,38,38,m.BRASS,PI/4)
			cut(m,p,0,0,30,30,CREAM,PI/4,1)
			cut(m,p,0,7,4,16,INK,0.,2)
			cut(m,p,6,-3,14,4,RED,-.5,2)
		5:
			cut(m,p,0,1,6,48,CREAM)
			cut(m,p,0,-21,50,7,m.BRASS)
			cut(m,p,0,17,92,5,m.BRASS)
			for side in [-1,1]:
				cut(m,p,side*42,6,3,22,CREAM,0.,1)
				cut(m,p,side*42,-7,31,7,m.BRASS)

static func produce(m,p,rank):
	match rank:
		0,3:
			for i in 5:
				var x := (i-2)*19
				var paint := RED if not rank else "ffae52"
				cut(m,p,x,8,17,13,paint)
				cut(m,p,x,15,12,6,paint)
				if i%2: cut(m,p,x+3,21,11,5,LEAF,.36)
				cut(m,p,x-4,11,4,6,"ffb56c" if not rank else CREAM,-.3,1)
			for y in [-3,-16]: cut(m,p,0,y,103,11,WOOD,0.,1)
			for side in [-1,1]: cut(m,p,43*side,-10,7,27,CREAM,0.,2)
		1:
			for side in [-1,1]:
				cut(m,p,23*side,0,42,42,BLUE)
				cut(m,p,23*side-6,2,6,28,CREAM,-.48,1)
		2:
			for side in [-1,1]:
				cut(m,p,side*26,-13,30,21,WOOD)
				cut(m,p,side*26,9,5,26,LEAF)
				for leaf in [-1,1]: cut(m,p,side*26+leaf*10,14,22,10,LEAF,.45*leaf)
		4:
			for side in [-1,1]:
				cut(m,p,24*side,0,36,46,CREAM,.14*side)
				cut(m,p,24*side,0,14,14,LEAF,PI/4,1)
		5:
			cut(m,p,0,-4,58,38,CREAM)
			cut(m,p,0,20,35,10,CREAM)
			cut(m,p,0,14,31,6,RED,0.,1)
			cut(m,p,0,-5,9,22,WOOD,.34,1)

static func theatre(m,p,rank):
	match rank:
		0:
			for side in [-1,1]:
				cut(m,p,29*side,-3,32,28,"e5a654")
				cut(m,p,10*side,0,11,20,CREAM,.46*side,1)
				for i in 4: cut(m,p,29*side+(i-1.5)*8,16,6,17-i%2*5,CREAM)
				cut(m,p,29*side,-20,32,9,RED,0.,1)
		1:
			cut(m,p,0,0,105,47,BLUE)
			for side in [-1,1]:
				cut(m,p,side*34,-5,35,35,WOOD,0.,1)
				cut(m,p,side*34,11,36,6,RED,0.,2)
				cut(m,p,side*17,-16,11,14,RED,0.,2)
			cut(m,p,0,12,14,14,CREAM,PI/4,1)
		2:
			cut(m,p,0,-19,108,9,RED)
			for x in [-36,0,36]:
				cut(m,p,x,-7,23,15,m.BRASS)
				cut(m,p,x,10,17,17,CREAM,PI/4)
		3:
			for side in [-1,1]:
				cut(m,p,side*22,0,41,43,CREAM,side*.09)
				for y in [-9,1,11]: cut(m,p,side*22,y,26,3,INK,side*.09,1)
		4:
			cut(m,p,0,0,91,45,WOOD)
			for side in [-1,1]: cut(m,p,side*32,0,7,45,RED,0.,1)
			cut(m,p,0,5,91,5,m.BRASS,0.,1)
			cut(m,p,0,1,14,14,CREAM,0.,2)
		5:
			cut(m,p,0,21,107,5,m.BRASS)
			for side in [-1,1]:
				cut(m,p,side*34,-3,31,45,RED,-.25*side,1)
				cut(m,p,side*36,-6,35,6,CREAM,0.,2)
