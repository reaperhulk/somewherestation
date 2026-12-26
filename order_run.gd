extends Control

var town: int
var other: int
var rank: int
var marks := []
var hit := 0
var missed := false
var position_at := 0.
var end := 0.
var radius := 0.
var speed := 0.
var title := ""

func begin(cab,origin: int,recipient: int):
	var c = cab.game.service.council
	town = recipient if cab.guest_loader else origin
	other = recipient
	rank = c.orders.sent[origin].size()
	title = c.orders.shipment(origin,rank)+"  →  "+c.NAMES[other]
	custom_minimum_size.y = 61
	mouse_filter = MOUSE_FILTER_IGNORE
	end = cab.target
	var start: float = cab.metres
	var span := end-start-12.
	if town==1:
		marks = [start+span*(.51+.065*(rank%4))]
		radius = 1.35
	else:
		var count := 2+rank/2
		for i in count:
			marks.append(start+span*(.26+.63*i/(count-1)+.035*(rank%2)))
		radius = minf(3.6,span*.075)
	sample(cab)

func complete() -> bool:
	return hit==marks.size()

func required(i: int) -> int:
	return (i+1+rank%2)%2

func whistle():
	if town==2 and not missed and not complete() and absf(position_at-marks[hit])<=radius:
		hit += 1
		queue_redraw()

func sample(cab):
	speed = cab.speed
	position_at = cab.metres
	if town==1: position_at += speed*speed/(2.*cab.resistance)
	if missed or complete(): return
	var gap: float = marks[hit]-position_at
	if town==0 and gap<=0.:
		if cab.lever==required(hit): hit += 1
		else: missed = true
	elif town==1 and absf(gap)<=radius and speed==0. and cab.lever==2:
		hit += 1
		cab.game.engine_bell.pull(true)
	elif gap< -radius: missed = true
	queue_redraw()

func pace(delta: float) -> float:
	if complete() or missed: return delta
	var gap: float = absf(marks[hit]-position_at)
	return minf(.1,delta)*lerpf(.33,1.,smoothstep(radius,radius+4.,gap))

func prompt() -> String:
	if town==0 and speed==0.: return "↑ Power to roll forward"
	if missed: return "Missed mark    •    Keep the fare and retry later"
	if complete(): return "Loaded    •    "+("↑ Power to leave the pickup" if town==1 and speed==0. else "Brake on gold for delivery")
	match town:
		0:
			if required(hit)==0: return "↑ Power through the next post"
			if marks[hit]-position_at>2.25 or speed*speed/.32<=marks[hit]-position_at: return "↑ Build speed    •    Coast near the post"
			return "→ Coast now    •    Hold to the post"
		1: return "Hold Space until stopped" if absf(position_at-marks[hit])<=radius else "Brake when the diamond reaches blue"
		_: return "X   Whistle now" if absf(position_at-marks[hit])<=radius else "X   Whistle in each blue band"

func _draw():
	var font := get_theme_default_font()
	var width := size.x-24.
	draw_string(font,Vector2(12,17),title,HORIZONTAL_ALIGNMENT_LEFT,width*.39,16,Color("ffca79"))
	draw_string(font,Vector2(width*.4,17),prompt(),HORIZONTAL_ALIGNMENT_CENTER,width*.5,16,Color("fff1d0"))
	draw_string(font,Vector2(12,17),"%d / %d"%[hit,marks.size()],HORIZONTAL_ALIGNMENT_RIGHT,width,16,Color("ffca79"))
	draw_rect(Rect2(12,41,width,3),Color("718781"))
	for i in marks.size():
		var x: float = 12+marks[i]*width/end
		var half: float = 3. if town==0 else radius*width/end
		var shade := Color("86c789") if i<hit else (Color("d87755") if missed else Color("64b9d9"))
		draw_rect(Rect2(x-half,31,2*half,23),shade)
		if town==0: draw_string(font,Vector2(x+8,37),"Coast" if required(i) else "Power",HORIZONTAL_ALIGNMENT_LEFT,68,14,shade)
	var p := Vector2(12+width*clampf(position_at/end,0.,1.),43)
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*10,p+Vector2.RIGHT*8,p+Vector2.DOWN*10,p+Vector2.LEFT*8]),Color("ffcc67"))
