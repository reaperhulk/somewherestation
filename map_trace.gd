extends RefCounted

# The map is a few hundred pixels wide even after the railway grows.
# Keep the bends to within a third of a pixel and omit intermediate ties.
static func trace(points: PackedVector2Array, first: int, last: int, out: PackedVector2Array):
	var split := -1
	var error := .3*.3
	var a := points[first]
	var b := points[last]
	for i in range(first+1,last):
		var p := points[i]
		var d := p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))
		if d>error:
			split = i
			error = d
	if split<0:
		out.append(b)
		return
	trace(points,first,split,out)
	trace(points,split,last,out)
