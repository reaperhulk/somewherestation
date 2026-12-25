extends RefCounted

# Each corridor follows a small undertaking through three council rounds.
# The next invitation remembers what actually reached the far platform.
const TRAINS := ["limited","canyon","flyer"]
const ORIGIN := ["Red Bluff","Red Bluff","Silver Bend"]
const DEST := ["Cottonwood","Silver Bend","Cottonwood"]
const TITLES := ["A school paper","The night dispensary","Music in the orchard"]
const REQUESTS := [
	["Edith’s apprentice","A case of type","Lou shows the pupils how to set their names backwards.","Mrs. Reed finds a tiny lead star among the letters."],
	["A sketch artist","An engraved plate","The front page carries a portrait of every pupil.","The children print the creek in two shades of blue."],
	["The Gazette editor","A hand press","Edith gives the children a column of their own.","The pupils run off their first edition before recess."],
	["A night nurse","Glass lamp chimneys","Rosa takes the midnight shift so Dr. Chen can sleep.","The lamp burns through a dust storm without a flicker."],
	["An apothecary","A cabinet of jars","The apothecary labels each remedy in two languages.","Dr. Chen fills the low shelves first for her smallest patients."],
	["A lamp keeper","A brass reflector","Rosa teaches the new keeper how to trim a wick.","The clinic light reaches the far bank of the creek."],
	["A fiddle teacher","A crate of pears","Inés learns the bow stroke that sounds like a train.","The pickers share pears on the long walk to rehearsal."],
	["The school choir","A tray of peaches","The children take the high part and leave the low notes to the bees.","Inés trades the last peach for a fresh fiddle string."],
	["Mr. Bell","Cider in glass jugs","Mr. Bell puts down his baton and asks Inés to lead.","The players raise a glass to the first orchard concert."]
]
const FOLLOW := [
	["Lou left room for a drawing.","The lead star needs a picture beside it."],
	["The portraits are ready for a wider audience.","The children want to print a map of the whole valley."],
	["Rosa needs a hand sorting medicines.","Now we can read the bottles after dark."],
	["The new labels help once people find the door.","The jars catch the light. Can we send it farther?"],
	["Inés has the tune. Who will sing it?","The pickers want a second rehearsal."],
	["The choir is ready for opening night.","The fiddle is back in tune for the concert."]
]
const OPEN := ["Mrs. Reed wants a paper written by her pupils.","Dr. Chen wants to keep the clinic open after dark.","Inés is planning a concert beneath the trees."]
const SHARED := [
	"Lou sorts the type into little trays marked with each child’s name.",
	"The artist etches the pupils’ portraits around the edge of a creek map.",
	"The editor turns the handle. The first sheet comes out upside down.",
	"Rosa fits a chimney over the flame and reads to the last patient.",
	"The apothecary puts the jars in order by scent for Dr. Chen’s father.",
	"The keeper aims the reflector down the steps for the night nurse.",
	"The teacher taps out a reel on an empty pear crate.",
	"The choir sings for peaches until the basket is bare.",
	"Mr. Bell taps a jug with his baton. Inés answers on the fiddle."
]
const JOINT_FOLLOW := [
	"Each tray needs a picture for the youngest pupils.",
	"Can we print enough maps for every family?",
	"Rosa needs help with the medicine shelves.",
	"Now we need a light on the steps.",
	"The reel needs a chorus.",
	"Who will lead the concert?"
]
var choices := [[],[],[]]

func request(c,line: int) -> int:
	if c.home<0 or line not in range(3) : return -1
	var n: int = choices[line].size()
	return line*3+n if n<3 and n<=c.built.size()/3 else -1

# Each pair of matching workplaces equips one more mixed coach.
static func shared(c,index: int) -> bool:
	if index not in range(9): return false
	for town in 3:
		if c.MASK[3+index/3]&(1<<town) and c.built.count(town)<=index%3: return false
	return true

static func outcome(index: int,pick: int) -> String:
	return SHARED[index] if pick==2 else REQUESTS[index][pick+2]

func intro(index: int) -> String:
	var route := index/3
	if index%3==0: return OPEN[route]
	var step := route*2+index%3-1
	var last: int = choices[route].back()
	return JOINT_FOLLOW[step] if last==2 else FOLLOW[step][last]

static func goods(route: int,kind: int) -> int:
	return 2 if not kind else (1 if route==2 else 0)

