extends Control

# Letterpress souvenir. Each town gets its own row of dated punches.
var ledger
var face: Font
const GOLD := Color("ce9b50")
const GREEN := Color("18463e")
const RED := Color("963e27")
const PAPER := Color("ffedc5")

func setup(ui):
	ledger = ui.s
	face = ui.title_font
	custom_minimum_size = Vector2(612,214)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var w := size.x
	var sans := get_theme_default_font()
	var book = ledger.charter
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	for i in [4,8]:
		draw_rect(Rect2(i,i,w-2*i,size.y-2*i),GOLD,false,1)
	draw_string(face,Vector2(25,37),"VALLEY RAILWAY",HORIZONTAL_ALIGNMENT_LEFT,-1,20,GREEN)
	var day := "DAY %d"%book.dedication if book.dedication else "1887"
	draw_string(sans,Vector2(0,36),"DEDICATION     /     "+day,HORIZONTAL_ALIGNMENT_RIGHT,w-24,15,RED)
	draw_dashed_line(Vector2(10,49),Vector2(w-10,49),GOLD,1,5)
	for town in 3:
		var y := 74.0+town*40.0
		draw_string(face,Vector2(25,y+6),ledger.TOWNS[town],HORIZONTAL_ALIGNMENT_LEFT,-1,18,GREEN)
		var span := (w-193)/3
		for stamp in 3:
			var d: int = book.dates[3*town+stamp]
			var paint := RED if d<0 else GREEN
			var x := 181+stamp*span
			draw_set_transform(Vector2(x+span/2,y),0.027*sin(town*4+stamp*7))
			draw_rect(Rect2(-span/2+5,-15,span-10,30),paint,false,1.7,true)
			draw_circle(Vector2(-span/2+18,0),3.3,paint,true,-1,true)
			var title := "Day %d"%absi(d) if d else "Filed"
			draw_string(sans,Vector2(-span/2+6,5),title,HORIZONTAL_ALIGNMENT_CENTER,span-12,15,paint)
			draw_set_transform(Vector2.ZERO)
	var count: int = book.connections()
	var key := "Red marks a connecting train    •    %d of 9"%count if count else "All nine requests filled"
	draw_string(sans,Vector2(25,195),key,HORIZONTAL_ALIGNMENT_LEFT,-1,15,RED)
	var admission: String = "No. 7    /    ADMIT ONE" if book.lamp_guest<0 else "FIRST LAMP    /    "+ledger.letters.WRITERS[book.lamp_guest]
	draw_string(sans,Vector2(0,195),admission,HORIZONTAL_ALIGNMENT_RIGHT,w-25,14,GREEN)
