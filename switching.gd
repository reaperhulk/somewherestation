extends RefCounted

# Strings run from the buffer stop to the switch. Cars for a town are
# interchangeable. Every move reverses, so one search from the sorted
# yard gives a shortest hint for every arrangement of the six cars.
const TOWNS := "RCS"
const GOAL := ["RR","CC","SS"]
const LISTS := [
	["RS","CC","SR"],["RSR","CCS",""],["RS","C","SCR"],
	["RSC","R","SC"],["","RSR","SCC"],["CC","RSR","S"],
	["CR","R","SCS"],["S","RC","CSR"],["","RSC","RCS"]
]
const TITLES := ["The first bell","A quiet siding","A long crate","School train","The orchard run","Band night","Two editions","House calls","Last light"]
const NOTES := [
	"Marta climbs the signal steps. From up there the cars look just like the blocks on her map.",
	"The brakeman finds a quail asleep by the stop. He walks the last car in without a whistle.",
	"The Ortega boys lift the lid. Their front door has made it all the way from Tucson without a scratch.",
	"Mrs. Reed sends over six wooden cars. Her pupils want to try the same move at their desks.",
	"Inés has chalked an apple on the end of each car. The children rub them off and draw pies.",
	"Mr. Bell asks for one more switch. He thinks the couplers have just struck a perfect fifth.",
	"Edith prints both lists on one sheet. Halfway through folding it she finds a quicker move.",
	"Dr. Chen passes the crew a parcel through the window. Inside are six pairs of wool socks.",
	"The crew hangs a lamp on the last car. Each town gets two small red stars in the dusk."
]
const EXTRA := 9
const TOUR := 10
const RELAY := 11
const SHORT := 12
const LONG_LOAD := 13
const LOADS := ["School beam","Orchard pipe","Ferry mast"]
const LOAD_NOTES := [
	"The school beam arrives in one piece. Marta marks off a foot at a time. The children measure the whole room twice.",
	"Inés sends a marble down the pipe. It rolls all the way to the dry corner of the orchard.",
	"Ramón has a mast at last. The ferry boy ties his red handkerchief to the tip so the town can see it go up.",
	"The beam is in place. The class paints a blue sky beneath it, with a tiny white moon over the teacher’s chair.",
	"Water rattles through the pipe. Inés catches the marble in her apron and gives it to the girl who planted the last tree.",
	"From the new school window Marta sees a red speck cross the river. She waves a sheet of blue paper in reply."
]
var loads := 0
var openings := preload("res://opening_days.gd").new()
static var load_paths := {}
static var load_lists := {}
const SHORT_NOTES := [
	"Marta opens the first crate at Red Bluff. Six brass telescopes. The crew takes turns looking back at the depot.",
	"Ben unpacks a dozen little beehives. By the time he gets the last one down, the first has a tenant.",
	"The ferry boy helps Ramón lift out a blue bathtub. He asks if they can launch it from the landing.",
	"The school borrows a telescope. That night Marta finds a chalk map of the moon on the loading dock.",
	"Inés brings the first comb to the yard. The crew cuts it into six squares with a length of clean thread.",
	"Ramón plugs the drain with a cork. The blue tub makes it across the river with two boys and a very dry dog."
]
var short_runs := 0
var lending := preload("res://lending.gd").new()
static var short_paths := {}
static var short_lists := {}
const RELAY_NOTES := [
	"Marta lays a ruler along the Red Bluff lead. The crew has worn a bright line through yesterday’s rust.",
	"Inés counts the cars past the orchard twice. The second time, each brakeman has a pear in his pocket.",
	"Mr. Bell waits for the Silver Bend cars to come back through. He needs that second clank to finish the bar.",
	"Edith sends a proof across the yard. On its way back through Red Bluff the crew circles a missing comma.",
	"Mrs. Reed’s class takes turns calling the switches at Cottonwood. The smallest pupil gets the last two right.",
	"Dr. Chen sets his watch by the last car through Silver Bend. The crew asks him to give them a minute for tea."
]
var relays := 0
var repairs := preload("res://switch_repairs.gd").new()
static var relay_paths := {}
static var relay_lists := {}
const LEGS := [Vector2i(0,1),Vector2i(1,2),Vector2i(2,0),Vector2i(0,2),Vector2i(2,1),Vector2i(1,0)]
const SLIDES := [
	"Edith sends a magic lantern to the school. Mrs. Reed pins up a sheet. The first picture is a peach as big as the moon.",
	"The children paint fish on glass. At Silver Bend a trout swims across Mr. Bell’s waistcoat while he conducts.",
	"Mr. Bell draws a steamboat. Edith slides a second pane behind it, and white smoke curls up the print shop wall.",
	"Edith paints the valley upside down. Dr. Chen turns the slide over. Now the river runs across the ceiling.",
	"Dr. Chen sends a picture of a little hand. Mrs. Reed asks whose it is. Every hand in the room goes up.",
	"Six panes come home in a flour sack. Edith lights them one by one on the depot wall. The crew stays for a second show."
]
const TITLES_ON_GLASS := ["Orchard moon","The trout","Riverboat","The pass","A little hand","Last show"]
const INSTRUMENTS := ["Flute and guitar","Guitar and dulcimer","Horn and guitar","Flute and dulcimer","Dulcimer and guitar","Horn, flute and guitar"]
var encores := [0,0,0,0,0,0]
var shows := 0
var last_leg := -1
var tour_guide := {}
# The last car comes off one siding and goes home to another. Stories are
# indexed by its destination, then by which neighboring town sent it.
const RECEIPTS := [
	["Inés slips six apples into the Red Bluff car. Marta sends back six red seeds wrapped in the map of a garden.",
	 "Ramón ties a bell to the crate of blue tiles. Elena hears her delivery coming halfway up the hill."],
	["The press sends Mrs. Reed a case of type. The children set the first line backwards and read it in a spoon.",
	 "Mr. Bell sends a dented horn to the orchard. Ben plays one long note and all the birds change trees."],
	["Edith sends the ferry boy a stack of old papers. By dusk he has the biggest fleet on the river.",
	 "The last car carries a rocking chair for Dr. Chen. By the time it arrives the brakeman is asleep in it."]
]
static var guide := {}
static var extras := []
var cleared := 0
var perfect := 0
var index := 0
var tracks: Array = LISTS[0].duplicate()
var moves := 0
var best := [0,0,0,0,0,0,0,0,0]
var undo_stack := []
var redo_stack := []
var parked := {}

