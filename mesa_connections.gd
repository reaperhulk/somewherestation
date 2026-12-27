extends "res://mixed_shift.gd"

const TALES := [
	"The smith’s daughters brought their father a clean shirt for the photograph. He kept his apron on.",
	"The kitchen sent a pie down in the luggage car. By the time the pickers arrived it was cool enough to cut.",
	"The players came down the mountain in costume. In the station mirror a queen helped a cowboy fix his tie."
]
const HEADINGS := ["The forge portrait","Pie for the pickers","Curtain call"]
var stops := []
var returning := false
var bay := -1

func _init():
	screen = "mesa_connections"
	exit_page = "mesa_line"
	exit_label = "High Mesa"

func unlocked(c,n: int) -> bool:
	return c.finished() and (n<=3-c.cable.best.slice(0,3).count(0) or c.cable.mail_open())

func ready(c) -> bool:
	return unlocked(c,number)

func sponsor() -> int:
	return stops[((number-1)%3)%stops.size()]

func title() -> String:
	return "Mesa connections    /    "+("The return party" if stops.size()==2 and number%3==0 else HEADINGS[sponsor()])

func letter() -> String:
	var story: String = TALES[sponsor()]
	if stops.size()==2 and number%3==0: story = "The first platform filled twice tonight. They came back with cake for the crew that had taken them up."
	return story+("    +$1 on future passenger tickets to "+["Red Bluff","Cottonwood","Silver Bend"][sponsor()]+"." if number<=3 else "")

func fee(town: int) -> int:
	if not stops: return 0
	var total := 0
	for i in mini(3,number-1+int(history.size()==8)):
		if stops[i%stops.size()]==town: total += 1
	return total

func prepare(c):
	if rules==[number,c.built]: return
	rules = [number,c.built.duplicate()]
	cache.clear()
	stops = preload("res://mesa_line.gd").itinerary(c.built)
	bay = -1
	for town in stops:
		if c.built.count(town)>=4: bay = town
	# The two passenger queues draw only from towns with cable stops.
	# Freight still serves the full valley, including unconnected towns.
	var seed_value := number
	lanes = []
	for i in 4:
		var lane := []
		for j in 3:
			seed_value = (seed_value*48271)%2147483647
			lane.append(stops[(seed_value/127)%stops.size()] if i<2 else (seed_value/127)%3)
		lane.append([sponsor(),stops[number%stops.size()],c.built[0],c.built[1]][i])
		lanes.append(lane)
	# Offer four distinct first manifests, even on a two-stop line.
	if lanes[0][0]==lanes[1][0]:
		lanes[1][0] = stops[(stops.find(lanes[0][0])+1)%stops.size()]
	if lanes[2][0]==lanes[3][0]:
		lanes[3][0] = (lanes[2][0]+1)%3

func initial() -> Array:
	return [0,0,0,0,-1,0,-1]

func adjacent(a: int,b: int) -> bool:
	return a in stops and b in stops and absi(stops.find(a)-stops.find(b))==1

func linked(c,at: Array,k: int,after: Array) -> bool:
	return adjacent(at[6],pair(at,k)/3)

func step(c,at: Array,k: int) -> Array:
	if k not in range(4): return []
	var key := pair(at,k)
	if key<0: return []
	var after := at.duplicate()
	after[k/2] += 1
	after[2+k%2] += 1
	after[4] = line(c,key)
	after[6] = key%3
	after[5] += (3 if key/3==key%3 else 1)+int(key%3==bay)
	if adjacent(at[6],key/3): after[5] += 3
	return after

func explain(ui,c):
	var towns := []
	for town in stops: towns.append(c.NAMES[town])
	var text := "  ↔  ".join(towns)
	if bay>=0: text += "    /    "+c.NAMES[bay]+" freight +$1"
	ui.label(ui.sheet,text,17,ui.GREEN,true)
	var reward := "Finish for +$1 on future "+str(c.NAMES[sponsor()])+" passenger fares." if number<=3 else "Match the target for gold."
	ui.copy("Same town +$3, otherwise +$1. Passengers one cable stop from the last delivery earn +$3. "+reward).custom_minimum_size.x = 785

func connection(c,at: Array) -> String:
	var towns := []
	for town in stops:
		if adjacent(at[6],town): towns.append(c.NAMES[town])
	return "Delivered to "+c.NAMES[at[6]]+"    /    "+("No cable stop" if not towns else "+$3 passengers    •    "+" or ".join(towns))

func restore(c,data,day: int):
	super.restore(c,data,day)
	if ready(c): prepare(c)

func settle(s,train: String,notes: Array) -> int:
	var result := super.settle(s,train,notes)
	returning = result>0
	return result

func keypress(ui,code: int):
	returning = false
	super.keypress(ui,code)
