extends Control

# A backlit paper screen. Draw only earned cutouts and animate the final show.
var picks := []
var clock := 0.
const INK := Color("2d2131")
const GOLD := Color("f6be68")
const VELVET := Color("802f2c")

func _ready():
	custom_minimum_size = Vector2(550,150)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(picks.size()==3)

func _process(delta):
	clock += delta
	queue_redraw()

func cut(path: Array, dye := INK):
	draw_colored_polygon(PackedVector2Array(path),dye)

func oval(x: float,y: float,w: float,h: float,angle := 0.):
	draw_set_transform(Vector2(x,y),angle,Vector2(w,h))
	draw_circle(Vector2.ZERO,1.,INK)
	draw_set_transform(Vector2.ZERO)

func _draw():
	var w := size.x
	var mid := w*.5
	draw_rect(Rect2(0,0,w,150),Color("431e28"))
	draw_rect(Rect2(10,8,w-20,134),GOLD)
	for i in 14:
		draw_rect(Rect2(10,10+i*9,w-20,9),Color("ad4738").lerp(Color("ffda89"),float(i)/13.))
	draw_circle(Vector2(mid+62,61),31,Color("fff1b9"))
	for i in 29:
		draw_circle(Vector2(50+(i*71)%int(w-100),16+(i*37)%49),.9,Color("ffe9ac"))
	if picks.size():
		for side in [-1,1]:
			draw_set_transform(Vector2(mid,0),0.,Vector2(side,1))
			if picks[0]:
				cut([Vector2(35,123),Vector2(83,101),Vector2(101,97),Vector2(110,68),Vector2(151,66),Vector2(158,40),Vector2(216,37),Vector2(223,72),Vector2(mid-10,70),Vector2(mid-10,136),Vector2(35,136)],Color("803836"))
				cut([Vector2(84,136),Vector2(137,98),Vector2(174,94),Vector2(187,67),Vector2(mid-10,67),Vector2(mid-10,136)])
			else:
				for i in 3:
					var x := 119.+i*48
					draw_line(Vector2(x,129),Vector2(x+6,78-i*8),INK,8)
					for j in 5:
						var c := Vector2(x+6+cos(j*1.26)*19,77-i*8+sin(j*1.26)*12)
						draw_circle(c,19,INK)
						draw_circle(c+Vector2(4,7),3,VELVET)
			draw_set_transform(Vector2.ZERO)
	if picks.size()==3:
		for i in 36:
			var rain: bool = picks[2]==0
			var t := fposmod(float(i)*.618+clock*(.82 if rain else .28),1.)
			var p := Vector2(62+(i*113)%int(w-122)-18*t,22+88*t) if rain else Vector2(60+t*(w-140),31+i*29%76+sin(t*12+i)*4)
			draw_line(p,p+(Vector2(-2,7) if rain else Vector2(15,-2)),Color(1,.92,.71,.55),1.3,true)
	if picks.size()>1:
		var x := mid-15+sin(clock*1.5)*25
		var y := 88.+sin(clock*3)*8
		if picks[1]:
			y = 111.-absf(sin(clock*3))*20
			oval(x,y,22,12)
			oval(x+16,y-12,11,10)
			for j in 2:
				oval(x+11-j*7,y-30,4,17,-.28-j*.4)
				oval(x-6+j*20,y+10,10,3)
			draw_circle(Vector2(x-21,y-4),6,INK)
		else:
			for side in [-1,1]:
				oval(x+side*23,y-7,25,8,side*.55*sin(clock*6))
				draw_circle(Vector2(x+side*7,y-13),10,INK)
			oval(x,y,14,19)
			for side in [-1,1]: draw_circle(Vector2(x+side*7,y-13),3,GOLD)
		draw_rect(Rect2(x+13,y-3,16,10),GOLD)
		draw_polyline(PackedVector2Array([Vector2(x+13,y-3),Vector2(x+21,y+3),Vector2(x+29,y-3)]),INK,1.)
	draw_rect(Rect2(10,126,w-20,14),INK)
	for side in [-1,1]:
		draw_set_transform(Vector2(0 if side==1 else w,0),0.,Vector2(side,1))
		for i in 3:
			var d := 75-i*17
			cut([Vector2(9,9),Vector2(d,9),Vector2(d-8,44),Vector2(28-i*6,95),Vector2(d-22,139),Vector2(9,139)],VELVET.darkened(i*.18))
		draw_rect(Rect2(9,93,21,5),GOLD)
		draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(8,7,w-16,136),GOLD,false,2.)
