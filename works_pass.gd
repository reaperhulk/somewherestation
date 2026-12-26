extends RefCounted

# Assignment ids 0–2 are ruby towns and 3–5 are through lines.
const ID := 6
const TALK := [
	[
		["I still have the first spike we bent.", "Bring it Monday. We’ll make a hook for the station bell."],
		["Your wagon wheel is good for another season.", "Then we owe you the first peaches off the tree."],
		["I had enough brass left over for a triangle.", "Come to rehearsal. You can play it yourself."]
	],[
		["Do you remember that pruning knife you made?", "My initials are on the blade, just under the hinge."],
		["We planted this row the week the rails came.", "Look how the branches meet over the track now."],
		["We packed you a basket for the interval.", "Then save us a seat under the apple trees."]
	],[
		["How did you get the curtain to rise so quietly?", "A drop of oil on the pulley before every show."],
		["Do you have room for a fiddle in that fruit wagon?", "Climb aboard. The mules like a waltz."],
		["I thought you’d forgotten your line.", "I was waiting for the whistle. It always gets a laugh."]
	]
]

static func title(c) -> String:
	return "Guild pass" if c.built[0]==c.built[1] else "Co-op pass"

static func rule(c) -> String:
	var a: String = c.NAMES[c.built[0]]
	var b: String = c.NAMES[c.built[1]]
	return title(c)+"    •    "+("Two "+a+" groups" if a==b else a+" and "+b+" groups")+" can share a seat. A third group can join them if the train calls at every requested stop."

# Return indices into the passenger list, in founding order. Both groups
# must be on this service, even when the pass fills only a single seat.
static func pair(c,pos: Array,seats: Array) -> Array:
	var a := -1
	var b := -1
	for i in seats.size():
		var row: int = seats[i]
		var town: int = c.built[3*row+pos[row]/2]
		if a<0 and town==c.built[0]: a = i
		elif b<0 and town==c.built[1]: b = i
	if a>=0 and b>=0: return [a,b]
	return []

static func riders(c,o,pos: Array,mask: int) -> Array:
	var seats := []
	for row in 3:
		if pos[row]<6 and mask&(1<<int(o.stops[6*row+pos[row]])):
			seats.append(row)
	if seats.size()>1 and pair(c,pos,seats): return seats
	return []
