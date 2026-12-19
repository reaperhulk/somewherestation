extends MeshInstance3D
const JOINT_INTERVAL := 12
var trestles := PackedByteArray()
var index := 0
var open_ends := false

# Sample each station on the curve once for all three faces and both rails.
func frames(path: Curve3D, count: int, start: float, end: float) -> Array[Transform3D]:
	var samples: Array[Transform3D] = []
	var step := path.get_baked_length()/count
	var at := start
	while true:
		samples.append(path.sample_baked_with_rotation((clampf(at,0,count) if open_ends else fposmod(at,count))*step))
		if at==end: break
		at = minf(at+2.,end)
	return samples

# Sweep one face at a time so successive triangles share their last edge.
# V counts ties. The three disjoint U ranges identify gravel, web and head.
func strip(surface: SurfaceTool, samples: Array[Transform3D], section: PackedVector2Array, rail: bool, start: float, end: float):
	for j in 3:
		var edge := section[j+1]-section[j]
		var normal := Vector3(-edge.y,edge.x,0).normalized()
		var across := Vector3(edge.x,edge.y,0).normalized()
		var u := 4. if j==1 else 2.
		for i in samples.size():
			var frame := samples[i]
			surface.set_tangent(Plane(frame.basis*across,1.))
			surface.set_normal(frame.basis*normal)
			var at := minf(start+2.*i,end)
			for k in 2:
				var point := section[j+k]
				surface.set_uv(Vector2(u+k if rail else point.x/1.18+0.5,at))
				surface.add_vertex(frame*Vector3(point.x,point.y,0))
			if i>0:
				for offset in [-2,1,-1,-2,0,1]:
					surface.add_index(index+offset)
			index += 2

func build(path: Curve3D, bridges: PackedByteArray):
	trestles = bridges
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	index = 0
	var rails := frames(path,bridges.size(),0,bridges.size())
	for x in [-0.38,0.38]:
		strip(surface,rails,PackedVector2Array([
			Vector2(x-0.024,0.102),Vector2(x-0.03,0.18),
			Vector2(x+0.03,0.18),Vector2(x+0.024,0.102)
		]),true,0,bridges.size())
	# Begin each shoulder halfway between the last bridge tie and dry land.
	var bed := PackedVector2Array([Vector2(-0.79,-0.05),Vector2(-0.59,0.045),
		Vector2(0.59,0.045),Vector2(0.79,-0.05)])
	var i := 0
	while i<bridges.size():
		if bridges[i]:
			i += 1
			continue
		var first := i
		while i<bridges.size() and not bridges[i]:
			i += 1
		var gravel := frames(path,bridges.size(),first-0.5,i-0.5)
		strip(surface,gravel,bed,false,first-0.5,i-0.5)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://track.gdshader")
	finish.set_shader_parameter("spacing",float(JOINT_INTERVAL))
	finish.set_shader_parameter("ballast",preload("res://art/ballast.png"))
	surface.set_material(finish)
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
