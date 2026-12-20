extends "res://model.gd"

const NEAR := Vector3(-8.13,-1.31,8.97)
const FAR := Vector3(-8.65,-1.31,8.97)
var empty := []
var loads := preload("res://ferry_loads.gd").new()
var selected := []
var pole := 0
const GRIP := Vector3(.2368,.1914,.02368)
const RESERVE := [12,5,28]
const LEFT := -.153
const PITCH := .15

func build(foundry: int):
	var trim := "175b51" if foundry==1 else "922820"
	part(Vector3.ZERO,Vector3(.442,.048,.181),"673720")
	part(Vector3.ZERO,Vector3(.6,.041,.081),trim)
	for i in 3:
		part(Vector3(.064*(i+1),.025,0),Vector3(.061,.015,.192),"ab6636")
	for side in [-1,1]:
		part(Vector3(0,.047,.097*side),Vector3(.438,.13,.019),trim,Vector3(side*.16,0,0))
		part(Vector3(0,.105,.106*side),Vector3(.442,.018,.023),"efbf70")
		for end in [-1,1]:
			part(Vector3(.261*end,.06,.072*side),Vector3(.116,.127,.019),trim,Vector3(0,.56*side*end,.17*end))
			part(Vector3(.255*end,.115,.078*side),Vector3(.108,.018,.024),"efbf70",Vector3(0,.56*side*end,.17*end))
		part(Vector3(.3*side,.062,0),Vector3(.016,.14,.096),trim)
	part(Vector3(.175,.071,0),Vector3(.05,.021,.19),"bf8045")
	part(Vector3(-.078,.055,0),Vector3(.302,.053,.15),"bf8045")
	# The keeper stands on the after thwart with a setting pole.
	figure(Vector3(.176,.081,0),"294d57","bb7436","b87148",.32,false,"392122")
	pole = groups[0].size()
	part(GRIP,Vector3(.011,.52,.011),"965225")
	part(GRIP,Vector3(.032,.105,.012),"e6a846")
	# Reserve space after the permanent parts. Update the visible
	# prefix only when loading, leaving the crossing animation free.
	for shape in 3:
		empty.append(groups[shape].size())
		for i in RESERVE[shape]: groups[shape].append(groups[shape][0])
	finish(true)
	for batch in get_children():
		batch.visibility_range_end = 10.
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moored()

func cargo(names: Array):
	selected = names.duplicate()
	var first := LEFT+(.5*PITCH if names.size()==1 else 0.)
	var cursor := empty.duplicate()
	for i in names.size():
		var recipe := loads.fetch(names[i])
		for shape in 3:
			var batch: MultiMesh = batches[shape]
			for item in recipe[shape]:
				var pose: Transform3D = item[0]
				pose.origin += Vector3(first+i*PITCH,.0815,0.)
				batch.set_instance_transform(cursor[shape],pose)
				batch.set_instance_color(cursor[shape],item[1])
				if shape!=2: batch.set_instance_custom_data(cursor[shape],item[2])
				cursor[shape] += 1
	for shape in 3: batches[shape].visible_instance_count = cursor[shape]

# Plant the paddle outside the rail. Both parts pivot at the right palm.
func stroke(turn: float):
	var axis := Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-1.)
	var grip := Transform3D(axis,GRIP)
	batches[0].set_instance_transform(pole,grip*Transform3D(Basis.from_scale(Vector3(.011,.52,.011)),Vector3.DOWN*.11))
	batches[0].set_instance_transform(pole+1,grip*Transform3D(Basis.from_scale(Vector3(.032,.105,.012)),Vector3.DOWN*.35))

func moored():
	stroke(0.)
	global_position = NEAR
	rotation = Vector3.ZERO
	cargo([])

func sail(t: float):
	global_position = NEAR.lerp(FAR,smoothstep(0.,1.,t))
	global_position.y += .009*sin(4.*PI*t)
	rotation.z = .043*sin(TAU*t)
	stroke(.31*sin(TAU*t))
