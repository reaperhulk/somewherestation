extends "res://model.gd"

# Outfit changes and hand luggage reuse the same three platform batches.
const SURVEY = ["8a4924","435f4c","415672"]
const BAND = ["ae211e","8b1b25","ae211e"]
const ORCHARD = ["456449","bd7027","808638"]
const CLINIC = ["274063","f4e4ce","eee1cf"]
const SCHOOL = ["243d5c","5e4272","243d5c"]
const PRINT = ["40526a","8b3945","3c4251"]

var kit := ""

func travelers():
	prepare("")

func prepare(request: String):
	var coats := []
	match request:
		"Marta & her survey crew","Marta’s star club","Night sky visitors": coats = SURVEY
		"Mr. Bell’s brass band","Mr. Bell’s quartet","Mr. Bell at the key": coats = BAND
		"Inés at the key","Inés & the orchard crew","Inés and the pickers","Orchard volunteers","Orchard keepers","Tomás & the ranch hands": coats = ORCHARD
		"Dr. Chen & the nurses": coats = CLINIC
		"Mrs. Reed’s pupils","Mrs. Reed’s class","School excursion","The school choir": coats = SCHOOL
		"Ramón at the key","Edith & her apprentices","Edith and the printers","The paper carriers": coats = PRINT
	kit = ""
	match request:
		"Mr. Bell’s brass band","Mr. Bell’s quartet": kit = "cornet"
		"Marta & her survey crew": kit = "staff"
		"Dr. Chen & the nurses": kit = "medical"
		"Mrs. Reed’s pupils","Mrs. Reed’s class","School excursion": kit = "slate"
		"Edith & her apprentices","Edith and the printers","The paper carriers": kit = "press"
	actors.clear()
	if coats.is_empty():
		coats = ["415464","913e36","397369"]
	for i in 3:
		var start := Vector3(1.04-i*0.7,0.34,6.2)
		var size := [1.02,0.95,0.81][i] as float
		var first := [groups[0].size(),groups[1].size(),groups[2].size()]
		figure(start,coats[i],["b88d5b","f0c673","724327"][i],["905331","ce8a5f","b5794b"][i],size,i==1)
		# Keep the upper leg and shin separate so the boot clears the steps.
		var shins: int = groups[1].size()
		for side in [-1,1]:
			var thigh: Transform3D = groups[1][first[1]+side+1][0]
			thigh.origin.y += 0.098*size
			thigh.basis = thigh.basis.scaled_local(Vector3(1,0.54,1))
			groups[1][first[1]+side+1][0] = thigh
			part(start+Vector3(side*0.076,0.133,0)*size,Vector3(0.1,0.203,0.111)*size,"36313b",Vector3.ZERO,1)
		var hair := ["3b2118","512c1a","291914"][i] as String
		part(start+Vector3(0,0.787,-0.051)*size,Vector3(0.215,0.206,0.174)*size,hair,Vector3.ZERO,2)
		for side in [-1,1]:
			part(start+Vector3(side*0.044,0.803,0.101)*size,Vector3.ONE*0.024*size,IRON,Vector3.ZERO,2)
		part(start+Vector3.UP*0.902*size,Vector3(0.23,0.026,0.23)*size,"482822",Vector3.ZERO,1)
		if i==1:
			part(start+Vector3(0,0.75,-0.14)*size,Vector3.ONE*0.146*size,hair,Vector3.ZERO,2)
		for j in 3:
			part(start+Vector3(0,0.464+j*0.072,0.119)*size,Vector3.ONE*0.024*size,BRASS)
		part(start+Vector3.UP*0.421*size,Vector3(0.299,0.036,0.239)*size,"422319",Vector3.ZERO,1)
		var luggage := [groups[0].size(),groups[1].size(),groups[2].size()]
		if i!=1 or kit=="cornet":
			carry(start,size)
		var pieces := []
		for shape in 3:
			for j in range(first[shape],groups[shape].size()):
				var pose: Transform3D = groups[shape][j][0]
				pose.origin -= start
				var limb := 0
				var index: int = j-first[shape]
				if shape==0 and index<2:
					limb = (index*2-1)*3
				elif shape==1 and index<4:
					limb = [-1,-2,1,2][index]
				elif shape==1 and j in [shins,shins+1]:
					limb = (2*(j-shins)-1)*3
				elif shape==2 and index<2:
					limb = (index*2-1)*2
				elif j>=luggage[shape]:
					limb = 2
				pieces.append([shape,j,pose,limb])
		actors.append([start,size,pieces])
	repack()

func carry(start: Vector3, size: float):
	var hand := start+Vector3(0.24,0.343,0.074)*size
	match kit:
		"cornet":
			var axle := Vector3(PI/2,0,0)
			# A coiled tube below the valves, with the bell facing back.
			for y in [-0.091,0.023]:
				part(hand+Vector3(0,y,0.024)*size,Vector3(0.032,0.274,0.032)*size,BRASS,axle,1)
			for z in [-0.105,0.152]:
				part(hand+Vector3(0,-0.034,z)*size,Vector3(0.032,0.121,0.032)*size,BRASS,Vector3.ZERO,1)
			for i in 3:
				part(hand+Vector3(0.009,-0.013,(i-1)*0.046)*size,Vector3(0.028,0.161,0.028)*size,BRASS,Vector3.ZERO,1)
				var d := 0.065+i*i*0.032
				part(hand+Vector3(0,0.023,-0.117-i*0.033)*size,Vector3(d,0.038,d)*size,BRASS,axle,1)
			part(hand+Vector3(0,0.023,-0.204)*size,Vector3(0.157,0.008,0.157)*size,"6d3a16",axle,1)
		"staff":
			for i in 8:
				part(hand+Vector3.UP*(i-2)*0.127*size,Vector3(0.053,0.127,0.047)*size,"da4232" if i%2 else "f8eccf")
			part(hand+Vector3.UP*0.717*size,Vector3(0.068,0.053,0.054)*size,BRASS)
		"slate","press":
			part(hand-Vector3.UP*0.092*size,Vector3(0.069,0.269,0.321)*size,WOOD if kit=="slate" else "efd5a0")
			for side in [-1,1]:
				part(hand+Vector3(0.037*side,-0.092,0)*size,Vector3(0.014,0.226,0.278)*size,IRON if kit=="slate" else "ffebbd")
			if kit=="press":
				part(hand-Vector3.UP*0.092*size,Vector3(0.094,0.28,0.038)*size,"9a3925")
		_:
			var bag := hand-Vector3.UP*0.126*size
			part(bag,Vector3(0.126,0.215,0.29)*size,"f3e1c0" if kit=="medical" else "884428")
			part(hand,Vector3(0.035,0.078,0.095)*size,IRON)
			for side in [-1,1]:
				part(bag+Vector3(0,0,side*0.093)*size,Vector3(0.132,0.223,0.026)*size,"d99f53")
			if kit=="medical":
				for angle in [0,PI/2]:
					part(bag+Vector3.RIGHT*0.067*size,Vector3(0.011,0.151,0.039)*size,"a72521",Vector3(angle,0,0))
