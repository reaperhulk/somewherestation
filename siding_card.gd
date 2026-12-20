extends Control

const INKS := [Color("9d3827"),Color("17604b"),Color("294e6f")]
const PAPER := Color("fff1cf")
const GOLD := Color("e5ac53")
const IRON := Color("312923")
var ui
var yard
var source: int
var tip: Vector2i

func _init(desk, selected: int):
	ui = desk
	yard = ui.s.yard
	source = selected
	tip = desk.yard_tip
	custom_minimum_size = Vector2(588,225)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if yard.tracks!=yard.GOAL else CURSOR_ARROW

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		ui.pick_siding(clampi(int(event.position.y/75),0,2))

func _draw():
	var face: Font = ui.title_font
	var pair: int = yard.coupled()
	for i in 3:
		var y := i*75.
		var ink: Color = INKS[i]
		draw_rect(Rect2(0,y,size.x,74),PAPER if source!=i else Color("f7d28e"))
		draw_rect(Rect2(8,y+9,149,56),ink)
		draw_rect(Rect2(12,y+13,141,48),GOLD,false,1)
		draw_string(face,Vector2(8,y+34),ui.s.TOWNS[i],HORIZONTAL_ALIGNMENT_CENTER,149,16,PAPER)
		var next := "READY" if yard.tracks[i]==yard.GOAL[i] else "TRACK %d"%(i+1)
		var offset := 0.
		if i==yard.short_track():
			offset = 128.
			next = "SHORT   /   %d"%(i+1)
			draw_rect(Rect2(8,y+9,149,56),GOLD,false,3)
			for pos in [Vector2(198,30),Vector2(247,30),Vector2(222,5)]:
				var box := Rect2(pos+Vector2(0,y),Vector2(49,25))
				draw_rect(box,Color("bc8041"))
				draw_rect(box,IRON,false,2)
				draw_line(box.position+Vector2(3,3),box.end-Vector2(3,3),GOLD,3,true)
				draw_line(box.position+Vector2(3,22),box.end-Vector2(3,22),GOLD,3,true)
			draw_rect(Rect2(298,y+31,8,26),IRON)
		if yard.index==yard.RELAY and yard.relay_number()%3==i:
			next = "RELAY   /   %d"%(i+1)
			draw_rect(Rect2(8,y+9,149,56),GOLD,false,3)
		draw_string(get_theme_default_font(),Vector2(8,y+52),next,HORIZONTAL_ALIGNMENT_CENTER,149,12,GOLD)
		for j in 19:
			draw_rect(Rect2(181+j*21,y+59,12,8),Color("8d5e3e"))
		draw_rect(Rect2(170,y+56,405,4),IRON)
		draw_rect(Rect2(170,y+36,8,24),IRON)
		var count: int = yard.tracks[i].length()
		if tip.y==i:
			var letter: String = yard.tracks[tip.x].right(1)
			var color: Color = INKS[yard.TOWNS.find(letter)]
			for slot in yard.width(yard.tracks,tip.x,pair):
				var left: float = 188.+offset+(count+slot)*128.
				var outline := Rect2(left,y+11,114,35)
				draw_rect(outline,Color(color,0.17))
				draw_rect(outline,color,false,2)
				for hub in [17,96]:
					draw_arc(Vector2(left+hub,y+48),8,0,TAU,20,color,2,true)
				draw_string(face,Vector2(left,y+37),letter,HORIZONTAL_ALIGNMENT_CENTER,114,22,color)
		var first: int = count-yard.width(yard.tracks,i,pair)
		for j in count:
			var x: float = 188.+offset+j*128.
			var town: int = yard.TOWNS.find(yard.tracks[i][j])
			var paint: Color = INKS[town]
			var picked: bool = source==i and j>=first
			var top: float = y-(6 if picked else 0)
			draw_rect(Rect2(x-6,top+39,127,5),IRON)
			for hub in [17,96]:
				draw_circle(Vector2(x+hub,top+47),10,IRON,true,-1,true)
				draw_circle(Vector2(x+hub,top+47),4,GOLD,true,-1,true)
			draw_rect(Rect2(x,top+13,114,33),paint)
			draw_rect(Rect2(x-2,top+10,118,5),IRON)
			for side in [0,80]:
				draw_rect(Rect2(x+side+3,top+17,28,25),GOLD,false,1)
				draw_line(Vector2(x+side+3,top+17),Vector2(x+side+31,top+42),GOLD,1,true)
			draw_string(face,Vector2(x,top+38),yard.TOWNS[town],HORIZONTAL_ALIGNMENT_CENTER,114,23,PAPER)
			if tip.x==i and j>=first:
				var frame := Rect2(x-5,top+6,124,53)
				draw_rect(frame,IRON,false,5)
				draw_rect(frame,GOLD,false,3)
			elif picked:
				draw_rect(Rect2(x-3,y+2,120,51),Color("b75614"),false,2)
		if pair>=0:
			var start: int = yard.tracks[i].find(yard.GOAL[pair])
			if start>=0:
				load_bar(Vector2(188.+start*128.,y-(6 if source==i and start==first else 0)),pair)
	if yard.index==yard.TOUR and yard.tracks==yard.GOAL:
		# Two cars per track leave the last column free for the glass slide.
		var side := minf(162.,size.x-454.)
		var frame := Rect2(441+(size.x-441-side)/2.,(size.y-side)/2.,side,side)
		draw_rect(frame.grow(6),IRON)
		draw_rect(frame.grow(2),GOLD,false,1)
		draw_texture_rect_region(preload("res://art/lantern.svg"),frame,Rect2(240*yard.leg(),0,240,240))

# The two coupled cars carry a single beam, pipe or tapered mast.
func load_bar(at: Vector2, town: int):
	var color: Color = [Color("b35b2e"),Color("587677"),Color("d79a49")][town]
	var high := at+Vector2(8,8)
	var low := at+Vector2(234,8)
	draw_line(high,low,IRON,12)
	if town==2:
		draw_colored_polygon(PackedVector2Array([high+Vector2.UP*4,low+Vector2.UP*2,low+Vector2.DOWN*2,high+Vector2.DOWN*4]),color)
	else:
		draw_line(high,low,color,8)
	draw_line(high+Vector2.UP*2,low+Vector2.UP,GOLD,1.5,true)
	for x in [22,91,150,219]:
		draw_rect(Rect2(at+Vector2(x-3,2),Vector2(7,16)),IRON)
		draw_rect(Rect2(at+Vector2(x-1,3),Vector2(3,14)),GOLD)
