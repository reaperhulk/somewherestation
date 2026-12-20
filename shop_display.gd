extends "res://turned_mesh.gd"

# The street and camera share the same coordinate system. Cache both
# silhouettes when the collection changes, never while moving the camera.
var detailed: ArrayMesh
var distant: ArrayMesh
var reduced := false
var center_of_display: Vector3
var radius: float

func rebuild(builder: Callable, roughness: float):
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = roughness
	for compact in [false,true]:
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.call(compact)
		surface.set_material(finish)
		surface.index()
		if compact: distant = surface.commit()
		else: detailed = surface.commit()
		surface = null
	var bounds := detailed.get_aabb().merge(distant.get_aabb())
	center_of_display = position+bounds.get_center()
	radius = bounds.size.length()*0.5
	mesh = distant if reduced else detailed

func fit_display(camera: Camera3D, pixels: float):
	var depth := (camera.position-center_of_display).dot(camera.basis.z)-radius
	select_detail(depth,pixels)

# Use the nearest point and a dead band in internal pixels per world unit.
func select_detail(depth: float, pixels: float):
	var next := depth*(210. if reduced else 180.)>pixels
	if next==reduced: return
	reduced = next
	mesh = distant if reduced else detailed
