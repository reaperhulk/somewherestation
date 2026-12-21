extends MultiMeshInstance3D

const BASE := Vector3(4.68,.815,4.46)
const FOCUS := BASE+Vector3.UP*.03
const WRAP := ["955333","40705b","365170","824141","c38a40"]
var slots := []
var sender := -1
var postcard := -1
const CARD := Vector3(0,.025,-.075)
const CARD_SIZE := Vector3(.232,.006,.116)
var finished := false
var used := 0

func _init():
	position = BASE
	rotation.y = 1.31
	visibility_range_end = 9.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://parcel_tray.gdshader")
	wood.set_shader_parameter("grain",preload("res://art/timber.png"))
	wood.set_shader_parameter("lettering",preload("res://art/parcel_type.png"))
	var block := BoxMesh.new()
	block.material = wood
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = block
	multimesh.instance_count = 41

func piece(center: Vector3, size: Vector3, paint: String, style := 0):
	multimesh.set_instance_transform(used,Transform3D(Basis.from_scale(size),center))
	multimesh.set_instance_color(used,Color(paint).srgb_to_linear())
	multimesh.set_instance_custom_data(used,Color(style,postcard if style==7 else maxi(0,sender),0,0))
	used += 1

func top(i: int) -> Vector3:
	if i==10: return Vector3(0,.022+height(),-.075)
	return Vector3((i%5-2)*.077,.035,.021+.067*(i/5))

func height() -> float:
	return .036 if finished else .078

func mount(parcels):
	var next: int = parcels.waiting()
	if used and sender==next and slots.size()==parcels.total()+int(next>=0 or parcels.total()==10): return
	sender = next
	finished = parcels.total()==10
	used = 0
	slots.clear()
	postcard = -1
	piece(Vector3(0,.01,0),Vector3(.41,.02,.30),"854626")
	piece(Vector3(0,.021,0),Vector3(.391,.002,.28),"244440",1)
	for side in [-1,1]:
		piece(Vector3(.20*side,.03,0),Vector3(.01,.024,.30),"a45d34")
		piece(Vector3(0,.03,.145*side),Vector3(.39,.024,.01),"a45d34")
		for end in [-1,1]:
			piece(Vector3(.194*side,.043,.134*end),Vector3(.022,.004,.032),"d59b48",1)
	for i in 4:
		piece(Vector3((i-1.5)*.077,.027,.055),Vector3(.004,.012,.134),"c2884a")
	for z in [-.012,.055,.122]:
		piece(Vector3(0,.027,z),Vector3(.389,.012,.004),"c2884a")
	if sender>=0 or finished:
		slots.append(10)
		var pos := top(10)
		if finished:
			piece(pos-Vector3.UP*.018,Vector3(.19,.028,.092),"f4d899",1)
			for y in [.002,.034]:
				piece(pos-Vector3.UP*y,Vector3(.20,.004,.10),"166053",4)
			piece(pos+Vector3(-.095,-.018,0),Vector3(.012,.036,.1),"792915",1)
		else:
			piece(pos-Vector3.UP*height()*.5,Vector3(.166,height(),.096),WRAP[sender],3)
			piece(pos+Vector3(.043,.001,.022),Vector3(.069,.002,.032),"ffe9c1",5)
	elif not parcels.ledger.is_empty():
		var last: Array = parcels.ledger.back()
		postcard = last[0]+5*(last[3]-1)
		piece(CARD,CARD_SIZE,"ffe2ad",7)
	for i in 10:
		if parcels.stamp(i%5,1+i/5):
			slots.append(i)
			piece(top(i)-Vector3.UP*.0065,Vector3(.068,.013,.053),"f8dfac" if i<5 else "eed6af",2)
			piece(top(i)+Vector3(0,.001,.002),Vector3(.014,.002,.014),"b9311c" if i<5 else "20605b",6)
	multimesh.visible_instance_count = used

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.y>=0: return -1
	var eye := camera.project_ray_origin(point)
	if postcard>=0:
		var hit := to_local(eye+ray*((BASE.y+CARD.y+CARD_SIZE.y*.5-eye.y)/ray.y))-CARD
		if absf(hit.x)<=CARD_SIZE.x*.5 and absf(hit.z)<=CARD_SIZE.z*.5: return postcard
	for i in slots:
		var center := top(i)
		var hit := (to_local(eye+ray*((BASE.y+center.y-eye.y)/ray.y))-center).abs()
		if i==10:
			if hit.x<=(.1 if finished else .083) and hit.z<=.05: return i
		elif hit.x<=.034 and hit.z<=.0265: return i
	return -1
