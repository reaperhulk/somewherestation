extends RefCounted

# A funded site can use one donated booking per train. Other slots still pay.
const NAMES = ["Schoolhouse","Glasshouse","Observatory"]
const COST = [115,145,175]
const LETTER = [
	"Mrs. Reed has promised a desk to every child who comes in by rail.",
	"Inés wants a frost shelter for the orchard’s youngest trees.",
	"Marta has found a hill where the lamps never spoil the stars."
]
const OPENING = [
	"Mrs. Reed rings the school bell. Half her new class came on the train.",
	"The first orange blossom opens under glass in the cold of December.",
	"Marta finds Saturn. There’s a line at the telescope until midnight."
]
# Each entry specifies the booking kind, town and name.
const JOBS = [
	[[1,0,"Slate and chalk"],[0,1,"Mrs. Reed’s class"]],
	[[0,2,"Glaziers"],[1,1,"Orange seedlings"]],
	[[1,2,"Telescope lenses"],[0,0,"Marta’s star club"]]
]
const OUTINGS = ["School excursion","Orchard volunteers","Night sky visitors"]
# Each column follows one party to three towns. The shipment can
# travel on to another stop on the same loop.
const LOADS = [
	["Printer’s ink","Botany journals","Music paper"],
	["Grafting knives","Honeybee boxes","Peach baskets"],
	["Star charts","Red lanterns","Clock springs"]
]
const NOTES = [
	["Edith lets the class set the type. Somewhere comes out backward on the first proof.",
	"Mrs. Reed opens a journal in May and a pressed cottonwood leaf falls into her lap.",
	"The pupils write down the rhythm of the wheels. Mr. Bell makes a march of it."],
	["Inés grafts a cutting from the old stage stop. Its last pear tree will live on.",
	"By noon the bees have found every blossom. The pickers eat lunch a field away.",
	"Dr. Chen sends the empty baskets home with a thank-you note from every ward."],
	["Marta draws the stars above the bluff. Edith leaves a square of night on page one.",
	"Under red lantern light the children can read their charts without losing the Milky Way.",
	"The watchmaker sets the station clock by the stars. The noon train is early by a minute."]
]
const PREMIUM = 4
var stage := [0,0,0]
var rides := 0
var pledge := -1
var printed := [0,0,0] # One bit per group in each destination's edition.
var reserved_town := -1
var clippings := preload("res://clippings.gd").new()

func publishing() -> bool:
	return stage.count(3)==3

func published(site: int, town: int) -> bool:
	return bool(printed[town] & (1<<site))

func stories() -> int:
	var total := 0
	for town in 3:
		for site in 3:
			total += int(published(site,town))
	return total

func shipment(site: int, town: int) -> int:
	return (town+site)%3

func assignment() -> int:
	if pledge<0 or not publishing():
		return -1
	var town: int = job(pledge)[1]
	return -1 if published(pledge,town) else shipment(pledge,town)

func cancel():
	pledge = -1
	reserved_town = -1

func available(site: int) -> bool:
	return site in range(3) and stage[site] in [1,2,3]

func job(site: int) -> Array:
	if stage[site]==3:
		var town := (site+rides)%3
		if pledge==site and reserved_town>=0:
			town = reserved_town
		return [0,town,OUTINGS[site]]
	return JOBS[site][stage[site]-1]

func matches(kind: int, town: int) -> bool:
	if not available(pledge):
		return false
	var offer := job(pledge)
	return kind==offer[0] and town==offer[1]

func deliver(freight: int, towns: Array) -> String:
	var site := pledge
	var town: int = job(site)[1]
	var print_story := assignment()==freight
	cancel()
	if stage[site]==3:
		rides += 1
		if print_story:
			printed[town] |= 1<<site
			if printed[town]==7:
				return "%s edition printed! Freight there now pays $%d more."%[towns[town],PREMIUM]
			return "Gazette story %d / 9    •    Read it in Town."%stories()
		return "%s    •    %d free excursion%s so far."%[OUTINGS[site],rides,"" if rides==1 else "s"]
	stage[site] += 1
	if stage[site]==3:
		return OPENING[site]
	return "%s foundations laid. See Town for the next request."%NAMES[site]

func restore(data: Variant, manifest: Array, editions: Variant):
	if not data is Array or data.size()!=3 or not data[0] is Array or data[0].size()!=3:
		return
	for value in data[0]:
		if not value is int or value not in range(4):
			return
	if not data[1] is int or data[1]<0 or not data[2] is int:
		return
	stage = data[0]
	rides = data[1]
	if publishing() and editions is Array and editions.size()==3:
		if editions.all(func(value): return value is int and value in range(8)):
			printed = editions
			if stories()>rides:
				printed = [0,0,0]
	if available(data[2]):
		if publishing() and manifest[0]>=0:
			reserved_town = manifest[0]
			pledge = data[2]
			return
		var offer := job(data[2])
		if manifest[offer[0]]==offer[1]:
			pledge = data[2]
