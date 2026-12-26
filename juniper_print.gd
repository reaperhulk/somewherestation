extends "res://model.gd"

# A cabinet photograph at the end of the platform, clear of Will's wave.
const CENTER := Vector3(3.18,1.54,.16)
var albumen := ShaderMaterial.new()
var ink := Label3D.new()
var photo := MeshInstance3D.new()

func mount(book = null):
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
	var paper := QuadMesh.new()
	paper.size = Vector2(1.36,.82)
	albumen.shader = preload("res://juniper_print.gdshader")
	set_plate(book)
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

func set_plate(book):
	albumen.set_shader_parameter("gilt",book!=null and book.gilt)
	if book and book.plate:
		var image: Image = book.photo(book.plate)
		if image:
			image.generate_mipmaps()
			albumen.set_shader_parameter("plate",ImageTexture.create_from_image(image))
			return
	var alternate: bool = book and book.places()[1]==2
	albumen.set_shader_parameter("plate",load("res://art/juniper_bend.png" if alternate else "res://art/juniper_print.png"))

func sign_print(book):
	var names: PackedStringArray = book.signers()
	ink.text = "   ·   ".join(names)
	albumen.set_shader_parameter("paw",names.size()==4)

# On the back of the photograph between the posts. Lay out paper,
# dates and signature in one plane so the ink cannot fight the paper.
var receipt: MeshInstance3D

func patch(s: SurfaceTool, box: Rect2, source: Rect2):
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		var p: Vector2 = box.position+corner*box.size
		var curl := maxf(0.,(p.y-724.)/108.)
		s.set_normal(Vector3(0.,.28*curl,-1.).normalized())
		s.set_uv((source.position+corner*source.size)/Vector2(768,1152))
		s.add_vertex(Vector3(384.-p.x,416.-p.y,-15.*curl*curl)*.001)

func paper_strip(s: SurfaceTool, x: float, y: float, w: float, h: float):
	var area := Rect2(x,y,w,h)
	patch(s,area,area)

func pin_receipt(book):
	if receipt or book.torn.total()!=4: return
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := 0
	for i in 4:
		var y := 358+56*i
		paper_strip(s,0,top,768,y-top)
		var day := str(book.torn.dates[i])
		var width := minf(25.,262./day.length())
		var start := 552.-width*day.length()*.5
		paper_strip(s,0,y,start,48)
		for j in day.length():
			var digit := int(day[j])
			patch(s,Rect2(start+j*width,y,width,48),Rect2(471+60*(digit%5),839+76*(digit/5),48,70))
		var end := start+width*day.length()
		paper_strip(s,end,y,768-end,48)
		top = y+48
	paper_strip(s,0,top,768,646-top)
	paper_strip(s,0,646,156,78)
	patch(s,Rect2(156,646,456,78),Rect2(0,833+80*book.namesake(),456,78))
	paper_strip(s,612,646,156,78)
	for fold in 4: paper_strip(s,0,724+fold*27,768,27)
	var stock := StandardMaterial3D.new()
	stock.albedo_texture = load("res://art/porter_receipt.png")
	stock.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	stock.roughness = .93
	stock.metallic_specular = .1
	s.set_material(stock)
	s.index()
	receipt = MeshInstance3D.new()
	receipt.mesh = s.commit()
	receipt.position.z = -.039
	receipt.visibility_range_end = 7.
	receipt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(receipt)

# Both faces are opaque. Skip the hidden ink even when close enough
# to submit both sides, including in the default photo portrait.
func fit_faces(eye: Vector3):
	var front := to_local(eye).z>=0.
	if photo.visible!=front:
		photo.visible = front
		ink.visible = front
	if receipt and receipt.visible==front: receipt.visible = not front
