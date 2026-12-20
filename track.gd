extends MeshInstance3D
const JOINT_INTERVAL := 12
var trestles := PackedByteArray()
var index := 0
var open_ends := false

class Sweep:
	var samples: Array[Transform3D] = []
	var stations := PackedFloat32Array()

# Sample each station on the curve once for all three faces and both rails.
func frames(path: Curve3D, count: int, start: float, end: float) -> Sweep:
	var sweep := Sweep.new()
	var step := path.get_baked_length()/count
	var at := start
	while true:
		sweep.stations.append(at)
		sweep.samples.append(path.sample_baked_with_rotation((clampf(at,0,count) if open_ends else fposmod(at,count))*step))
		if at==end: break
		# On the long western tangents, double the span if the chord
		# midpoint stays within .003 of the curve. Keep UVs in tie units so the
		# visible joints still line up with the axle sounds.
		if open_ends and at+4.<=end:
			var mid := path.sample_baked((at+2.)*step)
			var chord: Vector3 = sweep.samples.back().origin.lerp(path.sample_baked((at+4.)*step),.5)
			if mid.distance_squared_to(chord)<.003*.003:
				at += 4.
				continue
		at = minf(at+2.,end)
	return sweep

# Sweep one face at a time so successive triangles share their last edge.
# V counts ties. The three disjoint U ranges identify gravel, web and head.
func strip(surface: SurfaceTool, sweep: Sweep, section: PackedVector2Array, rail: bool, blade := 0.):
	for j in 3:
		var edge := section[j+1]-section[j]
		var normal := Vector3(-edge.y,edge.x,0).normalized()
		var across := Vector3(edge.x,edge.y,0).normalized()
		var u := 4. if j==1 else 2.
		for i in sweep.samples.size():
			var frame := sweep.samples[i]
			surface.set_tangent(Plane(frame.basis*across,1.))
			surface.set_normal(frame.basis*normal)
			var at := sweep.stations[i]
			# Each blade tapers towards the stock rail. Three two-tie
			# spans carry the throw, then the heel stays fixed.
			var weight := clampf(3.-.5*(at-sweep.stations[1]),0.,3.) if blade else 0.
			for k in 2:
				var point := section[j+k]
				if weight:
					var centre := .38*blade
					if i==0: point.x = lerpf(centre,point.x,.22)+blade*.011
					else: point.x += (centre-point.x)*weight*.18+blade*.004*weight
				surface.set_uv(Vector2(u+k+8.*weight if rail else point.x/1.18+0.5,at))
				surface.add_vertex(frame*Vector3(point.x,point.y,0))
			if i>0:
				for offset in [-2,1,-1,-2,0,1]:
					surface.add_index(index+offset)
			index += 2

func build(path: Curve3D, bridges: PackedByteArray, turnout := -1, lead := Transform3D.IDENTITY):
	trestles = bridges
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	index = 0
	var rails := frames(path,bridges.size(),0,bridges.size())
	# Share the cut edge exactly, including the local curve's tangent.
	if open_ends and turnout>=0: rails.samples[0] = lead
	for x in [-0.38,0.38]:
		var profile := PackedVector2Array([
			Vector2(x-0.024,0.102),Vector2(x-0.03,0.18),
			Vector2(x+0.03,0.18),Vector2(x+0.024,0.102)
		])
		if turnout>=0 and ((x>0.)==open_ends):
			# The two outside rails stay continuous. At the fork the
			# local left rail continues as the western left rail.
			if not open_ends:
				strip(surface,frames(path,bridges.size(),0,turnout),profile,true)
			var tongue := frames(path,bridges.size(),turnout+4,bridges.size())
			var tip := turnout+3.3
			tongue.stations.insert(0,tip)
			tongue.samples.push_front(path.sample_baked_with_rotation(tip*path.get_baked_length()/bridges.size()))
			strip(surface,tongue,profile,true,signf(x))
		else:
			strip(surface,rails,profile,true)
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
		strip(surface,gravel,bed,false)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://track.gdshader")
	finish.set_shader_parameter("spacing",float(JOINT_INTERVAL))
	finish.set_shader_parameter("ballast",preload("res://art/ballast.png"))
	finish.set_shader_parameter("rolled",preload("res://art/rolled_steel.png"))
	surface.set_material(finish)
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
