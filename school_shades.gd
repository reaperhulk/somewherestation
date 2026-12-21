extends "res://model.gd"

const CENTER := Vector3(24.645,1.526,.448)
const WIDTH := .656
const DYES := ["204271","972f28","12534b"]
var cloth: ShaderMaterial
var pattern := -1

func build(edit := false):
	position = CENTER
	cloth = ShaderMaterial.new()
	cloth.shader = preload("res://calico.gdshader")
	cloth.set_shader_parameter("grain",noise_texture())
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE*WIDTH
	sheet.subdivide_width = 39
	sheet.subdivide_depth = 2
	sheet.material = cloth
	for x in ([0.] if edit else [0.,-1.85]):
		var shade := MeshInstance3D.new()
		add_child(shade)
		shade.position.x = x
		shade.mesh = sheet
		shade.visibility_range_end = 20.
		part(Vector3(x,.344,0),Vector3(.758,.036,.04),"844322")
		for signum in [-1,1]:
			part(Vector3(x+signum*.357,.344,-.03),Vector3(.023,.05,.088),BRASS)
	finish()
	for child in get_children(): child.visibility_range_end = 20.

func paint(bits: int):
	if bits==pattern: return
	pattern = bits
	cloth.set_shader_parameter("pattern",bits&65535)
	cloth.set_shader_parameter("dye",Color(DYES[bits>>16]))
