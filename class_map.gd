extends Control

# The pupils ink one landmark per stop on a folded sheet.
const INK := Color("563428")
const PAPER := Color("ffeac3")
const OCHRE := Color("dda254")
const RUST := Color("a33923")
const GREEN := Color("266651")
const BLUE := Color("276482")
const POINTS := [Vector2(82,56),Vector2(256,43),Vector2(423,61)]
var chapter: int
var stops: Array

func _init(leaf: int, route: Array):
	chapter = leaf
	stops = route
	custom_minimum_size = Vector2(515,110)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	draw_rect(Rect2(3,3,size.x-6,104),INK,false,1)
	for x in [169,340]:
		draw_dashed_line(Vector2(x,4),Vector2(x,106),OCHRE,1,4)
	for i in 17:
		var x := 12+i*13
		var y := 12.+absf(10-i)*1.9
		draw_polyline(PackedVector2Array([Vector2(x,y+8),Vector2(x+7,y),Vector2(x+14,y+8)]),OCHRE,1.3,true)
	for i in 3:
		var river := PackedVector2Array()
		for j in 38:
			river.append(Vector2(405+26*sin(j*.16)+6*i,6+j*2))
		draw_polyline(river,BLUE,2 if i==1 else 1,true)
	var track := PackedVector2Array()
	for j in 99:
		track.append(Vector2(12+j*5,66+8*sin(j*.09)))
	draw_polyline(track,INK,2,true)
	for j in range(1,98,2):
		draw_line(track[j]-Vector2.UP*3,track[j]+Vector2.UP*3,INK,1)
	for town in 3:
		var p: Vector2 = POINTS[town]
		var index := stops.find(town)
		draw_circle(p,22,PAPER,true,-1,true)
		draw_circle(p,22,INK,false,1.5,true)
		var pen: Color = [RUST,GREEN,BLUE][town] if index>=0 else OCHRE
		if index>=0:
			draw_circle(p,19,pen,true,-1,true)
			draw_string(get_theme_default_font(),p+Vector2(-14,7),str(index+1),HORIZONTAL_ALIGNMENT_CENTER,28,21,PAPER)
			match chapter:
				0:
					for i in 3:
						var tree := p+Vector2(31+i*12,-7+i%2*8)
						draw_line(tree,tree+Vector2.DOWN*12,INK,2)
						draw_circle(tree,7,pen,true,-1,true)
						draw_line(tree+Vector2.DOWN*12,tree+Vector2(11,14),INK,2)
				1:
					for r in [29,36,43]:
						draw_arc(p,r,-.64,.24,14,pen,2,true)
				2:
					for i in 6:
						var foot := p+Vector2(28+i*6,sin(i*.86)*6-2*i)
						draw_line(foot,foot+Vector2(3,-2),pen,3,true)
		else:
			draw_circle(p,4,OCHRE)
		draw_string(get_theme_default_font(),Vector2(p.x-72,98),["RED BLUFF","COTTONWOOD","SILVER BEND"][town],HORIZONTAL_ALIGNMENT_CENTER,144,14,INK)
