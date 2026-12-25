extends RefCounted

# Two understudies per town, pale hat first. A show keeps its own cast.
const PEOPLE := ["Edith","Marta","Inés","Tomás","Mrs. Reed","Mr. Bell"]
const TITLES := ["The missing timetable","Apples after midnight","The bell at dawn"]
const CLUES := [
	["Dark hat in the middle","One pale hat","Red Bluff off the right"],
	["Two pale hats","Left and middle hats match","Cottonwood off the left"],
	["Outer hats match","Silver Bend wears pale","Dark beside pale"]
]
const LINES := [
	["The timetable’s on the back of your ticket!","Try the scarecrow’s pocket. He was last to ride.","My pupils know it by heart. All together now!"],
	["I came for the windfalls. Who put them back on the tree?","These apples have little teeth marks. Wake the twins.","The moon was so bright we started picking at midnight."],
	["We struck the rail with a hammer. The whole valley woke.","A cow came down from the hills wearing our station bell.","I pulled the rope once. The canyon rang it twice more."]
]
var road := preload("res://road_show.gd").new()
var cast := []
var shows := []

func available(c) -> bool:
	return c.home==2 and shows.size()<3 and c.built.size()>=shows.size()*3

func needs(c,town: int) -> bool:
	return available(c) and town in range(3) and not cast.has(2*town) and not cast.has(2*town+1)

func arrive(c,line: int,notes: Array):
	if needs(c,line):
		cast.append(line*2)
		notes.append("Players aboard    %s & %s    •    %d / 3 towns"%[PEOPLE[line*2],PEOPLE[line*2+1],cast.size()])

func checks(act: int,a: Array) -> Array:
	var l: int = a[0]%2
	var m: int = a[1]%2
	var r: int = a[2]%2
	match act:
		0: return [m==1,l+m+r==2,a[2]/2!=0]
		1: return [l+m+r==1,l==m,a[0]/2!=1]
		_: return [l==r,4 in a,l!=m or m!=r]

func change(a: Array,move: int) -> Array:
	var b := a.duplicate()
	if move<3: b[move] ^= 1
	else:
		b[move-3] = a[move-2]
		b[move-2] = a[move-3]
	return b

# Search just the 48 possible casts. Offer the next move of a shortest rehearsal.
func hint(act: int,a: Array) -> int:
	var queue := [[a,-1]]
	var seen := [a]
	while queue:
		var item: Array = queue.pop_front()
		if not false in checks(act,item[0]): return item[1]
		for move in 5:
			var b := change(item[0],move)
			if b not in seen:
				seen.append(b)
				queue.append([b,move if item[1]<0 else item[1]])
	return -1

func perform(c,act: int,a: Array) -> bool:
	if act<0 or act>shows.size() or not valid(a,3) or false in checks(act,a): return false
	if act==shows.size():
		if not available(c) or cast.size()!=3: return false
		shows.append(a.duplicate())
		cast.clear()
	else: shows[act] = a.duplicate()
	return true

func bonus(town: int) -> int:
	var total := 0
	for a in shows:
		if a[1]/2==town: total += 2
	return total

func valid(a: Variant,n: int) -> bool:
	if not a is Array or a.size()!=n or n>3: return false
	var seen := []
	for id in a:
		if not id is int or id not in range(6) or id/2 in seen: return false
		seen.append(id/2)
	return true

func restore(s,data: Variant):
	var c = s.council
	if not s.celebrated or c.home!=2 or not data is Array or data.size()!=2: return
	if not data[0] is Array or not data[1] is Array: return
	var count: int = data[1].size()
	if count>3 or count*3-3>c.built.size(): return
	for act in count:
		if not valid(data[1][act],3) or false in checks(act,data[1][act]): return
	shows = data[1].duplicate(true)
	if available(c) and valid(data[0],data[0].size()): cast = data[0].duplicate()

func stage(ui,act: int):
	ui.game.curtain_call = preload("res://curtain_call.gd").new()
	ui.game.curtain_call.start(ui.game,act)

func page(ui):
	var c = ui.s.council
	ui.heading("Silver Bend    /    Traveling company")
	if c.built.size()==9: ui.copy("The works are complete. Bring players on single-stop trains or change a lead to hear another town’s music and ending.")
	else: ui.copy("Bring both players from each town on single-stop trains. Cast one from each pair. Every lead earns 2 extra supplies for their town per full tour until all nine works open.")
	if shows:
		var caption := "Press notices" if road.bills.size()==shows.size() else "Road show    /    Book a host"
		if road.lead>=0: caption = "Road show    /    "+c.NAMES[road.host]+"    •    "+str(road.moves)+" crates moved"
		ui.button(ui.sheet,caption,ui.open.bind("road_show"),ui.RED)
	var act := shows.size()
	if available(c):
		ui.label(ui.sheet,TITLES[act]+"    •    %d of 3 towns aboard"%cast.size(),21,ui.GREEN,true)
		if cast.size()==3: ui.button(ui.sheet,"Take the stage",stage.bind(ui,act),ui.RED)
		else:
			for i in 3:
				if needs(c,i):
					ui.button(ui.sheet,"Drive "+c.NAMES[i]+"    /    Bring "+PEOPLE[i*2]+" and "+PEOPLE[i*2+1],ui.chapter.board.choose.bind(ui,i))
	elif act<3: ui.copy(TITLES[act]+" opens after %d works."%(act*3))
	for i in act:
		var lead: int = shows[i][1]
		ui.button(ui.sheet,"Recast    /    "+TITLES[i]+"    •    "+PEOPLE[lead]+("    +2 "+c.GOODS[lead/2] if c.built.size()<9 else ""),stage.bind(ui,i))
