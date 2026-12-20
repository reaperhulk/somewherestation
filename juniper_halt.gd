extends "res://model.gd"

const HUB := Vector3(0,1.765,-.226)
var hands := -1
var minute := -1
var lanterns: Array[SpotLight3D] = []

func light_platform(evening: float):
	for light in lanterns:
		light.visible = evening>.01
		light.light_energy = .78*evening

func lantern(x: float):
	# Project the burner past the waiting passengers. The hood cuts off
	# light above the wick so the roof and the sky side stay cool.
	var wick := Vector3(x*.852,1.87,.685)
	part(Vector3((x+wick.x)*.5,2.17,wick.z),Vector3(.32,.055,.05),IRON,Vector3.ZERO,5)
	part(Vector3(x,2.17,.128),Vector3(.05,.055,1.19),IRON)
	part(Vector3(x,2.013,-.18),Vector3(.037,.043,.62),IRON,Vector3(-.56,0,0),5)
	part(wick+Vector3.UP*.235,Vector3(.028,.13,.028),IRON)
	part(wick,Vector3(.25,.17,.25),BRASS,Vector3(PI*.5,0,0),1,6)
	for side in [-1.,1.]:
		part(wick+Vector3(0,side*.14,0),Vector3(.24,.05,.24),IRON,Vector3.ZERO,1)
		part(wick+Vector3(side*.121,0,.045),Vector3(.014,.264,.016),BRASS,Vector3.ZERO,5)
	part(wick+Vector3.UP*.175,Vector3(.153,.05,.153),BRASS,Vector3.ZERO,1)
	var light := SpotLight3D.new()
	light.position = wick+Vector3(0,-.08,.128)
	light.rotation.x = -1.16
	light.light_color = Color("ffba70")
	light.light_specular = .26
	light.spot_range = 3.15
	light.spot_angle = 76.
	light.spot_angle_attenuation = .62
	light.spot_attenuation = .72
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 15.
	light.distance_fade_length = 7.
	lanterns.append(light)
	add_child(light)

func build(dates: Array):
	position = Vector3(-35.12,0,0)
	rotation.y = PI*.5
	part(Vector3(0,.21,0),Vector3(4.63,.56,1.38),"75442e")
	part(Vector3(0,.52,0),Vector3(4.8,.11,1.54),"c48954",Vector3.ZERO,0,DECKING,36)
	part(Vector3(0,.44,.746),Vector3(4.78,.12,.085),"91381e")
	for side in [-1.,1.]:
		var x: float = side*1.76
		var top := 2.61 if dates[1] else 2.47
		part(Vector3(x,(top+.49)*.5,-.43),Vector3(.15,top-.49,.15),"91381e")
		part(Vector3(x,.81,-.43),Vector3(.19,.49,.19),"583327")
		if dates[1]: part(Vector3(x,top,-.43),Vector3(.23,.095,.23),"dfad6d")
		# The lower end bears on the post, the upper on the sign or tie beam.
		part(Vector3(x-side*.25,2.0 if dates[1] else 1.85,-.414),Vector3(.087,.70,.11),"954629",Vector3(0,0,side*.77))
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
		if dates[3]: lantern(x)
	# Move the nameboard onto the fascia when the roofers arrive.
	var board := Vector3(0,2.29,-.31)
	if dates[1]:
		part(Vector3(0,2.29,-.43),Vector3(3.64,.16,.12),"86381d")
		board = Vector3(0,2.49,1.)
	# One full sheet of lettering in the existing timber batch.
	part(board,Vector3(3.86,.46,.12),"20574b",Vector3.ZERO,0,SIGN,-1)
	if dates[0]:
		for i in 3:
			part(Vector3(0,.91,.047-.16*i),Vector3(2.74,.068,.143),"307664")
			part(Vector3(0,1.047+.124*i,-.305-.016*i),Vector3(2.74,.102,.043),"428a73",Vector3(-.14,0,0))
	if dates[2]:
		part(Vector3(0,2.09,-.34),Vector3(.065,.36,.09),IRON)
		var face := Vector3(PI*.5,0,0)
		part(HUB,Vector3(.49,.12,.49),"653421",face,1)
		part(HUB+Vector3.BACK*.049,Vector3(.426,.066,.426),BRASS,face,1,preload("res://platform.gd").DIAL)
		part(HUB+Vector3.BACK*.103,Vector3(.029,.026,.029),BRASS,face,1)
		hands = groups[5].size()
		for i in 4: part(HUB,Vector3.ONE*.01,IRON,Vector3.ZERO,5)
	finish(true)
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 22. if child.multimesh==batches.get(5) else 72.
			if child.multimesh==batches[0]:
				var lettering: ShaderMaterial = batches[0].mesh.surface_get_material(0).duplicate()
				lettering.set_shader_parameter("signs",preload("res://art/halt_sign.png"))
				child.material_override = lettering
			if hands>=0 and child.multimesh==batches[1]:
				# The cylinder mesh is shared with the depot clock.
				var enamel: ShaderMaterial = batches[1].mesh.surface_get_material(0).duplicate()
				enamel.set_shader_parameter("dial",preload("res://art/juniper_dial.png"))
				child.material_override = enamel

func set_minute(ticks: int):
	if hands<0 or ticks==minute: return
	minute = ticks
	for i in 2:
		var axis := Basis(Vector3.BACK,-TAU*ticks/(60 if i==0 else 720))
		var length := .158 if i==0 else .107
		var z := .089+.009*i
		var center := HUB+axis*Vector3(0,length*.38,z)
		var bar := axis.scaled_local(Vector3(.009+.004*i,length,.005))
		batches[5].set_instance_transform(hands+i,Transform3D(bar,center))
		var tip := HUB+axis*Vector3(0,length*.84,z)
		var width := .022+.005*i
		var diamond := (axis*Basis(Vector3.BACK,PI*.25)).scaled_local(Vector3(width,width,.006))
		batches[5].set_instance_transform(hands+2+i,Transform3D(diamond,tip))
