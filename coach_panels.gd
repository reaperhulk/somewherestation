extends MeshInstance3D

# All six painted panels ride on one surface. The inner ones start beyond
# the sliding door at full travel. Their UVs crop the outer scrollwork.
var places := 0

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 18
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://art/coach_panels.svg")
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paint.roughness = 0.49
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission = Color.WHITE
	paint.emission_energy_multiplier = 0.095
	material_override = paint

func mount(mask: int):
	places = mask
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for town in 3:
		if not mask & (1<<town): continue
		for side in [-1,1]:
			var outside: bool = side>0
			var x: float = (town-1)*1.02 if outside else 0.749-(town-1)*0.54
			var w := 0.988 if outside else 0.516
			var z := 0.529 if outside else -0.505
			tool.set_normal(Vector3.BACK*side)
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var u: float = 0.5+(corner.x-0.5)*(1.0 if outside else 0.558)
				tool.set_uv(Vector2(u,(town+0.02+corner.y*0.96)/3.0))
				tool.add_vertex(Vector3(x+(corner.x-0.5)*side*w,1.136-corner.y*0.202,z))
			for i in [0,1,2,0,2,3]:
				tool.add_index(base+i)
			base += 4
	mesh = tool.commit()
