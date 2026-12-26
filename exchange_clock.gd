extends "res://model.gd"

# A cast post clock stands clear of the largest version of each works.
const OFFSET := [Vector3(1.95,0,1.14),Vector3(-2.55,.40,1.81),Vector3(-2.02,0,1.97)]
const ENAMEL := ["263d49","175449","8f2325"]
const CENTER := Vector3(0,1.88,0)
const INK := "291f21"
var location := -1
var shown := -2

# The dial is large in the letter portrait. Use a rounder rim here,
# retaining the common clock material and a half-resolution distant mesh.
func part_mesh(shape: int) -> Mesh:
	var shared := super.part_mesh(shape)
	if shape!=1: return shared
	var drum := CylinderMesh.new()
	drum.radial_segments = 24
	drum.rings = 0
	drum.height = 1.
	drum.material = shared.surface_get_material(0)
	return capped_mesh(drum)

func build(town: int,source: int):
	if town==1: rotation.y = PI
	position = preload("res://civic_works.gd").SITES[town]+basis*OFFSET[town]
	var paint: String = ENAMEL[source]
	location = town
	part(Vector3(0,.09,0),Vector3(.55,.24,.55),INK)
	part(Vector3(0,.24,0),Vector3(.43,.15,.43),paint)
	part(Vector3(0,.54,0),Vector3(.325,.52,.325),paint)
	part(Vector3(0,1.11,0),Vector3(.168,.71,.168),paint,Vector3.ZERO,1)
	for h in [.33,.8,1.38]:
		part(Vector3(0,h,0),Vector3(.371,.047,.371),BRASS,Vector3.ZERO,1)
	for side in [-1,1]:
		strut(Vector3(0,1.15,0),Vector3(side*.31,1.59,0),.038,BRASS)
		part(Vector3(side*.316,1.59,0),Vector3.ONE*.086,BRASS,Vector3.ZERO,2)
	var p := CENTER
	var face := Vector3(PI/2,0,0)
	part(p,Vector3(.99,.23,.99),paint,face,1)
	part(p+Vector3.BACK*.11,Vector3(.902,.052,.902),BRASS,face,1,preload("res://platform.gd").DIAL)
	# Keep both moving hands together in the shadowless trim batch.
	part(p,Vector3.ONE*.03,"8d261a",Vector3.ZERO,5)
	part(p,Vector3.ONE*.03,INK,Vector3.ZERO,5)
	part(p+Vector3.BACK*.18,Vector3.ONE*.085,BRASS,Vector3.ZERO,2)
	part(p+Vector3.UP*.49,Vector3(.19,.1,.19),paint,Vector3.ZERO,1)
	part(p+Vector3.UP*.59,Vector3.ONE*.134,BRASS,Vector3.ZERO,2)
	street_details = true
	finish(true)
	set_time(-1)
	for batch in get_children():
		if batch is MultiMeshInstance3D: batch.visibility_range_end = 26.
	carve_keeper(source)

func wind(clocks):
	set_time(clocks.left[location] if clocks.active>=0 or clocks.awards else -1)

func set_time(deficit: int):
	if shown==deficit: return
	turning = 0.
	shown = deficit
	for i in 2:
		batches[5].set_instance_transform(i,hand_pose(i,deficit))

func hand_pose(i: int,deficit: float,minutes := 0.) -> Transform3D:
	var hour := PI/3-PI/36 if deficit<0 else TAU*deficit/12.
	var minute := -PI/3 if deficit<0 else minutes
	var pivot := Transform3D(Basis(Vector3.BACK,minute if i else hour),CENTER)
	var hand := Transform3D(Basis.from_scale(Vector3(.022,.36,.009) if i else Vector3(.039,.269,.013)),Vector3(0,.135 if i else .082,.166 if i else .151))
	return pivot*hand

const KEY := Vector3(0,.666,.305)
const DURATION := 1.65
var visitor
var sleeve := []
var bow := []
var turning := 0.
var hours := 0
var pressed := Vector2.INF

func carve_keeper(source: int):
	visitor = preload("res://model.gd").new()
	add_child(visitor)
	var feet := Vector3(.526 if location==2 else -.526,.035,.204)
	visitor.part(feet-Vector3.UP*.038,Vector3(.49,.078,.43),"784129")
	var arms: Array = preload("res://garden_visitors.gd").carve(visitor,feet,.98,location)
	sleeve = arms[0 if location==2 else 1]
	var axis := Vector3(PI/2,0,0)
	visitor.part(KEY-Vector3.BACK*.116,Vector3(.19,.051,.19),BRASS,axis,1)
	visitor.part(KEY-Vector3.BACK*.095,Vector3(.145,.037,.145),ENAMEL[source],axis,1)
	visitor.part(KEY-Vector3.BACK*.05,Vector3(.043,.14,.043),BRASS,axis,1)
	# The figure grasps a brass bow turning about the shaft in the post.
	var first: int = visitor.groups[0].size()
	for side in [-1,1]:
		for i in 10:
			var angle := TAU*i/10.
			var point: Vector3 = KEY+Vector3.RIGHT*(.093*side)+Vector3(.074,0,0).rotated(Vector3.BACK,angle)
			visitor.part(point,Vector3(.024,.052,.037),BRASS,Vector3(0,0,angle))
	visitor.part(KEY,Vector3(.108,.044,.038),BRASS)
	for i in range(first,visitor.groups[0].size()): bow.append([i,visitor.groups[0][i][0]])
	visitor.street_details = true
	visitor.finish(true)
	for node in visitor.get_children(): node.visibility_range_end = 12.
	pose(0.)

func pose(angle: float):
	var turn := Basis(Vector3.BACK,angle)
	for pin in bow:
		visitor.batches[0].set_instance_transform(pin[0],Transform3D(turn,KEY-turn*KEY)*pin[1])
	# Pin the upper end to the shoulder and the other end to the hub.
	var shoulder: Vector3 = sleeve[1]*Vector3(0,.5,0)
	var grip := KEY+Vector3(0,0,.029)+turn*Vector3(.017,0,0)
	var up := shoulder-grip
	var right := up.normalized().cross(Vector3.BACK).normalized()
	var basis := Basis(right*.103,up,right.cross(up.normalized())*.107)
	visitor.batches[1].set_instance_transform(sleeve[0],Transform3D(basis,(shoulder+grip)*.5))
	visitor.batches[2].set_instance_transform(sleeve[2],Transform3D(sleeve[3].basis,grip))

func start_turn(amount: int):
	turning = DURATION
	hours = amount
	advance(0.)

func advance(delta: float):
	turning = maxf(0.,turning-delta)
	var t := smoothstep(0.,1.,1.-turning/DURATION)
	pose(-TAU*t)
	var minutes := -TAU*hours*t if turning>0. else 0.
	for i in 2: batches[5].set_instance_transform(i,hand_pose(i,shown+hours*(1.-t),minutes))

func click(camera: Camera3D,pixel: InputEventMouseButton) -> bool:
	var initial := pressed
	pressed = Vector2.INF
	var origin := to_local(camera.project_ray_origin(pixel.position))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel.position)
	var box := AABB(Vector3(-.77,0,-.05),Vector3(1.,1.08,.53))
	if not box.intersects_ray(origin,ray): return false
	if pixel.pressed: pressed = pixel.position
	return not pixel.pressed and initial.distance_to(pixel.position)<5.
