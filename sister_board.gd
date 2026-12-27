extends MeshInstance3D

# The clerestory eave ends at z=.421. Leave a gap behind the casting
# and put its two feet below the eave, above the existing story plates.
const CENTER := Vector3(0,2.131,.462)
const FACE := Vector2(1.98,.198)
const BRASS := Vector2(.5,416./448.)
var line := -1
var gilded := false

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 13.
	visibility_range_end_margin = 1.
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = preload("res://art/sister_boards.svg")
	enamel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	enamel.roughness = .42
	enamel.metallic = .14
	enamel.emission_enabled = true
	enamel.emission_texture = enamel.albedo_texture
	enamel.emission = Color.WHITE
	enamel.emission_energy_multiplier = .085
	material_override = enamel

func quad(tool: SurfaceTool,p: Vector3,x: Vector3,y: Vector3,art := false):
	tool.set_normal(x.cross(y).normalized())
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		tool.set_uv((Vector2(2,128*(line-3)+2)+uv*Vector2(1276,124))/Vector2(1280,448) if art else BRASS)
		tool.add_vertex(p+x*(uv.x-.5)+y*(.5-uv.y))

func mount(route: int,crew: bool):
	if line==route and gilded==crew: return
	line = route
	gilded = crew
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var across := Vector3.RIGHT*float(side)
		var back := Vector3.BACK*float(side)
		var center := Vector3(0,CENTER.y,CENTER.z)*Vector3(1,1,side)
		var x := across*FACE.x
		var y := Vector3.UP*FACE.y
		var z := back*.031
		quad(tool,center,x,y,true)
		quad(tool,center-z,-x,y)
		for end: float in [-1.,1.]:
			quad(tool,center+(x*end-z)*.5,-z*end,y)
			quad(tool,center+(y*end-z)*.5,x,-z*end)
			var foot := across*(.744*end)+Vector3.UP*2.063+back*.382
			for edge: float in [-1.,1.]:
				quad(tool,foot+across*(.028*edge),-back*(.098*edge),Vector3.UP*.04)
				quad(tool,foot+Vector3.UP*(.02*edge),across*.056,-back*(.098*edge))
			if not crew: continue
			var star := center+across*(.736*end)+back*.002
			for i in 10:
				var a := Vector2.UP.rotated(i*PI/5.)*(.032 if i%2==0 else .014)
				var b := Vector2.UP.rotated((i+1)*PI/5.)*(.014 if i%2==0 else .032)
				var va := across*a.x-Vector3.UP*a.y
				var vb := across*b.x-Vector3.UP*b.y
				var peak := back*.009
				tool.set_normal((vb-peak).cross(va-peak).normalized())
				for v in [peak,va,vb]:
					tool.set_uv(BRASS)
					tool.add_vertex(star+v)
	tool.index()
	mesh = tool.commit()
