extends MeshInstance3D

# One painted wooden train on the freight office crates. Build only when
# the crew gives a new piece or the street is restored from a save.
const WOOD := "c58140"
const GOLD := "ffca62"
const BLACK := "27212a"
const PAINT := ["b23223","167054","245587"]
const PITCH := 0.281
const PIVOT := Vector3(-0.06,0.281,-0.087)
var pieces := 0
var badges := 0
var brass := false
var relays := 0
var signals := 0
var loads := 0
var flags := 0
var surface: SurfaceTool
var block: BoxMesh
var wheel: CylinderMesh

func part(center: Vector3, size: Vector3, paint: String, axis := Vector3.ZERO):
	var round_part := axis!=Vector3.ZERO
	var arrays := wheel.surface_get_arrays(0) if round_part else block.surface_get_arrays(0)
	var rotation_basis := Basis(axis,PI/2) if round_part else Basis.IDENTITY
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	surface.set_color(Color(paint).srgb_to_linear())
	for index in arrays[Mesh.ARRAY_INDEX]:
		surface.set_normal(rotation_basis*normals[index])
		surface.add_vertex(center+rotation_basis*(size*points[index]))

# Paint directly onto the front of the turned wheels and car doors.
# Keep the flat work on the same surface as the carved pieces.
func disc(center: Vector3, radius: float, paint: String, sides := 12):
	surface.set_color(Color(paint).srgb_to_linear())
	surface.set_normal(Vector3.BACK)
	for i in range(1,sides-1):
		for j in [0,i,i+1]:
			var angle: float = TAU*j/sides
			surface.add_vertex(center+Vector3(cos(angle),-sin(angle),0)*radius)

func stripe(center: Vector3, a: Vector2, b: Vector2, width: float):
	var normal := (b-a).orthogonal().normalized()*width*0.5
	for point in [a-normal,b-normal,b+normal,a-normal,b+normal,a+normal]:
		surface.add_vertex(center+Vector3(point.x,point.y,0)*0.001)

func emblem(x: float, town: int):
	var center := Vector3(x,0.134,0.066)
	var ink: String = ["751711","103a28","132d53"][town]
	disc(center,0.038,GOLD,20)
	center.z += 0.001
	surface.set_color(Color(ink).srgb_to_linear())
	match town:
		0: # Survey compass
			for i in 16:
				surface.add_vertex(center)
				for j in [i,i+1]:
					var angle: float = -TAU*j/16
					var r: float = [0.032,0.011,0.023,0.011][j%4]
					surface.add_vertex(center+Vector3(cos(angle),sin(angle),0)*r)
			disc(center+Vector3.BACK*0.001,0.005,GOLD,8)
		1: # Orchard fence
			for offset in [-16,0,16]:
				stripe(center,Vector2(offset,-22),Vector2(offset,21),7)
			for y in [-9,9]:
				stripe(center,Vector2(-25,y),Vector2(25,y),5)
		2: # The Silver Bend band
			stripe(center,Vector2(-12,16),Vector2(18,23),7)
			for i in 2:
				var stem := Vector2(-13+i*29,-17+i*7)
				stripe(center,stem,stem+Vector2(0,35),5)
				disc(center+Vector3(stem.x-4,stem.y,0.5)*0.001,0.008,ink,10)

# Paint two panels per car. The light comes from opposite ends of
# the train on the two sides of each badge. Coordinates are millimetres.
func landscape(x: float, town: int, gilded: bool):
	var cream := "fff1bb"
	for side in [-1,1]:
		var panel := Vector3(x+0.084*side,0.133,0.0605)
		surface.set_normal(Vector3.BACK)
		if gilded:
			surface.set_color(Color(GOLD).srgb_to_linear())
			for edge in [-1,1]:
				stripe(panel,Vector2(-27,45*edge),Vector2(27,45*edge),3)
				stripe(panel,Vector2(26*edge,-45),Vector2(26*edge,45),3)
		panel.z += 0.0005
		disc(panel+Vector3(0.012*side,0.024,0),0.008,GOLD,10)
		surface.set_color(Color(cream).srgb_to_linear())
		match town:
			0: # Flat-topped butte with a lower shelf.
				stripe(panel,Vector2(-21,-23),Vector2(21,-23),4)
				stripe(panel,Vector2(-6*side,-21),Vector2(-6*side,8),16)
				stripe(panel,Vector2(10*side,-21),Vector2(10*side,-8),10)
				stripe(panel,Vector2(-17*side,9),Vector2(5*side,9),4)
			1: # A cottonwood with a fork in the trunk.
				stripe(panel,Vector2(0,-27),Vector2(0,3),5)
				for branch in [-1,1]:
					stripe(panel,Vector2(0,-14),Vector2(13*branch,0),4)
					disc(panel+Vector3(0.012*branch,0,0),0.008,cream,8)
				disc(panel+Vector3(0,0.008,0),0.011,cream,10)
			2: # The water doubles back below the horizon.
				stripe(panel,Vector2(-20,5),Vector2(20,5),3)
				var bend := [Vector2(4,5),Vector2(-11,-5),Vector2(10,-14),Vector2(-15,-27)]
				for j in 3:
					stripe(panel,bend[j],bend[j+1],3+j*1.5)

