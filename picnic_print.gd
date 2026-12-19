extends Control

# A two-colour landscape over the cream paper of the crew's account.
const PAPER := Color("ffeac3")
const GOLD := Color("efae56")
const INKS := [Color("903d2b"),Color("245644"),Color("254863")]
var spot: int

func _init(town: int):
	spot = town
	custom_minimum_size = Vector2(515,70)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var w := size.x
	var ink: Color = INKS[spot]
	draw_rect(Rect2(Vector2.ZERO,size),ink)
	# Framed view through the trees, with the same pass on the horizon.
	draw_rect(Rect2(5,5,w-10,60),GOLD,false,1)
	draw_circle(Vector2(w*0.72,29),16,GOLD,true,-1,true)
	for i in 9:
		var y := 11.+i*3.
		draw_line(Vector2(w*0.48+i*6,y),Vector2(w*0.6+i*4,y),GOLD,1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(9,48),Vector2(72,38),Vector2(98,35),Vector2(129,13),
		Vector2(172,13),Vector2(177,25),Vector2(232,38),Vector2(261,33),
		Vector2(298,40),Vector2(w-9,34),Vector2(w-9,61),Vector2(9,61)]),PAPER)
	for j in 4:
		draw_line(Vector2(129+j*10,16),Vector2(121+j*11,29-j*2),ink,1)
	if spot==0:
		# Chimney rock and talus.
		draw_colored_polygon(PackedVector2Array([Vector2(18,46),Vector2(63,28),Vector2(69,11),
			Vector2(76,11),Vector2(79,24),Vector2(86,27),Vector2(89,38)]),GOLD)
		for j in 5:
			draw_line(Vector2(12+j*35,51+j%2*5),Vector2(40+j*35,51+j%2*5),ink,2)
		for x in [407,435,465]:
			var y: int = 13+x%11
			draw_line(Vector2(x,48),Vector2(x,y),GOLD,5)
			draw_polyline(PackedVector2Array([Vector2(x-7,y+6),Vector2(x-7,y+14),Vector2(x,y+15)]),GOLD,3)
			draw_polyline(PackedVector2Array([Vector2(x+7,y+3),Vector2(x+7,y+10),Vector2(x,y+11)]),GOLD,3)
			draw_line(Vector2(x-1,37),Vector2(x-1,48),ink,2)
	else:
		var trees := [43,81,w-110,w-53] if spot==1 else [42,w-42]
		for x in trees:
			draw_line(Vector2(x,54),Vector2(x,27),ink,6)
			for v in [Vector2(-8,0),Vector2(9,1),Vector2(0,-7)]:
				draw_circle(Vector2(x,29)+v,13,PAPER,true,-1,true)
			for j in 5:
				draw_circle(Vector2(x-11+j*5,25+7*sin(j*2.)),3,GOLD if spot==1 else ink,true,-1,true)
		if spot==2:
			for j in 8:
				var x := 270+sin(j*0.8)*44
				draw_line(Vector2(x-j*8,39+3*j),Vector2(x+20+j*8,39+3*j),ink,2)
	# Gingham cloth with a wicker hamper.
	for i in 18:
		draw_rect(Rect2(177+i*5,51+5*(i%2),5,5),ink)
	draw_arc(Vector2(220,40),11,PI,TAU,20,ink,3,true)
	draw_rect(Rect2(202,38,36,13),ink)
	for j in 2:
		draw_dashed_line(Vector2(205,42+5*j),Vector2(235,42+5*j),GOLD,2,3)
