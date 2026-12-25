extends Control

var mail
const CREAM := Color("fff1ce")
const GOLD := Color("ffd16e")
const JADE := Color("83e4be")
const SLATE := Color("152e35")

func _init():
	custom_minimum_size = Vector2(700,255)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func caption(p: Vector2,value: String,color: Color,width := 154.):
	draw_string(ThemeDB.fallback_font,p+Vector2(-width*.5,5),value,HORIZONTAL_ALIGNMENT_CENTER,width,16,color)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),SLATE)
	var center := size.x*.5
	var stamps := 0
	for line in 6:
		if mail.state&(4<<line): stamps += 1
	var points := [Vector2(93,170),Vector2(center,21),Vector2(size.x-93,170),Vector2(center,112)]
	for a in 4:
		for edge in mail.routes[a]:
			var b: int = edge[0]
			var line: int = edge[1]
			var ink := JADE if mail.state&(4<<line) else Color("9cabb1")
			var start: Vector2 = points[a]
			var end: Vector2 = points[b]
			var axis := (end-start).normalized()
			var tip := start.lerp(end,.69)
			if a<b or not mail.routes[b].has([a,line]):
				if ink==JADE: draw_line(start,end,ink,4,true)
				else: draw_dashed_line(start,end,ink,2,6)
			for side in [-1,1]:
				draw_line(tip,tip-axis*10+axis.orthogonal()*5*side,ink,3,true)
	for a in 4:
		var p: Vector2 = points[a]
		var here: bool = a==(mail.state&3)
		var r := Rect2(p-Vector2(73,16),Vector2(146,32))
		draw_rect(r,GOLD if here else Color("30544e"))
		caption(p,mail.NAMES[a],SLATE if here else CREAM)
	var legend := "%d/6 stamped in green    •    Bag in gold"%stamps
	if mail.office>=0: legend += "    •    Night office at "+mail.NAMES[mail.office]
	caption(Vector2(center,197),legend,CREAM,size.x)
	for i in 4:
		var signed: bool = i<(mail.state>>8)
		var x := (i+.5)*size.x/4.
		caption(Vector2(x,231),("✓  " if signed else "%d  "%(i+1))+mail.NAMES[mail.signatures[i]],JADE if signed else (GOLD if i==mail.state>>8 else CREAM))
