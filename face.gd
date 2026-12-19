extends RefCounted

# Horizontal sections in millimetres, from neck to hat. Concentrate
# vertices around the bridge of the nose and leave the nape coarse.
# Height, half width, front depth, back depth, nose relief.
const PROFILE = [
	[676,42,48,46,0], [694,49,82,62,0], [711,62,96,81,0],
	[743,80,103,103,0], [761,89,104,114,3], [767,92,106,119,23],
	[779,96,107,122,20], [800,99,104,122,10], [821,100,109,118,1],
	[845,98,105,109,0], [884,86,89,89,0]
]
const LONGITUDES = [-180,-145,-110,-88,-66,-48,-32,-20,-11,-6,0,6,11,20,32,48,66,88,110,145,180]

static func cast(sections := PROFILE, angles := LONGITUDES) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := angles.size()
	for row in sections.size():
		var section: Array = sections[row]
		for col in stride:
			var degrees: float = angles[col]
			var angle := deg_to_rad(degrees)
			var depth: float = section[2 if absf(degrees)<90 else 3]*cos(angle)
			depth += section[4]*(1.0-smoothstep(0,13,absf(degrees)))
			surface.set_uv(Vector2(0.5+degrees/360.0,(900-section[0])/256.0))
			surface.add_vertex(Vector3(section[1]*sin(angle),section[0],depth)*0.001)
			if row and col:
				var n := row*stride+col
				for index in [n-stride-1,n-1,n,n-stride-1,n,n-stride]:
					surface.add_index(index)
	surface.generate_normals()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://face.gdshader")
	paint.set_shader_parameter("enamel",preload("res://art/face.png"))
	surface.set_material(paint)
	return surface.commit()
