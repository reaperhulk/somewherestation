extends "res://model.gd"

# Coats and sleeves share the existing cylinder batch. Repaint them as
# parties change, keeping the travelers' individual scale and complexion.
const SURVEY = ["8a4924","435f4c","415672"]
const BAND = ["ae211e","8b1b25","ae211e"]
const ORCHARD = ["456449","bd7027","808638"]
const CLINIC = ["274063","f4e4ce","eee1cf"]
const SCHOOL = ["243d5c","5e4272","243d5c"]
const PRINT = ["40526a","8b3945","3c4251"]

func prepare(request: String):
	var coats := []
	match request:
		"Marta & her survey crew","Marta’s star club","Night sky visitors": coats = SURVEY
		"Mr. Bell’s brass band","Mr. Bell’s quartet": coats = BAND
		"Inés & the orchard crew","Inés and the pickers","Orchard volunteers","Orchard keepers","Tomás & the ranch hands": coats = ORCHARD
		"Dr. Chen & the nurses": coats = CLINIC
		"Mrs. Reed’s pupils","Mrs. Reed’s class","School excursion","The school choir": coats = SCHOOL
		"Edith & her apprentices","Edith and the printers","The paper carriers": coats = PRINT
	for i in actors.size():
		for item in actors[i][3]:
			batches[1].set_instance_color(item[0],item[1] if coats.is_empty() else Color(coats[i]))

func travelers():
	for i in 3:
		var start := Vector3(1.04-i*0.7,0.34,6.2)
		var size := [1.02,0.95,0.81][i] as float
		var first := [groups[0].size(),groups[1].size(),groups[2].size()]
		figure(start,["415464","913e36","397369"][i],["b88d5b","f0c673","724327"][i],["905331","ce8a5f","b5794b"][i],size,i==1)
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
		var luggage: int = groups[0].size()
		if i!=1:
			part(start+Vector3(0.24,0.217,0.075)*size,Vector3(0.126,0.215,0.29)*size,"884428")
			part(start+Vector3(0.24,0.328,0.075)*size,Vector3(0.035,0.078,0.095)*size,IRON)
			for side in [-1,1]:
				part(start+Vector3(0.24,0.217,0.075+side*0.093)*size,Vector3(0.132,0.223,0.026)*size,"d99f53")
		var pieces := []
		var wardrobe := []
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
				elif shape==0 and j>=luggage:
					limb = 2
				if shape==1 and index in [1,3,4,5] and (index!=5 or i==1):
					wardrobe.append([j,groups[1][j][1]])
				pieces.append([shape,j,pose,limb])
		actors.append([start,size,pieces,wardrobe])
	finish()
