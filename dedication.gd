extends Control

# Letterpress souvenir. Each town gets its own row of dated punches.
const Score = preload("res://lamp_score.gd")
var phrase: AudioStreamWAV
var desk
var ride: Button
var playbill: Label
var ledger
var face: Font
var reverse := false
var entry := 0
const GOLD := Color("ce9b50")
const GREEN := Color("18463e")
const RED := Color("963e27")
const PAPER := Color("ffedc5")

func setup(ui):
	desk = ui
	ledger = ui.s
	face = ui.title_font
	for choice in desk.night_picks:
		if choice>=0: entry = choice
	custom_minimum_size = Vector2(612,214)
	mouse_filter = Control.MOUSE_FILTER_STOP

func stamp_rect(index: int) -> Rect2:
	var span := (size.x-193)/3
	return Rect2(186+index%3*span,59+40*(index/3),span-10,36)

func pick(index: int):
	if desk.dedication_ticket!=self or desk.page!="finale": return
	entry = index
	if reverse:
		queue_redraw()
		return
	mark()

func fill_rect() -> Rect2:
	return Rect2(size.x-306,15,138,31)

func suggestion() -> int:
	return ledger.charter.tales.suggest(ledger,desk.night_picks,desk.tale_index)

func program():
	var full: bool = -1 not in desk.night_picks
	ride.text = "Ride the night train    /    "+(Score.TITLE if full else "16 seconds")
	ride.tooltip_text = "16 seconds. Each guest plays in town completion order. The first lamp sets the ending." if full else "Pick one stamp per town for a second tune."
	if playbill:
		playbill.text = billing()

func billing() -> String:
	var picks: Array = desk.night_picks
	var towns := []
	for town in 3:
		if picks[town]<0: towns.append(ledger.TOWNS[town])
	if towns.size()==3:
		return "Pick a passenger in each town to hear their tune. Take all three on the night train to print their story in the Gazette."
	if towns:
		return "Choose a guest from %s to complete the trio. The band plays in the order the towns earned their last stamps."%" and ".join(towns)
	var voices := []
	for part in Score.arrangement(ledger.charter,picks): voices.append(Score.VOICES[part])
	var tales = ledger.charter.tales
	var issue: int = tales.number(picks)
	var note := "Read this trio’s story in the Gazette." if tales.printed & (1<<issue) else "Finish the ride to print this trio’s story in the Gazette."
	return "Tonight    %s\n%s"%["   →   ".join(voices),note]

func stop_phrase():
	if phrase and desk.game.porch_music.stream==phrase:
		desk.game.porch_music.silence()
	phrase = null

func audition(index: int):
	stop_phrase()
	var player = desk.game.porch_music
	if player.unavailable(desk.game): return
	phrase = Score.music([index])
	player.begin(desk.game,phrase)

func fill_seats():
	if reverse or desk.dedication_ticket!=self: return
	stop_phrase()
	if not desk.before_fill.is_empty():
		desk.night_picks.assign(desk.before_fill)
		desk.before_fill.clear()
		desk.game.desk_sound(desk.game.LEAF,1.12)
	elif -1 in desk.night_picks:
		var n := suggestion()
		if n<0: return
		desk.before_fill = desk.night_picks.duplicate()
		desk.night_picks = ledger.charter.tales.guests(n)
		desk.game.desk_sound(desk.game.PUNCH,0.91)
	else:
		return
	program()
	desk.tale_button.text = ledger.charter.tales.cover(desk.night_picks)
	queue_redraw()

func mark(preview := true):
	desk.before_fill.clear()
	var index := entry
	var town := index/3
	desk.night_picks[town] = -1 if desk.night_picks[town]==index else index
	if desk.night_picks[town]<0:
		stop_phrase()
		desk.game.desk_sound(desk.game.LEAF,1.12)
	else:
		desk.game.desk_sound(desk.game.PUNCH,0.96+town*0.04)
		if preview: audition(index)
	program()
	desk.tale_button.text = ledger.charter.tales.cover(desk.night_picks)
	queue_redraw()

func flip():
	reverse = not reverse
	desk.game.desk_sound(desk.game.LEAF,1.04 if reverse else 0.94)
	queue_redraw()

func visit():
	var g = desk.game
	if desk.page!="finale" or desk.dedication_ticket!=self or g.site_work or g.moving: return
	if not (g.bluff and g.cottonwood and g.bend_stop): return
	stop_phrase()
	g.site_work = preload("res://night_preview.gd").new()
	g.site_work.begin(g,entry)

func visit_rect() -> Rect2:
	return fill_rect() if reverse else Rect2(70,15,126,31)

func turn_rect() -> Rect2:
	return Rect2(size.x-158,15,138,31)

func tab_rect(i: int) -> Rect2:
	return Rect2(23+i*46,164,40,32)

func mark_rect() -> Rect2:
	return Rect2(size.x-168,164,145,32)

func target(at: Vector2) -> int:
	if visit_rect().has_point(at): return 12
	if turn_rect().has_point(at): return 9
	if reverse and mark_rect().has_point(at): return 10
	if not reverse and fill_rect().has_point(at):
		if not desk.before_fill.is_empty() or (-1 in desk.night_picks and suggestion()>=0): return 11
	for i in 9:
		var rect := tab_rect(i) if reverse else stamp_rect(i)
		if rect.has_point(at): return i
	return -1

