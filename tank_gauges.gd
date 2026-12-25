extends Control

var board

func _init():
	custom_minimum_size = Vector2(708,178)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var span := (size.x-12.)/4.
	for i in 4:
		var x := (span+4)*i
		var left := x+21.
		var wide := span-42.
		var bottom := 142.
		var level: int = board.tanks[i]
		var capacity: int = board.limits[i]
		var goal: int = board.goal[i]
		draw_rect(Rect2(x,0,span,178),Color("204d48" if i==board.source else "152e35"))
		for n in capacity:
			var r := Rect2(left,bottom-(n+1)*8,wide,7)
			draw_rect(r,Color("50b8b6" if n<level else "39515a"))
			if n<level: draw_rect(Rect2(r.position,Vector2(wide,1)),Color("a1ece0"))
		var y := bottom-goal*8
		draw_line(Vector2(left-9,y),Vector2(left+wide+9,y),Color("ffd16e"),3)
		draw_string(ThemeDB.fallback_font,Vector2(x,22),"Target  %d"%goal,HORIZONTAL_ALIGNMENT_CENTER,span,16,Color("ffd16e"))
		draw_string(ThemeDB.fallback_font,Vector2(x,166),"%d / %d"%[level,capacity]+("    ✓" if level==goal else ""),HORIZONTAL_ALIGNMENT_CENTER,span,16,Color("fff1ce"))
