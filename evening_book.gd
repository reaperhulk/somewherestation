extends MultiMeshInstance3D

# The nearer barrel at the ticket bay. Local +Z faces the reader.
const BASE := Vector3(-4.3,0.815,5.68)
const FOCUS := BASE+Vector3.UP*0.036
const SIZE := Vector2(0.244,0.305)
var height := 0.0
var editions := 0
var binding := -1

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
	if editions==count and binding==choice: return
	editions = count
	binding = choice
	var paper := 0.005+editions*0.0019
	height = paper+0.012
	multimesh.instance_count = 5 if binding>=0 else 3
	layer(0,Vector3(0,0.006+paper/2,0),Vector3(0.236,paper,0.296))
	layer(1,Vector3(0,0.003,0),Vector3(SIZE.x,0.006,SIZE.y))
	layer(2,Vector3(0,height-0.003,0),Vector3(SIZE.x,0.006,SIZE.y))
	if binding>=0:
		layer(3,Vector3(-0.122,height/2,0),Vector3(0.009,height,SIZE.y))
		layer(4,Vector3(0.06,height*0.54,0.163),Vector3(0.036,0.002,0.064))

func layer(i: int, center: Vector3, size: Vector3):
	multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(size),center))
	multimesh.set_instance_custom_data(i,Color(i,binding+1,editions,0))

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.y>=0: return -1
	var eye := camera.project_ray_origin(point)
	var hit := to_local(eye+ray*((BASE.y+height-eye.y)/ray.y))
	return 0 if absf(hit.x)<=SIZE.x/2 and absf(hit.z)<=SIZE.y/2 else -1