# Lower-quadrant semaphore behind each boxcar. The arm drops on
# inspection so the indication is legible even without the lens color.
func semaphore(x: float, clear: bool):
	var pivot := Vector3.RIGHT*x+PIVOT
	part(Vector3(pivot.x,0.1485,-0.087),Vector3(0.021,0.309,0.016),"f5c990")
	part(pivot+Vector3.UP*0.024,Vector3(0.036,0.009,0.021),BLACK)
	var arm := Vector2(0.9,-0.436) if clear else Vector2.RIGHT
	var center := pivot+Vector3.BACK*0.011
	surface.set_normal(Vector3.BACK)
	surface.set_color(Color(BLACK).srgb_to_linear())
	stripe(center,arm*12,arm*102,32)
	center.z += 0.001
	surface.set_color(Color("bb2719").srgb_to_linear())
	stripe(center,arm*12,arm*99,26)
	surface.set_color(Color("fff1bb").srgb_to_linear())
	stripe(center+Vector3.BACK*0.001,arm*68,arm*82,26)
	disc(center+Vector3.BACK*0.002,0.036,BLACK,16)
	disc(center+Vector3.BACK*0.003,0.029,GOLD,16)
	disc(center+Vector3.BACK*0.004,0.022,"13aa73" if clear else "ef3017",16)
	disc(center+Vector3(-0.007,0.008,0.005),0.006,"fff1bb",8)

func focus() -> Vector3:
	return position+Vector3.UP*(0.17 if signals else 0.10)

func car(town: int) -> Vector3:
	return Vector3.RIGHT*((town-0.5)*PITCH)

# Pick the painted car front and the semaphore behind it at their own
# depths. Leave the gaps between cars free for camera drags.
func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.z>=0: return -1
	var eye := to_local(camera.project_ray_origin(point))
	for town in 3:
		var local := eye-car(town)
		var hit := local+ray*((0.065-local.z)/ray.z)
		if absf(hit.x)<=0.127 and hit.y>=0 and hit.y<=(.249 if town<loads else .205): return town
		if not (signals & (1<<town)): continue
		hit = local+ray*((PIVOT.z+0.013-local.z)/ray.z)-PIVOT
		if hit.x>=-0.04 and hit.x<=0.106 and hit.y>=-0.073 and hit.y<=0.04: return town
	return -1

# Keep these little cargo samples ahead of the semaphore posts.
func roof_load(x: float, town: int):
	var beam := town==0
	var axis := Vector3.ZERO if beam else Vector3.BACK
	var width := .038 if town==1 else .03
	var center := Vector3(x,.205+width*.5,.025)
	var body: String = ["934122","488277","c06831"][town]
	part(center,Vector3(.234,width,width) if beam else Vector3(width,.234,width),body,axis)
	for side in [-1,1]:
		var band := width+.005
		var strap := GOLD if loads>=town+4 else BLACK
		part(center+Vector3.RIGHT*side*.078,Vector3(.014,band,band) if beam else Vector3(band,.014,band),strap,axis)
	if town==2:
		part(center+Vector3.RIGHT*.108,Vector3(.034,.017,.034),"c22b21",axis)

# Fly the visiting town’s colors above the load, clear of the signal
# behind it and the weigh slip on the crate below.
func pennant(x: float, mark: int):
	var staff := Vector3(x+.107,.326,.059)
	part(staff+Vector3.DOWN*.039,Vector3(.008,.165,.008),WOOD)
	part(staff+Vector3.UP*.045,Vector3.ONE*.013,GOLD)
	surface.set_normal(Vector3.BACK)
	for inset in [0.,.006]:
		surface.set_color(Color(GOLD if inset==0. else PAINT[(mark&3)-1]).srgb_to_linear())
		for edge in [1,-1,0]:
			var point := Vector3(-inset if edge else -.112+inset*3.,edge*(.036-inset),.005+inset*.2)
			surface.add_vertex(staff+point)
	if mark&4:
		disc(staff+Vector3(-.029,0,.008),.012,GOLD,10)

