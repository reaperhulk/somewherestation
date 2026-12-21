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
	# The folds run vertically. Only the top and bottom need vertices.
	sheet.subdivide_depth = 0
	sheet.material = cloth
	var fabric := MultiMesh.new()
	fabric.transform_format = MultiMesh.TRANSFORM_3D
	fabric.mesh = sheet
	fabric.instance_count = 1 if edit else 2
	var pair := MultiMeshInstance3D.new()
	pair.multimesh = fabric
	add_child(pair)
	for i in fabric.instance_count:
		var x := -1.85*i
		fabric.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.RIGHT*x))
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
