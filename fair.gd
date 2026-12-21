extends RefCounted

const VENUES = ["Gazette stand","Cider stall","Bandstand"]
const SUPPLIES = [
	["Hand press","Type cases"],
	["Cider mill","Apple barrels"],
	["Stage boards","Brass instruments"]
]
const GUESTS = [
	["Edith and the printers","The paper carriers"],
	["Inés and the pickers","The pie judges"],
	["Mr. Bell’s quartet","The school choir"]
]
const NEWS = [
	["Edith sets the first page of the fair edition.","Every porch has a copy of the fair program."],
	["Inés presses the first apples from the school orchard.","A green chile apple pie takes the blue ribbon."],
	["Mr. Bell tunes a battered cornet on the stage.","The choir knows every verse of the railway song."]
]
const PERKS = ["Timetables add $6 to every passenger fare.","The cider trade adds $6 to every shipment.","The band pays a crew to refill every tender."]
const PRICE = 70
var flags := preload("res://fair_flags.gd").new()
var loads := [0,0,0]
var built := [false,false,false]
var guests := [0,0,0]
var opened := false
var recipes := 0
const CIDER = [
	["Chile cider","The Ortega family","Dried red chiles","The Ortegas toast one chile over the stove. Inés fishes it out just as the cider starts to sing."],
	["Honey cider","Orchard keepers","Wildflower honey","The last spoonful of honey goes to the youngest picker. He stirs it in with a cinnamon stick."],
	["Pear cider","The Diaz brothers","Winter pears","The brothers bring pears wrapped in the Gazette. Inés saves the page with their names on it."]
]

func wants_recipe(town: int) -> bool:
	return opened and town in range(3) and not (recipes & (1<<town))

func ready() -> bool:
	return guests.min()==2

func can_build(i: int, cash: int) -> bool:
	return i in range(3) and not built[i] and loads[i]==2 and cash>=PRICE

func booking(kind: int, i: int) -> String:
	if kind==1 and loads[i]<2:
		return SUPPLIES[i][loads[i]]
	if kind==0 and built[i] and guests[i]<2:
		return GUESTS[i][guests[i]]
	return ""

# The freight-only stop gives the team time to empty a second wagon.
# The booked load is already on the ledger. Award only its missing mate.
func direct_load(s, town: int) -> String:
	if town not in range(3) or not s.celebrated or opened or loads[town]!=1: return ""
	var row: Dictionary = s.register.entries[0]
	if row.pair[1]!=town or row.train!=["west","east","bend"][town]: return ""
	loads[town] = 2
	var result: String = VENUES[town]+"    •    Both loads delivered"
	row.notes.append("Direct freight    /    "+SUPPLIES[town][1]+"    •    "+result)
	s.last_report = result
	return result

func deliver(people: int, freight: int) -> String:
	if people==freight and wants_recipe(people):
		recipes |= 1<<people
		return "The copper urn is ready at the cider stall!" if recipes==7 else CIDER[people][0]+"    •    A new mug at the cider stall."
	var report := []
	if booking(1,freight)!="":
		loads[freight] += 1
		report.append("%s supplies %d/2"%[VENUES[freight],loads[freight]])
	if booking(0,people)!="":
		report.append(NEWS[people][guests[people]])
		guests[people] += 1
	return "    ".join(report)

func pack() -> Array:
	return [loads,built,guests,opened]

func unpack(data: Variant):
	if not data is Array or data.size()!=4 or not data[3] is bool:
		return
	for j in 3:
		if not data[j] is Array or data[j].size()!=3:
			return
	for i in 3:
		for j in [0,2]:
			if not data[j][i] is int or data[j][i] not in range(3):
				return
		if not data[1][i] is bool or (data[1][i] and data[0][i]!=2) or (data[2][i]>0 and not data[1][i]):
			return
	loads = data[0]
	built = data[1]
	guests = data[2]
	opened = data[3] and ready()
