extends MultiMeshInstance3D

const BASE := Vector3(-4.3,.815,5.12)
const FOCUS := BASE+Vector3.UP*.04
const CLOTH := ["932727","15533f","203f6d"]
const SIZE := Vector3(.354,.006,.236)
var tiles := Vector3i(-1,-1,-1)

func _init():
	position = BASE
	rotation.y = -1.66
	visibility_range_end = 9.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cover := BoxMesh.new()
	var binding := ShaderMaterial.new()
	binding.shader = preload("res://depot_copy.gdshader")
	binding.set_shader_parameter("tooling",preload("res://art/sketch_cover.png"))
	binding.set_shader_parameter("marks",preload("res://art/freight_marks.svg"))
	cover.material = binding
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = cover
	multimesh.instance_count = 6
	layer(0,Vector3(0,.021,0),Vector3(.344,.028,.227))
	layer(1,Vector3(0,.004,0),SIZE)
	layer(2,Vector3(0,.038,0),SIZE)
	layer(3,Vector3(-.176,.021,0),Vector3(.012,.04,.236))
	layer(4,Vector3(.094,.016,.127),Vector3(.023,.002,.045))
	layer(5,Vector3(0,.0006,0),Vector3(.357,.001,.24))

func layer(i: int, point: Vector3, size: Vector3):
	multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(size),point))
	multimesh.set_instance_custom_data(i,Color(i,0,0,0))

func mount(s):
	var next := Vector3i()
	for row in 3:
		var town: int = s.sketchbook.pages[row]
		next[row] = town*2+s.tags.choices[town*3+row]
	if tiles==next: return
	tiles = next
	var binding: ShaderMaterial = multimesh.mesh.material
	binding.set_shader_parameter("tiles",Vector3(tiles))
	binding.set_shader_parameter("cloth",Color(CLOTH[tiles.z/2]))

func center_of(row: int) -> Vector3:
	return Vector3(((195.+210.*row)/768.-.5)*SIZE.x,.041,(287./512.-.5)*SIZE.z)

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.y>=0: return -1
	var eye := camera.project_ray_origin(point)
	var hit := to_local(eye+ray*((BASE.y+.041-eye.y)/ray.y))
	for row in 3:
		var d := (hit-center_of(row)).abs()
		if d.x<=.044 and d.z<=.029: return row
	return -1