# Both copies of the load letter are always adjacent. A single car
# can cover them, but the switch only ever lifts a whole load.
static func width(row: Array, a: int, pair: int) -> int:
	return 2 if pair>=0 and row[a].ends_with(TOWNS[pair]) else 1

static func possible(row: Array, a: int, b: int, limited := -1, pair := -1) -> bool:
	return a in range(3) and b in range(3) and a!=b and not row[a].is_empty() and row[b].length()+width(row,a,pair)<=(2 if b==limited else 3)

static func transfer(row: Array, a: int, b: int, pair := -1) -> Array:
	var n := width(row,a,pair)
	var result := row.duplicate()
	result[b] += row[a].right(n)
	result[a] = row[a].left(-n)
	return result

# For the lantern tour, grow the search from the required penultimate
# position. Mark the goal visited so a route cannot finish another way.
static func expand(paths: Dictionary, first: Array, lead := -1, limited := -1, pair := -1) -> Array:
	var queue := [first]
	var cursor := 0
	while cursor<queue.size():
		var row: Array = queue[cursor]
		cursor += 1
		for a in 3:
			for b in 3:
				if lead>=0 and a!=lead and b!=lead: continue
				if not possible(row,a,b,limited,pair): continue
				var other := transfer(row,a,b,pair)
				if paths.has(other): continue
				paths[other] = Vector3i(b,a,paths[row].z+1)
				queue.append(other)
	return queue

