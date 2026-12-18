extends MeshInstance3D

# One opaque surface for all type at the stand. Only rebuild the small
# printed faces when an edition changes, keeping the town batches intact.
var editions := []
var surface := SurfaceTool.new()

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
		surface.set_uv((rect.position+Vector2.ONE*3+uv*(rect.size-Vector2.ONE*6))/1024.0)
		surface.set_normal(orientation*Vector3.BACK)
		surface.add_vertex(center+orientation*Vector3(xy.x,-xy.y,0))

func update_issues(printed: Array):
	if editions==printed:
		return
	editions = printed.duplicate()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	face(Vector3(0,1.69,2.278),Vector2(2.16,0.374),Rect2(0,384,1024,192))
	for town in 3:
		for site in 3:
			if printed[town] & (1<<site):
				face(Vector3((town-1)*0.638,0.568-site*0.144,2.092),Vector2(0.584,0.132),Rect2(town*336,576+site*144,336,144))
	# Three local papers, plus the collector's copy when all nine are printed.
	for i in 4:
		var column := i if i<3 or printed==[7,7,7] else 0
		face(Vector3(-0.72+i*0.48,0.905,1.926),Vector2(0.303,0.41),Rect2(column*256,0,256,384),-0.67)
	mesh = surface.commit()
	surface.clear()
