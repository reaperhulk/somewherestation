extends RefCounted

# Each shed has two places. The rightmost crate is by the door.
const PROPS := [
	["Desk","Clock","Tickets","Ink"],
	["Tree","Moon","Baskets","Ladder"],
	["Arch","Bell","Rope","Hammer"]
]
const OPENINGS := [["AD","BC",""],["BA","DC",""],["CA","BD",""]]
const REVIEWS := [
	["The smiths punched every ticket with a star.","The packers printed the timetable on apple wrappers.","The choir sang every departure from memory."],
	["A tin moon rose on a length of fine chain.","The children ate the entire last scene.","The fiddlers played until the paper moon came down."],
	["The foundry cast a little bell for every player.","The pickers rang in the first harvest before sunrise.","The audience rang handbells for the last chorus."]
]
var bills := [] # Opening-night lead and host for each completed road show.
var lead := -1
var host := -1
var sheds := []
var plan := []
var moves := 0
var advice := ""

func credit(c,line: int) -> int:
	if line<3: return 0
	var mask := 0
	for bill in bills:
		if c.MASK[line]==((1<<(bill[0]/2))|(1<<bill[1])): mask |= 1<<bill[1]
	return mask

func fare(town: int) -> int:
	var pay := 0
	for bill in bills:
		if bill[1]==town: pay += 3
	return pay

func opening(c,player: int) -> Array:
	var first := 0
	for i in [1,2]:
		if c.built.count(i)>c.built.count(first) or (c.built.count(i)==c.built.count(first) and c.built.find(i)<c.built.find(first)): first = i
	if not c.built: first = player/2
	var stacks := ["","",""]
	for i in 3: stacks[(first+i*(1+player%2))%3] = OPENINGS[bills.size()][i]
	return stacks

func target(player: int,place: int) -> Array:
	var goal := ["D","D","D"]
	goal[place] = "AB"
	goal[player/2] = "C"
	return goal

func routes(a: Array) -> Array:
	var out := []
	for i in 3:
		if a[i].is_empty(): continue
		for j in 3:
			if i!=j and a[j].length()<2: out.append(i*3+j)
	return out

func shift(a: Array,key: int) -> Array:
	var b := a.duplicate()
	b[key%3] += b[key/3].right(1)
	b[key/3] = b[key/3].left(-1)
	return b

# At most 144 arrangements. Search only while planning at the depot.
func solve(a: Array,goal: Array) -> Array:
	var queue := [[a,[]]]
	var seen := {a:true}
	while queue:
		var item: Array = queue.pop_front()
		if item[0]==goal: return item[1]
		for key in routes(item[0]):
			var b := shift(item[0],key)
			if not seen.has(b):
				seen[b] = true
				queue.append([b,item[1]+[key]])
	return []

func begin(ui,place: int):
	var c = ui.s.council
	if lead>=0 or bills.size()>=c.troupe.shows.size(): return
	var player: int = c.troupe.shows[bills.size()][1]
	if place not in range(3) or place==player/2: return
	lead = player
	host = place
	sheds = opening(c,player)
	edit(ui,-1)

func line_for(c,key: int) -> int:
	return c.MASK.find((1<<(key/3))|(1<<(key%3)))

func arrive(c,line: int,notes: Array):
	if not plan or line_for(c,plan.front())!=line: return
	var key: int = plan.pop_front()
	var name := contents(sheds[key/3].right(1))
	sheds = shift(sheds,key)
	moves += 1
	var message: String = name+" to "+c.NAMES[key%3]+"    •    "+str(plan.size())+" moves planned"
	if sheds==target(lead,host):
		message = c.troupe.TITLES[bills.size()]+" opened in "+c.NAMES[host]+"    •    +$3 per passenger"
		bills.append([lead,host])
		lead = -1
		host = -1
		sheds.clear()
		plan.clear()
		moves = 0
	notes.append(message)
	c.report = message

func pack() -> Array:
	return [bills,lead,host,sheds,plan,moves]

func valid_bill(c,act: int,b: Variant) -> bool:
	if not b is Array or b.size()!=2 or not b[0] is int or not b[1] is int: return false
	if b[0] not in range(6) or b[1] not in range(3) or b[1]==b[0]/2: return false
	for l in 6:
		for r in 6:
			var cast := [l,b[0],r]
			if c.troupe.valid(cast,3) and not false in c.troupe.checks(act,cast): return true
	return false

func restore(c,data: Variant):
	if c.home!=2 or not data is Array or data.size()!=6 or not data[0] is Array or data[0].size()>c.troupe.shows.size(): return
	for i in data[0].size():
		if not valid_bill(c,i,data[0][i]): return
	bills = data[0].duplicate(true)
	if bills.size()>=c.troupe.shows.size() or not valid_bill(c,bills.size(),[data[1],data[2]]): return
	if not data[3] is Array or data[3].size()!=3 or not data[4] is Array or data[4].size()>18 or not data[5] is int or data[5]<0: return
	var letters := ""
	for stack in data[3]:
		if not stack is String or stack.length()>2: return
		letters += stack
	if letters.length()!=4: return
	for ch in "ABCD":
		if ch not in letters: return
	var a: Array = data[3]
	var goal := target(data[1],data[2])
	if a==goal: return
	for key in data[4]:
		if not key is int or a==goal or key not in routes(a): return
		a = shift(a,key)
	lead = data[1]
	host = data[2]
	sheds = data[3].duplicate()
	plan = data[4].duplicate()
	moves = data[5]