static func prepare():
	if not guide.is_empty(): return
	guide[GOAL] = Vector3i(-1,-1,0)
	var queue := expand(guide,GOAL)
	# Preserve traversal order for saved games. Step 97 is coprime to 838,
	# spreading the short and long lists across a full cycle without repeats.
	for row in queue:
		if guide[row].z>=5 and row not in LISTS:
			extras.append(row)

static func extra_row(serial: int) -> Array:
	prepare()
	return extras[(serial%extras.size())*97%extras.size()]

# The last move of a lantern puzzle supplies the two towns. The players
# take the coach to the first, their instruments ride on to the second.
func pending(s, p: int, f: int) -> int:
	if not shows or s.district.pledge>=0: return -1
	var slide := LEGS.find(Vector2i(p,f))
	return slide if slide>=0 and slide<shows and not encores[slide] else -1

func restore_encores(data: Variant, day: int):
	if not data is Array or data.size()!=6: return
	for i in mini(6,shows):
		var date = data[i]
		if date is int and date>0 and date<day and date not in encores:
			encores[i] = date

func leg() -> int:
	return (shows-int(tracks==GOAL))%LEGS.size()

func paths_for(stop: int) -> Dictionary:
	if stop!=last_leg:
		last_leg = stop
		var route: Vector2i = LEGS[stop]
		var penultimate := transfer(GOAL,route.y,route.x)
		tour_guide = {GOAL:Vector3i(-1,-1,0)}
		tour_guide[penultimate] = Vector3i(route.x,route.y,1)
		expand(tour_guide,penultimate)
	return tour_guide

# Only 120 of the 900 arrangements connect to the sorted yard when
# one switch is out. Enumerate legal boards in stable breadth-first order.
static func relay_row(serial: int) -> Array:
	var lead := serial%3
	if not relay_paths.has(lead):
		var paths := {GOAL:Vector3i(-1,-1,0)}
		var boards := []
		for row in expand(paths,GOAL,lead):
			if paths[row].z>=7: boards.append(row)
		relay_paths[lead] = paths
		relay_lists[lead] = boards
	var lists: Array = relay_lists[lead]
	return lists[(serial/3)%lists.size()]

# A stack of crates occupies the innermost space on one track. Only
# 72 layouts per town are connected to the goal with two free spaces.
static func short_row(serial: int) -> Array:
	var limited := serial%3
	if not short_paths.has(limited):
		var paths := {GOAL:Vector3i(-1,-1,0)}
		var boards := []
		for row in expand(paths,GOAL,-1,limited):
			if paths[row].z>=7: boards.append(row)
		short_paths[limited] = paths
		short_lists[limited] = boards
	var lists: Array = short_lists[limited]
	return lists[(serial/3)%lists.size()]

# A move of the coupled pair is reversible just like a single car.
# Start each town with an example where the hint moves both at once.
static func load_row(serial: int) -> Array:
	var town := serial%3
	if not load_paths.has(town):
		var paths := {GOAL:Vector3i(-1,-1,0)}
		var boards := []
		var featured := false
		for row in expand(paths,GOAL,-1,-1,town):
			if paths[row].z<7: continue
			if not featured and width(row,paths[row].x,town)==2:
				featured = true
				boards.push_front(row)
			else: boards.append(row)
		load_paths[town] = paths
		load_lists[town] = boards
	var lists: Array = load_lists[town]
	return lists[(serial/3)%lists.size()]

func load_number() -> int:
	return loads-int(tracks==GOAL)

func coupled() -> int:
	return load_number()%3 if index==LONG_LOAD else -1

func short_number() -> int:
	return short_runs-int(tracks==GOAL)

