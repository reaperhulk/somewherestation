extends RefCounted

var vertices := 0

# Sections measured in millimetres from the end of the sleeve. Each row
# gives the center, width radius and depth radius of one oval.
func cast() -> ArrayMesh:
	vertices = 0
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Turned-back linen with a narrow ochre border.
	loft(s,[[0,10,0,43,45],[0,7,0,54,55],[0,-9,0,53,54],
		[0,-13,0,49,50],[0,-13,0,21,15]],10,true)
	loft(s,[[0,0,0,29,22],[0,-25,0,36,22],[1,-48,2,42,20],
		[1,-56,2,38,15],[0,-59,2,23,8]],8)
	# The fingers share a root at the knuckles, then spread and curl.
	for i in 4:
		var x := (i-1.5)*18.
		var y: float = [-102,-111,-104,-90][i]
		var r := 8.5 if i==3 else 10.
		loft(s,[[x,-42,1,r+1,12],[x*1.14,-68,3,r,10],
			[x*1.33,y+6,9,r*.82,8],[x*1.33,y,11,3,3]],5)
	loft(s,[[25,-19,1,11,13],[39,-36,8,14,13],
		[55,-51,16,10,10],[60,-58,18,4,4]],6)
	s.generate_normals()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://waving_hand.gdshader")
	s.set_material(paint)
	return s.commit()

func loft(s: SurfaceTool, rows: Array, sides: int, cuff := false):
	var start := vertices
	vertices += sides*rows.size()
	for j in rows.size():
		var row: Array = rows[j]
		s.set_uv(Vector2(float(cuff),float(cuff and j==2)))
		for k in sides:
			var angle := TAU*k/sides
			s.add_vertex(.001*Vector3(row[0]+row[3]*sin(angle),row[1],row[2]+row[4]*cos(angle)))
			if j:
				var a := start+j*sides+k
				var b := start+j*sides+(k+1)%sides
				for index in [a-sides,b-sides,a,a,b-sides,b]:
					s.add_index(index)
	var end := start+(rows.size()-1)*sides
	for k in range(1,sides-1):
		for index in [end,end+k+1,end+k]: s.add_index(index)
