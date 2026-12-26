extends RefCounted

const ID := 41 # After the 26 feeder assignments.

const STORIES := [
	["There’s a dent where we dropped the first rail.", "I put my heel in it when we go round a bend."],
	["Smell the peaches? We scrubbed this floor twice.", "I hid a jar under the seat. Try one."],
	["Our scenery used to ride here. Mind the blue paint.", "Too late. I’ve got half the sky on my coat."]
]

static func available(c) -> bool:
	return c.plans.loan_from>=0 and c.plans.partner>=0 and c.built.has(c.plans.loan_from)

static func capacity(c) -> int:
	return 2 if c.built.count(c.plans.loan_from)>=3 else 1

static func rule(c) -> String:
	var count := "two groups" if capacity(c)==2 else "one group"
	return "Return bay    •    On trains calling at "+c.NAMES[c.plans.partner]+", "+count+" from "+c.NAMES[c.plans.loan_from]+" (★) can ride outside the usual seat limit. Each train must still serve their stops."

# Book the reserved places first. A later supplier crew may also use an
# ordinary ticket, but never ahead of another party in the queue.
static func board(c,o,pos: Array,line: int,reserved := []) -> Array:
	var mask: int = c.MASK[line]
	var free := capacity(c)
	var room := [1,1,1]
	if line in o.doubles: room[line] = 2
	var seats := []
	for row in 3:
		if pos[row]==6: continue
		var town: int = o.stops[6*row+pos[row]]
		if not mask&(1<<town): continue
		if free and c.built[3*row+pos[row]/2]==c.plans.loan_from:
			free -= 1
			reserved.append(row)
		elif room[town]:
			room[town] -= 1
		else: continue
		seats.append(row)
	return seats
