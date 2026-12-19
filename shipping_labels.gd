extends MeshInstance3D

const CENTER := Vector3(-6.14,0.87,-0.53)
const FOCUS := CENTER+Vector3.BACK*0.22
const STEP := 0.39
const PRINT := preload("res://art/brands.png")
var count := 0

static func crate(i: int) -> Vector3:
	return CENTER+Vector3(i/3-1,1-i%3,0)*STEP

func mount(scales):
	count = scales.count()
	position = CENTER+Vector3.BACK*0.225
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 14
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		if not scales.balanced(i):
			continue
		var center := crate(i)-CENTER
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv((Vector2(i/3,i%3)+corner*0.98+Vector2.ONE*0.01)/3.0)
			surface.set_normal(Vector3.BACK)
			surface.add_vertex(center+Vector3(corner.x-0.5,0.5-corner.y,0)*0.274)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = PRINT
	paint.roughness = 0.9
	surface.set_material(paint)
	mesh = surface.commit()
