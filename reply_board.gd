extends MultiMeshInstance3D

# Two door leaves, each with room for nine replies. The fullest railway
# has six gifts in one town and three in another (15 + 3 pairings).
const FOCUS := Vector3(-1,1.055,2.889)
const SIZE := Vector2(0.208,0.158)
const WAX := ["ae3824","326653","38578c"]
var keys := []

static func center(i: int) -> Vector3:
	return FOCUS+Vector3((2.5-i%6)*0.223,[0.371,0.17,-0.363][i/6],0)

static func pose(i: int) -> Transform3D:
	var frame := Basis(Vector3.UP,PI).rotated(Vector3.FORWARD,.026*((i*7)%5-2))
	return Transform3D(frame,center(i))

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 13.
	var card := QuadMesh.new()
	card.size = SIZE
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://reply_board.gdshader")
	card.material = ink
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = card

func mount(gifts):
	keys = gifts.replies.keys()
	keys.sort_custom(func(a,b): return gifts.replies[a]<gifts.replies[b])
	multimesh.instance_count = keys.size()
	for i in keys.size():
		var donor: int = keys[i]/10
		var town: int = gifts.route(donor,gifts.choices[donor])%3
		multimesh.set_instance_transform(i,pose(i))
		multimesh.set_instance_color(i,Color(WAX[town]).srgb_to_linear())

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.z<=0: return -1
	var eye := camera.project_ray_origin(point)
	var hit := eye+ray*((FOCUS.z-eye.z)/ray.z)
	for i in keys.size():
		var delta := hit-center(i)
		if absf(delta.x)<0.11 and absf(delta.y)<0.084: return i
	return -1
