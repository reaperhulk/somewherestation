extends Control

var board
var hovered := -1
var focused := -1
var preview := []

func link(button: Button,move: int):
	button.mouse_entered.connect(show_move.bind(move,true))
	button.mouse_exited.connect(show_move.bind(-1,true))
	button.focus_entered.connect(show_move.bind(move,false))
	button.focus_exited.connect(show_move.bind(-1,false))

func show_move(move: int,mouse: bool):
	if mouse: hovered = move
	else: focused = move
	var active := move if move>=0 else (focused if mouse else hovered)
	preview = board.step(board.tanks,active) if active>=0 else []
	queue_redraw()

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
		var after: int = level if not preview else preview[i]
		var capacity: int = board.limits[i]
		var goal: int = board.goal[i]
		draw_rect(Rect2(x,0,span,178),Color("204d48" if i==board.source else "152e35"))
		for n in capacity:
			var r := Rect2(left,bottom-(n+1)*8,wide,7)
			var color := Color("50b8b6" if n<level else "39515a")
			if n>=level and n<after: color = Color("94e2af")
			if n>=after and n<level: color = Color("ca7251")
			draw_rect(r,color)
			if n<level: draw_rect(Rect2(r.position,Vector2(wide,1)),Color("a1ece0"))
		var y := bottom-goal*8
		draw_line(Vector2(left-9,y),Vector2(left+wide+9,y),Color("ffd16e"),3)
		draw_string(ThemeDB.fallback_font,Vector2(x,22),"Target  %d"%goal,HORIZONTAL_ALIGNMENT_CENTER,span,16,Color("ffd16e"))
		var value := "%d / %d"%[level,capacity]
		if after!=level: value = "%d → %d / %d"%[level,after,capacity]
		draw_string(ThemeDB.fallback_font,Vector2(x,166),value+("    ✓" if after==goal else ""),HORIZONTAL_ALIGNMENT_CENTER,span,16,Color("fff1ce"))
