extends MeshInstance3D
const JOINT_INTERVAL := 12
var trestles := PackedByteArray()
var index := 0

# Sweep open sections along the same curve the axles follow. U runs across
# each face, V counts ties. The sides share smooth normals along the curve.
func strip(surface: SurfaceTool, path: Curve3D, count: int, section: PackedVector2Array, rail: bool, start: float, end: float):
	var at := start
	var step := path.get_baked_length()/count
	while true:
		var frame := path.sample_baked_with_rotation(fposmod(at,count)*step)
		for j in 3:
			var edge := section[j+1]-section[j]
			var normal := frame.basis*Vector3(-edge.y,edge.x,0).normalized()
			var across := frame.basis*Vector3(edge.x,edge.y,0).normalized()
			surface.set_tangent(Plane(across,1.))
			surface.set_color(Color((1. if j==1 else 0.5) if rail else 0.,0.,0.))
			for k in 2:
				var point := section[j+k]
				surface.set_normal(normal)
				surface.set_uv(Vector2(k if rail else point.x/1.18+0.5,at))
				surface.add_vertex(frame*Vector3(point.x,point.y,0))
			if at>start:
				for offset in [-6,1,-5,-6,0,1]:
					surface.add_index(index+offset)
			index += 2
		if at==end:
			break
		at = minf(at+2.,end)

func build(path: Curve3D, bridges: PackedByteArray):
	trestles = bridges
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	index = 0
	for x in [-0.38,0.38]:
		strip(surface,path,bridges.size(),PackedVector2Array([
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
		strip(surface,path,bridges.size(),bed,false,first-0.5,i-0.5)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://track.gdshader")
	finish.set_shader_parameter("spacing",float(JOINT_INTERVAL))
	finish.set_shader_parameter("ballast",preload("res://art/ballast.png"))
	surface.set_material(finish)
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
