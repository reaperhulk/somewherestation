extends RefCounted

# Each crew has three states (idle, next town, previous town). Keep the
# booked links inside the assignment so rerouting never rewrites a record.
const BASE := 14
const TALK := [
	["I'll wait by the water tank and point out the right trains.","Our driver brought down peaches. He's taking us back to pick more.","I can hear the mine whistle from the last turn above the bluff."],
	["The empty brick wagons sing all the way back to Red Bluff.","We put a bench in the shade for the folks changing trains.","My brother sent his fiddle down with the ore. I'm taking it back."],
	["We traded our last sack of flour for a ride down to the bluff.","The fruit train waits while we wrap the pies for the ride home.","We chalk the names of both towns on the platform here."]
]

static func route(c) -> int:
	return encode(c.feeders)

static func encode(destinations: Array) -> int:
	var code := 0
	for i in 3:
		if destinations[i]>=0: code += [1,3,9][i]*posmod(destinations[i]-i,3)
	return BASE+code if code else -1

static func links(id: int) -> Array:
	var stops := [-1,-1,-1]
	if id>BASE and id<BASE+27:
		var code := id-BASE
		for i in 3:
			if code%3: stops[i] = (i+code)%3
			code /= 3
	return stops

static func valid(s,id: int) -> bool:
	if not s or id<=BASE or id>=BASE+27: return false
	var stops := links(id)
	return s.CabSchool.Feeder.valid_links(s,stops)==stops

static func rule(c,id: int) -> String:
	var stops := links(id)
	var runs := []
	for i in 3:
		if stops[i]>=0:
			runs.append(c.NAMES[stops[i]]+" → "+c.NAMES[i]+(" ×2" if c.built.count(i)>=4 else ""))
	return "Feeder returns    •    "+"    /    ".join(runs)+"\nSend a local with a group staying there. Each returning crew takes one more group home, or two with four works."

static func forecast(c,source: int,stop: int) -> Array:
	var destinations: Array = c.feeders.duplicate()
	destinations[source] = stop
	var sample = c.outings.get_script().new()
	sample.sponsor = c.outings.sponsor
	var counts := []
	for town in 3:
		sample.prepare(c,town,encode(destinations))
		counts.append(sample.target)
	return counts
