extends "res://model.gd"

func build(dates: Array):
	position = Vector3(-35.12,0,0)
	rotation.y = PI*.5
	part(Vector3(0,.21,0),Vector3(4.63,.56,1.38),"75442e")
	part(Vector3(0,.52,0),Vector3(4.8,.11,1.54),"c48954",Vector3.ZERO,0,DECKING,36)
	part(Vector3(0,.44,.746),Vector3(4.78,.12,.085),"91381e")
	for side in [-1.,1.]:
		var x: float = side*1.76
		part(Vector3(x,1.55,-.43),Vector3(.15,2.13,.15),"91381e")
		part(Vector3(x,.81,-.43),Vector3(.19,.49,.19),"583327")
		part(Vector3(x,2.61,-.43),Vector3(.23,.095,.23),"dfad6d")
		part(Vector3(x-side*.21,1.94,-.43),Vector3(.087,.66,.094),"954629",Vector3(0,0,-side*.77))
		if dates[0]:
			for z in [-.32,.04]:
				part(Vector3(side*1.05,.74,z),Vector3(.11,.36,.085),"25403c")
			part(Vector3(side*1.05,1.04,-.35),Vector3(.08,.63,.07),"25403c",Vector3(-.14,0,0))
		if dates[1]:
			part(Vector3(x,2.53,0),Vector3(.12,.12,1.68),"86381d")
			part(Vector3(x,2.22,-.05),Vector3(.085,.85,.08),"eec384",Vector3(.87,0,0))
			part(Vector3(0,2.735,side*.46),Vector3(4.66,.075,.98),"58686a",Vector3(.29*side,0,0),0,2)
			part(Vector3(0,2.56,side*.916),Vector3(4.7,.118,.075),"f3d096")
			for i in 17:
				part(Vector3((i-8)*.28,2.78,side*.46),Vector3(.023,.023,.98),"91a09a",Vector3(.29*side,0,0),5,2)
		if dates[3]:
			part(Vector3(x,2.07,-.19),Vector3(.05,.05,.56),IRON)
			part(Vector3(x,1.94,.05),Vector3(.028,.25,.028),IRON)
			part(Vector3(x,1.78,.05),Vector3(.25,.17,.25),BRASS,Vector3(PI*.5,0,0),1,6)
			for y in [1.64,1.92]:
				part(Vector3(x,y,.05),Vector3(.24,.05,.24),IRON,Vector3.ZERO,1)
	# Move the nameboard onto the fascia when the roofers arrive.
	var board := Vector3(0,2.29,-.31)
	if dates[1]:
		part(Vector3(0,2.29,-.43),Vector3(3.64,.16,.12),"86381d")
		board = Vector3(0,2.49,1.)
	part(board,Vector3(3.86,.46,.12),"193e38")
	for y in [-.203,.203]:
		part(board+Vector3(0,y,.07),Vector3(3.83,.023,.02),"ffda90",Vector3.ZERO,5)
	var signboard := Label3D.new()
	signboard.text = "J U N I P E R   H A L T"
	signboard.font_size = 72
	signboard.pixel_size = .0046
	signboard.modulate = Color("ffe6af")
	signboard.outline_size = 0
	signboard.position = board+Vector3.BACK*.075
	signboard.visibility_range_end = 26.
	add_child(signboard)
	if dates[0]:
		for i in 3:
			part(Vector3(0,.91,.047-.16*i),Vector3(2.74,.068,.143),"307664")
			part(Vector3(0,1.047+.124*i,-.305-.016*i),Vector3(2.74,.102,.043),"428a73",Vector3(-.14,0,0))
	if dates[2]:
		part(Vector3(0,2.09,-.34),Vector3(.065,.36,.09),IRON)
		var hub := Vector3(0,1.765,-.226)
		part(hub,Vector3(.493,.12,.493),BRASS,Vector3(PI*.5,0,0),1)
		part(hub+Vector3.BACK*.063,Vector3(.435,.018,.435),"ffedc9",Vector3(PI*.5,0,0),1)
		for i in 12:
			var a := Vector3(0,0,-i*PI/6.)
			var tick := hub+Basis.from_euler(a)*Vector3(0,.177,.076)
			part(tick,Vector3(.016,.047,.008),IRON,a,5)
			if i==7: part(tick,Vector3(.046,.016,.008),"aa391b",a,5)
		for angle in [-1.047,1.047]:
			var hand := Vector3(0,0,angle)
			var length := .14 if angle<0 else .104
			part(hub+Basis.from_euler(hand)*Vector3(0,length*.5,.086),Vector3(.018,length,.012),IRON,hand,5)
	finish(true)
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 22. if child.multimesh==batches[5] else 72.
