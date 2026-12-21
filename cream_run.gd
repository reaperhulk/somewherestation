extends Control

const STOCK := ["honey","cream","ice"]
const FLAVOR := ["Wild honey","Sweet cream","Lemon ice"]
const NOTES := [
	"Marta held up the last spoonful. A bee found us before the train did.",
	"Tomás took one taste and sent a bowl back to the ranch with the empty churn.",
	"Dr. Chen tucked a curl of lemon peel into the ice. Even the porter asked for seconds."
]
const REWARD := 18
const SAMPLES := 80
const NEED := 44
const MARGIN := .94
var town := -1
var start := 0.
var length := 0.
var profile := PackedFloat32Array()
var speeds := PackedFloat32Array()
var hits := 0
var fraction := 0.
var velocity := 0.

static func available(s, place: int) -> bool:
	return place>=0 and s.stamps[place]==3 and not (s.churn[0] & (1<<place))

static func restore(s, data):
	if not s.integers(data,3,0) or data[0]>6 or data[1]>s.day or data[2]>2: return
	if data[1]*3+int(data[0]&1)+int((data[0]>>1)&1)+int(data[0]>>2)>2*(s.day-1): return
	for i in 3:
		if (data[1] or data[0] & (1<<i)) and s.stamps[i]!=3: return
	s.churn = data.duplicate()

func begin(place: int, curve: Curve3D, parked: float, departure: float, target: float):
	town = place
	start = departure+6.5
	length = target-11.5-start
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 55.
	# Sample the actual rail alignment once. Tight curves have a lower
	# speed band, and straights reward getting the ice home quickly.
	for i in SAMPLES:
		var at := parked+start+length*(i+.5)/SAMPLES
		var p := curve.sample_baked(at)
		var turn := (p-curve.sample_baked(at-2.)).angle_to(curve.sample_baked(at+2.))
		profile.append(5.2-1.95*smoothstep(.055,.31,turn))

func sample_speed(before: float, after: float, initial: float, final: float):
	if after<=before: return
	velocity = final
	fraction = clampf((after-start)/length,0.,1.)
	# Equal distances count equally. Neither waiting nor a slow renderer
	# changes the score. Interpolate v² over distance at constant force.
	while speeds.size()<SAMPLES and speeds.size()+.5<=fraction*SAMPLES:
		var i := speeds.size()
		var position_at := start+length*(i+.5)/SAMPLES
		var alpha := clampf((position_at-before)/(after-before),0.,1.)
		var v := sqrt(lerpf(initial*initial,final*final,alpha))
		speeds.append(v)
		if absf(v-profile[i])<=MARGIN: hits += 1
	queue_redraw()

func deliver(s) -> String:
	if hits<NEED or not available(s,town): return ""
	var row: Dictionary = s.register.entries[0]
	s.churn[0] |= 1<<town
	var message: String = "Ice cream cart    •    "+STOCK[town].capitalize()+" delivered"
	if s.churn[0]==7:
		s.churn = [0,s.churn[1]+1,town]
		s.funds += REWARD
		row.charges["Ice cream cart"] = REWARD
		message = FLAVOR[town]+"    •    Cart opens for batch %d    +$%d"%[s.churn[1],REWARD]
	row.notes.append(message)
	if s.churn[0]==0: row.notes.append(NOTES[town])
	return message

func _draw():
	var left := 9.
	var step := (size.x-18.)/SAMPLES
	var previous := Vector2.ZERO
	for i in SAMPLES:
		var x := left+step*i
		var y := 51.-profile[i]*7.
		draw_rect(Rect2(x,y-7.*MARGIN,step+.4,14.*MARGIN),Color("348b67"))
		if i<speeds.size():
			var p := Vector2(x+step*.5,51.-speeds[i]*7.)
			if i>0: draw_line(previous,p,Color("fff1c5") if absf(speeds[i]-profile[i])<=MARGIN else Color("ed9669"),3.,true)
			previous = p
	var here := Vector2(left+step*SAMPLES*fraction,51.-7.*velocity)
	draw_line(Vector2(here.x,1),Vector2(here.x,54),Color("ffffff70"),1.)
	draw_circle(here,6.,Color("141816"),true,-1,true)
	draw_circle(here,4.5,Color("ffcf66"),true,-1,true)
