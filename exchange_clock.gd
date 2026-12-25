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

func wind(clocks):
	set_time(clocks.left[location] if clocks.active>=0 or clocks.awards else -1)

func set_time(deficit: int):
	if shown==deficit: return
	shown = deficit
	for i in 2:
		batches[5].set_instance_transform(i,hand_pose(i,deficit))

func hand_pose(i: int,deficit: int) -> Transform3D:
	var hour := PI/3-PI/36 if deficit<0 else TAU*deficit/12.
	var minute := -PI/3 if deficit<0 else 0.
	var pivot := Transform3D(Basis(Vector3.BACK,minute if i else hour),CENTER)
	var hand := Transform3D(Basis.from_scale(Vector3(.022,.36,.009) if i else Vector3(.039,.269,.013)),Vector3(0,.135 if i else .082,.166 if i else .151))
	return pivot*hand
