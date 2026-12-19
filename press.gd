extends MeshInstance3D

# One opaque surface for all type at the stand. Only rebuild the small
# printed faces when an edition changes, keeping the town batches intact.
var editions := []
var headline := -1
var writer := -1
const FOCUS := Vector3(-5.15,1.02,1.82)
const TILT := -0.67

static func rack(town: int) -> Vector3:
	return Vector3(-0.72+town*0.48,0.905,1.926)

var surface := SurfaceTool.new()

static func card(index: int) -> Vector3:
	return Vector3((index/3-1)*0.638,0.568-index%3*0.144,2.092)

# Headline cards are upright. The four papers lean back on a second
# plane, so intersect their actual faces even after orbiting the stand.
func pick(camera: Camera3D, point: Vector2) -> int:
	var eye := to_local(camera.project_ray_origin(point))
	var ray := global_basis.inverse()*camera.project_ray_normal(point)
	for row in 2:
		var normal := Vector3.BACK.rotated(Vector3.RIGHT,TILT if row else 0.)
		var plane := rack(0) if row else card(0)
		var slope := normal.dot(ray)
		if slope>=-0.001: continue
		var distance := normal.dot(plane-eye)/slope
		if distance<=0: continue
		var hit := eye+ray*distance
		if row:
			var column := roundi((hit.x+0.72)/0.48)
			if column not in range(4): continue
			var delta := (hit-rack(column)).rotated(Vector3.RIGHT,-TILT)
			if absf(delta.x)<=0.152 and absf(delta.y)<=0.205: return 9+column
		else:
			var town := 1+roundi(hit.x/0.638)
			var site := roundi((0.568-hit.y)/0.144)
			if town not in range(3) or site not in range(3) or not editions[town] & (1<<site): continue
			var offset := hit-card(town*3+site)
			if absf(offset.x)<=0.292 and absf(offset.y)<=0.066: return town*3+site
	return -1

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 24
	visibility_range_end_margin = 2
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = preload("res://art/press.png")
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.roughness = 0.94
	material_override = paper

func face(center: Vector3, size: Vector2, rect: Rect2, tilt := 0.0):
	var orientation := Basis(Vector3.RIGHT,tilt)
	for corner in [0,1,2,0,2,3]:
		var uv: Vector2 = [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][corner]
		var xy := (uv-Vector2.ONE*0.5)*size
		surface.set_uv((rect.position+Vector2.ONE*3+uv*(rect.size-Vector2.ONE*6))/Vector2(1024,1536))
		surface.set_normal(orientation*Vector3.BACK)
		surface.add_vertex(center+orientation*Vector3(xy.x,-xy.y,0))

# Five adjoining strips on the sloping rack. No overlapping paper or
# separate text nodes. The signed key determines the correspondent.
func front(town: int):
	var top := 0.
	for strip in [Rect2(town*256,0,256,102),type_row(54),type_row(headline),type_row(45+writer),Rect2(town*256,210,256,174)]:
		var h: float = strip.size.y/384.
		var offset := Vector3.UP.rotated(Vector3.RIGHT,TILT)*(0.5-top-h*0.5)*0.41
		face(rack(town)+offset,Vector2(0.303,h*0.41),strip,TILT)
		top += h

func type_row(i: int) -> Rect2:
	return Rect2(i%4*256,1024+i/4*36,256,36)

func update_issues(printed: Array, gifts):
	var town_slot := -1
	var type_index := -1
	var author := -1
	if gifts.lead>=0:
		author = gifts.lead/10
		var other: int = gifts.lead%10
		town_slot = gifts.route(author,gifts.choices[author])%3
		var pair := 10*mini(author,other)+maxi(author,other)
		type_index = town_slot*15+gifts.NEWS[town_slot].keys().find(pair)
	if editions==printed and headline==type_index and writer==author:
		return
	headline = type_index
	writer = author
	editions = printed.duplicate()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	face(Vector3(0,1.69,2.278),Vector2(2.16,0.374),Rect2(0,384,1024,192))
	for town in 3:
		for site in 3:
			if printed[town] & (1<<site):
				face(card(town*3+site),Vector2(0.584,0.132),Rect2(town*336,576+site*144,336,144))
	# Three local papers, plus the collector's copy when all nine are printed.
	for i in 4:
		if i==town_slot:
			front(i)
			continue
		var column := i if i<3 or printed==[7,7,7] else 0
		face(rack(i),Vector2(0.303,0.41),Rect2(column*256,0,256,384),TILT)
	mesh = surface.commit()
	surface.clear()
