extends Control

const PAPER := Color("fff0c9")
const BRASS := Color("dfa95c")
const INKS := [Color("9b402d"),Color("23304b"),Color("1b5149")]
var punches: int
var face: Font

func _init(ui):
	punches = ui.s.introductions.punched
	face = ui.title_font
	custom_minimum_size = Vector2(510,78)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var span := size.x/3.
	for i in 3:
		var ink: Color = INKS[i]
		var x := i*span
		draw_rect(Rect2(x,0,span,78),ink)
		draw_rect(Rect2(x+4,4,span-8,70),BRASS,false,1)
		# Three little sky prints on one perforated strip.
		var sun := Vector2(x+[23,35,47][i],27 if i==1 else 39)
		draw_circle(sun,11,BRASS,true,-1,true)
		if i==1:
			draw_circle(sun+Vector2(4,-3),10,ink,true,-1,true)
			for star in [Vector2(16,25),Vector2(28,13),Vector2(53,18)]:
				draw_circle(star+Vector2(x,0),1.6,PAPER)
		for j in 7:
			var y := 47+j*3
			draw_line(Vector2(x+11,y),Vector2(x+59,y),BRASS,1)
		for j in 6:
			var y := 34+j*3
			var left := x+14+i*6
			draw_line(Vector2(left-j*0.6,y),Vector2(left+11+j*1.1,y),PAPER,2)
		draw_string(face,Vector2(x+66,29),["Sunset","Lamplight","Dawn"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,15,PAPER)
		var hole := Vector2(x+81,52)
		draw_arc(hole,12,0,TAU,30,BRASS,1.5,true)
		if punches & (1<<i):
			draw_circle(hole,9,Color("f8e6bf"),true,-1,true)
			draw_arc(hole,9,PI,TAU,16,Color("351f1e"),2,true)
		else:
			draw_string(face,hole+Vector2(-6,5),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,12,14,PAPER)
		draw_string(get_theme_default_font(),Vector2(x+100,56),"1887",HORIZONTAL_ALIGNMENT_LEFT,-1,14,BRASS)
		if i>0:
			for y in range(0,79,6):
				draw_circle(Vector2(x,y),1.7,Color("f8e6bf"),true,-1,true)
