extends Control

# The practice register reads only the two trips from the temporary railway.
var ledger
var face: Font
const GOLD := Color("cb9851")
const GREEN := Color("18463e")
const RED := Color("963e27")

func setup(ui):
	ledger = ui.practice
	face = ui.title_font
	custom_minimum_size = Vector2(515,225)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var w := size.x
	var sans := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO,size),Color("ffedc5"))
	for inset in [4,8]:
		draw_rect(Rect2(inset,inset,w-2*inset,size.y-2*inset),GOLD,false,1)
	for y in [43,117]:
		draw_dashed_line(Vector2(10,y),Vector2(w-10,y),GOLD,1,5)
	var columns := [22.0,w*0.22,w*0.52,w*0.82]
	for i in 4:
		draw_string(sans,Vector2(columns[i],33),["TRAIN","PASSENGERS","FREIGHT","FARE"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,14,RED)
	for index in [1,0]:
		var trip: Dictionary = ledger.register.entries[index]
		var row := ["No. %d"%trip.day,ledger.TOWNS[trip.pair[0]],ledger.TOWNS[trip.pair[1]],"$%d"%ledger.register.total(index)]
		for i in 4:
			draw_string(face,Vector2(columns[i],101-32*index),row[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,GREEN)
	var span := (w-16)/3
	for town in 3:
		var x := 8+town*span
		var stamps: int = ledger.stamps[town]
		draw_string(face,Vector2(x,144),ledger.TOWNS[town],HORIZONTAL_ALIGNMENT_CENTER,span,17,GREEN)
		for slot in 3:
			var center := Vector2(x+span/2+34*slot-34,169)
			draw_circle(center,12,GOLD,false,1,true)
			if slot<stamps:
				draw_circle(center,10,RED,true,-1,true)
				draw_polyline(PackedVector2Array([center+Vector2(-5,0),center+Vector2(-1,4),center+Vector2(5,-4)]),Color.WHITE,2,true)
		var due: String = [("Request filled" if stamps else "No deliveries"),"Needs freight","Needs passengers"][ledger.charter.held[town]]
		draw_string(sans,Vector2(x,204),due,HORIZONTAL_ALIGNMENT_CENTER,span,14,RED if ledger.charter.held[town] else GREEN)
