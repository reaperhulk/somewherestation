extends Control

# Only the seams can overlap. Each liner swings inside a 3 × 3 recess.
const CUT := ["AAABB","AABBB","ACBBD","CCCDD","CCDDD"]
const PINS := [Vector2i(1,1),Vector2i(3,1),Vector2i(1,3),Vector2i(3,3)]
const FELT := ["d8794d","f0c75d","78bacc","bda2cb"]
const DARK := Color("183535")
const PAPER := Color("ffedcb")
const STEP := 46
const ORIGIN := Vector2(19,17)
var ui
var birds

static func layout(turns: Array) -> Array:
	var cells := []
	cells.resize(25)
	cells.fill(0)
	for y in 5:
		for x in 5:
			var i := "ABCD".find(CUT[y][x])
			var offset: Vector2i = Vector2i(x,y)-PINS[i]
			for r in turns[i]: offset = Vector2i(-offset.y,offset.x)
			var at: Vector2i = PINS[i]+offset
			cells[at.x+5*at.y] |= 1<<i
	return cells

func _gui_input(event):
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	for i in 4:
		var center := ORIGIN+(Vector2(PINS[i])+Vector2.ONE*.5)*STEP
		if center.distance_to(event.position)<=26.:
			accept_event()
			birds.turn(ui,i)
			return

func ink(at: Vector2, value: String, tint := PAPER, font_size := 17):
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func _draw():
	var cells := layout(birds.turns)
	var gaps := cells.count(0)
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	draw_rect(Rect2(ORIGIN-Vector2.ONE*5,Vector2.ONE*(5*STEP+10)),Color("a47441"),false,5.)
	for k in 25:
		var point := ORIGIN+Vector2(k%5,k/5)*STEP
		var tile := Rect2(point+Vector2.ONE,Vector2.ONE*(STEP-2))
		var owners := []
		for i in 4:
			if cells[k]&(1<<i): owners.append(i)
		if not owners:
			draw_rect(tile,Color("0e2224"))
			draw_circle(tile.get_center(),5.,PAPER,false,2.,true)
			continue
		for n in owners.size():
			var band := tile.size.x/owners.size()
			draw_rect(Rect2(tile.position+Vector2(n*band,0),Vector2(band,tile.size.y)),Color(FELT[owners[n]]))
		if owners.size()>1:
			var center := tile.get_center()
			draw_circle(center,14.,DARK)
			for sign_x in [-1,1]:
				var arm := Vector2(7*sign_x,7)
				draw_line(center-arm,center+arm,PAPER,3.,true)
	for i in 4:
		var center := ORIGIN+(Vector2(PINS[i])+Vector2.ONE*.5)*STEP
		draw_circle(center,18.,DARK)
		ink(center+Vector2(-6,7),str(i+1),PAPER,19)
		var feather := Vector2.UP.rotated(birds.turns[i]*PI*.5)
		draw_circle(center+feather*15.,2.3,PAPER)
		var at := Vector2(299,84+i*36)
		var color := Color(FELT[i])
		draw_colored_polygon(PackedVector2Array([at+Vector2(-17,-9),at+Vector2(-14,0),at]),color)
		draw_circle(at,9.,color)
		draw_circle(at+Vector2(7,-6),6.,color)
		draw_circle(at+Vector2(9,-7),1.8,DARK)
		draw_colored_polygon(PackedVector2Array([at+Vector2(12,-7),at+Vector2(19,-4),at+Vector2(11,-3)]),PAPER)
		ink(at+Vector2(30,5),str(i+1)+"   "+birds.NAMES[i]+("   •   sent" if birds.dates[i] else ""))
	ink(Vector2(279,35),"Ready for the lift" if not gaps else "%d of 25 squares filled"%(25-gaps),Color("ffd68f"),19)
	ink(Vector2(279,239),"○   Gap      ×   Overlap" if gaps else "All four liners fit.")
