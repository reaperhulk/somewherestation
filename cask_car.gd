extends Control

var bits := 0
var weights: Array
var fixed: Array
var totals: Array

func ink(x: float, y: float, value: String, color: Color, height := 16):
	draw_string(ThemeDB.fallback_font,Vector2(x-100,y),value,HORIZONTAL_ALIGNMENT_CENTER,200,height,color)

func _draw():
	var rail := Color("382b27")
	var brass := Color("eab757")
	var paper := Color("fff0cb")
	var center := size.x*.5
	for end in 2:
		var x := center*(end+.5)
		var tint := Color("1b5148") if not end else Color("293739")
		draw_rect(Rect2(center*end+2,1,center-4,88),tint)
		ink(x,22,("ENGINE" if not end else "BRAKE")+"    •    %d lb"%totals[end],paper)
		var cargo := []
		if fixed[end]: cargo.append(-1)
		for j in 5:
			if bool(bits & (1<<j))==(end==0): cargo.append(j)
		var stride := minf(51.,(center-10.)/maxi(1,cargo.size()))
		for index in cargo.size():
			var j: int = cargo[index]
			var at := x+(index-(cargo.size()-1)*.5)*stride
			var w := minf(19.,stride*.43)
			if j<0:
				draw_rect(Rect2(at-w,39,w*2,42),brass)
				ink(at,57,"+",rail)
				ink(at,75,str(fixed[end]),rail)
				continue
			draw_colored_polygon(PackedVector2Array([Vector2(at-w*.78,32),Vector2(at+w*.78,32),Vector2(at+w,57),Vector2(at+w*.78,81),Vector2(at-w*.78,81),Vector2(at-w,57)]),Color("d4934f"))
			for h in [38,73]: draw_rect(Rect2(at-w*.88,h,w*1.76,4),rail)
			ink(at,63,str(weights[j]),rail,18)
		for side in [-1,1]:
			var hub := Vector2(x+side*center*.29,107)
			draw_circle(hub,12,rail)
			draw_circle(hub,5,brass)
	draw_rect(Rect2(2,89,size.x-4,9),rail)
	draw_line(Vector2(2,120),Vector2(size.x-2,120),rail,3)
