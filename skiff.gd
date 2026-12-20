extends "res://model.gd"

const NEAR := Vector3(-8.13,-1.31,8.97)
const FAR := Vector3(-8.65,-1.31,8.97)
var empty := 0

func build(foundry: int):
	var trim := "175b51" if foundry==1 else "922820"
	part(Vector3.ZERO,Vector3(.526,.048,.19),"673720")
	for i in 7:
		part(Vector3(.064*(i-3),.025,0),Vector3(.061,.015,.192),"ab6636")
	for side in [-1,1]:
		part(Vector3(0,.047,.097*side),Vector3(.438,.13,.019),trim,Vector3(side*.16,0,0))
		part(Vector3(0,.105,.106*side),Vector3(.442,.018,.023),"efbf70")
		for end in [-1,1]:
			part(Vector3(.261*end,.06,.072*side),Vector3(.116,.127,.019),trim,Vector3(0,.56*side*end,.17*end))
			part(Vector3(.255*end,.115,.078*side),Vector3(.108,.018,.024),"efbf70",Vector3(0,.56*side*end,.17*end))
		part(Vector3(.3*side,.062,0),Vector3(.016,.14,.096),trim)
		part(Vector3(.175*side,.071,0),Vector3(.05,.021,.19),"bf8045")
	# The keeper stands on the after thwart with a setting pole.
	figure(Vector3(.176,.081,0),"294d57","bb7436","b87148",.32,false,"392122")
	part(Vector3(.243,.129,.04),Vector3(.011,.482,.011),"824722",Vector3(-.24,0,.11))
	empty = groups[0].size()
	for i in 2:
		var x := -.173+i*.124
		part(Vector3(x,.139,0),Vector3(.104,.115,.127),"d8984e")
		part(Vector3(x,.139,0),Vector3(.019,.119,.132),trim)
		part(Vector3(x,.139,.067),Vector3(.041,.033,.005),"ffe3ac")
	finish(true)
	for batch in get_children():
		batch.visibility_range_end = 10.
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moored()

func cargo(n: int):
	batches[0].visible_instance_count = empty+3*n

func moored():
	global_position = NEAR
	rotation = Vector3.ZERO
	cargo(0)

func sail(t: float):
	global_position = NEAR.lerp(FAR,smoothstep(0.,1.,t))
	global_position.y += .009*sin(4.*PI*t)
	rotation.z = .043*sin(TAU*t)
