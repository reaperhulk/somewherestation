extends MeshInstance3D

# Left end of the oak counter, between the mat and the end of the sill.
const FOCUS := Vector3(-4.624,.931,3.47)
const SIZE := Vector2(900,1100)
const SCALE := .00019
const DEPTH := .0125
const SHEET := Vector2(1800,1120)
var pressed := Vector2.INF

func strip(st: SurfaceTool,x: int,y: int,w: int,h: int,src: Vector2):
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		var p: Vector2 = Vector2(x,y)+corner*Vector2(w,h)
		st.set_normal(Vector3.UP)
		st.set_uv((src+corner*Vector2(w,h))/SHEET)
		st.set_uv2(p/SIZE)
		st.add_vertex(Vector3(p.x-450.,0,p.y-550.)*SCALE)

# Both physical copies use the same coach and freight type.
static func layout(proof) -> Array:
	var rectangles := [[0,0,900,646,Vector2.ZERO],[0,1001,900,99,Vector2(0,1001)],[0,646,45,355,Vector2(0,646)]]
	for i in 3:
		var key: int = proof.press.ticket(proof,i)
		var x := 45+275*i
		var src := 925+280*i
		rectangles.append([x,646,260,216,Vector2(src,9+216*(key/3))])
		rectangles.append([x,862,260,139,Vector2(src,665+139*(key%3))])
		rectangles.append([x+260,646,45 if i==2 else 15,355,Vector2(x+260,646)])
	return rectangles

func build(proof):
	position = FOCUS
	rotation.y = -PI/2-.044
	visibility_range_end = 7.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rect in layout(proof):
		strip(st,rect[0],rect[1],rect[2],rect[3],rect[4])
	# Omit the bottom resting on the oak and the lid under the printed strips.
	var box := BoxMesh.new()
	box.size = Vector3(SIZE.x*SCALE,DEPTH,SIZE.y*SCALE)
	var data := box.get_mesh_arrays()
	for index in data[Mesh.ARRAY_INDEX]:
		var n: Vector3 = data[Mesh.ARRAY_NORMAL][index]
		if absf(n.y)>.5: continue
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2(-1,data[Mesh.ARRAY_TEX_UV][index].y))
		st.add_vertex(data[Mesh.ARRAY_VERTEX][index]-Vector3.UP*DEPTH*.5)
	st.index()
	mesh = st.commit()
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://penny_whistle.gdshader")
	paper.set_shader_parameter("typecase",load("res://art/penny_whistle.png"))
	material_override = paper

func hit(camera: Camera3D,pixel: Vector2) -> bool:
	var ray := camera.project_ray_normal(pixel)
	if ray.y>=0: return false
	if letter:
		var plane := Plane(letter.global_basis.y,letter.global_position)
		var contact = plane.intersects_ray(camera.project_ray_origin(pixel),ray)
		if contact!=null:
			var local := letter.to_local(contact).abs()
			if local.x<=.081 and local.z<=.0495: return true
	var point = Plane(Vector3.UP,FOCUS.y).intersects_ray(camera.project_ray_origin(pixel),ray)
	if point==null: return false
	var offset := to_local(point).abs()
	return offset.x<=SIZE.x*SCALE*.5 and offset.z<=SIZE.y*SCALE*.5

# One loose sheet, shared by all three replies. Only keep the current
# writer's paper in memory while the player is at the window.
var letter: MeshInstance3D
var index := -1
var turn: Tween

func shelve():
	if turn:
		turn.kill()
		turn = null
	if letter:
		letter.queue_free()
		letter.hide()
		letter = null
		material_override.set_shader_parameter("shade",0.)
	index = -1

func next_letter(proof):
	var book = proof.press.copy_61
	index += 1
	if index>=book.days.size():
		shelve()
		return
	if not letter:
		letter = MeshInstance3D.new()
		var page := PlaneMesh.new()
		page.size = Vector2(.162,.099)
		page.subdivide_width = 0
		page.subdivide_depth = 0
		letter.mesh = page
		letter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var stock := ShaderMaterial.new()
		stock.shader = preload("res://reply.gdshader")
		letter.material_override = stock
		add_child(letter)
	var key: int = book.key_at(index,book.route)
	var town := key%3
	# Each writer has two sets of three stories, sorted by origin.
	var origins := [0,1,2]
	origins.erase(town)
	var row: int = book.column(proof,key/3)+3*origins.find(key/3)
	letter.material_override.set_shader_parameter("paper",load("res://art/reply_%d.png"%town))
	letter.material_override.set_shader_parameter("row",float(row))
	if turn: turn.kill()
	settle(1.)
	turn = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	turn.tween_method(settle,1.,0.,.34)

func settle(lift: float):
	letter.rotation = Vector3(.29*lift,.16-.35*lift,0.)
	letter.position = Vector3(.025*lift,.00055+.022*lift,.009*lift)
	material_override.set_shader_parameter("shade",1.-lift)
