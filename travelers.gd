extends "res://model.gd"

# Outfits and luggage reuse three prop batches. Faces share a fourth up close.
const SURVEY = ["8a4924","435f4c","415672"]
const BAND = ["ae211e","8b1b25","ae211e"]
const ORCHARD = ["456449","bd7027","808638"]
const CLINIC = ["274063","f4e4ce","eee1cf"]
const SCHOOL = ["243d5c","5e4272","243d5c"]
const PRINT = ["40526a","8b3945","3c4251"]

const Hotel = preload("res://hotel.gd")
const TRUNKS := ["camera","violin","quilt"]
const Garden = preload("res://garden_travelers.gd")
var seed_job := -1
var guest := -1
var kit := ""
var badges := []

# Four occupied windows in coach order. Both sides use the same seats.
# The first row of the atlas holds regular passengers. The second has a
# cornet player, a surveyor, a nurse and a pupil with braids.
static func profiles(request: String) -> Vector4:
	match request:
		"Marta & her survey crew","Marta’s star club","Night sky visitors": return Vector4(5,1,0,5)
		"Mr. Bell’s brass band","Mr. Bell’s quartet": return Vector4(4,0,4,3)
		"Dr. Chen & the nurses": return Vector4(6,1,3,6)
		"Mrs. Reed’s pupils","Mrs. Reed’s class","School excursion","The school choir": return Vector4(7,1,2,7)
		"Edith & her apprentices","Edith and the printers","The paper carriers": return Vector4(1,2,0,1)
		"The Ortega family": return Vector4(3,7,2,0)
		"Tomás & the ranch hands","The Diaz brothers": return Vector4(0,2,0,1)
		"Inés & the orchard crew","Inés and the pickers","Orchard volunteers","Orchard keepers": return Vector4(1,3,7,0)
	return Vector4(0,1,2,3)

# For the dedication, show one representative from each selected
# booking and one from the lamp guest's party in the fourth window.
static func dedication_profiles(s, picks: Array) -> Vector4:
	var seats := Vector4(0,1,2,3)
	for slot in 4:
		var index: int = picks[slot] if slot<3 else s.charter.lamp_guest
		if index>=0:
			seats[slot] = profiles(s.PEOPLE[index/3][index%3]).x
	return seats

func travelers():
	prepare("")

func prepare(request: String, room := -1, portrait := false, exchange := -1, ribbons := []):
	badges = ribbons
	seed_job = exchange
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
	guest = room
	if guest>=0:
		kit = TRUNKS[guest]
	actors.clear()
	if coats.is_empty():
		coats = ["415464","913e36","397369"]
	for i in 3:
		var gardener := i==0 and seed_job>=0
		var visitor := i==2 and guest>=0
		if portrait and not visitor:
			continue
		var start := Vector3.ZERO if portrait else Vector3(1.04-i*0.7,0.34,6.2)
		var size := [1.02,0.95,0.81][i] as float
		var skin: String = Hotel.SKIN[guest] if visitor else ["905331","ce8a5f","b5794b"][i]
		var hair := ["3b2118","512c1a","291914"][i] as String
		if visitor:
			hair = Hotel.HAIR[guest]
		var first := [groups[0].size(),groups[1].size(),groups[2].size()]
		if gardener:
			var pupil := seed_job%2==1
			size = .79 if pupil else 1.02
			figure(start,"2d6379" if pupil else "50693d","b44c27" if pupil else "dfad5f",skin,size,false,hair,null,true)
			Garden.badge(self,start,size)
		elif visitor:
			size = [0.97,1.02,0.95][guest]
			figure(start,Hotel.COAT[guest],Hotel.HAT[guest],skin,size,guest!=1,hair,null,true)
		else:
			figure(start,coats[i],["b88d5b","f0c673","724327"][i],skin,size,i==1,hair,null,true)
		# Keep the upper leg and shin separate so the boot clears the steps.
		var shins: int = groups[1].size()
		for side in [-1,1]:
			# A slimmer boot keeps the heel inside the gathered fabric.
			if i==1 or (visitor and guest!=1):
				var shoe: Array = groups[0][first[0]+(1 if side>0 else 0)]
				shoe[0].basis = shoe[0].basis.scaled_local(Vector3(.8,1,.8))
			var thigh: Transform3D = groups[1][first[1]+side+1][0]
			thigh.origin.y += 0.098*size
			thigh.basis = thigh.basis.scaled_local(Vector3(1,0.54,1))
			groups[1][first[1]+side+1][0] = thigh
			part(start+Vector3(side*0.076,0.133,0)*size,Vector3(0.1,0.203,0.111)*size,"36313b",Vector3.ZERO,1,TURNED)
		# The left arm waves and reaches for the rail. Keep the sleeves
		# slightly overlapped at the elbow when the forearm bends.
		var sleeve: Array = groups[1][first[1]+1]
		var upper: Transform3D = sleeve[0]
		var offset := upper.basis.y*0.234
		upper.basis = upper.basis.scaled_local(Vector3(1,0.55,1))
		var forearm: int = groups[1].size()
		groups[1].append([upper.translated(-offset),sleeve[1],sleeve[2]])
		sleeve[0] = upper.translated(offset)
		sleeve[2] = Color(TURNED,0,0,1) # Plain upper arm, cuff only at the wrist.
		tailor(start,size,hair,guest if visitor else -1)
		if i<badges.size() and not gardener:
			var color: String = ["d94730","72a43c","4766bc"][badges[i]]
			var pin := start+Vector3(-.079,.602,.124)*size
			for side in [-1,1]:
				part(pin+Vector3(side*.019,-.052,.003)*size,Vector3(.029,.103,.012)*size,color,Vector3(0,0,side*.24))
			for petal in 6:
				var angle := petal*PI/3
				part(pin+Vector3(.031*cos(angle),.031*sin(angle),.014)*size,Vector3(.043,.043,.023)*size,color,Vector3.ZERO,2)
			part(pin+Vector3.BACK*.029*size,Vector3(.045,.045,.018)*size,BRASS,Vector3(PI/2,0,0),1)
		if i==1 or (visitor and guest!=1):
			part(start+Vector3(0,0.75,-0.14)*size,Vector3.ONE*0.146*size,hair,Vector3.ZERO,2)
		for j in 3:
			part(start+Vector3(0,0.464+j*0.072,0.119)*size,Vector3.ONE*0.024*size,BRASS)
		part(start+Vector3.UP*0.421*size,Vector3(0.299,0.036,0.239)*size,"422319",Vector3.ZERO,1)
		var luggage := [groups[0].size(),groups[1].size(),groups[2].size()]
		if gardener:
			Garden.carry(self,start+Vector3(.226,.343,.074)*size,size,seed_job)
		elif visitor:
			keepsake(start,size)
		elif i!=1 or kit=="cornet":
			carry(start,size)
		var face: int = groups[HEAD].size()-1
		var skirt := -1
		var trim := -1
		var pieces := [[HEAD,face,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),Vector3.ZERO),4]]
		for shape in 3:
			for j in range(first[shape],groups[shape].size()):
				var pose: Transform3D = groups[shape][j][0]
				pose.origin -= start
				var limb := 0
				var index: int = j-first[shape]
				if shape==0 and index<2:
					limb = (index*2-1)*6
				elif shape==1 and index<4:
					limb = [-1,-5,1,2][index]
				elif shape==1 and j in [shins,shins+1]:
					limb = (2*(j-shins)-1)*3
				elif shape==1 and j==forearm:
					limb = -2
				elif shape==2 and index<2:
					limb = (index*2-1)*2
				elif j>=luggage[shape]:
					limb = 2
				elif pose.origin.y>0.71*size:
					limb = 4
				elif pose.origin.y<0.44*size:
					# Belt, skirt and hem follow the hips as the coat leans.
					limb = 5
					if shape==1 and groups[shape][j][2].r==SKIRT: skirt = j
					elif shape==1 and pose.origin.y<0.15*size: trim = j
				pieces.append([shape,j,pose,limb])
		actors.append([start,size,pieces,skirt,trim])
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

