extends RefCounted

# Turn the whole cart along the circular arc between its bay and the
# runners. Each swivel follows its own concentric arc. Cache the four
# tangents and lengths so a booking change can seek to any instant.
var chord: Vector3
var yaw: float
var half_sine: float
var centers: Array[Vector3] = []
var directions: Array[float] = []
var turns: Array[float] = []
var finish: float
const SWIVEL := 0.04

func _init(delta: Vector3, angle: float, last: bool, gauge: float, axle: float, radius: float):
	chord = delta
	yaw = angle
	half_sine = sin(yaw*0.5)
	finish = 0.38 if last else 0.29
	var tangent := chord
	if absf(half_sine)>0.00001:
		tangent = chord.rotated(Vector3.UP,-yaw*0.5)*(yaw*0.5/half_sine)
	for side in [-1,1]:
		for end in [-1,1]:
			var center := Vector3(side*gauge,0,end*axle)
			var travel := tangent+Vector3.UP.cross(center)*yaw
			centers.append(center)
			directions.append(atan2(travel.x,travel.z))
			turns.append(travel.length()/radius)

func progress(t: float) -> float:
	return eased(SWIVEL,finish,t)

# Ease the ends, then hold a steady speed on the brass runners.
static func eased(start: float, stop: float, t: float) -> float:
	var u := clampf((t-start)/(stop-start),0.,1.)
	var edge := minf(u,1.-u)
	const EASE := 0.12
	var p := (edge*edge/(2*EASE) if edge<EASE else edge-EASE/2)/(1.-EASE)
	return p if u<0.5 else 1.-p

func offset(p: float) -> Vector3:
	if p==1. or absf(half_sine)<0.00001: return chord*p
	return chord.rotated(Vector3.UP,(p-1.)*yaw*0.5)*(sin(p*yaw*0.5)/half_sine)

func caster(slot: int, t: float, p: float) -> Basis:
	var steer := smoothstep(0.,SWIVEL,t)*(1.-smoothstep(finish,finish+SWIVEL,t))
	return Basis(Vector3.UP,steer*directions[slot])*Basis(Vector3.RIGHT,p*turns[slot])
