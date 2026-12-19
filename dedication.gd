extends Control

# Letterpress souvenir. Each town gets its own row of dated punches.
var desk
var ledger
var face: Font
const GOLD := Color("ce9b50")
const GREEN := Color("18463e")
const RED := Color("963e27")
const PAPER := Color("ffedc5")

func setup(ui):
	desk = ui
	ledger = ui.s
	face = ui.title_font
	custom_minimum_size = Vector2(612,214)
	mouse_filter = Control.MOUSE_FILTER_STOP

func stamp_rect(index: int) -> Rect2:
	var span := (size.x-193)/3
	return Rect2(186+index%3*span,59+40*(index/3),span-10,30)

func pick(index: int):
	if desk.dedication_ticket!=self or desk.page!="finale": return
	var town := index/3
	desk.night_picks[town] = -1 if desk.night_picks[town]==index else index
	desk.tale_button.text = ledger.charter.tales.cover(desk.night_picks)
	queue_redraw()

func _get_tooltip(at: Vector2) -> String:
	for i in 9:
		if stamp_rect(i).has_point(at):
			if desk.night_picks[i/3]==i: return "Restore the usual story"
			return "Ride with "+ledger.letters.WRITERS[i]+"    /    "+ledger.CARGO[i/3][i%3]
	return ""

func _gui_input(event):
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	for i in 9:
		if not stamp_rect(i).has_point(event.position): continue
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			pick(i)
			accept_event()
		return

func _draw():
	var w := size.x
	var sans := get_theme_default_font()
	var book = ledger.charter
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	for i in [4,8]:
		draw_rect(Rect2(i,i,w-2*i,size.y-2*i),GOLD,false,1)
	draw_string(face,Vector2(25,37),"Click a stamp or press 1–9",HORIZONTAL_ALIGNMENT_LEFT,-1,16,GREEN)
	var day := "DAY %d"%book.dedication if book.dedication else "1887"
	draw_string(sans,Vector2(0,36),"DEDICATION     /     "+day,HORIZONTAL_ALIGNMENT_RIGHT,w-24,15,RED)
	draw_dashed_line(Vector2(10,49),Vector2(w-10,49),GOLD,1,5)
	for town in 3:
		var y := 74.0+town*40.0
		draw_string(face,Vector2(25,y+6),ledger.TOWNS[town],HORIZONTAL_ALIGNMENT_LEFT,-1,18,GREEN)
		var span := (w-193)/3
		for stamp in 3:
			var index := 3*town+stamp
			var d: int = book.dates[index]
			var paint := RED if d<0 else GREEN
			var chosen: bool = desk.night_picks[town]==index
			var ink := PAPER if chosen else paint
			draw_set_transform(stamp_rect(index).get_center(),0.027*sin(town*4+stamp*7))
			draw_rect(Rect2(-span/2+5,-15,span-10,30),paint,chosen,-1. if chosen else 1.7,true)
			draw_string(sans,Vector2(-span/2+13,5),str(index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,14,ink)
			var title := "Day %d"%absi(d) if d else "Filed"
			if chosen: title = ledger.letters.WRITERS[index]
			draw_string(sans,Vector2(-span/2+25,5),title,HORIZONTAL_ALIGNMENT_CENTER,span-34,15,ink)
			draw_set_transform(Vector2.ZERO)
	var count: int = book.connections()
	var key := "Red marks a connecting train    •    %d of 9"%count if count else "All nine requests filled"
	draw_string(sans,Vector2(25,195),key,HORIZONTAL_ALIGNMENT_LEFT,-1,15,RED)
	var admission: String = "No. 7    /    ADMIT ONE" if book.lamp_guest<0 else "FIRST LAMP    /    "+ledger.letters.WRITERS[book.lamp_guest]
	draw_string(sans,Vector2(0,195),admission,HORIZONTAL_ALIGNMENT_RIGHT,w-25,14,GREEN)
