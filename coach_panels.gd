extends MeshInstance3D

# All six painted panels ride on one surface. The inner ones start beyond
# the sliding door at full travel. Their UVs crop the outer scrollwork.
var places := 0
var stories := 0
const SPACING := 0.368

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

func mount(mask: int, rides := 0):
	stories = rides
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
				tool.set_uv(Vector2(u,(town+0.02+corner.y*0.96)/4.8))
				tool.add_vertex(Vector3(x+(corner.x-0.5)*side*w,1.136-corner.y*0.202,z))
			for i in [0,1,2,0,2,3]:
				tool.add_index(base+i)
			base += 4
	# Story plates sit on the roof fascia, clear of both door and runner.
	# Reverse the order on the platform side so lettering reads forward.
	for story in 9:
		if not rides & (1<<story): continue
		var origin := Vector2((story%3)*160,300+(story/3)*60)
		for side in [-1,1]:
			tool.set_normal(Vector3.BACK*side)
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				tool.set_uv((origin+Vector2(1,1)+corner*Vector2(158,58))/480.)
				var x: float = (story-4)*SPACING+(corner.x-0.5)*0.363
				tool.add_vertex(Vector3(x*side,1.997-corner.y*0.134,side*0.628))
			for i in [0,1,2,0,2,3]:
				tool.add_index(base+i)
			base += 4
	mesh = tool.commit()
