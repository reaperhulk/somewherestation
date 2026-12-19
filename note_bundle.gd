extends MultiMeshInstance3D

const BASE := Vector3(4.68,.815,5.02)
const FOCUS := BASE+Vector3.UP*.042
const TOP := Vector3(0,.062,0)
const SIZE := Vector3(.33,.009,.22)
var style := -1

func _init():
	position = BASE
	rotation.y = .21
	visibility_range_end = 9.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://note_bundle.gdshader")
	material.set_shader_parameter("covers",preload("res://art/note_covers.svg"))
	var block := BoxMesh.new()
	block.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = block
	multimesh.instance_count = 4
	layer(0,.0005,Vector3(.336,.001,.226))
	layer(1,.0055,SIZE)
	layer(2,.0315,Vector3(.323,.043,.214))
	layer(3,.0575,SIZE)

func layer(i: int, y: float, size: Vector3):
	multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(size),Vector3.UP*y))
	multimesh.set_instance_custom_data(i,Color(i,0,0,0))

func mount(next: int):
	if next==style: return
	style = next
	multimesh.mesh.material.set_shader_parameter("style",float(style))

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.y>=0: return -1
	var eye := camera.project_ray_origin(point)
	var hit := to_local(eye+ray*((BASE.y+TOP.y-eye.y)/ray.y)).abs()
	return 0 if hit.x<=SIZE.x*.5 and hit.z<=SIZE.z*.5 else -1
