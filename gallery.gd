extends MultiMeshInstance3D

const X := 6.40
const Z := -1.68
const SPACING := 0.966
var mounted := 0
var ribbons := 0
var copies := ["","",""]
var paper := Image.create(512,864,false,Image.FORMAT_RGB8)
var atlas: ImageTexture

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var card := QuadMesh.new()
	card.size = Vector2(0.796,0.448)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://gallery.gdshader")
	card.material = ink
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = card
	multimesh.instance_count = 3
	visible = false

func hang(book, mask: int):
	var count := 0
	var changed := false
	for i in 3:
		if not mask & (1<<i):
			continue
		if copies[i]!=book.plates[i]:
			var print_image: Image = book.photo(i)
			print_image.resize(512,288,Image.INTERPOLATE_LANCZOS)
			paper.blit_rect(print_image,Rect2i(0,0,512,288),Vector2i(0,288*i))
			copies[i] = book.plates[i]
			changed = true
		if mounted!=mask:
			multimesh.set_instance_transform(count,Transform3D(Basis.IDENTITY,Vector3(X+(i-1)*SPACING,1.27,Z+0.135)))
			multimesh.set_instance_custom_data(count,Color(i,0,0))
		count += 1
	if changed:
		paper.generate_mipmaps()
		if not atlas:
			atlas = ImageTexture.create_from_image(paper)
			multimesh.mesh.material.set_shader_parameter("prints",atlas)
		else:
			atlas.update(paper)
	mounted = mask
	multimesh.visible_instance_count = count
	visible = count>0

# The cabinet shares all its wood, brass and lanterns with the street.
func cabinet(m, exhibition):
	ribbons = exhibition.finished
	var ink := "1a4846"
	var gold := "e4b664"
	var oak := "885131"
	var center := Vector3(X,0,Z)
	for j in 20:
		m.part(center+Vector3((j-9.5)*0.16,0.105,0.24),Vector3(0.155,0.215,1.02),oak if j%2 else "a1693b")
	m.part(center+Vector3.UP*1.07,Vector3(3.01,1.81,0.15),ink)
	for i in 3:
		var p := center+Vector3((i-1)*SPACING,1.27,0.088)
		m.part(p,Vector3(0.904,0.566,0.044),gold)
		m.part(p+Vector3.BACK*0.031,Vector3(0.865,0.526,0.024),"49281b")
		m.part(p+Vector3(0,-0.364,0.017),Vector3(0.31,0.076,0.032),m.BRASS)
		m.part(p+Vector3(0,-0.69,0),Vector3(0.827,0.363,0.039),"2d6053")
		for j in 2:
			var route := i*2+j
			if ribbons & (1<<route):
				var destination: int = exhibition.ROUTES[route][1]
				rosette(m,p+Vector3(j*0.38-0.19,-0.637,0.059),["b83821","37927f","4064b0"][destination])
		m.part(p+Vector3(0,0.477,0.157),Vector3(0.123,0.163,0.122),"ffd26f",Vector3.ZERO,4)
		for h in [0.39,0.568]:
			m.part(p+Vector3(0,h,0.157),Vector3(0.17,0.03,0.171),m.IRON)
	for i in 4:
		var x := (i-1.5)*SPACING
		m.part(center+Vector3(x,1.09,0.12),Vector3(0.066,1.75,0.104),oak)
		m.part(center+Vector3(x,1.809,0.315),Vector3(0.059,0.456,0.065),ink,Vector3(0.92,0,0))
	for y in [0.304,0.812,1.921]:
		m.part(center+Vector3(0,y,0.134),Vector3(3.092,0.061,0.186),oak)
		m.part(center+Vector3(0,y,0.233),Vector3(3.09,0.017,0.012),gold)
	m.part(center+Vector3(0,2.01,0.201),Vector3(3.227,0.098,0.869),m.ROOF,Vector3(0.23,0,0))
	for j in 17:
		m.part(center+Vector3((j-8)*0.193,2.062,0.201),Vector3(0.026,0.027,0.86),oak,Vector3(0.23,0,0),5)
	m.part(center+Vector3(0,1.905,0.633),Vector3(3.251,0.123,0.066),ink)

func rosette(m, p: Vector3, cloth: String):
	for side in [-1,1]:
		m.part(p+Vector3(side*0.032,-0.105,-0.009),Vector3(0.051,0.178,0.024),cloth,Vector3(0,0,side*0.25))
	m.part(p,Vector3(0.203,0.041,0.203),cloth,Vector3(PI/2,0,0),1)
	m.part(p+Vector3.BACK*0.023,Vector3(0.121,0.017,0.121),m.BRASS,Vector3(PI/2,0,0),1)
