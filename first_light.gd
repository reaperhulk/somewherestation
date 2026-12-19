extends MeshInstance3D

# A ceramic fascia on the ticket counter, above the letter pins.
const FOCUS := Vector3(-4.621,0.884,4.1)
const WIDTH := 0.14
const ART := preload("res://art/first_light.svg")
var mask := 0

func _init():
	position = FOCUS
	rotation.y = -PI/2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 12
	var glaze := StandardMaterial3D.new()
	glaze.albedo_texture = ART
	glaze.roughness = 0.68
	glaze.metallic_specular = 0.08
	glaze.emission_enabled = true
	glaze.emission_texture = ART
	glaze.emission = Color.WHITE
	glaze.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	glaze.emission_energy_multiplier = 0.24
	material_override = glaze

func mount(s):
	mask = s.charter.tiles
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i in 9:
		var cell := Vector2(i,s.seats.choices[i]) if mask & (1<<i) else Vector2(9,0)
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			tool.set_uv((cell+corner*0.994+Vector2.ONE*0.003)/Vector2(10,2))
			tool.add_vertex(Vector3(i-4.5+corner.x,0.5-corner.y,0)*WIDTH)
		for j in [0,1,2,0,2,3]:
			tool.add_index(i*4+j)
	# Return the edges to the oak shelf so the tiles have depth in profile.
	var corners := [Vector3(-0.63,0.07,0),Vector3(0.63,0.07,0),Vector3(0.63,-0.07,0),Vector3(-0.63,-0.07,0)]
	tool.set_uv(Vector2(0.951,0.055))
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		tool.set_normal((b-a).cross(Vector3.FORWARD).normalized())
		for vertex in [a+Vector3.FORWARD*0.022,b+Vector3.FORWARD*0.022,b,a]:
			tool.add_vertex(vertex)
		for j in [0,1,2,0,2,3]:
			tool.add_index(36+i*4+j)
	mesh = tool.commit()
