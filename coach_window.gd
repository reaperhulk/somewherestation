extends Control

# A small painted landscape framed in walnut on the coach ticket.
var town: int
var seat: int
var face: Font

func _init(ui, i: int):
	custom_minimum_size = Vector2(256,204)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	town = i/3
	seat = i+1
	face = ui.title_font

func _draw():
	var sky := Color(["f3c37c","a7cec6","c8887c"][town])
	for y in 154:
		draw_line(Vector2(0,y),Vector2(256,y),sky.lerp(Color("ffe5ad"),y/154.0),2)
	draw_circle(Vector2(176-51*town,54),22,Color("fff4c6"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([Vector2(0,96),Vector2(39,84),Vector2(44,66),Vector2(78,64),Vector2(92,86),Vector2(143,92),Vector2(205,70),Vector2(256,85),Vector2(256,153),Vector2(0,153)]),Color("ca7954"))
	var ridge := PackedVector2Array()
	for x in range(0,257,4):
		ridge.append(Vector2(x,102+8*sin(x*0.03+town)+2*cos(x*0.11)))
	ridge.append_array([Vector2(256,154),Vector2(0,154)])
	draw_colored_polygon(ridge,Color("7d4740"))
	draw_rect(Rect2(0,119,256,36),Color("bb713e"))
	match town:
		0:
			for x in [45,79]:
				var top := 40 if x==45 else 59
				draw_colored_polygon(PackedVector2Array([Vector2(x-26,124),Vector2(x-10,top+31),Vector2(x-8,top),Vector2(x+16,top),Vector2(x+18,top+36),Vector2(x+33,124)]),Color("853d28"))
				draw_rect(Rect2(x-7,top,10,51),Color("b35533"))
		1:
			for x in [205,67,177,38]:
				var y: int = 82+x%19
				draw_line(Vector2(x,140),Vector2(x,y),Color("462d26"),5)
				for j in 6:
					draw_circle(Vector2(x+15*cos(j),y+23*sin(j)),15,Color(["506443","324d3a","68773d"][j%3]),true,-1,true)
		2:
			draw_colored_polygon(PackedVector2Array([Vector2(92,119),Vector2(128,119),Vector2(215,132),Vector2(121,154),Vector2(37,154),Vector2(166,132)]),Color("94b5a4"))
			for x in range(27,235,26):
				draw_line(Vector2(x,101),Vector2(x,136),Color("513129"),4)
				draw_line(Vector2(x,101),Vector2(x+26,132),Color("513129"),3)
			draw_rect(Rect2(0,96,256,8),Color("422927"))
	for x in range(0,256,25):
		draw_line(Vector2(x,134),Vector2(x,154),Color("462c26"),4)
	draw_rect(Rect2(0,138,256,3),Color("462c26"))
	draw_rect(Rect2(5,5,246,145),Color("562f22"),false,10)
	draw_rect(Rect2(10,10,236,135),Color("de9b51"),false,2)
	draw_rect(Rect2(0,154,256,50),Color("1c423c"))
	draw_string(face,Vector2(0,185),"WINDOW SEAT    /    %02d"%seat,HORIZONTAL_ALIGNMENT_CENTER,256,16,Color("ffdf9a"))
