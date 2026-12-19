extends MeshInstance3D

# Three bays on the fixed wall of V.R. 27. Leave the opposite wall
# clear for the platform door, its cross braces and the loading ramp.
const CENTER := Vector3(-0.76,1.475,0.528)
const PRINT := preload("res://art/freight_marks.svg")
const STEP := Vector2(0.38,0.184)
const HALF := Vector2(0.269,0.168)*0.5
var marks := []

func center_of(i: int) -> Vector3:
	return CENTER+Vector3((i/3-1)*STEP.x,(1-i%3)*STEP.y,0)

func pick(camera: Camera3D, point: Vector2) -> int:
	var eye := to_local(camera.project_ray_origin(point))
	var ray := global_basis.inverse()*camera.project_ray_normal(point)
	if eye.z<=CENTER.z or ray.z>=0: return -1
	var hit := eye+ray*((CENTER.z-eye.z)/ray.z)
	var town := 1+roundi((hit.x-CENTER.x)/STEP.x)
	var row := 1-roundi((hit.y-CENTER.y)/STEP.y)
	if town not in range(3) or row not in range(3): return -1
	var i := town*3+row
	var delta := (hit-center_of(i)).abs()
	return i if marks[i]>=0 and delta.x<=HALF.x and delta.y<=HALF.y else -1

# Up/down stay within a town. Left/right look for the closest
# painted row in the next occupied column.
func step(i: int, key: Key) -> int:
	var direction := -1 if key in [KEY_LEFT,KEY_UP] else 1
	for n in [1,2]:
		if key in [KEY_UP,KEY_DOWN]:
			var next := i/3*3+posmod(i%3+n*direction,3)
			if marks[next]>=0: return next
		else:
			var town := posmod(i/3+n*direction,3)
			for offset in [0,-1,1,-2,2]:
				var row: int = i%3+offset
				if row in range(3) and marks[3*town+row]>=0: return 3*town+row
	return i

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 12
	var varnish := StandardMaterial3D.new()
	varnish.albedo_texture = PRINT
	varnish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	varnish.roughness = 0.56
	varnish.emission_enabled = true
	varnish.emission_texture = PRINT
	varnish.emission = Color.WHITE
	varnish.emission_energy_multiplier = 0.085
	material_override = varnish

func mount(choices: Array):
	if marks==choices: return
	marks = choices.duplicate()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	var base := 0
	for i in 9:
		if marks[i]<0: continue
		var center := center_of(i)
		var tile := Vector2(i/3*2+marks[i],i%3)
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			tool.set_uv((tile+Vector2(0.009,0.014)+corner*Vector2(0.982,0.972))/Vector2(6,3))
			tool.add_vertex(center+Vector3((2*corner.x-1)*HALF.x,(1-2*corner.y)*HALF.y,0))
		for n in [0,1,2,0,2,3]: tool.add_index(base+n)
		base += 4
	mesh = tool.commit()
