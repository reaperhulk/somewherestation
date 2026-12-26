extends RefCounted

# A class takes the last through train with a spare from its pen pal.
# Keep the final line in the goal test. Equal loads can arrive by
# different trains, so deduplicating final loads would lose valid trips.
const LETTERS := [
	["", "We planted your peach stones in old lunch pails. How long before we need bigger pails?", "We made a flag from your blue cloth. The men at the mine dip their hats when it goes up."],
	["The tin tags came. Now every tree has a name, even the one the mule ate.", "", "We tied your ribbons on the apple trees. Please send a yellow one for the tree by the gate."],
	["We bent your tin into a whistle. When we tried it on the bridge, the engineer answered.", "We saved the smallest peach for the doll in our schoolroom. She let us share it.", ""]
]
var earned := 0
var offers := []

func fee(passenger: int,freight: int) -> int:
	if passenger not in range(3) or freight not in range(3): return 0
	return 2 if earned&(1<<(3*passenger+freight)) else 0

func restore(m,value):
	if not value is int or value not in range(512) or m.supplier<0: return
	for day in 6:
		if m.books&(1<<day):
			earned |= value & m.school_routes & (7<<(3*m.requests[day]))

func partner(m,day: int,at: Array,line: int) -> int:
	if day not in range(6) or at[0]!=7 or line not in range(3,6): return -1
	var school: int = m.requests[day]
	if school==5-line: return -1
	var source: int = line-2-school
	if at.find(source,1)<1 or not m.accepts(school,source): return -1
	return source

func paths(m,day: int,warehouse: int,start: Array) -> Dictionary:
	var found := {}
	var queue := [[start,[]]]
	var seen := {start:true}
	var school: int = m.requests[day]
	var needed := 0
	for source in 3:
		if school!=source and m.accepts(school,source): needed += 1
	if not needed: return found
	for item in queue:
		for line in [3,4,5,0,1,2]:
			var after: Array = m.step(day,warehouse,item[0],line)
			if not after or seen.has(after): continue
			if after[0]==7:
				var source := partner(m,day,after,line)
				if source>=0 and not found.has(source):
					found[source] = item[1]+[line]
					if found.size()==needed: return found
			else:
				seen[after] = true
				queue.append([after,item[1]+[line]])
	return found

func alternative(m,source: int) -> String:
	for day in 6:
		if m.requests[day]!=m.requests[m.job]: continue
		if paths(m,day,m.supplier,m.opening).has(source):
			return "Restart this market." if day==m.job else "Try "+m.DAYS[day]+" instead."
	return "This warehouse cannot carry that pair on the school’s market days."

func record(c,m,line: int,notes: Array):
	var source := partner(m,m.job,m.state,line)
	if source<0: return
	var school: int = m.requests[m.job]
	if not fee(school,source):
		earned |= 1<<(3*school+source)
		notes.append("Pen pals    •    "+LETTERS[school][source]+" +$2 for "+c.NAMES[school]+" passengers with "+c.NAMES[source]+" freight. Visit the toy train to carry the letter.")
		c.report += "    •    Pen pals +$2"

func available(m) -> bool:
	return m.job in range(6) and bool(m.school_routes&(7<<(3*m.requests[m.job])))

func page(ui):
	var c = ui.s.council
	var m = c.markets
	var town: int = m.requests[m.job]
	var at: Array = m.forecast(m.plan)
	var solutions := paths(m,m.job,m.supplier,at) if at[0]!=7 else {}
	ui.heading("Pen pals    /    "+c.NAMES[town]+" school")
	ui.copy("Leave the train that serves both towns for last. Keep a spare crate from the other town after all three deliveries. The children can send letters home with the wagon.").custom_minimum_size.x = 730
	ui.copy("Each new pair pays $2 extra on regular bookings with "+c.NAMES[town]+" passengers and the other town’s freight. One bonus per pair across all six markets.")
	ui.label(ui.sheet,"%s    /    %d run    +    %d planned    •    Gold in %d"%[m.DAYS[m.job],m.runs,m.plan.size(),m.par(m.job)],18,ui.GREEN,true)
	offers.clear()
	for source in 3:
		if source==town or not m.accepts(town,source): continue
		var line: int = town+source+2
		var order: String = m.ORDERS[m.job][line-3]
		var title: String = c.NAMES[source]+"    /    Keep "+m.GOODS[source].to_lower()+"    •    "+order+" last on "+c.NAMES[line]
		ui.label(ui.sheet,title,17,ui.INK,true)
		var path: Array = solutions.get(source,[])
		var won := fee(town,source)>0
		var prize := "Signed  +$2" if won else "New pair  +$2"
		if won: ui.copy("“"+LETTERS[town][source]+"”")
		if path and m.plan.size()<m.LIMIT:
			offers.append(path[0])
			var total: int = m.runs+m.plan.size()+path.size()
			ui.button(ui.sheet,"%d    Hint for this pair    /    Finish in %d trains    •    %s"%[offers.size(),total,prize],key.bind(ui,KEY_1+offers.size()-1),ui.GREEN if won else ui.RED)
		elif path:
			ui.copy("Sheet full. Drive the first train to make room for the next ticket.")
		elif at[0]==7 and partner(m,m.job,at,m.plan.back())==source:
			ui.label(ui.sheet,"Ready to drive    •    "+prize,17,ui.GREEN,true)
		else:
			var why := "Undo a ticket to change the delivery order." if m.plan else alternative(m,source)
			ui.copy(prize+"    /    No route from this load. "+why)
	ui.button(ui.sheet,"Esc    Back to market",key.bind(ui,KEY_ESCAPE),ui.INK)

func key(ui,code: int):
	if ui.page!="school_pairs": return
	var m = ui.s.council.markets
	if code-KEY_1 in range(offers.size()):
		m.hint = offers[code-KEY_1]
	elif code not in [KEY_ESCAPE,KEY_R]: return
	ui.open("market_days")

const REPLIES := [
	["", "When the roots poke through, bring the pails on the morning train. We’ve saved you a row beside the ditch.", "We saw the flag from the bridge. Wave it twice on Friday and we’ll play a tune for the miners."],
	["We stamped one more tag for your mule. Please tie it somewhere he can’t reach.", "", "The yellow ribbon is in the envelope. Will you measure the tree with it every spring?"],
	["Our engineer says he owes you a whistle. He’ll give you two short ones next Sunday.", "We packed a second peach for the doll. This one is made of wood so she can keep it."]
]
var replies := 0

func received(school: int,source: int) -> bool:
	return bool(replies&(1<<(school*3+source)))

func restore_replies(value):
	if value is int and value in range(512): replies = earned & value

func deliver(s,key: int) -> bool:
	if key not in range(9) or not earned&(1<<key) or replies&(1<<key): return false
	var entry = s.register.entries[0]
	var town := key/3
	var other := key%3
	if entry.pair!=[town,other] or entry.train!=s.council.LINES[town+other+2]: return false
	replies |= 1<<key
	entry.notes.append("Reply from "+s.TOWNS[other]+"    •    "+REPLIES[town][other])
	return true
