extends MeshInstance3D

# One painted casting per coach. The cylinder sits between the inner
# wheels (x = ±.68, radius .24), under the floor at y = .61.
const IRON := "403735"
const COPPER := "b36332"
const BRASS := "edb858"
const CREAM := "fff3be"
const COLORS := ["b53622","295698","216843"]
const ROT := Vector3(PI/2,0,0)
var fitted := 0
var tool: SurfaceTool
var first := 0
var parts := []

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 10.
	var enamel := StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo = true
	enamel.roughness = .39
	enamel.metallic = .28
	material_override = enamel
	var round_part := CylinderMesh.new()
	round_part.height = 1.
	round_part.top_radius = .5
	round_part.bottom_radius = .5
	round_part.rings = 0
	parts.append(BoxMesh.new().get_mesh_arrays())
	for sides in [10,24,32]:
		round_part.radial_segments = sides
		parts.append(round_part.get_mesh_arrays())

func part(p: Vector3,size: Vector3,paint: String,angles := Vector3.ZERO,turned := false):
	var shape := 0 if not turned else (3 if size.x>=.13 and size.x<.2 else 2 if size.x>=.05 else 1)
	var data: Array = parts[shape]
	var basis := Basis.from_euler(angles)
	tool.set_color(Color(paint).srgb_to_linear())
	for i in data[0].size():
		tool.set_normal(basis*data[1][i])
		tool.add_vertex(p+basis*(data[0][i]*size))
	for index in data[Mesh.ARRAY_INDEX]: tool.add_index(first+index)
	first += data[0].size()

func front(p: Vector3,diameter: float,depth: float,paint: String):
	part(p,Vector3(diameter,depth,diameter),paint,ROT,true)

func badge(x: float,i: int):
	var root := Vector3(x,.442,.511)
	front(root,.174,.038,IRON)
	front(root+Vector3.BACK*.026,.16,.021,BRASS)
	front(root+Vector3.BACK*.039,.138,.009,COLORS[i])
	var p := root+Vector3.BACK*.047
	match i:
		0: # Valley Limited sun
			for k in 8:
				var a := k*TAU/8
				part(p+Vector3.UP.rotated(Vector3.BACK,a)*.045,Vector3(.009,.021,.006),CREAM,Vector3(0,0,a))
			front(p,.053,.01,CREAM)
		1: # Canyon Mail envelope
			part(p,Vector3(.092,.063,.007),CREAM)
			for side in [-1,1]:
				part(p+Vector3(side*.021,.01,.005),Vector3(.058,.009,.004),IRON,Vector3(0,0,side*.64))
		2: # Orchard Flyer apple
			for side in [-1,1]: front(p+Vector3(side*.014,-.009,side*.0006),.059,.006,CREAM)
			part(p+Vector3(.013,.034,0),Vector3(.036,.017,.006),CREAM,Vector3(0,0,.55))

func mount(mask: int):
	if fitted==mask: return
	fitted = mask
	first = 0
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axle := Vector3(0,0,PI/2)
	var p := Vector3(0,.442,.396)
	part(p,Vector3(.215,.702,.215),"315053",axle,true)
	for s in [-1,1]:
		# The clevis sits clear of the wheel rim with a separate hanger.
		part(p+Vector3(s*.348,0,0),Vector3(.229,.036,.229),COPPER,axle,true)
		part(p+Vector3(s*.369,0,0),Vector3(.171,.014,.171),BRASS,axle,true)
		part(p+Vector3(s*.387,0,0),Vector3(.073,.032,.073),IRON,axle,true)
		part(p+Vector3(s*.411,0,0),Vector3(.029,.032,.029),BRASS,axle,true)
		part(Vector3(s*.317,.582,.397),Vector3(.051,.096,.091),IRON)
		part(Vector3(s*.317,.58,.479),Vector3(.044,.1,.033),COPPER)
		front(Vector3(s*.317,.584,.503),.026,.016,BRASS)
		part(Vector3(s*.405,.5,.499),Vector3(.026,.25,.036),IRON,Vector3(0,0,s*.17))
		front(Vector3(s*.417,.441,.452),.045,.149,COPPER)
		front(Vector3(s*.417,.441,.535),.028,.021,BRASS)
	for x in [-.308,-.108,.108,.308]:
		part(p+Vector3.RIGHT*x,Vector3(.226,.023,.226),BRASS,axle,true)
	for i in 3:
		if mask&(1<<i): badge((i-1)*.211,i)
		else: front(Vector3((i-1)*.211,.442,.504),.046,.014,COPPER)
	mesh = tool.commit()
	tool = null
