extends MeshInstance3D

# Millimetres from the sill top. The sash bar ends at z=2.9055.
const BASE := Vector3(-2.81,.702,2.887)
const FOCUS := BASE+Vector3(0,.136,-.014)
const BLACK := "211926"
const GILT := "e9a34d"
var picks := []
var surface := SurfaceTool.new()
var paint := ShaderMaterial.new()
var box := BoxMesh.new().get_mesh_arrays()
var tune: AudioStreamSynchronized

func _init():
	position = BASE
	rotation.y = PI
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 10.
	paint.shader = preload("res://window_theatre.gdshader")
	paint.set_shader_parameter("grain",preload("res://art/timber.png"))
	material_override = paint

func block(center: Vector3, size: Vector3, color: String, tag := 0.):
	surface.set_color(Color(color).srgb_to_linear())
	for i in box[Mesh.ARRAY_INDEX]:
		surface.set_normal(box[Mesh.ARRAY_NORMAL][i])
		# The painted stripes and stars belong only on the front.
		var face := tag
		if tag in [5.,10.] and box[Mesh.ARRAY_NORMAL][i].z<.99: face = 0.
		surface.set_uv(Vector2(face,0))
		surface.add_vertex((center+size*box[Mesh.ARRAY_VERTEX][i])*.001)

func paper(path: PackedVector2Array, depth: float, color: String, tag := 2.):
	surface.set_color(Color(color).srgb_to_linear())
	surface.set_normal(Vector3.BACK)
	surface.set_uv(Vector2(tag,0))
	var indices := Geometry2D.triangulate_polygon(path)
	assert(indices.size()>=3)
	for i in indices:
		surface.add_vertex(Vector3(path[i].x,path[i].y,depth)*.001)

func oval(x: float, y: float, rx: float, ry: float, angle: float, depth: float, color: String, tag := 2.):
	var path := PackedVector2Array()
	var sides := 8 if rx<=5 else 16
	for i in sides:
		path.append(Vector2(x,y)+(Vector2.from_angle(i*TAU/sides)*Vector2(rx,ry)).rotated(angle))
	paper(path,depth,color,tag)

func mount(selection: Array, earned := 1):
	paint.set_shader_parameter("stars",clampi(earned,1,8))
	picks = selection.duplicate()
	paint.set_shader_parameter("rain",picks[2]==0)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	block(Vector3(0,136,-9),Vector3(638,218,12),"fff1ae",1.)
	for side in [-1,1]:
		block(Vector3(334*side,136,8),Vector3(30,218,46),"943a2a",5.)
		var edge := float(side)
		if picks[0]:
			paper([Vector2(15*edge,19),Vector2(123*edge,81),Vector2(145*edge,84),Vector2(163*edge,153),Vector2(215*edge,156),Vector2(221*edge,194),Vector2(346*edge,189),Vector2(346*edge,19)],2,"954439")
			paper([Vector2(71*edge,19),Vector2(150*edge,64),Vector2(197*edge,70),Vector2(219*edge,124),Vector2(344*edge,135),Vector2(344*edge,19)],6,BLACK)
		else:
			for i in 3:
				var x := (149+56*i)*edge
				var y := 108.+i*26
				# Trace one scalloped crown and trunk, with the fruit printed
				# on the card. No hidden layers of overlapping discs.
				var tree := PackedVector2Array([Vector2(x+6,21)])
				for j in 23:
					var angle := -PI*.45+j*PI*1.9/22.
					tree.append(Vector2(x,y)+Vector2.from_angle(angle)*(40.+6.*cos(angle*4.)))
				tree.append(Vector2(x-6,21))
				paper(tree,5.+i,BLACK,7.+i)
		for fold in 3:
			var lip := float(254+fold*18)*edge
			paper([Vector2(lip,250),Vector2(lip+edge*12,187),Vector2((295+fold*10)*edge,90),Vector2(lip,22),Vector2(337*edge,22),Vector2(337*edge,250)],20+fold,["ab322d","792532","481a23"][fold],6.)
		block(Vector3(306*edge,90,23.5),Vector3(26,6,3),GILT)
	for y in [14,258]:
		block(Vector3(0,y,8),Vector3(718,26,50),"85392a",10. if y==258 else 0.)
		if y==14: block(Vector3(0,y,35),Vector3(710,4,5),GILT)
		block(Vector3(0,y+(-10 if y==14 else 10),10),Vector3(732,8,56),"53261c")
	if picks[1]:
		oval(0,58,36,23,0,12,BLACK,3.)
		oval(28,79,19,17,0,12.3,BLACK,3.)
		oval(-34,54,10,10,0,12.5,BLACK,3.)
		for i in 2:
			oval(-13+34*i,39,17,6,0,13+i*.1,BLACK,3.)
			oval(19-i*16,108,7,28,.29+i*.49,14+i*.3,BLACK,3.)
		oval(34,81,2,2,0,15,GILT,3.)
	else:
		oval(0,105,26,36,0,12,BLACK,4.)
		for side in [-1,1]:
			oval(40*side,114,41,14,.32*side,13,BLACK,4.)
			oval(12*side,131,17,18,0,14,BLACK,4.)
			oval(12*side,131,5,5,0,15,GILT,4.)
			oval(12*side,131,2,2,0,16,BLACK,4.)
	var at := 56 if picks[1] else 92
	var tag := 3. if picks[1] else 4.
	paper([Vector2(17,at-10),Vector2(17,at+10),Vector2(49,at+10),Vector2(49,at-10)],15.6,BLACK,tag)
	paper([Vector2(19,at-8),Vector2(19,at+8),Vector2(47,at+8),Vector2(47,at-8)],16,"ffdd96",tag)
	paper([Vector2(19,at+8),Vector2(33,at-3),Vector2(47,at+8)],17,"b16c39",tag)
	surface.index()
	mesh = surface.commit()
	surface.clear()

func toggle(game):
	if tune:
		stop(game)
	elif not game.porch_music.unavailable(game):
		tune = preload("res://shadow_stage.gd").score(picks)
		game.porch_music.begin(game,tune)
		sync(game)
		game.desk.update()

func stop(game):
	var player = game.porch_music
	if tune and player.stream==tune:
		player.silence()
		player.stream = player.porch
	tune = null
	paint.set_shader_parameter("music",-1.)
	game.desk.update()

func sync(game):
	var player = game.porch_music
	if not game.at_theatre() or game.desk.page!="" or not player.playing or player.stream!=tune:
		stop(game)
		return
	paint.set_shader_parameter("music",player.get_playback_position())
