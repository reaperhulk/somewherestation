extends RefCounted

# Only the last occupied train matters. Empty runs and freight holds never
# call board. The pending half of a ticket can be recovered from the log.
var earned := 0
var pending := -1
var group := ""
var routes := []

func match_pair(c,o,pos: Array,line: int,seats: Array) -> String:
	var after: Array = o.step(pos,seats)
	var following: Array = o.riders(c,after,line)
	for row in seats:
		if pos[row]%2 or row not in following: continue
		var index: int = row*6+pos[row]
		# An onward stage connection doesn't ride both rails.
		if c.orders.corridor(c,o.stops[index],o.stops[index+1])==line:
			return o.names(pos,[row])
	return ""

func clear():
	pending = -1
	group = ""
	routes.clear()

func board(c,o,line: int,seats: Array,notes: Array,pos := []):
	if line==pending:
		earned |= 1<<(line-3)
		notes.append(group+" paid for new brakes on "+c.NAMES[line]+". Braking power rises 10% from the next run.")
	clear()
	if line<3 or earned&(1<<(line-3)): return
	group = match_pair(c,o,pos if pos else o.at,line,seats)
	if group: pending = line

# Minimize the whole outing including the ticket, then prefer an early
# connection. Each occupied departure advances at least one queue.
func search(c,o,pos: Array,line: int,memo: Dictionary) -> Array:
	if pos==o.END: return []
	if memo.has(pos): return memo[pos]
	var best := []
	var seats: Array = o.riders(c,pos,line)
	if seats:
		var name := match_pair(c,o,pos,line,seats)
		if name:
			var after: Array = o.step(pos,seats)
			after = o.step(after,o.riders(c,after,line))
			best = [2+o.distance(c,after),[line,line],name]
	for next in [3,4,5,0,1,2]:
		if best and best[0]==o.distance(c,pos) and best[1].size()==2: break
		seats = o.riders(c,pos,next)
		if not seats: continue
		var candidate := search(c,o,o.step(pos,seats),line,memo)
		if not candidate: continue
		if not best or candidate[0]+1<best[0] or (candidate[0]+1==best[0] and candidate[1].size()+1<best[1].size()):
			best = [candidate[0]+1,[next]+candidate[1],candidate[2]]
	memo[pos] = best
	return best

func plan(c,o,line: int) -> Array:
	if earned&(1<<(line-3)): return []
	var path := search(c,o,o.at,line,{})
	if pending==line:
		var n: int = 1+o.distance(c,o.step(o.at,o.riders(c,o.at,line)))
		if not path or path[0]>=n: return [n,[line],group]
	return path

func choose(ui,index: int):
	if index not in range(routes.size()) or not routes[index]: return
	var o = ui.s.council.outings
	o.hint = routes[index][1].front()
	ui.open("excursions")

func page(ui):
	var c = ui.s.council
	var o = c.outings
	routes.clear()
	ui.heading("Return tickets    /    "+o.EVENTS[o.host])
	ui.copy("Carry a group on both legs of its outing on the same through line, with no other passenger train between. The riders pay for 10% stronger brakes on that line forever. Each line can earn one set.")
	ui.copy("Pick a ticket to highlight the first train. Drive the numbered trains in order. Counts include finishing the outing. Freight-only trips can pass between rides.")
	if pending>=0: ui.label(ui.sheet,group+" are waiting for the next "+c.NAMES[pending]+".",17,ui.RED,true)
	for line in range(3,6):
		var choice := plan(c,o,line)
		routes.append(choice)
		var title: String = "%d    "%(line-2)+c.NAMES[line]
		var caption := "New brakes fitted    •    +10%" if earned&(1<<(line-3)) else "No eligible pair left this outing"
		if choice:
			var extra: int = choice[0]+o.history.size()-o.target
			title += "    /    "+choice[2]+"    •    "+("Gold possible" if not extra else "%d over gold"%extra)
			var numbers := []
			for leg in choice[1]: numbers.append(str(leg+1))
			caption = "Drive "+" → ".join(numbers)+"    •    %d trains left in all"%choice[0]
		var b = ui.button(ui.sheet,title+"\n"+caption,choose.bind(ui,line-3),ui.GREEN if choice else ui.INK)
		b.disabled = not choice
	if earned: ui.button(ui.sheet,"B    Inspect coach brakes    •    Sun, envelope and apple",ui.game.inspect_brakes,ui.GREEN)
	ui.button(ui.sheet,"Esc    Back to passengers",ui.open.bind("excursions"),ui.INK)
