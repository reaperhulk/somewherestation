extends RefCounted

# A single indexed silhouette for long views. Take the posts, platform,
# sign and braces directly from the station before the batches are sealed.
const Model = preload("res://model.gd")
var tool := SurfaceTool.new()
var cube := BoxMesh.new().get_mesh_arrays()

func block(pose: Transform3D, paint: Color):
	tool.set_color(paint)
	var axes := pose.basis.orthonormalized()
	for j in cube[Mesh.ARRAY_INDEX]:
		tool.set_normal(axes*cube[Mesh.ARRAY_NORMAL][j])
		tool.add_vertex(pose*cube[Mesh.ARRAY_VERTEX][j])

func beam(a: Vector3, b: Vector3, width: float, tint: String):
	var axis := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	block(Transform3D(axis.scaled_local(Vector3(width,a.distance_to(b),width)),(a+b)*.5),Color(tint).srgb_to_linear())

func tank():
	# The hoops are changes of paint on the staves. Keep the full
	# diameter at the eaves and taper the cap to its actual ridge.
	var rings := [Vector2(2.23,.96),Vector2(2.405,.96),Vector2(3.046,.96),Vector2(3.122,.96),
		Vector2(3.884,.96),Vector2(3.977,1.115),Vector2(4.47,.093),Vector2(4.52,0)]
	var colors := [Model.IRON,"be804a",Model.IRON,"be804a",Model.IRON,Model.ROOF,Model.IRON]
	for row in colors.size():
		tool.set_color(Color(colors[row]).srgb_to_linear())
		var delta: Vector2 = rings[row+1]-rings[row]
		for i in 12:
			for k in ([0,1,2] if row==6 else [0,1,2,1,3,2]):
				var v: Vector2 = rings[row+k/2]
				var radial := Vector3.BACK.rotated(Vector3.UP,-TAU*((i+k%2)%12)/12.)
				tool.set_normal((radial*delta.x-Vector3.UP*delta.y).normalized())
				tool.add_vertex(Vector3(3.3,v.x,4.35)+radial*v.y)

func build(boxes: Array, crane) -> ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for item in boxes:
		var pose: Transform3D = item[0]
		var size := pose.basis.get_scale()
		if minf(size.x,minf(size.y,size.z))>=.075: block(pose,item[1])
	block(Transform3D(Basis.from_scale(Vector3(2.065,.118,2.08)),Vector3(3.3,2.21,4.35)),Color("975d36").srgb_to_linear())
	tank()
	beam(crane.PIVOT-Vector3.UP*2.3,crane.PIVOT,.17,Model.IRON)
	var bend: Vector3 = crane.mouth+Vector3.UP*crane.DROP
	beam(crane.PIVOT,bend,.133,Model.IRON)
	beam(bend,crane.mouth,.15,Model.IRON)
	var keeper := Vector3(4.16,.341,6.04)
	beam(keeper,keeper+Vector3.UP*.36,.19,Model.IRON)
	beam(keeper+Vector3.UP*.36,keeper+Vector3.UP*.75,.23,"37666a")
	beam(keeper+Vector3.UP*.75,keeper+Vector3.UP*.88,.29,"e1bc75")
	tool.index()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	tool.set_material(paint)
	return tool.commit()
