extends RefCounted

# Each ordered pair is a handoff between two stallholders. The freight
# recipient takes the next coach. Never sell a ticket that strands a stall.
const RIDERS := ["Nell","Paco","Ada"]
const PETS := ["Hen","Dog","Goat"]
const GOODS := ["Mail","Roses","Pie"]
const TRAINS := ["west","east","bend"]
const STORIES := [
	["","Nell tucked a rose under the hen. By supper she’d laid an egg in the flowerpot.",
	"Nell sent a peach pie. Ada saved the tin to pan for gold in the creek."],
	["Paco’s dog took the letter straight to Nell. You can still see his teeth in the wax.","",
	"Paco paid for the pie with six buttons. Ada sewed them all on one cuff."],
	["Ada sent Nell a list of what the goat had eaten. The bottom half is missing.",
	"Ada tied the roses high on the mast. Paco could smell them from the bank.",""]
]
var slips := []
var signing := false

func cargo(pair: Array) -> Array:
	return [PETS[pair[0]],GOODS[pair[1]]]

func can_finish(town: int, used: Array) -> bool:
	if used.size()==6: return true
	for to in 3:
		if to==town or [town,to] in used: continue
		if can_finish(to,used+[[town,to]]): return true
	return false

func problem(pair: Array) -> String:
	if slips.size()==6: return "All six stalls supplied."
	if pair[0]==pair[1]: return "Choose two different towns."
	if slips and pair[0]!=slips.back()[2]: return "Send the coach to the last freight stop."
	var used := []
	for slip in slips: used.append(slip.slice(1))
	if pair in used: return "That pair has already traded."
	if not can_finish(pair[1],used+[pair]): return "That leaves a stall cut off. Try the other freight town."
	return ""

func deliver(s,train: String,notes: Array):
	if not signing: return
	signing = false
	var pair: Array = s.manifest
	if s.ferry.crossing.best.size()!=3 or train!=TRAINS[pair[0]] or problem(pair)!="": return
	slips.append([s.day]+pair)
	notes.append("Market Day    •    %d / 6    •    "%slips.size()+STORIES[pair[0]][pair[1]])

func restore(s,data):
	if s.ferry.crossing.best.size()!=3 or not data is Array or data.size()>6: return
	var trial = get_script().new()
	var day: int = s.ferry.dates.back()
	for slip in data:
		if not slip is Array or slip.size()!=3: return
		for n in slip:
			if not n is int: return
		if slip[0]<=day or slip[0]>=s.day or slip[1] not in range(3) or slip[2] not in range(3): return
		if trial.problem(slip.slice(1))!="": return
		day = slip[0]
		trial.slips.append(slip.duplicate())
	slips = trial.slips

func display(boat,day: int):
	if slips.size()!=6: return
	var slot: int = posmod(day-slips.back()[0]-1,6)
	var load := cargo(slips[slot].slice(1))
	if boat.selected!=load: boat.cargo(load)
