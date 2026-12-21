extends "res://planters.gd"

# Each patch lives outside the loading platform, on the near bank of the oval.
const CENTER := Vector3(-1.025,.78,9.62)
const SPACING := 1.09
const NAMES := ["Poppies","Sunflowers","Blue flax"]
const COLORS := ["f24e29","ffb91b","627aff"]
const WINGS := ["Sulphur","Copper","Blue"]
const WING_COLORS := ["ffe36b","ee7925","65beff"]
var meadow := []
var visitors: MultiMeshInstance3D
var pairs := [-1,-1,-1]
var seconds := 0.

static func ground(terrain, i: int) -> Vector3:
	var x := CENTER.x+(i-2.5)*SPACING
	var z := CENTER.z+.13*sin(i*2.4)
	return Vector3(x,terrain.elevation(x,z),z)

# A different local butterfly for each pairing. Repeat pairs share
# their visitor, which flies between the two neighboring patches.
static func neighbors(beds: Array) -> Array:
	var found := [-1,-1,-1]
	for i in 5:
		var a: int = beds[i]
		var b: int = beds[i+1]
		if a>=0 and b>=0 and a!=b: found[3-a-b] = i
	return found

func cast_bank(terrain, coarse: bool) -> ArrayMesh:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var kind: int = meadow[i]
		if kind<0: continue
		for j in (7 if coarse else 14):
			var angle := j*2.4+i*2.13
			var radius := .44*sqrt(float((j*9)%14)/14.)
			var root := ground(terrain,i)+Vector3(cos(angle),0,sin(angle))*radius
			root.y = terrain.elevation(root.x,root.z)
			var foot := root-CENTER
			var height := .29+.16*(.5+.5*cos(angle*3.))+.09*float(kind==1)
			var tip := foot+Vector3(cos(angle)*.06,height,sin(angle)*.06)
			stalk(foot-Vector3.UP*.05,tip,angle,.79,coarse)
			flower(tip,angle,kind,Color(COLORS[kind]).lightened(.14*float(j%3)),coarse)
	return finish()

func sync(terrain,beds: Array):
	if meadow==beds: return
	meadow = beds.duplicate()
	extent = .7
	detail_limit = 76.
	close_mesh = cast_bank(terrain,false)
	far_mesh = cast_bank(terrain,true)
	mount(far_mesh if reduced else close_mesh,CENTER,29.)
	pairs = neighbors(meadow)
	if not visitors and pairs.max()>=0:
		visitors = MultiMeshInstance3D.new()
		add_child(visitors)
		visitors.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visitors.visibility_range_end = 17.
		visitors.visibility_range_end_margin = 1.
		var flock := MultiMesh.new()
		flock.transform_format = MultiMesh.TRANSFORM_3D
		flock.use_colors = true
		flock.mesh = wings()
		flock.instance_count = 3
		flock.custom_aabb = AABB(Vector3(-3.7,-.5,-1.1),Vector3(7.4,2.,2.2))
		visitors.multimesh = flock
	if visitors:
		visitors.multimesh.visible_instance_count = 3-pairs.count(-1)
		flutter(terrain,0.)

func flutter(terrain,delta: float):
	if pairs.max()<0: return
	seconds += delta
	var index := 0
	for species in 3:
		if pairs[species]<0: continue
		var i: int = pairs[species]
		var t := seconds*(1.12+species*.13)+species*2.13
		var p := ground(terrain,i).lerp(ground(terrain,i+1),.5+.43*sin(t))
		p += Vector3(.09*sin(3.*t),.74+.13*sin(2.*t)+.036*cos(t*7.),.26*cos(t))
		var orientation := Basis(Vector3.UP,atan2(-cos(t),sin(t)*.43))*Basis(Vector3.RIGHT,.19*cos(4.*t))
		visitors.multimesh.set_instance_transform(index,Transform3D(orientation,p-CENTER))
		if delta==0.: visitors.multimesh.set_instance_color(index,Color(WING_COLORS[species]).srgb_to_linear())
		index += 1

func wings() -> ArrayMesh:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var hinge := Vector3(0,0,.014)
		for lobe in [-1,1]:
			var axis := Vector3(.105*side,0,.073*lobe)
			var center := hinge+axis*.59
			for j in 12:
				var ring := []
				for a in [TAU*j/12.,TAU*(j+1)/12.]:
					ring.append(center+axis*.62*cos(a)+Vector3(-axis.z,0,axis.x)*.35*sin(a))
				var mid: Vector3 = center.lerp(ring[0],.79)
				var end: Vector3 = center.lerp(ring[1],.79)
				face(center,mid,end,Color.WHITE if j%4 else Color("bc9363"))
				face(mid,ring[0],ring[1],Color("322827"))
				face(mid,ring[1],end,Color("322827"))
	plank(Vector3.ZERO,Vector3(.018,.019,.128),"31261b")
	var result := finish()
	var material := ShaderMaterial.new()
	material.shader = preload("res://butterfly.gdshader")
	result.surface_set_material(0,material)
	return result
