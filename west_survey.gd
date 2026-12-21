extends Control

# Retain two polylines only while the construction page is open.
var local := PackedVector2Array()
var branch := PackedVector2Array()
var built: bool
const INK := Color("1c423c")
const RUST := Color("963e27")

func _init(game):
	custom_minimum_size = Vector2(510,100)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	built = game.service.level>=2
	var line: Curve3D = game.bluff.section if game.bluff else game.Bluff.west_curve(game.path)
	local = flatten(game.path)
	branch = flatten(line)

func flatten(line: Curve3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in line.point_count:
		var p := line.get_point_position(i)
		points.append(Vector2(344+p.x*9.4,50+p.z*5.8))
	return points

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("edd5a3"))
	draw_polyline(local,INK,3.,true)
	if built:
		draw_polyline(branch,RUST,3.,true)
	else:
		# Sample the pencil dashes by distance, independent of curve density.
		var pencil := Curve2D.new()
		for point in branch: pencil.add_point(point)
		var distance := pencil.get_baked_length()
		for start in range(0,ceili(distance),13):
			draw_line(pencil.sample_baked(start),pencil.sample_baked(minf(distance,start+8.)),RUST,2.5,true)
	var font := get_theme_default_font()
	draw_string(font,Vector2(55,56),"Red Bluff    /    26½ sec" if built else "Proposed west",HORIZONTAL_ALIGNMENT_LEFT,-1,15,RUST)
	draw_string(font,Vector2(283,56),"Local    /    14 sec",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
	for at in [branch[0],branch[-1]]:
		draw_circle(at,5.,INK,true,-1.,true)
		draw_circle(at,2.5,Color("ffefc5"),true,-1.,true)