# Name the other platform before the player commits the investment.
# Count deferred letters too, but never promise a booking already used.
func links(c,town: int) -> Array:
	var rank: int = c.built.count(town)
	var stops := []
	if rank>=3: return stops
	for route in 3:
		var mask: int = c.MASK[route+3]
		if not (mask&(1<<town)) or choices[route].size()>rank: continue
		for other in 3:
			if other!=town and mask&(1<<other) and c.built.count(other)>rank:
				stops.append(c.NAMES[other])
	return stops

func crew(line: int) -> bool:
	return line in range(3,6) and 2 in choices[line-3]

func bonus(route: int) -> Array:
	var result := [0,0,0]
	for pick in choices[route]:
		result[goods(route,pick)] += 1
		if pick==2: result[2] += 1
	return result

func deliver(s,index: int,kind: int) -> String:
	var route := index/3
	if kind==2 and not shared(s.council,index): return ""
	if index<0 or kind not in [0,1,2] or request(s.council,route)!=index or not s.celebrated: return ""
	if not s.register.entries: return ""
	var trip: Dictionary = s.register.entries[0]
	if trip.day!=s.day-1 or trip.train!=TRAINS[route]: return ""
	choices[route].append(kind)
	var resource := goods(route,kind)
	var reward: String
	if kind==2:
		s.council.stock[2] += 1
		s.council.stock[resource] += 1
		reward = "Shared coach    +1 hand and +1 "+s.council.GOODS[resource]
	else:
		s.council.stock[resource] += 3
		reward = REQUESTS[index][kind]+"    +3 "+s.council.GOODS[resource]
	s.council.report = reward
	trip.notes.append(reward+"    /    "+outcome(index,kind))
	return reward

func restore(s,data: Variant):
	if not s.celebrated or s.council.home<0 or not data is Array or data.size()!=3: return
	for route in 3:
		var path = data[route]
		if not path is Array or path.size()>mini(3,1+s.council.built.size()/3): continue
		if not s.integers(path,path.size(),0) or (path and path.max()>2): continue
		var valid := true
		for n in path.size():
			if path[n]==2 and not shared(s.council,route*3+n): valid = false
		if not valid: continue
		choices[route] = path.duplicate()

func page(ui):
	var c = ui.s.council
	ui.heading("Letters from the platforms")
	ui.copy("Stop on gold twice. During construction, one booking earns 3 now and 1 per return. Sharing earns 1 of each now and per return, plus a winter crew.")
	ui.sheet.add_theme_constant_override("separation",5)
	for route in 3:
		var n: int = choices[route].size()
		var index := request(c,route)
		ui.label(ui.sheet,TITLES[route]+"    /    "+ORIGIN[route]+" to "+DEST[route]+"    •    %d / 3"%n,18,ui.GREEN,true)
		if n: ui.copy(outcome(route*3+n-1,choices[route].back()))
		if index>=0:
			var coach := "Shared coach ready" if shared(c,index) else "Share at %d %s per town"%[n+1,"work" if n==0 else "works"]
			ui.copy(intro(index)+"    •    "+coach)
			ui.button(ui.sheet,"Drive "+c.NAMES[route+3]+"    /    "+REQUESTS[index][0]+" or "+REQUESTS[index][1],ui.chapter.board.choose.bind(ui,route+3),ui.RED)
		elif n<3 and c.built.size()<9:
			ui.copy("Next letter after "+str(n*3)+" works.")
	if choices!=[[],[],[]]: ui.button(ui.sheet,"Read past letters    /    Route bonuses",ui.open.bind("past_letters"))
	ui.button(ui.sheet,"Back to the railway",ui.close,ui.INK)

func archive(ui):
	var c = ui.s.council
	ui.heading("The people we brought together")
	ui.sheet.add_theme_constant_override("separation",7)
	for route in 3:
		if not choices[route]: continue
		var earnings: String = "During construction    +"+c.quantities(bonus(route))
		if crew(route+3): earnings += "    •    Winter crew"
		ui.label(ui.sheet,c.NAMES[3+route]+"    •    "+earnings,18,ui.GREEN,true)
		for n in choices[route].size():
			var pick: int = choices[route][n]
			var story: Array = REQUESTS[route*3+n]
			var title: String = "Shared coach" if pick==2 else story[pick]
			ui.label(ui.sheet,title+"    /    "+outcome(route*3+n,pick),15,ui.INK)
	ui.button(ui.sheet,"Back to platform letters",ui.open.bind("platform_letters"))
