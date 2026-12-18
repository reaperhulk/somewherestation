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
var stage := [0,0,0]
var rides := 0
var pledge := -1

func available(site: int) -> bool:
	return site in range(3) and stage[site] in [1,2,3]

func job(site: int) -> Array:
	if stage[site]==3:
		return [0,(site+rides)%3,OUTINGS[site]]
	return JOBS[site][stage[site]-1]

func matches(kind: int, town: int) -> bool:
	if not available(pledge):
		return false
	var offer := job(pledge)
	return kind==offer[0] and town==offer[1]

func deliver() -> String:
	var site := pledge
	pledge = -1
	if stage[site]==3:
		rides += 1
		return "%s    •    %d free excursion%s so far."%[OUTINGS[site],rides,"" if rides==1 else "s"]
	stage[site] += 1
	if stage[site]==3:
		return OPENING[site]
	return "%s foundations laid. See Town for the next request."%NAMES[site]

func restore(data: Variant, manifest: Array):
	if not data is Array or data.size()!=3 or not data[0] is Array or data[0].size()!=3:
		return
	for value in data[0]:
		if not value is int or value not in range(4):
			return
	if not data[1] is int or data[1]<0 or not data[2] is int:
		return
	stage = data[0]
	rides = data[1]
	if available(data[2]):
		var offer := job(data[2])
		if manifest[offer[0]]==offer[1]:
			pledge = data[2]