func mount(count: int, cleared: int, perfect: int, relay_count: int, indications: int, deliveries: int, pennants: int):
	var total := 1+count/3
	var marks := int(cleared>=1)+int(cleared>=3)+int(cleared>=6)
	if pieces==total and badges==marks and brass==(perfect>0) and relays==mini(6,relay_count) and signals==indications and loads==mini(6,deliveries) and flags==pennants: return
	flags = pennants
	loads = mini(6,deliveries)
	signals = indications
	relays = mini(6,relay_count)
	pieces = total
	badges = marks
	brass = perfect>0
	position = Vector3(-6.14,1.479,-0.43)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 8
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	block = BoxMesh.new()
	wheel = CylinderMesh.new()
	wheel.height = 1
	wheel.radial_segments = 10
	wheel.rings = 0
	var length := pieces*PITCH+0.028
	part(Vector3(0,-0.015,0),Vector3(length,0.019,0.19),"63361e")
	for rail in [-0.064,0.064]:
		part(Vector3(0,-0.003,rail),Vector3(length,0.007,0.02),"e1a756")
	for i in pieces:
		var x := (i-(pieces-1)*0.5)*PITCH
		part(Vector3(x,0.064,0),Vector3(0.27,0.029,0.134),WOOD)
		for offset in [-0.078,0.078]:
			part(Vector3(x+offset,0.038,0),Vector3(0.076,0.159,0.076),BLACK,Vector3.RIGHT)
			disc(Vector3(x+offset,0.038,0.081),0.014,GOLD,10)
		if i==0:
			if brass:
				part(Vector3(x,0.029,0.085),Vector3(0.175,0.011,0.006),GOLD)
				part(Vector3(x+0.074,0.214,0.075),Vector3(0.132,0.009,0.012),GOLD)
				part(Vector3(x+0.074,0.122,0.062),Vector3(0.086,0.008,0.008),GOLD)
				for pin in [-0.078,0.078]:
					disc(Vector3(x+pin,0.029,0.089),0.006,"9d4023",8)
			part(Vector3(x+0.074,0.145,0),Vector3(0.1,0.145,0.122),"ae291b")
			part(Vector3(x+0.074,0.164,0.062),Vector3(0.06,0.062,0.006),BLACK)
			part(Vector3(x+0.074,0.223,0),Vector3(0.132,0.022,0.159),BLACK)
			part(Vector3(x-0.05,0.128,0),Vector3(0.109,0.158,0.109),"244545",Vector3.BACK)
			part(Vector3(x-0.13,0.128,0),Vector3(0.055,0.012,0.055),GOLD,Vector3.BACK)
			for band in [-0.119,-0.012]:
				part(Vector3(x+band,0.128,0),Vector3(0.115,0.015,0.115),GOLD,Vector3.BACK)
			part(Vector3(x-0.087,0.205,0),Vector3(0.039,0.064,0.039),BLACK)
			part(Vector3(x-0.087,0.238,0),Vector3(0.058,0.018,0.058),GOLD)
		else:
			var mark := (flags>>((i-1)*3))&7
			if mark: pennant(x,mark)
			if loads>=i: roof_load(x,i-1)
			if signals & (1<<(i-1)): semaphore(x,bool(signals & (1<<(i+2))))
			part(Vector3(x,0.133,0),Vector3(0.234,0.115,0.119),PAINT[i-1])
			part(Vector3(x,0.196,0),Vector3(0.253,0.018,0.138),"f5c990")
			for side in [-1,1]:
				part(Vector3(x+side*0.047,0.133,0.061),Vector3(0.009,0.11,0.008),GOLD)
			if i<=badges:
				emblem(x,i-1)
				if relays>=i: landscape(x,i-1,relays>=i+3)
			else:
				disc(Vector3(x,0.134,0.065),0.024,GOLD)
	var varnish := StandardMaterial3D.new()
	varnish.vertex_color_use_as_albedo = true
	varnish.roughness = 0.55
	surface.set_material(varnish)
	surface.index()
	mesh = surface.commit()
	surface = null
	block = null
	wheel = null
