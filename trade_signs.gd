extends MeshInstance3D

const LOTS = preload("res://trade_orders.gd").LOTS
const RADIUS := .322
const PIVOT := .46
var mask := 0
var tool := SurfaceTool.new()

var anchors := PackedVector3Array()

func _init(line):
	for lot in LOTS:
		anchors.append(Vector3(line.lot(lot)-.46,1.337,-3.705))

func anchor(i: int) -> Vector3:
	return anchors[i]

func display(value: int):
	if mask==value: return
	mask = value
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 23.
	extra_cull_margin = .12
	position = anchor(2)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://trade_signs.gdshader")
	paint.set_shader_parameter("enamel",preload("res://art/trade.svg"))
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var box := BoxMesh.new().get_mesh_arrays()
	var disk := CylinderMesh.new()
	disk.radial_segments = 40
	disk.rings = 0
	disk.top_radius = RADIUS
	disk.bottom_radius = RADIUS
	disk.height = .046
	var casting := disk.get_mesh_arrays()
	for i in 3:
		if not mask&(1<<i): continue
		var p := anchor(i)-position
		# The iron bracket reaches back to the header above the glass.
		for x in [-.137,.137]:
			block(box,p+Vector3(x,PIVOT+.03,.37),Vector3(.034,.048,.86),0)
			block(box,p+Vector3(x,PIVOT+.061,-.046),Vector3(.05,.028,.05),1)
			block(box,p+Vector3(x,.364,0),Vector3(.018,.197,.018),2+i)
			block(box,p+Vector3(x,.309,0),Vector3(.037,.053,.039),2+i)
		block(box,p+Vector3(0,PIVOT+.03,0),Vector3(.37,.064,.049),0)
		for j in casting[Mesh.ARRAY_INDEX]:
			var v: Vector3 = casting[Mesh.ARRAY_VERTEX][j]
			var n: Vector3 = casting[Mesh.ARRAY_NORMAL][j]
			tool.set_normal(Vector3(n.x,n.z,-n.y))
			tool.set_uv(Vector2(.5,.5)-Vector2(v.x,v.z)/(.002+2.*RADIUS))
			tool.set_uv2(Vector2(2+i,float(n.y>.99)))
			tool.add_vertex(p+Vector3(v.x,v.z,-v.y))
	tool.index()
	mesh = tool.commit()
	tool.clear()

func block(box: Array, p: Vector3, size: Vector3, part: int):
	for j in box[Mesh.ARRAY_INDEX]:
		tool.set_normal(box[Mesh.ARRAY_NORMAL][j])
		tool.set_uv(Vector2.ZERO)
		tool.set_uv2(Vector2(part,0))
		tool.add_vertex(p+size*box[Mesh.ARRAY_VERTEX][j])
