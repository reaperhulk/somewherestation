extends Control

# A perforated waybill with one detachable stub per booking.
var town: String
var number: int
var tickets: Array
var held: int
var arrivals: Array
var face: Font
const PAPER := Color("ffefcc")
const INK := Color("39291f")
const RULE := Color("b38656")
const RED := Color("963e27")
const GREEN := Color("23584a")

func setup(ui, i: int):
	custom_minimum_size = Vector2(630,224)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s = ui.s
	town = s.TOWNS[i]
	var request := mini(s.stamps[i],2)
	number = 1+i*3+request
	tickets = [s.PEOPLE[i][request],s.CARGO[i][request]]
	held = 3 if s.stamps[i]>=3 else s.charter.held[i]
	arrivals = [s.seats.days[number-1],s.charter.freight_day(s,number-1)]
	face = ui.title_font

func _draw():
	var width := size.x
	var sans := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	draw_rect(Rect2(5,5,width-10,214),RULE,false,1)
	draw_rect(Rect2(9,9,width-18,206),RULE,false,1)
	draw_string(face,Vector2(24,40),town,HORIZONTAL_ALIGNMENT_LEFT,-1,24,INK)
	draw_string(sans,Vector2(0,38),"VALLEY RAILWAY     /     No. %03d"%number,HORIZONTAL_ALIGNMENT_RIGHT,width-26,15,RED)
	draw_dashed_line(Vector2(10,56),Vector2(width-10,56),RULE,1,5)
	draw_dashed_line(Vector2(width/2,56),Vector2(width/2,215),RULE,1,5)
	for x in [0.0,width]:
		draw_circle(Vector2(x,56),9,Color("f8e6bf"),true,-1,true)
	for kind in 2:
		var start := kind*width/2
		var margin := Vector2(start+8,0)
		var received := bool(held & (1<<kind))
		var paint := GREEN if received else RED
		draw_string(sans,margin+Vector2(0,87),["P A S S E N G E R S","F R E I G H T"][kind],HORIZONTAL_ALIGNMENT_CENTER,width/2-16,14,INK)
		draw_string(face,margin+Vector2(0,118),tickets[kind],HORIZONTAL_ALIGNMENT_CENTER,width/2-16,17,INK)
		draw_set_transform(Vector2(start+width/4,158),-0.06 if received else 0.0)
		draw_rect(Rect2(-84,-21,168,42),paint,false,2,true)
		if received:
			draw_rect(Rect2(-80,-17,160,34),paint,false,1,true)
			for side in [-1,1]:
				draw_circle(Vector2(side*65,0),3,paint,true,-1,true)
		draw_string(sans,Vector2(-80,6),"RECEIVED" if received else "DUE",HORIZONTAL_ALIGNMENT_CENTER,160,16,paint)
		draw_set_transform(Vector2.ZERO)
		var note := "Send on any train"
		if received:
			note = "Arrived on day %d"%arrivals[kind] if arrivals[kind] else "On file"
		draw_string(sans,margin+Vector2(0,205),note,HORIZONTAL_ALIGNMENT_CENTER,width/2-16,14,paint)