func contents(stack: String) -> String:
	var words := []
	for ch in stack: words.append(PROPS[bills.size()]["ABCD".find(ch)])
	return "  ›  ".join(words) if words else "Empty"

func preview() -> Array:
	var a := sheds
	for key in plan: a = shift(a,key)
	return a

func edit(ui,key: int):
	advice = ""
	if key==-1: plan.clear()
	elif key==-2: plan.pop_back()
	elif key==-3:
		var a := preview()
		var path := solve(a,target(lead,host))
		if path: advice = "Try "+describe(ui.s.council,a,path[0])
	elif plan.size()<18 and key in routes(preview()): plan.append(key)
	ui.game.store_progress()
	ui.open("road_show")

func describe(c,a: Array,key: int) -> String:
	return contents(a[key/3].right(1))+"    /    "+c.NAMES[key/3]+" → "+c.NAMES[key%3]

func visit(ui,town: int):
	ui.close()
	var game = ui.game
	game.street_view()
	game.focus = Vector3(game.Model.SHOP_X[town],[3.16,3.48,4.78][town],-1.02)
	game.distance = 3.25
	game.pitch = .135
	game.yaw = -.1
	game.update_view()

func page(ui):
	var c = ui.s.council
	var t = c.troupe
	var act := bills.size()
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Road show    /    "+(t.TITLES[act] if act<t.shows.size() else "Press notices"))
	if lead>=0:
		var a := preview()
		var goal := target(lead,host)
		ui.copy(t.PEOPLE[lead]+" at "+c.NAMES[host]+". Each shed holds two crates. Only the right crate can leave. Match the order shown, left to right. Plan ahead or drive one load at a time.")
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation",30)
		ui.sheet.add_child(grid)
		for title in ["Shed","After plan" if plan else "Now","Needed"]: ui.label(grid,title,17,ui.RED,true)
		for i in 3:
			ui.label(grid,c.NAMES[i],17,ui.INK,true)
			ui.label(grid,contents(a[i]),17,ui.GREEN)
			ui.label(grid,("✓  " if a[i]==goal[i] else "")+contents(goal[i]),17,ui.INK)
		var path := solve(a,goal)
		ui.label(ui.sheet,advice if advice else "%d moved    •    %d planned    •    %d left after plan"%[moves,plan.size(),path.size()],17,ui.RED,true)
		if path and plan.size()<18:
			var opts := GridContainer.new()
			opts.columns = 2
			ui.sheet.add_child(opts)
			for key in routes(a): ui.button(opts,describe(c,a,key),edit.bind(ui,key),ui.GREEN)
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		if path and plan.size()<18: ui.button(tools,"Hint",edit.bind(ui,-3),ui.INK)
		if plan:
			ui.button(tools,"Undo",edit.bind(ui,-2),ui.INK)
			ui.button(tools,"Clear",edit.bind(ui,-1),ui.INK)
			var line := line_for(c,plan.front())
			ui.button(ui.sheet,"Drive "+c.NAMES[line]+"    •    "+describe(c,sheds,plan.front()),ui.chapter.board.choose.bind(ui,line),ui.RED)
		ui.copy("The next train on the planned line carries the crate. Other routes leave it in place.")
	elif act<t.shows.size():
		var player: int = t.shows[act][1]
		var start := opening(c,player)
		ui.copy("Book "+t.PEOPLE[player]+" away from "+c.NAMES[player/2]+". The busiest town stores the first set. Recast before booking to change the lead. Once booked, the road cast and host stay fixed.")
		ui.copy("Earn $3 extra on every paid passenger booking for the host. The line between lead and host will also count as a host visit on future supply tours.")
		for i in 3:
			if i==player/2: continue
			var line := line_for(c,player/2*3+i)
			ui.button(ui.sheet,"Book "+c.NAMES[i]+"    •    "+c.NAMES[line]+"    /    "+str(solve(start,target(player,i)).size())+" moves minimum",begin.bind(ui,i),ui.RED)
	if lead<0:
		for i in act:
			var bill: Array = bills[i]
			ui.label(ui.sheet,t.PEOPLE[bill[0]]+" in "+c.NAMES[bill[1]]+"    •    "+t.TITLES[i]+"    /    +$3",17,ui.GREEN,true)
			ui.copy(REVIEWS[i][bill[1]])
		if bills and act==t.shows.size():
			var views := HBoxContainer.new()
			ui.sheet.add_child(views)
			for i in 3:
				if fare(i): ui.button(views,"See "+c.NAMES[i]+" prizes",visit.bind(ui,i),ui.GREEN)
	ui.button(ui.sheet,"Back to company",ui.open.bind("troupe"),ui.INK)
