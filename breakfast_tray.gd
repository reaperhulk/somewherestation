extends "res://model.gd"

# Enamel plates, a cast-iron skillet, a lattice pie and three buns.
# The small serving pieces are visible only near the packing house.
func disc(center: Vector3,width: float,height: float,paint: String):
	part(center,Vector3(width,height,width),paint,Vector3.ZERO,1,2)

func build(gifts: int):
	# The leaf and painted highlight share the serving board batch.
	for i in 6:
		var label := Vector3((i-2.5)*.178,.869+(.176+.041*(i%2))*.49,.853-.04*(i%2))
		part(label+Vector3(.011,.021,0),Vector3(.028,.012,.003),"396331",Vector3(0,0,.53),5)
		part(label+Vector3(-.009,.001,0),Vector3(.005,.011,.003),"ffdf90",Vector3(0,0,-.33),5)
	var y := .485
	part(Vector3(0,.451,1.129),Vector3(1.226,.066,.343),"bf7939",Vector3.ZERO,5,1)
	for i in 3:
		var p := Vector3((i-1)*.395,y,1.121)
		var glaze: String = ["993225","1c6869","315182"][i]
		disc(p+Vector3.UP*.012,.306,.024,glaze)
		disc(p+Vector3.UP*.023,.278,.008,"fff2ce")
		if not gifts&(1<<i): continue
		match i:
			0:
				disc(p+Vector3.UP*.052,.244,.049,"25222a")
				part(p+Vector3(-.139,.064,.041),Vector3(.109,.02,.035),"292329",Vector3(0,.28,0),5)
				part(p+Vector3.UP*.079,Vector3(.225,.108,.225),"d57821",Vector3.ZERO,2)
				for k in 3:
					part(p+Vector3((k-1)*.041,.129-.006*abs(k-1),0),Vector3(.014,.009,.074),"ffe1a0",Vector3(0,-.26,0),5)
			1:
				disc(p+Vector3.UP*.05,.23,.047,"b55b1e")
				disc(p+Vector3.UP*.075,.211,.011,"ad3112")
				for k in 14:
					var offset := Vector3(.108,.075,0).rotated(Vector3.UP,TAU*k/14)
					part(p+offset,Vector3(.054,.035,.054),"eda944",Vector3.ZERO,2)
				for k in range(-1,2):
					var length := .212-.027*k*k
					part(p+Vector3(k*.052,.085,0).rotated(Vector3.UP,.62),Vector3(.018,.012,length),"ffd279",Vector3(0,.62,0),5)
					part(p+Vector3(0,.094,k*.052).rotated(Vector3.UP,.62),Vector3(length,.012,.018),"f0ad44",Vector3(0,.62,0),5)
			2:
				for k in 3:
					var bun := p+Vector3(0,.074,-.071).rotated(Vector3.UP,TAU*k/3)
					part(bun,Vector3(.127,.101,.127),"e9943c",Vector3.ZERO,2)
					disc(bun+Vector3.UP*.047,.058,.012,"8d1c32")
					part(bun+Vector3(-.009,.055,.006),Vector3(.017,.007,.01),"ffca93",Vector3.ZERO,5)
	finish()
	for node in get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 7.
