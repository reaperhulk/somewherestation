extends RefCounted

# Each rider needs a depot departure followed by a through service.
# Even phases wait for pickup. Odd phases have a rider on the platform.
var earned := 0
var requests := 0
var roster := preload("res://crew_roster.gd").new()

func book(m):
	if not (requests&(1<<m.job)): return
	requests &= ~(1<<m.job)
	first = roster.quote(m)[2]
	m.planning = true
var first := -1
var phase := 0

func reset():
	first = -1
	phase = 0

func town(m,lead: int,n: int) -> int:
	if n<2: return lead
	var exits: Array = m.routes[m.DEPOT]
	return exits[1][0] if exits[0][0]==lead else exits[0][0]

func advance(m,lead: int,n: int,at: int,line: int) -> int:
	if n==4: return n
	if n%2: return n+1 if line>=3 else n-1
	if (at&3)==m.DEPOT and line==town(m,lead,n): return n+1
	return n

func preview(m,path: Array) -> int:
	var n := phase
	for i in m.plan.size(): n = advance(m,first,n,path[i],m.plan[i])
	return n

# Keep the ordinary six stamps and signatures intact. Add three bits for
# rider progress and stop expanding a delivered bag, even on a missed ride.
func search(m,lead: int,start: int,n: int,goal := -1) -> Array:
	if goal<0: goal = (m.END<<3)|4
	var initial := (start<<3)|n
	if initial==goal: return [0,-1]
	var queue := [[initial,0,-1]]
	var seen := {initial:true}
	for item in queue:
		var at: int = item[0]>>3
		if at==m.END: continue
		for edge in m.routes[at&3]:
			var after: int = (m.step(at,edge)<<3)|advance(m,lead,item[0]&7,at,edge[1])
			if seen.has(after): continue
			var line: int = edge[1] if item[2]<0 else item[2]
			if after==goal: return [item[1]+1,line]
			seen[after] = true
			queue.append([after,item[1]+1,line])
	return [-1,-1]

func arrive(m,line: int,after: int,notes: Array):
	if first<0: return
	var next := advance(m,first,phase,m.state,line)
	if next!=phase:
		var name: String = m.NAMES[town(m,first,phase)]
		notes.append(name+" rider    /    "+("Waiting for the next local" if next<phase else "Ready for a through train" if next%2 else "Connection made"))
	phase = next
	if after==m.END:
		if phase==4:
			earned |= 1<<m.job
			notes.append(m.NAMES[m.job]+" now has a relief crew on every Midnight wire arrival.")
		reset()

func restore(c,data):
	var m = c.mail
	if not data is Array or data.size() not in [3,4] or c.water.served.size()!=3 or c.outings.sponsor==c.water.served[0]: return
	if data[0] is int and data[0] in range(8):
		for job in m.delivered: earned |= data[0]&(1<<job)
	if data.size()==4 and data[3] is int and data[3] in range(8):
		for job in 3:
			if job!=m.job and job not in m.delivered: requests |= data[3]&(1<<job)
	if m.job<0 or earned&(1<<m.job): return
	if not data[1] is int or data[1] not in [c.outings.sponsor,c.water.served[0]]: return
	if not data[2] is int or data[2] not in range(5): return
	var distance: int = search(m,data[1],m.START,0,(m.state<<3)|data[2])[0]
	if distance<0 or distance>m.runs: return
	first = data[1]
	phase = data[2]

func select(ui,index: int):
	var m = ui.s.council.mail
	if index<0:
		reset()
	elif not m.runs and index<2:
		first = m.routes[m.DEPOT][index][0]
		phase = 0
		m.planning = true
	m.hint = -1
	ui.game.store_progress()
	ui.open("autumn_mail")

func key(ui,code: int):
	if code==KEY_ESCAPE: ui.open("autumn_mail")
	elif code==KEY_X: select(ui,-1)
	elif code in [KEY_1,KEY_2]: select(ui,code-KEY_1)

func status(m,n: int) -> String:
	if n==4: return "Both riders connected    •    Finish the bag for a crew"
	var name: String = m.NAMES[town(m,first,n)]
	return ("Through train from " if n%2 else "Depot to ")+name+"    •    %d/2 connected"%(n/2)

func page(ui):
	var m = ui.s.council.mail
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Post riders    /    "+m.NAMES[m.job])
	ui.copy("Take the bag from the depot to each town in order. After each pickup, take a through train. Turning straight back loses that pickup.")
	ui.copy("Deliver both riders and the bag for a relief crew on every Midnight wire arrival at "+m.NAMES[m.job]+". Replays keep your best record.")
	if not m.runs:
		ui.copy("Choose before driving. Totals include all stamps and signatures.")
		for i in 2:
			var lead: int = m.routes[m.DEPOT][i][0]
			var length: int = search(m,lead,m.START,0)[0]
			var grade := "Gold possible" if length==m.target else "%d over gold"%(length-m.target)
			ui.button(ui.sheet,"%d    %s then %s\n%d trains    •    %s"%[i+1,m.NAMES[lead],m.NAMES[town(m,lead,2)],length,grade],select.bind(ui,i),ui.RED if lead==first else ui.GREEN)
	elif first<0: ui.copy("The bag has left. Choose your riders before the first train on a replay.")
	if first>=0:
		ui.copy("H includes both riders. X drops them and keeps your plan.")
		ui.button(ui.sheet,"X    Mail only",select.bind(ui,-1),ui.INK)
	ui.button(ui.sheet,"Esc    Back to mail",ui.open.bind("autumn_mail"),ui.INK)
