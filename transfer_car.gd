extends "res://flatcar.gd"

const SINGLE := ["iron","food","hand"]
const UNITS := ["iron","food","hands"]
const MASS := [.033,.021,.014]
var origin := -1
var places := []
var arms := []
var waving := false

func title() -> String:
	return "%d "%count+(SINGLE[origin] if count==1 else UNITS[origin])

func weight() -> float:
	return 1.06+MASS[origin]*count

func build(town: int,amount: int):
	origin = town
	count = amount
	deck(LIVERY[town])
	# The brake wheel and column sit outside the load fences.
	part(Vector3(1.34,1.17,0),Vector3(.064,.66,.064),IRON,Vector3.ZERO,1)
	for i in 12:
		var angle := TAU*i/12.
		part(Vector3(1.34,1.492,0)+Vector3.RIGHT.rotated(Vector3.UP,angle)*.146,Vector3(.022,.029,.08),BRASS,Vector3(0,angle,0))
		if i%4==0:
			part(Vector3(1.34,1.492,0)+Vector3.RIGHT.rotated(Vector3.UP,angle)*.075,Vector3(.15,.018,.021),IRON,Vector3(0,angle,0))
	for i in amount:
		var p := Vector3(-.214+(i-(amount-1)*.5)*.418,.87,0)
		places.append(p)
		match town:
			0: billet(p)
			1: harvest(p,i)
			2: hands(p,i)
	running_parts()
	finish(true)
	for child in get_children():
		if child.multimesh==batches.get(2):
			child.visibility_range_end = 24.
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func billet(p: Vector3):
	# Paired iron sections strapped to oak sleepers.
	for z in [-.264,.264]:
		part(p+Vector3(0,.046,z),Vector3(.384,.092,.098),WOOD)
	for i in 2:
		var axis := p+Vector3((i-.5)*.184,.092,0)
		for j in 2:
			var start := axis+Vector3.UP*.168*j
			part(start+Vector3.UP*.015,Vector3(.172,.03,.776),"373e48",Vector3.ZERO,0,2)
			part(start+Vector3.UP*.086,Vector3(.041,.116,.776),"535867",Vector3.ZERO,0,2)
			part(start+Vector3.UP*.15,Vector3(.107,.036,.776),"898583",Vector3.ZERO,0,2)
	for z in [-.23,.23]:
		part(p+Vector3(0,.434,z),Vector3(.386,.014,.045),"ad6c32",Vector3.ZERO,0,2)
		for side in [-1,1]:
			part(p+Vector3(.191*side,.255,z),Vector3(.015,.359,.045),"ad6c32",Vector3.ZERO,0,2)

func harvest(p: Vector3,i: int):
	part(p+Vector3.UP*.159,Vector3(.36,.318,.738),"754323")
	for side in [-1,1]:
		for row in 4:
			part(p+Vector3(side*.179,.054+.101*row,0),Vector3(.027,.086,.754),"c88a4d",Vector3.ZERO,0,DECKING,2)
			part(p+Vector3(0,.054+.101*row,side*.388),Vector3(.387,.086,.025),"b1743f")
		for end in [-1,1]:
			part(p+Vector3(side*.144,.206,end*.343),Vector3(.045,.412,.052),WOOD)
	for j in 10:
		var at := p+Vector3((j%2-.5)*.151,.379+.015*sin(4*i+j),(j/2-2)*.138)
		part(at,Vector3(.136,.137,.134),["ac271a","d64613","ebb341","98963d"][(j+i)%4],Vector3.ZERO,2)
		if (j+i)%3==0:
			part(at+Vector3(.027,.068,0),Vector3(.084,.019,.044),"567533",Vector3(0,.7*j,.38),2)

func hands(p: Vector3,i: int):
	var coat: String = ["284b71","a83d28","36735b","564049","aa762e","284754"][i]
	var hat: String = ["d7ac67","653823","ddbe8c"][i%3]
	var skin: String = ["b87550","81462f","dc9768"][i%3]
	var size := .80+.043*(i%3)
	var seat := p+Vector3(0,0,-.10)
	var marks := []
	figure(seat,coat,hat,skin,size,false,"38221d",marks)
	var shoulder := seat+Vector3(-.145,.673,-.014)*size
	arms.append([shoulder,marks[0]])
	for side in [-1,1]:
		part(seat+Vector3(side*.046,.652,.111)*size,Vector3(.087,.065,.023)*size,"f2d49d",Vector3(0,0,side*.47),0)
	for j in 3:
		part(seat+Vector3(0,.427+.071*j,.115)*size,Vector3(.023,.023,.014),BRASS,Vector3.ZERO,2)

# Stagger the painted arms by distance from the platform. Returning the
# arms to rest once avoids updating the batches for the rest of the trip.
func greet(metres: float,eye: Vector3):
	var active := metres>0. and metres<14. and eye.distance_squared_to(position)<225.
	if not active and not waving: return
	waving = active
	for i in arms.size():
		var pivot: Vector3 = arms[i][0]
		var parts: Array = arms[i][1]
		var t := metres-i*.54
		var amount := smoothstep(0.,2.8,t)*(1.-smoothstep(8.,11.,t)) if active else 0.
		var tilt := Basis(Vector3.RIGHT,(-2.08+.31*cos(t*1.7))*amount)
		var move := Transform3D(tilt,pivot-tilt*pivot)
		batches[1].set_instance_transform(parts[0],move*parts[1])
		batches[2].set_instance_transform(parts[2],move*parts[3])