func short_track() -> int:
	return short_number()%3 if index==SHORT else -1

func relay_number() -> int:
	return relays-int(tracks==GOAL)

func initial() -> Array:
	if index==LONG_LOAD: return load_row(load_number())
	if index==SHORT: return short_row(short_number())
	if index==RELAY: return relay_row(relay_number())
	if index==TOUR: return extra_row(20+shows-int(tracks==GOAL))
	if index!=EXTRA: return LISTS[index]
	return extra_row(cleared-int(tracks==GOAL))

func title() -> String:
	if index==LONG_LOAD: return "Long load No. %d"%(load_number()+1)
	if index==SHORT: return "Short siding No. %d"%(short_number()+1)
	if index==RELAY: return "Relay No. %d"%(relay_number()+1)
	if index==TOUR: return "Lantern tour    /    %d of 6"%(leg()+1)
	if index!=EXTRA: return TITLES[index]
	return "Extra No. %d"%(cleared+int(tracks!=GOAL))

func receipt() -> String:
	if index==LONG_LOAD: return LOAD_NOTES[load_number()%LOAD_NOTES.size()]
	if index==SHORT: return SHORT_NOTES[short_number()%SHORT_NOTES.size()]
	if index==RELAY: return RELAY_NOTES[relay_number()%RELAY_NOTES.size()]
	if index==TOUR: return SLIDES[leg()]
	if index!=EXTRA: return NOTES[index]
	var last: Vector2i = undo_stack.back()
	return RECEIPTS[last.x][int(last.y==(last.x+2)%3)]

func current_paths() -> Dictionary:
	if index==LONG_LOAD: return load_paths[coupled()]
	if index==SHORT: return short_paths[short_track()]
	if index==RELAY: return relay_paths[relay_number()%3]
	if index==TOUR: return paths_for(leg())
	prepare()
	return guide

func minimum_moves() -> int:
	return current_paths()[initial()].z

func hint() -> Vector3i:
	return current_paths()[tracks]

func move(a: int, b: int) -> bool:
	if tracks==GOAL or not possible(tracks,a,b,short_track(),coupled()): return false
	if index==RELAY and relays%3!=a and relays%3!=b: return false
	var next := transfer(tracks,a,b,coupled())
	if index==TOUR and next==GOAL and Vector2i(a,b)!=LEGS[leg()]: return false
	redo_stack.clear()
	undo_stack.append(Vector2i(b,a))
	if undo_stack.size()>32: undo_stack.pop_front()
	tracks = next
	moves += 1
	if tracks==GOAL:
		if index==LONG_LOAD:
			loads += 1
		elif index==SHORT:
			short_runs += 1
		elif index==RELAY:
			relays += 1
		elif index==TOUR:
			shows += 1
		elif index==EXTRA:
			cleared += 1
			if moves==minimum_moves(): perfect += 1
		elif not best[index] or moves<best[index]:
			best[index] = moves
	return true

func undo() -> bool:
	if undo_stack.is_empty() or tracks==GOAL: return false
	var reverse: Vector2i = undo_stack.pop_back()
	redo_stack.append(Vector2i(reverse.y,reverse.x))
	tracks = transfer(tracks,reverse.x,reverse.y,coupled())
	moves -= 1
	return true

# Completed lists cannot be undone. A redo can only restore a position
# before the final move, so no scores or rewards need to be replayed.
func redo() -> bool:
	if redo_stack.is_empty() or tracks==GOAL: return false
	var step: Vector2i = redo_stack.pop_back()
	undo_stack.append(Vector2i(step.y,step.x))
	tracks = transfer(tracks,step.x,step.y,coupled())
	moves += 1
	return true

func in_progress() -> bool:
	return tracks!=GOAL and (moves>0 or not redo_stack.is_empty())

