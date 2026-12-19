extends MultiMeshInstance3D

# The nearer barrel at the ticket bay. Local +Z faces the reader.
const BASE := Vector3(-4.3,0.815,5.68)
const FOCUS := BASE+Vector3.UP*0.036
const SIZE := Vector2(0.244,0.305)
var height := 0.0
var editions := 0
var binding := -1
var letters := 0
const TAB := Vector3(0.061,0.002,0.030)

func envelope(index: int) -> Vector3:
	return Vector3(0.144,height-0.008,(index-5)*0.033)

func has_tab(index: int) -> bool:
	return index==0 or (index in range(1,10) and bool(letters & (1<<(index-1))))

func step(index: int, direction: int) -> int:
	for offset in range(1,11):
		var candidate := posmod(index+offset*direction,10)
		if has_tab(candidate): return candidate
	return 0

func _init():
	position = BASE
	rotation.y = -1.43
	visibility_range_end = 11.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cover := BoxMesh.new()
	cover.size = Vector3.ONE
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://evening_book.gdshader")
	cloth.set_shader_parameter("print",preload("res://art/evening.svg"))
	cover.material = cloth
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = cover

func mount(s):
	var book = s.charter.tales
	var count: int = book.count()
	var choice: int = s.seats.choices[2] if count==27 and -1 not in s.seats.choices else -1
	# A conversation can unlock an envelope without printing another issue.
	var mask := 0
	var extra := 0
	for writer in 9:
		if not book.postscript(s,writer).is_empty():
			mask |= 1<<writer
			extra += 1
	if editions==count and binding==choice and letters==mask: return
	letters = mask
	editions = count
	binding = choice
	var paper := 0.005+editions*0.0019
	height = paper+0.012
	var first := 5 if binding>=0 else 3
	multimesh.instance_count = first+extra
	layer(0,Vector3(0,0.006+paper/2,0),Vector3(0.236,paper,0.296))
	layer(1,Vector3(0,0.003,0),Vector3(SIZE.x,0.006,SIZE.y))
	layer(2,Vector3(0,height-0.003,0),Vector3(SIZE.x,0.006,SIZE.y))
	if binding>=0:
		layer(3,Vector3(-0.122,height/2,0),Vector3(0.009,height,SIZE.y))
		layer(4,Vector3(0.06,height*0.54,0.163),Vector3(0.036,0.002,0.064))

	for index in range(1,10):
		if not has_tab(index): continue
		layer(first,envelope(index),TAB)
		multimesh.set_instance_custom_data(first,Color(5,(index-1)/3,index,0))
		first += 1

func layer(i: int, center: Vector3, size: Vector3):
	multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(size),center))
	multimesh.set_instance_custom_data(i,Color(i,binding+1,editions,0))

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.y>=0: return -1
	var eye := camera.project_ray_origin(point)
	var hit := to_local(eye+ray*((BASE.y+height-eye.y)/ray.y))
	if absf(hit.x)<=SIZE.x/2 and absf(hit.z)<=SIZE.y/2: return 0
	var top := BASE.y+envelope(5).y+TAB.y*0.5
	var at := to_local(eye+ray*((top-eye.y)/ray.y))
	var index := 5+roundi(at.z/0.033)
	if index in range(1,10) and has_tab(index):
		var delta := (at-envelope(index)).abs()
		if delta.x<=TAB.x/2 and delta.z<=TAB.z/2: return index
	return -1
