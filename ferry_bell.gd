extends RefCounted

# The first coach picks the settlement casting the bell. The other
# settlement makes its yoke. Only signed wires enter the daybook.
var foundry := 0
var dates := []
var market := preload("res://market_day.gd").new()
var signing := false
var crossing := preload("res://last_ferry.gd").new()
const TITLES := ["The casting","A wooden yoke","The rope","Across the water"]
const REPLIES := ["The mould held. We have a bell!","The yoke fits the beam.","The rope reaches the water.","Both banks can hear us."]
const TUNES := [[0,4,7,12,9,7,4,0],[7,3,0,7,10,7,5,0]]

func clue(s) -> String:
	if not foundry: return "Brass to Red Bluff. Choose another town to cast our ferry bell. Send the founders there. Show the red diamond."
	var a: String = s.TOWNS[foundry]

	match dates.size():
		1: return "Green bar. Send the carpenters to %s and timber to the third town, skipping Red Bluff."%a
		2: return "Return the founders to Red Bluff. Send rope to the town that got the timber. Show the diamond."
		3: return "Green bar. Reverse the coach and freight towns from the wooden yoke trip."
	return "“I rang once in the mist. Your %s bell answered me from the far bank.”  — The ferryman"%a

func matches(pair: Array, west: bool) -> bool:
	if dates.size()==4 or west!=(dates.size()%2==0): return false
	if not foundry: return pair in [[1,0],[2,0]]
	var other := 3-foundry
	return pair==[[foundry,0],[foundry,other],[0,other],[other,foundry]][dates.size()]

func deliver(s, train: String, notes: Array):
	if not signing: return
	signing = false
	if s.level<3 or train not in ["local","west"] or not matches(s.manifest,train=="west"): return
	if not foundry: foundry = s.manifest[0]
	notes.append("The Ferry Bell    •    "+REPLIES[dates.size()])
	dates.append(s.day)

func restore(s, data):
	if s.level<3 or not data is Array or data.size() not in range(2,6): return
	if not data[0] is int or data[0] not in [1,2]: return
	var last := 0
	for day in data.slice(1):
		if not day is int or day<=last or day>=s.day: return
		last = day
	foundry = data[0]
	dates = data.slice(1)
