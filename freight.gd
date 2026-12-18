extends "res://model.gd"

# Each pair of loads uses the same box batch. Repack it only when the
# manifest changes, including an amended booking while the ramp is down.
var packing := ""

func baggage():
	prepare("")

func prepare(request: String):
	var style := "case"
	match request:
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
	if packing==style and style!="fruit":
		return
	packing = style
	actors.clear()
	for x in [3.99,3.3]:
		var pos := Vector3(x,0.63,5.86)
		var first := [groups[0].size(),groups[1].size(),groups[2].size()]
		load_parts(pos,request)
		var pieces := []
		for shape in 3:
			for j in range(first[shape],groups[shape].size()):
				var pose: Transform3D = groups[shape][j][0]
				pose.origin -= pos
				pieces.append([shape,j,pose,0])
		actors.append([pos,1.0,pieces])
	# Reuse allocated buffers. Only a previously unseen shape needs a node.
	for shape in batches:
		var batch: MultiMesh = batches[shape]
		var items: Array = groups[shape]
		if items.size()>batch.instance_count:
			batch.instance_count = items.size()
		for j in items.size():
			batch.set_instance_transform(j,items[j][0])
			batch.set_instance_color(j,items[j][1])
			batch.set_instance_custom_data(j,items[j][2])
		batch.visible_instance_count = items.size()
		items.clear()
	finish()
	# A zero instance count alone still submitted empty shadow passes on Mesa.
	for batch_node in get_children():
		batch_node.visible = batch_node.multimesh.visible_instance_count!=0

func load_parts(pos: Vector3, request: String):
	var p := pos-Vector3.UP*0.28
	var oak := "c28244"
	match packing:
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
