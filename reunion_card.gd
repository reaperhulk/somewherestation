extends Control

# A nine-space ticket. Reuse each correspondent's printed vignette.
const PRINTS := preload("res://art/letters.png")
const GOLD := Color("f4bc68")
const PAPER := Color("ffe6bc")
const INK := Color("183c39")
var face: Font
var selected: int
var dates: Array

func _init(ui, i: int):
	custom_minimum_size = Vector2(256,238)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = ui.title_font
	selected = i
	dates = ui.s.seats.reunited

func _draw():
	draw_rect(Rect2(0,0,256,238),INK)
	draw_rect(Rect2(4,4,248,230),GOLD,false,1)
	for i in 9:
		var p := Vector2(17+77*(i%3),12+65*(i/3))
		var box := Rect2(p,Vector2(68,57))
		draw_rect(box.grow(3),GOLD if i==selected else Color("90643c"),false,2 if i==selected else 1)
		if dates[i]:
			draw_texture_rect_region(PRINTS,box,Rect2(i%3*256,i/3*216,256,216))
		else:
			draw_string(face,p+Vector2(0,36),"%02d"%(i+1),HORIZONTAL_ALIGNMENT_CENTER,68,20,GOLD if i==selected else Color("ab9a74"))
	var n := 9-dates.count(0)
	draw_string(face,Vector2(0,222),"REUNITED    /    %d OF 9"%n if n<9 else "ALL NINE TOGETHER",HORIZONTAL_ALIGNMENT_CENTER,256,16,PAPER)
