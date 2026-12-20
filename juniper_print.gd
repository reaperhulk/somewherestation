extends "res://model.gd"

# A cabinet photograph at the end of the platform, clear of Will's wave.
const CENTER := Vector3(3.18,1.54,.16)
var albumen := ShaderMaterial.new()
var ink := Label3D.new()

func mount():
	position = CENTER
	for side in [-1.,1.]:
		part(Vector3(.51*side,-1.05,-.085),Vector3(.095,2.12,.095),"673827")
		part(Vector3(.51*side,-.32,-.085),Vector3(.12,.115,.12),BRASS)
		part(Vector3(.775*side,0,0),Vector3(.075,1.04,.09),"683620")
		part(Vector3(0,.50*side,0),Vector3(1.64,.08,.1),"84452a")
		part(Vector3(.736*side,0,.039),Vector3(.017,.92,.022),BRASS)
		part(Vector3(0,.455*side,.039),Vector3(1.47,.016,.022),BRASS)
	part(Vector3.ZERO,Vector3(1.49,.93,.07),"f4d699")
	finish()
	for child in get_children(): child.visibility_range_end = 32.
	var photo := MeshInstance3D.new()
	var paper := QuadMesh.new()
	paper.size = Vector2(1.36,.82)
	albumen.shader = preload("res://juniper_print.gdshader")
	albumen.set_shader_parameter("plate",load("res://art/juniper_print.png"))
	paper.material = albumen
	photo.mesh = paper
	photo.position = Vector3(0,-.01,.037)
	photo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	photo.visibility_range_end = 22.
	add_child(photo)
	ink.position = Vector3(0,-.375,.038)
	ink.modulate = Color("49221b")
	ink.font_size = 60
	ink.outline_size = 0
	ink.pixel_size = .00142
	ink.visibility_range_end = 10.
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.transform.basis.y.x = .23
	add_child(ink)

func sign_print(book):
	var names := PackedStringArray()
	var days: Array = book.signed_on.duplicate()
	days.sort()
	for day in days:
		if day: names.append(book.GUESTS[book.signed_on.find(day)])
	ink.text = "   ·   ".join(names)
	albumen.set_shader_parameter("paw",names.size()==4)
