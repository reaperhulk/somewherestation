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

func prepare(items: Array):
	var box := multimesh.mesh.get_aabb()
	var edges := PackedFloat32Array()
	var indices := []
	for i in items.size():
		var pose: Transform3D = items[i][0]
		poses.append(pose)
		paints.append(items[i][1])
		edges.append((pose*box).position.z)
		indices.append(i)
	indices.sort_custom(func(a,b): return edges[a]<edges[b])
	order = PackedInt32Array(indices)
	for i in order: limits.append(edges[i])

func configure(level: int):
	if tier==level: return
	tier = level
	var count := int(poses.size()*DENSITY[level])
	active.clear()
	for rank in order.size():
		var i := order[rank]
		if i>=count: continue
		var slot := active.size()
		multimesh.set_instance_transform(slot,poses[i])
		multimesh.set_instance_color(slot,paints[i])
		active.append(limits[rank])
	multimesh.visible_instance_count = count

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
	if multimesh.visible_instance_count!=count:
		multimesh.visible_instance_count = count
