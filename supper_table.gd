extends "res://turned_mesh.gd"

const BASE := Vector3(3.37,0.34,3.30)
const FOCUS := BASE+Vector3.UP*0.56
const CREAM := "fff2cb"
const BLUE := "214666"
const SEALS := ["cb3823","24835c","3561b4"]
const STEP := 0.53
var setting := -1

func place(p: int) -> Vector3:
	return Vector3((p-1)*STEP,.504,.07)

func bottle_base(p: int) -> Vector3:
	return place(p)+Vector3(-.087,-.001,-.246)

func pick(camera: Camera3D, point: Vector2) -> int:
	var eye := to_local(camera.project_ray_origin(point))
	var ray := global_basis.inverse()*camera.project_ray_normal(point)
	var nearest := INF
	var selected := -1
	for p in 3:
		var filled := (setting & (1<<p))!=0
		var boxes := [AABB(place(p)-Vector3(.17,0,.17),Vector3(.34,.19 if filled else .04,.34))]
		if filled:
			boxes.append(AABB(bottle_base(p)-Vector3(.05,0,.05),Vector3(.1,.277,.1)))
		for box in boxes:
			var hit = box.intersects_ray(eye,ray)
			if hit!=null and eye.distance_squared_to(hit)<nearest:
				nearest = eye.distance_squared_to(hit)
				selected = p
	return selected

func turn(center: Vector3, profile: Array, colors: Array, sides := 12):
	for j in colors.size():
		var a: Vector2 = profile[j]
		var b: Vector2 = profile[j+1]
		var slope := (b-a).normalized()
		surface.set_color(Color(colors[j]).srgb_to_linear())
		for i in sides:
			point(center,a,slope,i,sides)
			point(center,b,slope,i,sides)
			point(center,a,slope,i+1,sides)
			if b.x>0:
				point(center,a,slope,i+1,sides)
				point(center,b,slope,i,sides)
				point(center,b,slope,i+1,sides)

func bottle(c: Vector3, town: int):
	var seal: String = SEALS[town]
	turn(c,[Vector2(.066,.001),Vector2(.046,.002),Vector2(.05,.018),
		Vector2(.05,.056),Vector2(.05,.11),Vector2(.05,.15),Vector2(.022,.19),
		Vector2(.022,.24),Vector2(.027,.24),Vector2(.027,.26),Vector2(.016,.26),
		Vector2(.016,.277),Vector2(0,.277)],
		["7a4228","292311","493413",CREAM,"624819","80561d","493413",seal,seal,seal,"b07439","e2a96b"],10)
	plank(c+Vector3(0,.083,.049),Vector3(.029,.036,.006),seal)

func dish(c: Vector3, food: int):
	match food:
		0:
			turn(c,[Vector2(.084,0),Vector2(.139,.094),Vector2(.139,.106),Vector2(.127,.106),
				Vector2(.121,.084),Vector2(0,.084)],[BLUE,CREAM,BLUE,CREAM,"ba3c16"],18)
			for i in 9:
				var offset := Vector2(.035+.007*i,0).rotated(i*2.4)
				plank(c+Vector3(offset.x,.087,offset.y),Vector3(.026,.011,.018),["ffbe47","7c251c","639033"][i%3])
		1:
			for i in 3:
				turn(c+Vector3(.008*(i%2),i*.038,0),[Vector2(.1,0),Vector2(.108,.026),
					Vector2(.098,.04),Vector2(.065,.041),Vector2(0,.043)],
					["b25517","f7aa3f","f8cc67","da7512"])
			plank(c+Vector3(0,.132,0),Vector3(.057,.018,.046),"ffea90")
		2:
			for i in 3:
				var a := TAU*i/3
				var pear := c+Vector3(sin(a)*.067,0,cos(a)*.067)
				var skin: String = ["edac26","b3b533","ed8423"][i]
				turn(pear,[Vector2(.036,0),Vector2(.058,.037),Vector2(.055,.068),
					Vector2(.029,.112),Vector2(.021,.138),Vector2(0,.143)],
					["9b4818",skin,skin,skin,skin],9)
				plank(pear+Vector3(0,.155,0),Vector3(.009,.032,.009),"593214")

func set_table(supper):
	var key: int = supper.menu*8+supper.served
	if setting==key: return
	setting = key
	position = BASE
	rotation.y = PI
	visibility_range_end = 10
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for z in [-.21,.21]:
			plank(Vector3(.71*side,.24,z),Vector3(.065,.48,.065),"754022")
		plank(Vector3(.71*side,.15,0),Vector3(.045,.044,.42),"aa5c32")
	plank(Vector3(0,.15,0),Vector3(1.42,.048,.04),"854a28")
	plank(Vector3(0,.44,0),Vector3(1.65,.12,.57),"ae3926")
	for p in 3:
		var x := place(p).x
		plank(Vector3(x,.412,0),Vector3(.392,.18,.576),CREAM)
		for side in [-1,1]:
			plank(Vector3(x+side*.17,.412,0),Vector3(.014,.182,.58),BLUE)
		var plate := place(p)
		turn(plate,[Vector2(.146,0),Vector2(.108,.001),Vector2(.155,.031),
			Vector2(.142,.031),Vector2(.119,.016),Vector2(0,.016)],
			["ad8260","d8cba6",BLUE,CREAM,CREAM],20)
		plank(Vector3(x+.226,.505,.075),Vector3(.056,.01,.237),CREAM)
		plank(Vector3(x+.226,.515,.102),Vector3(.014,.009,.181),"838482")
		turn(Vector3(x+.226,.511,-.005),[Vector2(.02,0),Vector2(.024,.014),Vector2(0,.01)],["aaa497","82786d"],8)
		if supper.served & (1<<p):
			bottle(bottle_base(p),p)
			dish(plate+Vector3.UP*.016,supper.ROUTES[supper.menu][p])
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .46
	surface.set_material(finish)
	surface.index()
	mesh = surface.commit()
	surface = null