func start(i: int):
	if i==LONG_LOAD:
		if short_runs<6: return
	elif i==SHORT:
		if relays<6: return
	elif i==RELAY:
		if shows<6: return
	elif i==TOUR:
		if cleared<6: return
	elif i not in range(EXTRA+1) or (i>0 and not best[i-1]): return
	if i!=index and in_progress():
		parked[index] = [tracks,moves,undo_stack,redo_stack]
		undo_stack = []
		redo_stack = []
	index = i
	if parked.has(i):
		var saved: Array = parked[i]
		parked.erase(i)
		tracks = saved[0]
		moves = saved[1]
		undo_stack = saved[2]
		redo_stack = saved[3]
		return
	if index==LONG_LOAD: tracks = load_row(loads).duplicate()
	elif index==SHORT: tracks = short_row(short_runs).duplicate()
	elif index==RELAY: tracks = relay_row(relays).duplicate()
	elif index==TOUR: tracks = extra_row(20+shows).duplicate()
	elif index==EXTRA: tracks = extra_row(cleared).duplicate()
	else: tracks = LISTS[index].duplicate()
	undo_stack.clear()
	redo_stack.clear()
	moves = 0

func pack() -> Array:
	return [index,best,tracks,moves,undo_stack,cleared,perfect,shows,relays,redo_stack,short_runs,loads]

func restore(data: Variant):
	if not data is Array or data.size() not in [5,7,8,9,10,11,12]: return
	if not data[0] is int or data[0] not in range(LONG_LOAD+1): return
	if not data[1] is Array or data[1].size()!=9: return
	if not data[2] is Array or data[2].size()!=3: return
	for row in data[2]:
		if not row is String or row.length()>3: return
	if not data[3] is int or data[3]<0 or data[3]>1000000000: return
	prepare()
	if not guide.has(data[2]): return
	for i in 9:
		var score = data[1][i]
		if not score is int or score<0 or score>1000000000: return
		if score and (score<guide[LISTS[i]].z or (i and not data[1][i-1])): return
	var slot: int = data[0]
	if slot and not data[1][mini(slot,EXTRA)-1]: return
	var count = data[5] if data.size()>=7 else 0
	var medals = data[6] if data.size()>=7 else 0
	if not count is int or count<0 or count>1000000000: return
	if not medals is int or medals<0 or medals>count: return
	if count and not data[1].back(): return
	var stops = data[7] if data.size()>=8 else 0
	if not stops is int or stops<0 or stops>1000000000: return
	if (stops or slot==TOUR) and count<6: return
	var runs = data[8] if data.size()>=9 else 0
	if not runs is int or runs<0 or runs>1000000000: return
	if (runs or slot==RELAY) and stops<6: return
	var shorts = data[10] if data.size()>=11 else 0
	if not shorts is int or shorts<0 or shorts>1000000000: return
	if (shorts or slot==SHORT) and runs<6: return
	var delivered = data[11] if data.size()>=12 else 0
	if not delivered is int or delivered<0 or delivered>1000000000: return
	if (delivered or slot==LONG_LOAD) and shorts<6: return
	var pair := -1
	var limited := -1
	var solved: bool = data[2]==GOAL
	var lead := -1
	var origin: Array
	if slot==LONG_LOAD:
		if data.size()<12 or (solved and not delivered): return
		var run: int = delivered-int(solved)
		pair = run%3
		origin = load_row(run)
		if not load_paths[pair].has(data[2]): return
		if solved and (not data[4] is Array or data[4].is_empty() or data[3]<load_paths[pair][origin].z): return
	elif slot==SHORT:
		if data.size()<11 or (solved and not shorts): return
		var serial: int = shorts-int(solved)
		limited = serial%3
		origin = short_row(serial)
		if not short_paths[limited].has(data[2]): return
		if solved and (not data[4] is Array or data[4].is_empty() or data[3]<short_paths[limited][origin].z): return
	elif slot==RELAY:
		if data.size()<9 or (solved and not runs): return
		var number: int = runs-int(solved)
		lead = number%3
		origin = relay_row(number)
		if not relay_paths[lead].has(data[2]): return
		if solved and (not data[4] is Array or data[4].is_empty() or data[3]<relay_paths[lead][origin].z): return
	elif slot==TOUR:
		if data.size()<8 or (solved and not stops): return
	elif slot==EXTRA:
		if data.size()<7 or (solved and not count): return
	elif solved and (not data[1][slot] or data[1][slot]>data[3]): return
	if not data[4] is Array or data[4].size()>mini(data[3],32): return
	var before: Array = data[2]
	for j in range(data[4].size()-1,-1,-1):
		var action = data[4][j]
		if not action is Vector2i or not possible(before,action.x,action.y,limited,pair): return
		if lead>=0 and action.x!=lead and action.y!=lead: return
		before = transfer(before,action.x,action.y,pair)
		if before==GOAL: return
	if slot==TOUR:
		var serial: int = stops-int(solved)
		origin = extra_row(20+serial)
		if solved:
			var route: Vector2i = LEGS[serial%LEGS.size()]
			if data[4].is_empty() or data[4].back()!=Vector2i(route.y,route.x): return
			if data[3]<paths_for(serial%LEGS.size())[origin].z: return
	elif slot==EXTRA: origin = extra_row(count-int(solved))
	elif slot not in [RELAY,SHORT,LONG_LOAD]: origin = LISTS[slot]
	if data[3]==data[4].size() and before!=origin: return
	if slot==EXTRA and solved:
		if data[4].is_empty() or data[3]<guide[origin].z: return
		if data[3]==guide[origin].z and not medals: return
		if data[3]>guide[origin].z and medals==count: return
	loads = delivered
	short_runs = shorts
	relays = runs
	shows = stops
	cleared = count
	perfect = medals
	index = slot
	best = data[1].duplicate()
	tracks = data[2].duplicate()
	moves = data[3]
	undo_stack = data[4].duplicate()
	redo_stack = []
	if not solved and data.size()>=10:
		restore_redo(data[9],lead)

