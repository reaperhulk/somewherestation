extends MultiMeshInstance3D

# Preserve each preset's original scatter sample. Only reorder the
# instances when changing quality, never while moving the camera.
const DENSITY := [0.55,0.82,1.0]
var poses: Array[Transform3D] = []
var paints := PackedColorArray()
var order := PackedInt32Array()
var limits := PackedFloat32Array()
var active := PackedFloat32Array()
var tier := -1
var home: MultiMesh
var west: MultiMesh
var western_order := PackedInt32Array()
var western_edges := PackedFloat32Array()
var western_active := PackedFloat32Array()
var envelope := AABB()

func prepare(items: Array):
	home = multimesh
	var box := home.mesh.get_aabb()
	var edges := PackedFloat32Array()
	var indices := []
	for i in items.size():
		var pose: Transform3D = items[i][0]
		poses.append(pose)
		paints.append(items[i][1])
		var bounds: AABB = pose*box
		envelope = bounds if i==0 else envelope.merge(bounds)
		western_edges.append(bounds.position.x)
		edges.append(bounds.position.z)
		indices.append(i)
	indices.sort_custom(func(a,b): return edges[a]<edges[b])
	order = PackedInt32Array(indices)
	for i in order: limits.append(edges[i])
	indices.sort_custom(func(a,b): return western_edges[a]<western_edges[b])
	western_order = PackedInt32Array(indices)

# Keep a second instance ordering only once the railway reaches the creek.
# Both buffers share the same rock mesh, material and rendering instance.
func open_west():
	if west: return
	west = MultiMesh.new()
	west.transform_format = MultiMesh.TRANSFORM_3D
	west.use_colors = true
	west.mesh = home.mesh
	west.instance_count = poses.size()
	upload_west(active.size())

func upload_west(count: int):
	western_active.clear()
	for i in western_order:
		if i>=count: continue
		var slot := western_active.size()
		west.set_instance_transform(slot,poses[i])
		west.set_instance_color(slot,paints[i])
		western_active.append(western_edges[i])
	west.visible_instance_count = count

func configure(level: int):
	if tier==level: return
	tier = level
	var count := int(poses.size()*DENSITY[level])
	active.clear()
	for rank in order.size():
		var i := order[rank]
		if i>=count: continue
		var slot := active.size()
		home.set_instance_transform(slot,poses[i])
		home.set_instance_color(slot,paints[i])
		active.append(limits[rank])
	home.visible_instance_count = count
	if west: upload_west(count)

# Godot frustum planes point outward. For each plane facing east, solve
# n.x*x + n.y*y + n.z*z <= d at the most permissive Y and Z in the
# scatter. The smallest of the resulting upper bounds still covers every
# visible point, even with the HUD's vertical camera offset.
func eastern_limit(camera: Camera3D) -> float:
	var limit := envelope.end.x
	for plane in camera.get_frustum():
		var n: Vector3 = plane.normal
		if n.x<.001: continue
		var y := envelope.position.y if n.y>=0 else envelope.end.y
		var z := envelope.position.z if n.z>=0 else envelope.end.z
		limit = minf(limit,(plane.d-n.y*y-n.z*z)/n.x)
	return limit+.002

func frame(camera: Camera3D):
	if tier<0: return
	var count := active.size()
	var eye := camera.get_camera_transform().origin.z
	# When the entire perspective frustum points down -Z, the eye is
	# an upper bound on visible Z. Use the nearest edge of each stone,
	# including its rotation. These stones never cast shadows.
	if count and eye<active[-1]:
		var axes := camera.global_basis
		var lens := camera.get_camera_projection()
		if axes.z.z>absf(axes.x.z/lens.x.x)+absf(axes.y.z/lens.y.y)+0.001:
			count = active.bsearch(eye+0.001)
	var selected := home
	if west and camera.global_position.x< -16.:
		var western_count := western_active.bsearch(eastern_limit(camera))
		if western_count<count:
			selected = west
			count = western_count
	if multimesh!=selected: multimesh = selected
	if multimesh.visible_instance_count!=count:
		multimesh.visible_instance_count = count
