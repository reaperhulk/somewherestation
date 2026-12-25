extends Control

var id := -1
var goals := []
var posts := []
var hit := 0
var missed := false
var speed := 0.
var at := 0.
var drag := 0.
const BAND := .6

func begin(cab,part: int):
	id = part
	drag = cab.DRAG
	goals = cab.game.service.council.iron.SPEEDS[id]
	custom_minimum_size.y = 61
	mouse_filter = MOUSE_FILTER_IGNORE
	var span: float = cab.target-cab.metres-8.
	for i in goals.size():
		posts.append(cab.metres+span*(i+1)/(goals.size()+.18))
	at = cab.metres

func active() -> bool:
	return not missed and hit<posts.size()

func pace(delta: float,now: float) -> float:
	if not active(): return delta
	return minf(delta,.1)*lerpf(.27,.84,smoothstep(0.,6.,posts[hit]-now))

func sample(cab,before: float,initial: float):
	if not active(): return
	at = cab.metres
	speed = cab.speed
	if at>=posts[hit]:
		var fraction: float = clampf((posts[hit]-before)/maxf(.0001,at-before),0.,1.)
		var crossing := sqrt(lerpf(initial*initial,speed*speed,fraction))
		if absf(crossing-goals[hit])<=BAND:
			hit += 1
			cab.game.engine_bell.pull()
		else: missed = true
	queue_redraw()

func prediction() -> float:
	return sqrt(maxf(0.,speed*speed-2.*drag*(posts[hit]-at)))

func _draw():
	if not active(): return
	var font := get_theme_default_font()
	var goal: float = goals[hit]
	var x := 14.
	var step := (size.x-28.)/6.4
	var gap: float = posts[hit]-at
	var projected := prediction()
	var cue := "→ Coast" if absf(projected-goal)<=BAND else ("↑ Power" if projected<goal else "Space   Brake")
	draw_string(font,Vector2(x,18),"Post %d of %d    •    %.1f yd ahead"%[hit+1,posts.size(),gap],HORIZONTAL_ALIGNMENT_LEFT,size.x*.33,17,Color("ffca79"))
	draw_string(font,Vector2(0,18),cue+"    /    Coasting %.1f    •    Aim %.1f"%[projected,goal],HORIZONTAL_ALIGNMENT_CENTER,size.x,17,Color("fff1d0"))
	if hit+1<goals.size(): draw_string(font,Vector2(x,18),"Next    %.1f yd/s"%goals[hit+1],HORIZONTAL_ALIGNMENT_RIGHT,size.x-28.,17,Color("ffca79"))
	draw_rect(Rect2(x,38,step*6.4,4),Color("718781"))
	draw_rect(Rect2(x+(goal-BAND)*step,30,step*2*BAND,20),Color("60bad5"))
	for i in 7: draw_rect(Rect2(x+step*i,36,2,9),Color("d1d4bc"))
	draw_rect(Rect2(x+step*projected-3,26,6,28),Color("ffca49"))
