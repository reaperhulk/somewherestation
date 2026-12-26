extends RefCounted

var rows := []
var handoff := 0

# Search the product of the letter, booked riders, and the selected handoff.
# Each label stores a parent rather than copying the itinerary at every fork.
func find_route(m,city: int,source: int) -> Array:
	if m.job<0 or not (m.meets[city]&(1<<source)): return []
	var riders = m.riders
	var start: int = (m.state<<4)|((4 if riders.first<0 else riders.phase)<<1)
	var queue := [start]
	var previous := {start:[]}
	for code in queue:
		var at: int = code>>4
		if at==m.END: continue
		for edge in m.routes[at&3]:
			var phase: int = riders.advance(m,riders.first,(code>>1)&7,at,edge[1])
			var meet: bool = edge[0]==m.DEPOT and (at&3)==source and m.wagon(at)==city
			var after: int = (m.step(at,edge)<<4)|(phase<<1)|(code&1)|int(meet)
			if previous.has(after): continue
			previous[after] = [code,edge[1]]
			if after==(m.END<<4|9):
				var lines := []
				var rest := 0
				while after!=start:
					var step: Array = previous[after]
					if after&1 and not (step[0]&1): rest = lines.size()
					lines.push_front(step[1])
					after = step[0]
				return [lines,lines.size()-rest]
			queue.append(after)
	return []

func restore(m,n):
	handoff = 0
	if not n is int or n<1 or n>m.plan.size(): return
	var path: Array = m.trace(m.plan)
	if not path or (path[n]&3)!=m.DEPOT: return
	var city: int = m.wagon(path[n-1])
	if city>=0 and m.contracts[city]<0: handoff = n

func alternative(c,city: int,source: int) -> String:
	var m = c.mail
	var trial = m.get_script().new()
	trial.delivered = m.delivered.duplicate()
	trial.networks = m.networks.duplicate()
	# This letter is delivered before another one can start.
	if m.job not in trial.delivered: trial.delivered.append(m.job)
	for offset in [1,2,0]:
		var job: int = (m.job+offset)%3
		trial.prepare(c,job)
		if find_route(trial,city,source):
			return "Try "+m.JOBS[job]+" from the start without riders."
	return "No signing return on this network."

func open(ui):
	var m = ui.s.council.mail
	if m.job<0 or not m.meets.max(): return
	rows.clear()
	for city in 3:
		for source in 3:
			if not m.meets[city]&(1<<source): continue
			var path := find_route(m,city,source) if m.contracts[city]<0 else []
			var note := ""
			if not path and m.contracts[city]<0: note = alternative(ui.s.council,city,source)
			rows.append([city,source,path,note])
	ui.open("parcel_routes")

func key(ui,code: int):
	if code in [KEY_ESCAPE,KEY_F]:
		ui.open("autumn_mail")
		return
	var i := code-KEY_1
	if i<0 or i>=rows.size(): return
	var path: Array = rows[i][2]
	var m = ui.s.council.mail
	if not path or path[0].size()>m.LIMIT or m.job<0: return
	m.plan = path[0].duplicate()
	m.planning = true
	handoff = path[1]
	m.revise(ui,m.plan.size())

func page(ui):
	var m = ui.s.council.mail
	ui.heading("Parcel contracts    /    "+m.JOBS[m.job])
	ui.copy("Each crew signs one permanent contract. Pack the last parcel to earn $4 extra on regular bookings with these passengers and freight.")
	ui.label(ui.sheet,"Gold in %d trains    •    %d already run    •    "%[m.target,m.runs]+("Both riders included" if m.riders.first>=0 else "No riders booked"),17,ui.GREEN,true)
	for i in rows.size():
		var city: int = rows[i][0]
		var source: int = rows[i][1]
		var path: Array = rows[i][2]
		var title: String = "%d    %s passengers    +    %s freight"%[i+1,m.NAMES[source],m.NAMES[city]]
		var note: String = rows[i][3]
		if m.contracts[city]>=0:
			note = "Signed    •    +$4 per matching booking" if m.contracts[city]==source else "Crew already signed with "+m.NAMES[m.contracts[city]]
		elif path:
			var total: int = m.runs+path[0].size()
			note = "Drive train %d    •    %d total    •    "%[m.runs+path[1],total]+("Gold" if total==m.target else "%d over gold"%(total-m.target))
			if path[0].size()>m.LIMIT: note = "Too long for the board. Drive another leg and check again."
		var button = ui.button(ui.sheet,title,key.bind(ui,KEY_1+i),ui.GREEN)
		button.disabled = not path or path[0].size()>m.LIMIT
		ui.label(ui.sheet,note,17,ui.INK)
	ui.copy("Choose a route to replace unrun tickets. Press C on the chart to send the crew. They hand you the controls for the signing train. Press K in the cab to pack.")
	ui.button(ui.sheet,"Esc    Keep current plan",key.bind(ui,KEY_ESCAPE),ui.INK)
