extends MeshInstance3D

const CENTER := Vector3(-6.14,0.87,-0.53)
const FOCUS := CENTER+Vector3.BACK*0.22
const STEP := 0.39
const PRINT := preload("res://art/brands.png")
var count := 0
var tags := 0
var replies := 0

static func crate(i: int) -> Vector3:
	return CENTER+Vector3(i/3-1,1-i%3,0)*STEP

func mount(s):
	count = s.scales.count()
	replies = s.spares.replies.size()
	tags = 0
	position = CENTER+Vector3.BACK*0.225
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 14
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.BACK)
	var atlas := PRINT.get_size()
	var base := 0
	for i in 9:
		if not s.scales.balanced(i):
			continue
		var center := crate(i)-CENTER
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv((Vector2(i/3,i%3)+corner*0.98+Vector2.ONE*0.01)*256./atlas)
			surface.add_vertex(center+Vector3(corner.x-0.5,0.5-corner.y,0)*0.274)
		for index in [0,1,2,0,2,3]: surface.add_index(base+index)
		base += 4
		# The upper batten carries the signed-off weight of each end.
		var plate := Vector2(i/3*256+9,768+i%3*64+12)
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv((plate+corner*Vector2(238,40))/atlas)
			surface.add_vertex(center+Vector3((corner.x-0.5)*0.288,0.166+(0.5-corner.y)*0.048,0.009))
		for index in [0,1,2,0,2,3]: surface.add_index(base+index)
		base += 4
		if not s.spares.dates[i]: continue
		# Print the receiving town on the lower batten. Crop its masthead
		# from the same sheet and fold the right edge into a point.
		var town: int = s.spares.route(i,s.spares.choices[i])%3
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2(1.09,0.5),Vector2.ONE,Vector2.DOWN]:
			var pixel := Vector2(town*256+14+minf(corner.x,1.)*228,17+corner.y*39)
			surface.set_uv(pixel/atlas)
			surface.add_vertex(center+Vector3((corner.x-0.545)*0.265,-0.166+(0.5-corner.y)*0.044,0.011))
		for index in [0,1,3,0,3,4,1,2,3]: surface.add_index(base+index)
		base += 5
		tags += 1
	# Each clipping belongs to two crates. Keep the newest at the top,
	# in reading order. Five fit between the upper and lower battens.
	for i in 9:
		var others: Array = s.spares.neighbors(i)
		for n in others.size():
			var sealed := int(s.spares.sent(i,others[n])>=0)
			var center := crate(i)-CENTER+Vector3(0.162,0.106-0.053*n,0.011)
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				surface.set_uv((Vector2(96*sealed+8,966)+corner*Vector2(80,52))/atlas)
				surface.add_vertex(center+Vector3((corner.x-0.5)*0.049,(0.5-corner.y)*0.032,0))
			for index in [0,1,2,0,2,3]: surface.add_index(base+index)
			base += 4
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = PRINT
	paint.roughness = 0.9
	surface.set_material(paint)
	mesh = surface.commit()
