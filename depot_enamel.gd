extends MeshInstance3D

# The panel backs sit against the clapboards, between the door jamb and
# the west window. All three reliefs share the carriage's enamel atlas.
const FOCUS := Vector3(-1.747,1.204,5.21)
const PRINT = preload("res://art/spring_enamel.svg")
var displayed := 0

func mount(c):
	var earned: int = c.outings.panels
	if displayed==earned: return
	displayed = earned
	var city: int = c.outings.Special.kind(c)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shape := BoxMesh.new().get_mesh_arrays()
	var base := 0
	for i in 3:
		if not earned&(1<<i): continue
		var tile: int = 3*i+1 if city==3 else 3*city+i
		var centre := FOCUS+Vector3.UP*(1-i)*.215
		for j in shape[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = shape[Mesh.ARRAY_VERTEX][j]
			var normal: Vector3 = shape[Mesh.ARRAY_NORMAL][j]
			var uv := Vector2(.5+p.x,.5-p.y)
			if normal.z<.99: uv = Vector2(.5,.012)
			surface.set_normal(normal)
			surface.set_uv(Vector2((tile+.006+.988*uv.x)/9.,.012+.976*uv.y))
			surface.add_vertex(centre+p*Vector3(.688,.194,.042))
		for index in shape[Mesh.ARRAY_INDEX]: surface.add_index(base+index)
		base += shape[Mesh.ARRAY_VERTEX].size()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = PRINT
	paint.roughness = .42
	surface.set_material(paint)
	mesh = surface.commit()
	visibility_range_end = 16.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const NOTES := [
	["Marta left a pot of coffee on the stove for the first shift.",
	"You can see the bridge’s gold rivet from the orchard.",
	"We sent the night watchman home on the first train across."],
	["We tied red thread to each branch still in bloom.",
	"Inés saved the seeds in a ticket envelope marked ‘Next spring’.",
	"The fiddler took three apples for his fee. Two made it home."],
	["Our curtains made a shady tent for the picnic.",
	"Our painted moon came back with a bite out of it.",
	"Mr. Bell played an encore for the cloakroom girls."],
	["The ironworkers made a bench for a family of six.",
	"Inés brought the apples. Nobody wanted to sit down until she did.",
	"The band borrowed all three benches. We had to dance."]
]
var chosen := -1

func next() -> int:
	for i in range(chosen+1,3):
		if displayed&(1<<i): return i
	return -1

func aim() -> Vector3:
	return FOCUS if chosen<0 else FOCUS+Vector3.UP*(1-chosen)*.215

func here(game) -> bool:
	return not game.moving and not game.follow and game.distance<2. and game.focus.is_equal_approx(aim())

func visit(game,index: int):
	chosen = index
	game.focus = aim()
	game.distance = .42 if chosen<0 else .36
	game.yaw = .04 if chosen<0 else .07
	game.pitch = .045
	game.update_view()
	game.desk.update()
