extends "res://shopkeepers.gd"

func build(a: Array):
	set_process(false)
	position = Vector3(0,2.25,-12.36)
	part(Vector3(0,.065,0),Vector3(3.3,.13,1.08),"65271f")
	for j in 8:
		part(Vector3(0,.145,(j-3.5)*.14),Vector3(3.39,.03,.138),["ab6741","b17444","a66236"][j%3])
	for y in [.025,.113]: part(Vector3(0,y,.544),Vector3(3.32,.014,.015),BRASS)
	for j in 23: part(Vector3((j-11)*.145,.067,.546),Vector3(.035,.035,.014),BRASS,Vector3(0,0,.785))
	for j in 3:
		var id: int = a[j]
		var x := (j-1)*.97
		part(Vector3(x,.164,0),Vector3(.76,.008,.76),BRASS,Vector3.ZERO,1)
		part(Vector3(x,.17,0),Vector3(.72,.008,.72),["923c26","29634b","385377"][id/2],Vector3.ZERO,1)
		dress_at([3,1,0,2,4,3][id],Transform3D(Basis(Vector3.UP,-.14*(j-1)),Vector3(x,.175,0)),
			["b4322a","257c84","478b43","a4531e","775595","204375"][id],"fff1bd" if id%2==0 else "291e24",id in [0,1,2,4],[0,2,2,-1,0,1][id])
	finish()
