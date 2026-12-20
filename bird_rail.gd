extends Control

const PAINT := ["d8784f","f3c456","69b5d3","c89e78"]
const WINGS := ["974935","ca762d","38658c","744942"]
var birds
var tickets

func ink(x: float,y: float,value: String):
	draw_string(ThemeDB.fallback_font,Vector2(x-100,y),value,HORIZONTAL_ALIGNMENT_CENTER,200,17,Color("ffeac2"))

func _draw():
	var mid := size.x*.5
	var gold := Color("e6af5c")
	var tip := 7.*signf(birds.pull(3)-birds.pull(0))
	draw_rect(Rect2(Vector2.ZERO,size),Color("153735"))
	if tickets:
		ink(mid,24,"THIS TRIP" if tickets.solved else "PAST RIDES")
	else:
		ink(112,24,"LEFT    "+str(birds.pull(0)))
		ink(mid,24,"LEVEL" if not tip else "HEAVIER ON THE "+("RIGHT" if tip>0 else "LEFT"))
		ink(size.x-112,24,"RIGHT    "+str(birds.pull(3)))
	draw_line(Vector2(mid,29),Vector2(mid,55),gold,2.)
	draw_line(Vector2(mid*.18,55-tip*2.05),Vector2(mid*1.82,55+tip*2.05),Color("c17e49"),7.,true)
	draw_circle(Vector2(mid,55),7.,gold)
	for j in 4:
		var k: int = birds.order[j]
		var hook: int = [-2,-1,1,2][j]
		var at := Vector2(mid*(1.+.4*hook),55+tip*hook)
		if tickets: at.x = size.x*(j+.5)/4.
		draw_circle(at,5.,gold)
		draw_line(at,at+Vector2(0,29),gold,1.5)
		if (tickets and tickets.coach==j) or birds.picked==j: draw_circle(at+Vector2(0,36),26.,gold,false,2.,true)
		draw_set_transform(at+Vector2(0,36),0.,Vector2(-signi(hook),1.)*(.82+.11*k))
		var body := Color(PAINT[k])
		draw_colored_polygon(PackedVector2Array([Vector2(-5,3),Vector2(-24,-9),Vector2(-23,-2)]),body)
		draw_circle(Vector2.ZERO,11.,body)
		draw_circle(Vector2(9,-7),7.,body)
		draw_circle(Vector2(11,-9),1.7,Color("222427"))
		draw_colored_polygon(PackedVector2Array([Vector2(15,-9),Vector2(21,-6),Vector2(15,-5)]),gold)
		draw_circle(Vector2(-4,-1),7.,Color(WINGS[k]))
		draw_set_transform(Vector2.ZERO)
		if tickets:
			var used := 0
			var n: int = tickets.days.size()
			for i in (range(n,n+1) if tickets.solved else range(n)):
				var car: int = tickets.HOOKS[i].find(j)
				if car>=0: used |= 1<<car
			ink(at.x,146,["—","Coach","Freight","Both"][used])
		else: ink(at.x,146,"× 2" if absi(hook)==2 else "× 1")