func _get_tooltip(at: Vector2) -> String:
	var i := target(at)
	if i==12: return "Visit all nine places and choose the views for your ride"
	if i==11:
		if not desk.before_fill.is_empty(): return "Restore your own stamp choices"
		return "Keep your picks and add guests for “%s”"%ledger.charter.tales.TALES[suggestion()][0]
	if i==9: return "Back to the stamps" if reverse else "Read the notes on the back"
	if i<0 or i==10: return ""
	if not reverse and desk.night_picks[i/3]==i: return "Restore the usual story"
	var view := "    /    Town view" if ledger.charter.town_views & (1<<i) else ""
	return ("Read about " if reverse else "Ride with ")+ledger.letters.WRITERS[i]+"    /    "+ledger.CARGO[i/3][i%3]+view

func _gui_input(event):
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	var i := target(event.position)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i>=0 else Control.CURSOR_ARROW
	if i<0 or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	if i==9: flip()
	elif i==10: mark()
	elif i==11: fill_seats()
	elif i==12: visit()
	else: pick(i)
	accept_event()

func ink_button(rect: Rect2, text: String, color: Color, filled := true):
	draw_rect(rect,color,filled,-1. if filled else 1.5)
	draw_string(get_theme_default_font(),rect.position+Vector2(0,21),text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,15,PAPER if filled else color)

func back_title(i: int) -> String:
	return "%d  %s  /  %s"%[i+1,ledger.TOWNS[i/3],ledger.letters.WRITERS[i]]

func draw_back(sans: Font):
	var town := entry/3
	var slot := entry%3
	var book = ledger.charter
	var title := back_title(entry)
	draw_string(face,Vector2(24,37),title,HORIZONTAL_ALIGNMENT_LEFT,visit_rect().position.x-32,16,GREEN)
	var goods: int = book.freight_day(ledger,entry)
	var boarding: int = ledger.seats.days[entry]
	for kind in 2:
		var y := 72+23*kind
		var day: int = boarding if kind==0 else goods
		var when := "Day %d"%day if day else "Filed"
		if not day and kind==1 and boarding and book.dates[entry]==-boarding: when = "Earlier train"
		draw_string(sans,Vector2(24,y),when,HORIZONTAL_ALIGNMENT_LEFT,-1,15,RED)
		draw_string(sans,Vector2(144,y),ledger.PEOPLE[town][slot] if kind==0 else ledger.CARGO[town][slot],HORIZONTAL_ALIGNMENT_LEFT,-1,16,GREEN)
	draw_multiline_string(face,Vector2(24,123),book.margin(ledger,entry),HORIZONTAL_ALIGNMENT_LEFT,size.x-48,16,2,GREEN)
	for i in 9:
		var chosen: bool = desk.night_picks[i/3]==i
		ink_button(tab_rect(i),str(i+1),RED if i==entry else GREEN,chosen or i==entry)
	ink_button(mark_rect(),"Remove    /    P" if desk.night_picks[town]==entry else "Pick stamp    /    P",RED)

func _draw():
	var w := size.x
	var sans := get_theme_default_font()
	var book = ledger.charter
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	for i in [4,8]:
		draw_rect(Rect2(i,i,w-2*i,size.y-2*i),GOLD,false,1)
	ink_button(visit_rect(),"Visit towns   /   V",GREEN)
	ink_button(turn_rect(),"Stamps    /    F" if reverse else "Turn over    /    F",GREEN)
	draw_dashed_line(Vector2(10,52),Vector2(w-10,52),GOLD,1,5)
	if reverse:
		draw_back(sans)
		return
	draw_string(face,Vector2(23,37),"1–9",HORIZONTAL_ALIGNMENT_LEFT,-1,16,GREEN)
	var day := "Day %d  ·  1887"%book.dedication if book.dedication else "1887"
	if sans.get_string_size(day,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>w-523: day = "Day %d"%book.dedication
	draw_string(sans,Vector2(0,36),day,HORIZONTAL_ALIGNMENT_RIGHT,w-321,14,RED)
	if not desk.before_fill.is_empty():
		ink_button(fill_rect(),"Undo fill    /    N",RED)
	elif -1 in desk.night_picks:
		if suggestion()>=0:
			ink_button(fill_rect(),"Fill seats    /    N",GREEN)
		else:
			draw_string(sans,fill_rect().position+Vector2(0,21),"All matches printed",HORIZONTAL_ALIGNMENT_CENTER,138,13,RED)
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
			draw_rect(Rect2(-span/2+5,-15,span-10,36),paint,chosen,-1. if chosen else 1.7,true)
			if book.town_views & (1<<index):
				draw_colored_polygon(PackedVector2Array([Vector2(span/2-19,-15),Vector2(span/2-5,-15),Vector2(span/2-5,-1)]),GOLD)
			draw_string(sans,Vector2(-span/2+13,5),str(index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,14,ink)
			var date := "Day %d"%absi(d) if d else "Filed"
			var left := Vector2(-span/2+25,-2)
			draw_string(sans,left,ledger.letters.WRITERS[index],HORIZONTAL_ALIGNMENT_CENTER,span-34,14,ink)
			draw_string(sans,left+Vector2(0,15),date+" · "+Score.VOICES[index],HORIZONTAL_ALIGNMENT_CENTER,span-34,12,ink)
			draw_set_transform(Vector2.ZERO)
	var count: int = book.connections()
	var key := "Red marks a connecting train    •    %d of 9"%count if count else "All nine requests filled"
	var issue: int = book.tales.number(desk.night_picks)
	if issue>=0: key = book.tales.TALES[issue][0]
	draw_string(sans,Vector2(25,195),key,HORIZONTAL_ALIGNMENT_LEFT,-1,15,RED)
	var admission: String = "No. 7    /    ADMIT ONE" if book.lamp_guest<0 else "FIRST LAMP    /    "+ledger.letters.WRITERS[book.lamp_guest]
	draw_string(sans,Vector2(0,195),admission,HORIZONTAL_ALIGNMENT_RIGHT,w-25,14,GREEN)