func keepsake(start: Vector3, size: float):
	var hand := start+Vector3(0.263,0.343,0.074)*size
	part(hand+Vector3(-0.035,-0.014,0)*size,Vector3(0.118,0.024,0.029)*size,"4e2c22")
	match guest:
		0:
			var box := hand+Vector3(0.026,-0.107,0)*size
			part(box,Vector3(0.192,0.171,0.168)*size,"9b4b23")
			for side in [-1,1]:
				part(box+Vector3(0,0,0.077*side)*size,Vector3(0.206,0.185,0.029)*size,"52281d")
			for i in 4:
				part(box+Vector3(0,0,0.115+i*0.028)*size,Vector3(0.161,0.135,0.021)*size,IRON)
			for i in 3:
				part(box+Vector3(0,0,0.228+i*0.024)*size,Vector3(0.096,0.028,0.096)*size,BRASS if i!=1 else IRON,Vector3(PI/2,0,0),1)
			part(box+Vector3(0,0,0.291)*size,Vector3(0.069,0.006,0.069)*size,"172430",Vector3(PI/2,0,0),1)
		1:
			# Padded fiddle case, with a shaped waist and brass catches.
			var center := hand+Vector3(0.037,-0.097,0)*size
			for side in [-1,1]:
				part(center+Vector3(0,0,side*0.085)*size,Vector3(0.115,0.196,0.184)*size,"75401e",Vector3(0,0,PI/2),1)
				part(center+Vector3(0,0.076,side*0.133)*size,Vector3(0.123,0.051,0.023)*size,BRASS)
			part(center+Vector3(0,0,-0.098)*size,Vector3(0.11,0.116,0.498)*size,"5c301c")
			part(center+Vector3(0,0,-0.32)*size,Vector3(0.121,0.126,0.036)*size,BRASS)
		2:
			var bundle := hand+Vector3(0.032,-0.136,0)*size
			part(bundle,Vector3(0.145,0.23,0.335)*size,"ebcc98")
			var patches := ["374864","ab3822","ffdfa2","427569"]
			for i in 4:
				for j in 3:
					var paint: String = patches[(i+j*3)%4]
					if i<2:
						part(bundle+Vector3(0.034-i*0.068,0.073*(j-1),0.169)*size,Vector3(0.064,0.068,0.012)*size,patches[(i+j*3)%4])
					part(bundle+Vector3(0.074,0.073*(j-1),0.08*(i-1.5))*size,Vector3(0.012,0.068,0.075)*size,paint)
			for side in [-1,1]:
				part(bundle+Vector3(0,0,side*0.081)*size,Vector3(0.171,0.238,0.02)*size,"8e552d")
