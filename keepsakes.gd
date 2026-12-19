extends MeshInstance3D

const PRINT = preload("res://art/keepsakes.png")
const STEP := 0.289

static func box(room: int) -> Vector3:
	return Vector3(3.01+(room-1)*1.14,2.48,0.109)

static func focus(room: int) -> Vector3:
	return box(room)+Vector3(0,0.22,0.09)

static func center_of(i: int) -> Vector3:
	return box(i/3)+Vector3((i%3-1)*STEP,0,0.133)

func mount(homes: Array):
	visibility_range_end = 10
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.BACK)
	var base := 0
	for i in 9:
		if homes[i]<0: continue
		var center := center_of(i)
		for ribbon in [false,true]:
			var start := Vector2(256*homes[i],336) if ribbon else Vector2(256*(i%3),112*(i/3))
			var height := 48 if ribbon else 112
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var pixel: Vector2 = start+Vector2.ONE*2+corner*Vector2(252,height-4)
				surface.set_uv(pixel/Vector2(768,384))
				var y: float = (0.5-corner.y)*height*0.0009+(-0.0504 if ribbon else 0.0216)
				surface.add_vertex(center+Vector3((corner.x-0.5)*0.273,y,0))
			for j in [0,1,2,0,2,3]: surface.add_index(base+j)
			base += 4
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = PRINT
	paint.roughness = 0.67
	surface.set_material(paint)
	mesh = surface.commit()
