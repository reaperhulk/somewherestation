extends RefCounted

# Rig two seated figures in the locomotive's existing box and drum batches.
# Only the enamel faces have their own close-range draw.
const HEAD := 6
const CENTER := Vector3(0.881,1.536,0.565)
const ELBOW := Vector3(1.068,1.297,0.623)
const HAND := 2
const KNUCKLES := Vector3(0,0.219,0)
const DIGIT := 5
# The last custom component selects a detail on the crew cloth material.
const KERCHIEF := 2
const FOLD := 3
const BADGE := 4
const CUFF := 6
var fills: Array[OmniLight3D] = []
var parts := {}
var heads := []
var arms := []
var fingers := []
var last := -1.0

func build(model, side: int):
	# Approximate light reflected into each open window by the ground.
	# Keep the source below the visor and ahead of the raised hand.
	var fill := OmniLight3D.new()
	fill.position = Vector3(.48,1.42,side*.89)
	fill.omni_range = .87
	fill.omni_attenuation = 1.4
	fill.light_specular = .28
	fill.distance_fade_enabled = true
	model.add_child(fill)
	fills.append(fill)

	var coat := "41617e" if side>0 else "86533c"
	var skin := "e3a56b" if side>0 else "bb7645"
	var hat := "203950" if side>0 else "4b3026"
	var hair := "52362b" if side>0 else "302120"
	var center := CENTER*Vector3(1,1,side)
	var elbow := ELBOW*Vector3(1,1,side)
	model.part(Vector3(0.932,1.32,side*0.469),Vector3(0.26,0.29,0.24),coat,Vector3(side*0.43,0,0.18),1,29)
	model.part(center-Vector3.UP*0.121,Vector3(0.217,0.061,0.204),"aa291c",Vector3.ZERO,1,29,KERCHIEF)
	model.part(center+Vector3(-0.08,-0.166,side*0.052),Vector3(0.065,0.106,0.043),"a12716",Vector3(0,side*-0.58,-0.34),0,29,FOLD)
	var shoulder := Vector3(1.001,1.399,side*0.501)
	var span := shoulder-elbow
	model.part(elbow+span/2,Vector3(0.113,span.length()+0.041,0.112),coat,Basis(Quaternion(Vector3.UP,span.normalized())).get_euler(),1,29)

	var head := []
	# A shadow core stands in for the enamel beyond the visibility cutoff.
	model.part(center,Vector3(0.119,0.14,0.136),skin,Vector3.ZERO,0,29)
	attach(model,head,0,center)
	model.groups[HEAD].append([Transform3D(Basis.IDENTITY,center-Vector3.UP*0.779),Color(skin),Color(hair)])
	attach(model,head,HEAD,center)
	model.part(center+Vector3.UP*0.128,Vector3(0.244,0.103,0.245),hat,Vector3.ZERO,1,30)
	attach(model,head,1,center)
	model.part(center+Vector3(0,0.08,0.107),Vector3(0.193,0.019,0.159),"2f231f",Vector3(0.12,0,0),1,29)
	attach(model,head,1,center)
	model.part(center+Vector3(0,0.12,0.123),Vector3(0.06,0.054,0.013),model.BRASS,Vector3.ZERO,0,29,BADGE)
	attach(model,head,0,center)
	heads.append(head)

	var arm := []
	for link in [[0.056,0.15,0.098,coat,1],[0.144,0.068,0.103,"e7cca3",CUFF],[0.203,0.060,0.073,skin,1]]:
		model.part(elbow+Vector3.UP*link[0],Vector3(link[2],link[1],link[2]),link[3],Vector3.ZERO,1,31 if link[3]==skin else 29,link[4])
		attach(model,arm,1,elbow)
	# The raised thumb points in towards the face on either side of the cab.
	model.part(elbow+Vector3(-0.036,0.208,side*0.009),Vector3(0.024,0.052,0.025),skin,Vector3(side*0.26,0,0.48),1,31,DIGIT)
	attach(model,arm,1,elbow)
	arms.append(arm)

	# Share the sleeve batch. Each finger pivots around the knuckle line.
	var digits := []
	for j in 4:
		var length: float = [0.038,0.048,0.053,0.047][j]
		var offset := Vector3((j-1.5)*0.017,length/2.,0)
		model.part(elbow+KNUCKLES+offset,Vector3(0.0175,length,0.022),skin,Vector3(0,0,(1.5-j)*0.054),1,31,DIGIT)
		attach(model,digits,1,elbow+KNUCKLES)
	fingers.append(digits)

func light_windows(evening: float):
	for fill in fills:
		fill.light_color = Color("ffebd2").lerp(Color("ffb079"),evening)
		fill.light_energy = lerpf(.093,.064,evening)

func configure(tier: int):
	# Stop inside the eight-metre visibility limit of the enamel heads.
	for fill in fills:
		fill.distance_fade_begin = [1.5,2.5,4.][tier]
		fill.distance_fade_length = [1.,1.5,2.][tier]

func attach(model, links: Array, shape: int, pivot: Vector3):
	var group: Array = model.groups[shape]
	var pose: Transform3D = group.back()[0]
	pose.origin -= pivot
	links.append([shape,group.size()-1,pose])

func place(links: Array, frame: Transform3D):
	for link in links:
		parts[link[0]].set_instance_transform(link[1],frame*link[2])

func salute(journey: float):
	# The fireman answers the platform first. Both watch the line on the
	# open track. Hold that pose without uploads until the return approach.
	var t := journey if journey>0.85 else minf(journey,0.16)
	if t==last:
		return
	last = t
	for i in 2:
		var side := 2*i-1
		var mirror := Vector3(1,1,side)
		var beat := journey*14.0-i*0.31
		var lift := smoothstep(0.04,0.52,beat)*(1.-smoothstep(1.21,1.85,beat))
		var look := 1.-smoothstep(1.18,2.07,beat)+smoothstep(0.85,1.,journey)
		var yaw := -PI/2+side*(0.21+0.74*look)
		var nod := 0.12*look+0.16*lift*sin(beat*5.2)
		place(heads[i],Transform3D(Basis.from_euler(Vector3(nod,yaw,0)),CENTER*mirror))
		var swing := lerpf(1.59,-0.11+0.32*sin(beat*10.),lift)
		var wave := Basis(Vector3.RIGHT,side*lift*0.33)*Basis(Vector3.BACK,swing)
		var forearm := Transform3D(wave,ELBOW*mirror)
		place(arms[i],forearm)
		var curl := lerpf(0.93,0.08,lift)
		place(fingers[i],forearm*Transform3D(Basis(Vector3.RIGHT,side*curl),KNUCKLES))
