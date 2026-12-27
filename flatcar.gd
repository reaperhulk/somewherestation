extends "res://model.gd"

# A removable fifth car. Keep the brake platform at the rear and leave
# enough space for the adjacent corners to swing past on the tight bends.
const GAP := 3.81
const LIVERY := ["983928","38664c","31587a","246569"]
var count := 0
var drawbar := -1
var link_pose: Transform3D
var simple := Vector2i()
var reduced := false

func deck(paint: String):
	part(Vector3(0,.717,0),Vector3(3.36,.214,1.06),IRON)
	part(Vector3(0,.837,0),Vector3(3.35,.065,1.128),"ad7040",Vector3.ZERO,0,DECKING,23)
	for x in CAR_AXLES:
		for side in [-1,1]:
			part(Vector3(x,.42,side*.465),Vector3(.48,.16,.48),IRON,Vector3(PI/2,0,0),1,7)
	for side in [-1,1]:
		part(Vector3(0,.738,side*.552),Vector3(3.38,.145,.054),paint)
		part(Vector3(0,.787,side*.581),Vector3(3.35,.009,.006),BRASS)
		part(Vector3(1.535*side,.916,0),Vector3(.065,.098,1.112),WOOD)
		for x in [-1.54,-.68,.31,1.11]:
			part(Vector3(x,1.027,side*.514),Vector3(.054,.383,.056),WOOD)
			part(Vector3(x,.855,side*.553),Vector3(.082,.227,.037),IRON)
		for y in [.946,1.123]:
			part(Vector3(-.214,y,side*.465),Vector3(2.73,.111,.039),paint)
			part(Vector3(-.214,y+.043,side*.486),Vector3(2.71,.009,.005),BRASS)
	for x in [-1.539,1.11]:
		part(Vector3(x,1.091,0),Vector3(.048,.163,.884),paint)
	drawbar = groups[0].size()
	part(Vector3(-1.9,.676,0),Vector3(.54,.081,.087),"534339")
	link_pose = groups[0].back()[0]

func running_parts():
	# Keep moving parts ahead of the optional detail in both batches.
	simple = Vector2i(groups[0].size(),groups[1].size())
	trucks()
	stake_bolts()

# Square carriage hardware shares the truck timber batch. Keep it after
# the cutoff so the distant car never submits individual bolt heads.
func stake_bolts():
	for side in [-1,1]:
		for x in [-1.54,-.68,.31,1.11]:
			for y in [.785,.912]:
				part(Vector3(x,y,side*.577),Vector3(.025,.025,.018),BRASS)

func select_detail(depth: float,pixels: float):
	var small := depth*(24. if reduced else 20.)>pixels*.48
	if reduced==small: return
	reduced = small
	for shape in 2:
		batches[shape].visible_instance_count = simple[shape] if small else -1

func place(line: Curve3D,offset: float,_seconds: float,van: Transform3D):
	transform = line.sample_baked_with_rotation(fposmod(offset-GAP,line.get_baked_length()),true).rotated_local(Vector3.UP,-PI/2)
	# Pin both ends inside the sills so the link stays connected on curves.
	var hitch := Vector3(-1.61,.676,0)
	var end := transform.inverse()*(van*Vector3(1.61,.676,0))
	var axis := end-hitch
	var basis := Basis(Vector3.UP,atan2(-axis.z,axis.x)).scaled_local(Vector3(axis.length(),.081,.087))
	link_pose = Transform3D(basis,(hitch+end)*.5)
	batches[0].set_instance_transform(drawbar,link_pose)

func brake_wheel():
	# The brake wheel and column sit outside the load fences.
	part(Vector3(1.34,1.17,0),Vector3(.064,.66,.064),IRON,Vector3.ZERO,1)
	for i in 12:
		var angle := TAU*i/12.
		part(Vector3(1.34,1.492,0)+Vector3.RIGHT.rotated(Vector3.UP,angle)*.146,Vector3(.022,.029,.08),BRASS,Vector3(0,angle,0))
		if i%4==0:
			part(Vector3(1.34,1.492,0)+Vector3.RIGHT.rotated(Vector3.UP,angle)*.075,Vector3(.15,.018,.021),IRON,Vector3(0,angle,0))

static var small_round: ArrayMesh
static var small_drum: ArrayMesh

func prepare_small():
	if not small_round and batches.has(2):
		var fruit := SphereMesh.new()
		fruit.radial_segments = 5
		fruit.rings = 1
		fruit.material = part_mesh(2).surface_get_material(0)
		small_round = round_mesh(fruit)
	if not small_drum:
		var drum := CylinderMesh.new()
		drum.top_radius = .5
		drum.bottom_radius = .5
		drum.height = 1.
		drum.radial_segments = 8
		drum.rings = 0
		drum.material = part_mesh(1).surface_get_material(0)
		small_drum = capped_mesh(drum)
