extends "res://model.gd"

# A cast post clock stands clear of the largest version of each works.
const OFFSET := [Vector3(1.95,0,1.14),Vector3(-2.55,.40,1.81),Vector3(-2.02,0,1.97)]
const ENAMEL := ["263d49","175449","8f2325"]
const FACE := "ffe5a8"
const INK := "291f21"

func build(town: int,source: int):
	if town==1: rotation.y = PI
	position = preload("res://civic_works.gd").SITES[town]+basis*OFFSET[town]
	var paint: String = ENAMEL[source]
	large_wheels = true
	part(Vector3(0,.09,0),Vector3(.55,.24,.55),INK)
	part(Vector3(0,.24,0),Vector3(.43,.15,.43),paint)
	part(Vector3(0,.54,0),Vector3(.325,.52,.325),paint)
	part(Vector3(0,1.11,0),Vector3(.168,.71,.168),paint,Vector3.ZERO,1)
	for h in [.33,.8,1.38]:
		part(Vector3(0,h,0),Vector3(.371,.047,.371),BRASS,Vector3.ZERO,1)
	for side in [-1,1]:
		strut(Vector3(0,1.15,0),Vector3(side*.31,1.59,0),.038,BRASS)
		part(Vector3(side*.316,1.59,0),Vector3.ONE*.086,BRASS,Vector3.ZERO,2)
	var p := Vector3(0,1.88,0)
	for ring in [[.99,.23,paint],[.913,.253,BRASS],[.837,.265,INK],[.786,.277,FACE]]:
		part(p,Vector3(ring[0],ring[1],ring[0]),ring[2],Vector3(PI/2,0,0),1)
	for n in 12:
		var a := n*PI/6
		part(p+Vector3(sin(a)*.322,cos(a)*.322,.146),Vector3(.024,.09 if n%3==0 else .055,.012),INK,Vector3(0,0,-a),5)
	for a in [-PI/3,PI/3]:
		var length := .247 if a>0 else .175
		part(p+Vector3(sin(a)*length*.45,cos(a)*length*.45,.159),Vector3(.032,length,.018),INK,Vector3(0,0,-a),5)
	part(p+Vector3.BACK*.18,Vector3.ONE*.085,BRASS,Vector3.ZERO,2)
	part(p+Vector3.UP*.49,Vector3(.19,.1,.19),paint,Vector3.ZERO,1)
	part(p+Vector3.UP*.59,Vector3.ONE*.134,BRASS,Vector3.ZERO,2)
	street_details = true
	finish()
	for batch in get_children():
		if batch is MultiMeshInstance3D: batch.visibility_range_end = 26.
