extends "res://model.gd"

# Each pair of loads uses the same box batch. Repack it only when the
# manifest changes, including an amended booking while the ramp is down.
var packing := ""
var parcel := -1

func baggage():
	prepare("")

func prepare(request: String, book := -1):
	var style := "case"
	match request:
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
		"Apple barrels","Wildflower honey","Printer’s ink": style = "barrel"
		"Medical supplies": style = "medicine"
		"Dried red chiles","Winter pears","Peach baskets": style = "fruit"
		"Glass plates","Indigo cloth","Hand press","A printing press","Cider mill","Brass instruments": style = "trunk"
	if packing==style and parcel==book and style!="fruit":
		return
	parcel = book
	packing = style
	actors.clear()
	for x in [3.99,3.3]:
		var pos := Vector3(x,0.63,5.86)
		var first := [groups[0].size(),groups[1].size(),groups[2].size()]
		if parcel>=0 and actors.size()==1:
			book_crate(pos,parcel)
		else:
			load_parts(pos,request)
		var pieces := []
		for shape in 3:
			for j in range(first[shape],groups[shape].size()):
				var pose: Transform3D = groups[shape][j][0]
				pose.origin -= pos
				pieces.append([shape,j,pose,0])
		actors.append([pos,1.0,pieces])
	repack()

func book_crate(pos: Vector3, book: int):
	var base := pos-Vector3.UP*0.28
	part(base+Vector3.UP*0.152,Vector3(0.55,0.30,0.51),WOOD)
	part(base+Vector3.UP*0.303,Vector3(0.57,0.038,0.52),"cd8950")
	var cover: String = preload("res://library.gd").COVERS[book]
	part(base+Vector3.UP*0.401,Vector3(0.42,0.115,0.36),"ffe5ab")
	for y in [0.337,0.467]:
		part(base+Vector3.UP*y,Vector3(0.456,0.026,0.382),cover)
	part(base+Vector3(0,0.401,-0.186),Vector3(0.456,0.152,0.021),cover)
	for side in [-1,1]:
		part(base+Vector3(0.15*side,0.241,0),Vector3(0.032,0.486,0.522),"eabc79")
		part(base+Vector3(0.15*side,0.245,-0.267),Vector3(0.053,0.061,0.013),BRASS)

func load_parts(pos: Vector3, request: String):
	var p := pos-Vector3.UP*0.28
	var oak := "c28244"
	match packing:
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
		"stakes","timber","tin","pipe":
			var metal := packing in ["tin","pipe"]
			var rows := 5 if packing=="tin" else 3
			var cols := 1 if packing=="tin" else 4
			for row in rows:
				for col in cols:
					var w := 0.52/cols
					var h := 0.39/rows
					var at := p+Vector3((col+0.5)*w-0.26,(row+0.5)*h+0.01,0)
					var paint := ["c28149","e9ba77","b86d39"][(row+col)%3] as String
					if packing=="pipe":
						part(at,Vector3(0.126,0.61,0.126),"795335",Vector3(PI/2,0,0),1)
						part(at-Vector3.BACK*0.307,Vector3(0.093,0.008,0.093),"171415",Vector3(PI/2,0,0),1)
					else:
						if packing=="tin":
							paint = "c1b5a2"
						if packing=="stakes":
							at.z += 0.023*sin(row*2+col*4)
							part(at-Vector3.BACK*0.242,Vector3(w-0.006,h-0.006,0.061),"c0341b")
						part(at,Vector3(w-0.013,h-0.011,0.61),paint)
			for side in [-1,1]:
				# Thin bands wrap the stack without filling the pipe interiors.
				for edge in [-1,1]:
					part(p+Vector3(0,0.205+edge*0.198,side*0.16),Vector3(0.53,0.018,0.048),BRASS if metal else IRON)
					part(p+Vector3(edge*0.259,0.205,side*0.16),Vector3(0.014,0.4,0.048),BRASS if metal else IRON)
		"barrel":
			part(pos,Vector3(0.514,0.559,0.514),"b0703c",Vector3.ZERO,1)
			part(pos+Vector3.UP*0.286,Vector3(0.481,0.02,0.481),oak,Vector3.ZERO,1)
			for y in [-0.225,0,0.225]:
				part(pos+Vector3.UP*y,Vector3(0.535,0.042,0.535),IRON,Vector3.ZERO,1)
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
		"trees","fruit":
			part(p+Vector3.UP*0.118,Vector3(0.49,0.227,0.39),"59371e")
			for i in 3:
				for side in [-1,1]:
					part(p+Vector3(0,0.048+i*0.092,side*0.211),Vector3(0.55,0.072,0.036),oak)
			for side in [-1,1]:
				part(p+Vector3(side*0.256,0.14,0),Vector3(0.044,0.28,0.407),WOOD)
			if packing=="trees":
				for i in 3:
					var stem := p+Vector3(0.15*(i-1),0.22,0.08*cos(i*3))
					part(stem+Vector3.UP*0.218,Vector3(0.025,0.45,0.025),WOOD)
					for j in 5:
						var sign_x := 1 if j%2 else -1
						part(stem+Vector3(0.052*sign_x,0.18+j*0.065,0),Vector3(0.185,0.126,0.141),["456236","729036","94a93a"][j%3],Vector3(0,j*0.26,0.57*sign_x),2)
			else:
				for i in 12:
					part(p+Vector3(i%4*0.119-0.179,0.286,0.116*(i/4-1)),Vector3(0.114,0.111,0.11),"c33117" if request=="Dried red chiles" else "ecaa3d",Vector3(i,0.4,i*0.5),2)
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
