extends RefCounted

const COST := 540
const AUTHORS := ["Luz","Ada","Ben"]
const CUTS := ["The night train","The pear tree","The crossing"]
const COVERS := ["294e66","a64630","34674d"]
const STORIES := [
	["I set my ear on the porch step and heard the train before Papa did. He says the step used to be a tie. I think it remembers.",
	"I put my smallest pear in the lunch pail for the engineer. It went all the way to Silver Bend. The core came back in a clean blue handkerchief.",
	"Our new bridge has twelve posts. My brother counts eleven. Tomorrow we shall take the train back very slowly and settle the matter."],
	["The stationmaster let us spell our names with the lamp. I was finished in three flashes. Christopher was still on the platform when we turned the bend.",
	"There is a pear tree in our school register. It has attended every lesson through the open window. Mrs. Reed says its penmanship could improve.",
	"In spring the creek came right up to the bridge. We tied a red thread around the post to remember how high. A wren has the thread now."],
	["Mr. Bell tried to play the whistle on his cornet. The engine answered in a different key. He took off his hat and started over.",
	"My mother taught me a song with a verse for every branch. We sang till dark. In the morning there was a new branch.",
	"Under the trestle I heard the whole train play. The wheels kept time, the boards hummed low and the creek went right on singing after the last car."]
]
# A permutation maps each writer to one woodcut in a volume.
const SETS := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
var funded := false
var pages := [] # Passenger row * 3 + freight column, in dispatch order.

func volumes() -> int:
	return pages.size()/3

func accepts(p: int, f: int) -> bool:
	if not funded or p not in range(3) or f not in range(3) or pages.size()==9:
		return false
	var start := volumes()*3
	for i in range(start,pages.size()):
		if pages[i]/3==p or pages[i]%3==f:
			return false
	# A locally unused pair can leave only an already printed final page.
	# Offer it only if at least one complete binding still works.
	for binding in SETS:
		if binding[p]!=f:
			continue
		var fits := true
		for i in pages.size():
			var page: int = pages[i]
			if (binding[page/3]==page%3)!=(i>=start):
				fits = false
				break
		if fits:
			return true
	return false

func bonus(p: int, f: int, day: int) -> int:
	if pages.size()==9:
		return 18 if pages[day%9]==p*3+f and p>=0 and f>=0 else 0
	if not accepts(p,f):
		return 0
	return 55 if pages.size()%3==2 else 28

func caption(p: int, f: int) -> String:
	return AUTHORS[p]+"    /    "+CUTS[f]

func deliver(p: int, f: int, day: int) -> String:
	if not bonus(p,f,day):
		return ""
	if pages.size()==9:
		return "Reprinted    •    "+caption(p,f)
	pages.append(p*3+f)
	if pages.size()==9:
		return "Almanac complete    •    Open Books to read the dedication."
	if pages.size()%3==0:
		return "Volume %d bound    •    Visit the lending desk."%volumes()
	return "Printed    •    "+caption(p,f)

func restore(data: Variant):
	if not data is Array or data.size()>9:
		return
	funded = true
	for page in data:
		if not page is int or page not in range(9) or not accepts(page/3,page%3):
			pages.clear()
			funded = false
			return
		pages.append(page)
