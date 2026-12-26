extends MeshInstance3D

# One opaque, shadowless surface across all three bays. The chart lanterns
# extend to z=6.152, so the brackets carry the wire lamps out past them.
const POSTS := [-3.7,-2.,0.,1.7]
const GLASS := ["ff5123","34db8b","509aff"]
const ENAMEL := ["952e19","106346","224e8b"]
const IRON := "392a28"
const GOLD := "ffc054"
const COPPER := "bd6839"
var order := []
var medal := 0
var coarse: ArrayMesh
var fine: ArrayMesh
var tool: SurfaceTool
var box := BoxMesh.new().get_mesh_arrays()
var finish := ShaderMaterial.new()

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 25.
	finish.shader = preload("res://wire_lamps.gdshader")
	material_override = finish

static func centre(i: int) -> Vector3:
	var bay := i/3
	return Vector3(lerpf(POSTS[bay],POSTS[bay+1],(i%3+1)*.25),1.782,6.268)

func hang(wire):
	if order==wire.visits and medal==wire.gold: return
	order = wire.visits.duplicate()
	medal = wire.gold
	coarse = build(false)
	fine = null
	mesh = coarse
	if is_inside_tree() and get_viewport().get_camera_3d():
		fit(get_viewport().get_camera_3d().global_position)

func fit(eye: Vector3):
	# Use distance to the whole row, with hysteresis at the changeover.
	var p := centre(4)
	p.x = clampf(eye.x,centre(0).x,centre(8).x)
	var distance := eye.distance_squared_to(p)
	if mesh==coarse and distance<81.:
		if not fine: fine = build(true)
		mesh = fine
	elif mesh!=coarse and distance>100.: mesh = coarse

func tint(paint: String,lit := false):
	var color := Color(paint).srgb_to_linear()
	color.a = 1. if lit else 0.
	tool.set_color(color)

func part(p: Vector3,size: Vector3,paint: String,angle := 0.,bearing := 0.):
	tint(paint)
	var turn := Basis(Vector3.UP,bearing)*Basis(Vector3.BACK,angle)
	for i in box[Mesh.ARRAY_INDEX]:
		tool.set_normal(turn*box[Mesh.ARRAY_NORMAL][i])
		tool.add_vertex(p+turn*(size*box[Mesh.ARRAY_VERTEX][i]))

# Radius, height and the finish up to the next ring, in millimetres.
func turn(p: Vector3,rings: Array,n: int):
	var step := TAU/n
	for j in rings.size()-1:
		var a: Array = rings[j]
		var b: Array = rings[j+1]
		var glass: bool = a[2] in GLASS
		tint(a[2],glass)
		var base: Vector3 = p+Vector3.UP*a[1]*.001
		var top: Vector3 = p+Vector3.UP*b[1]*.001
		for k in n:
			var l := Vector3.BACK.rotated(Vector3.UP,(k-.5)*step)
			var r := l.rotated(Vector3.UP,step)
			var normal: Vector3 = ((l+r).normalized()*(b[1]-a[1])+Vector3.UP*(a[0]-b[0])).normalized()
			tool.set_normal(normal)
			for v in [base+l*a[0]*.001,top+l*b[0]*.001,top+r*b[0]*.001,base+l*a[0]*.001,top+r*b[0]*.001,base+r*a[0]*.001]:
				tool.add_vertex(v)

func build(detail: bool) -> ArrayMesh:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in order.size():
		var town: int = order[i]
		var p := centre(i)
		var metal := GOLD if medal&(1<<i) else IRON
		var glass: String = GLASS[town]
		part(p+Vector3(0,.135,-.065),Vector3(.023,.016,.161),IRON)
		if not detail:
			turn(p,[[1,-96,metal],[62,-62,glass],[77,29,glass],[58,61,metal],[12,131]],6)
			continue
		var enamel: String = ENAMEL[town]
		# Square forge case, rounded orchard globe and octagonal footlight.
		var sides: int = [4,16,8][town]
		var profile: Array = [
			[[76,-49,glass],[76,49,metal]],
			[[50,-52,glass],[69,-29,glass],[76,-4,glass],[71,23,glass],[53,50,metal]],
			[[48,-49,glass],[76,46,metal]]
		][town]
		var rings := [[1,-107,metal],[16,-97,metal],[17,-89,IRON],[32,-84,enamel],[59,-70,metal],[76 if town!=2 else 55,-61,metal]]
		rings.append_array(profile)
		rings.append_array([[82,56,metal],[82,63,enamel],[53,78,metal],[55,82,metal],[41,88,IRON],[35,98,metal],[14,104,metal],[11,132]])
		turn(p,rings,sides)
		for k in (4 if town!=2 else 8):
			var angle := TAU*(k+.5)/(4 if town!=2 else 8)
			var radial := Vector3.BACK.rotated(Vector3.UP,angle)
			if town==2: part(p+radial*.064,Vector3(.006,.123,.006),metal,-.25,angle-PI/2)
			else: part(p+radial*.076,Vector3(.006,.119,.006),metal)
		# A raised enamel seal bears the local emblem.
		var pin: Vector3 = p+Vector3.BACK*[.056,.077,.068][town]
		part(pin-Vector3.BACK*.006,Vector3(.04,.04,.018),metal,PI/4)
		part(pin+Vector3.BACK*.004,Vector3(.034,.034,.005),enamel,PI/4)
		var face: Vector3 = pin+Vector3.BACK*.008
		var ivory := "fff1b5"
		match town:
			0:
				part(face,Vector3(.025,.007,.003),ivory,.68)
				part(face+Vector3(.006,.005,0),Vector3(.007,.018,.004),ivory,.68)
			1:
				for sign in [-1,1]:
					part(face+Vector3(.004*sign,-.003,0),Vector3(.011,.013,.003),ivory,sign*.25)
				part(face+Vector3(.003,.008,0),Vector3(.012,.005,.003),ivory,.48)
			2:
				for k in 4: part(face,Vector3(.004,.027,.003),ivory,k*PI/4)
	tool.index()
	var result := tool.commit()
	tool = null
	return result