# Ignore a damaged redo branch without losing the current board.
func restore_redo(branch: Variant, lead: int):
	if not branch is Array or branch.size()>32-undo_stack.size(): return
	if moves+branch.size()>1000000000: return
	var future := tracks
	for j in range(branch.size()-1,-1,-1):
		var step = branch[j]
		if not step is Vector2i or not possible(future,step.x,step.y,short_track(),coupled()): return
		if lead>=0 and step.x!=lead and step.y!=lead: return
		future = transfer(future,step.x,step.y,coupled())
		if future==GOAL: return
	redo_stack = branch.duplicate()

# Paused boards own positions only. They must pass the same legality and
# history checks as the main board using the current scores and tour stop.
func restore_parked(data: Variant):
	if not best[0] or not data is Dictionary or data.size()>LONG_LOAD: return
	for slot in data:
		if not slot is int or slot==index or slot not in range(LONG_LOAD+1): continue
		var row = data[slot]
		if not row is Array or row.size() not in [3,4]: continue
		var trial = get_script().new()
		trial.restore([slot,best,row[0],row[1],row[2],cleared,perfect,shows,relays,row[3] if row.size()==4 else [],short_runs,loads])
		if trial.in_progress():
			parked[slot] = [trial.tracks,trial.moves,trial.undo_stack,trial.redo_stack]

func parked_title(slot: int) -> String:
	if slot==LONG_LOAD: return "Long load No. %d"%(loads+1)
	if slot==SHORT: return "Short siding No. %d"%(short_runs+1)
	if slot==RELAY: return "Relay No. %d"%(relays+1)
	if slot==EXTRA: return "Extra No. %d"%(cleared+1)
	if slot==TOUR: return "Lantern tour    /    Stop %d"%(shows%6+1)
	return TITLES[slot]
