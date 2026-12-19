extends MultiMeshInstance3D

# The axle is local Z. Positive Z faces out on both sides of the engine.
const SEGMENTS := 24
const RED := "ac2c19"
const SHADE := "561911"
const TIRE := "74727a"
const BRASS := "d89b4f"
static var casting: ArrayMesh
static var distant: ArrayMesh
var small := false

# At 28 pixels across, a twelve-sided tire deviates from the circle by
# less than half a pixel. Keep the near casting until below 24 pixels.
func select_detail(depth: float, diameter_at_unit_depth: float):
	var reduced := depth*(28. if small else 24.)>diameter_at_unit_depth
	if reduced==small: return
	small = reduced
	multimesh.mesh = distant if small else casting

func _init():
	if not casting:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Radius, axial offset and finish of the strip to the next row.
		turn(tool,[[0.42,-0.08,TIRE],[0.42,0.065,"c4bdb0"],[0.402,0.08,TIRE],
			[0.378,0.08,RED],[0.339,0.08,SHADE],[0.339,-0.08,SHADE],[0.42,-0.08]])
		for i in 12:
			spoke(tool,TAU*i/12)
		counterweight(tool,1)
		# The boss and rim carry the spoke ends. The crank pin rides on
		# the wider first spoke, under the two connecting rods.
		turn(tool,[[0.099,-0.057,RED],[0.099,0.084,BRASS],[0.082,0.10,BRASS],[0.065,0.10]],0,SEGMENTS,2)
		tool.index()
		casting = tool.commit()
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://driver.gdshader")
		casting.surface_set_material(0,paint)
		# Keep both faces of every spoke, the open gaps, the red rim
		# and the counterweight. Merge the narrow bevels into the faces.
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		turn(tool,[[0.42,-0.08,TIRE],[0.42,0.08,"c4bdb0"],[0.378,0.08,RED],
			[0.339,0.08,SHADE],[0.339,-0.08,SHADE],[0.42,-0.08]],0,SEGMENTS,2)
		for i in 12:
			spoke(tool,TAU*i/12)
		counterweight(tool,2)
		turn(tool,[[0.099,-0.057,RED],[0.099,0.10,BRASS],[0.065,0.10]],0,SEGMENTS,2)
		tool.index()
		distant = tool.commit()
		var plain := ShaderMaterial.new()
		plain.shader = preload("res://metalwork.gdshader")
		distant.surface_set_material(0,plain)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = casting
	multimesh.instance_count = 4
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func counterweight(tool: SurfaceTool, step: int):
	# A crescent of cast iron balances the crank on the opposite side.
	turn(tool,[[0.36,0.088,RED],[0.244,0.088,SHADE],[0.244,-0.055,SHADE],
		[0.36,-0.055,SHADE],[0.36,0.088]],8,16,step)
	for i in [8,16]:
		var r := radial(i)
		var outward := r.cross(Vector3.BACK) * (1 if i==8 else -1)
		panel(tool,r*0.244,r*0.36,-0.055,0.088,outward,SHADE)

func radial(i: int) -> Vector3:
	var angle := TAU*(i%SEGMENTS)/SEGMENTS
	return Vector3(cos(angle),sin(angle),0)

func turn(tool: SurfaceTool, rows: Array, start := 0, end := SEGMENTS, step := 1):
	for j in rows.size()-1:
		var a: Array = rows[j]
		var b: Array = rows[j+1]
		var n := Vector2(b[1]-a[1],a[0]-b[0]).normalized()
		tool.set_color(Color(a[2]).srgb_to_linear())
		for i in range(start,end,step):
			var p := radial(i)
			var q := radial(i+step)
			for point in [[p,a],[p,b],[q,a],[q,a],[p,b],[q,b]]:
				var r: Vector3 = point[0]
				var row: Array = point[1]
				tool.set_normal(r*n.x+Vector3.BACK*n.y)
				tool.add_vertex(r*row[0]+Vector3.BACK*row[1])

func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, paint: String):
	tool.set_color(Color(paint).srgb_to_linear())
	tool.set_normal(normal)
	for v in ([a,b,c,a,c,d] if (c-a).cross(b-a).dot(normal)>0 else [a,c,b,a,d,c]):
		tool.add_vertex(v)

func panel(tool: SurfaceTool, a: Vector3, b: Vector3, low: float, high: float, normal: Vector3, paint: String):
	quad(tool,a+Vector3.BACK*low,b+Vector3.BACK*low,b+Vector3.BACK*high,a+Vector3.BACK*high,normal,paint)

func spoke(tool: SurfaceTool, angle: float):
	var r := Vector3(cos(angle),sin(angle),0)
	var tangent := Vector3.BACK.cross(r)
	var root := 0.057 if angle==0 else 0.022
	var tip := 0.046 if angle==0 else 0.013
	var a := r*0.078-tangent*root
	var b := r*0.35-tangent*tip
	var c := r*0.35+tangent*tip
	var d := r*0.078+tangent*root
	for side in [-1,1]:
		var face: Vector3 = Vector3.BACK*side
		var offset := face*0.051
		quad(tool,a+offset,b+offset,c+offset,d+offset,face,RED)
	panel(tool,a,b,-0.051,0.051,(b-a).cross(Vector3.BACK).normalized(),SHADE)
	panel(tool,c,d,-0.051,0.051,(d-c).cross(Vector3.BACK).normalized(),SHADE)
