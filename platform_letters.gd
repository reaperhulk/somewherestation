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
var choices := [[],[],[]]

func request(c,line: int) -> int:
	if c.home<0 or line not in range(3) : return -1
	var n: int = choices[line].size()
	return line*3+n if n<3 and n<=c.built.size()/3 else -1

func intro(index: int) -> String:
	var route := index/3
	if index%3==0: return OPEN[route]
	return FOLLOW[route*2+index%3-1][choices[route].back()]

static func goods(route: int,kind: int) -> int:
	return 2 if not kind else (1 if route==2 else 0)

func bonus(route: int) -> Array:
	var result := [0,0,0]
	for pick in choices[route]: result[goods(route,pick)] += 1
	return result

func deliver(s,index: int,kind: int) -> String:
	var route := index/3
	if index<0 or kind not in [0,1] or request(s.council,route)!=index or not s.celebrated: return ""
	if not s.register.entries: return ""
	var trip: Dictionary = s.register.entries[0]
	if trip.day!=s.day-1 or trip.train!=TRAINS[route]: return ""
	choices[route].append(kind)
	var resource := goods(route,kind)
	s.council.stock[resource] += 3
	var reward: String = REQUESTS[index][kind]+"    +3 "+s.council.GOODS[resource]
	s.council.report = reward
	trip.notes.append(reward+"    /    "+REQUESTS[index][kind+2])
	return reward

func restore(s,data: Variant):
	if not s.celebrated or s.council.home<0 or not data is Array or data.size()!=3: return
	for route in 3:
		var path = data[route]
		if not path is Array or path.size()>mini(3,1+s.council.built.size()/3): continue
		if not s.integers(path,path.size(),0) or (path and path.max()>1): continue
		choices[route] = path.duplicate()

func page(ui):
	var c = ui.s.council
	ui.heading("Letters from the platforms")
	ui.copy("Stop on gold twice. Whistle or coast in between. Earn 3 supplies now and 1 per return until all nine works open. Retry anytime.")
	ui.sheet.add_theme_constant_override("separation",5)
	for route in 3:
		var n: int = choices[route].size()
		var index := request(c,route)
		ui.label(ui.sheet,TITLES[route]+"    /    "+ORIGIN[route]+" to "+DEST[route]+"    •    %d / 3"%n,18,ui.GREEN,true)
		if n: ui.copy(REQUESTS[route*3+n-1][choices[route].back()+2])
		if index>=0:
			ui.copy(intro(index))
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
		ui.label(ui.sheet,c.NAMES[3+route]+"    •    Every trip    +"+c.quantities(bonus(route)),18,ui.GREEN,true)
		for n in choices[route].size():
			var pick: int = choices[route][n]
			var story: Array = REQUESTS[route*3+n]
			ui.label(ui.sheet,story[pick]+"    /    "+story[2+pick],15,ui.INK)
	ui.button(ui.sheet,"Back to platform letters",ui.open.bind("platform_letters"))
