extends MeshInstance3D

# Three bays on the fixed wall of V.R. 27. Leave the opposite wall
# clear for the platform door, its cross braces and the loading ramp.
const CENTER := Vector3(-0.76,1.475,0.528)
const PRINT := preload("res://art/freight_marks.svg")
var marks := []

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 12
	var varnish := StandardMaterial3D.new()
	varnish.albedo_texture = PRINT
	varnish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	varnish.roughness = 0.56
	varnish.emission_enabled = true
	varnish.emission_texture = PRINT
	varnish.emission = Color.WHITE
	varnish.emission_energy_multiplier = 0.085
	material_override = varnish

func mount(choices: Array):
	if marks==choices: return
	marks = choices.duplicate()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	var base := 0
	for i in 9:
		if marks[i]<0: continue
		var center := CENTER+Vector3((i/3-1)*0.38,(1-i%3)*0.184,0)
		var tile := Vector2(i/3*2+marks[i],i%3)
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			tool.set_uv((tile+Vector2(0.009,0.014)+corner*Vector2(0.982,0.972))/Vector2(6,3))
			tool.add_vertex(center+Vector3((corner.x-0.5)*0.269,(0.5-corner.y)*0.168,0))
		for n in [0,1,2,0,2,3]: tool.add_index(base+n)
		base += 4
	mesh = tool.commit()
