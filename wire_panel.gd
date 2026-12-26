extends Control

const COLORS := ["9cd7ff","9ade97","ffcd66","ff9978"]
const NAMES := ["Winter","Spring","Summer","Autumn"]
var start := []
var goal := []
var pairs := []
var solutions := []
# A key stays down until released. Each linkage is triangular with a
# unit diagonal, so every physical wire configuration stays reachable.
var mechanism := -1
var links := {}
var hover := -1
var setting := 0
var hint := -1
var town := -1
var index := -1
var sent := false
var relief := ""
var par := 0
var handoff: Button
var cab
var send: Button
var practice: Label

func linkage(i: int,n: int) -> int:
	var solo := 1<<i
	match mechanism:
		0: return solo|(solo<<1) if i+1<n else solo
		1: return (solo<<1)-1
		2: return solo|(1<<(n-1-i)) if i<n/2 else solo
	return solo

func crossed(keys: int) -> int:
	var bits := 0
	while keys:
		var i := keys&-keys
		bits ^= links[i]
		keys &= keys-1
	return bits

func trace(keys: int) -> Array:
	var bits := crossed(keys)
	var at := start.duplicate()
	for i in pairs.size():
		if bits&(1<<i):
			var j: int = pairs[i]
			var a: int = at[j]
			at[j] = at[j+1]
			at[j+1] = a
	return at

func distance(bits: int) -> int:
	var count := 0
	while bits:
		count += 1
		bits &= bits-1
	return count

func prepare(c,stop: int,slot: int,loan := -1):
	town = stop
	index = slot
	var wire = c.midnight
	var hosts: Array = wire.sponsors(c)
	var previous: int = wire.visits[index-1] if index else c.home
	# Read the four seasonal keys in station order from this stop.
	for offset in 3:
		for season in 4:
			if hosts[season]==(town+offset)%3: start.append(season)
	var seed := 1+town+3*previous+9*index
	for site in c.built: seed = (seed*5+site)%1000003
	for host in hosts: seed = (seed*5+host)%1000003
	for i in 5+2*(index/3):
		var lane: int = (c.built[(i+index)%9]+previous+town+i+hosts[i%4])%3
		if pairs and lane==pairs.back(): lane = (lane+1+(seed>>i)%2)%3
		if i==2 and pairs[0]==lane: lane = 3-pairs[0]-pairs[1]
		pairs.append(lane)
	mechanism = wire.equipment(c.built,index/3)
	fit_keys()

	# Select a reachable permutation, keeping every alternative wiring.
	var paths := {}
	var fewest := {}
	for bits in 1<<pairs.size():
		var result := trace(bits)
		if not paths.has(result):
			paths[result] = []
			fewest[result] = 10
		paths[result].append(bits)
		fewest[result] = mini(fewest[result],distance(bits))
	var candidates := []
	relief = wire.relief(c,index,town)
	par = mini(3+index/3,fewest.values().max())
	for result in paths:
		if fewest[result]==par: candidates.append(result)
	goal = candidates[seed%candidates.size()]
	solutions = paths[goal]
	var maker: int = loan if loan>=0 else wire.supplier(c,index)
	if maker!=mechanism: refit(maker)

# Keep the same sockets and lane pairs. Only the physical linkage changes.
func refit(maker: int):
	mechanism = maker
	fit_keys()
	solutions = []
	par = pairs.size()+1
	for bits in 1<<pairs.size():
		if trace(bits)==goal:
			solutions.append(bits)
			par = mini(par,distance(bits))

func fit_keys():
	for i in pairs.size(): links[1<<i] = linkage(i,pairs.size())

# Compare suppliers against the same desk exercise, before the seasonal
# sponsors and station order set the real midnight board.
func sample(maker: int,watch: int):
	mechanism = maker
	start = [0,1,2,3]
	pairs = [0,1,2,0,1,2,0]
	if watch==2: pairs.append_array([1,2])
	fit_keys()
	goal = [3,0,1,2] if watch==1 else [3,2,1,0]
	par = 10
	for keys in 1<<pairs.size():
		if trace(keys)==goal:
			solutions.append(keys)
			par = mini(par,distance(keys))
	mouse_exited.connect(preview.bind(-1))
	refresh()

func suggest(gold_only := false) -> int:
	var diff := -1
	for answer in solutions:
		if gold_only and distance(answer)!=par: continue
		var change: int = setting^answer
		if diff<0 or distance(change)<distance(diff): diff = change
	if diff<0: return -1
	for i in pairs.size():
		if diff&(1<<i): return i
	return -1

func install(driver):
	cab = driver
	custom_minimum_size.y = 166
	var stack = cab.buttons.get_parent()
	stack.add_child(self)
	stack.move_child(self,1)
	cab.scale_line.hide()
	cab.offset_top = -297
	for button in cab.buttons.get_children(): button.hide()
	cab.add_key("H    Hint",key.bind(KEY_H))
	cab.add_key("X    Reset",key.bind(KEY_X))
	cab.add_key("Return    Send",transmit,cab.game.desk.RED)
	send = cab.buttons.get_child(-1)
	cab.add_key("Esc    Crew",key.bind(KEY_ESCAPE),cab.game.desk.INK)
	handoff = cab.buttons.get_child(-1)
	mouse_exited.connect(preview.bind(-1))
	refresh()

func refresh():
	var done := setting in solutions
	if practice:
		var count := distance(setting)
		var state := "Gold solution" if done and count==par else ("Connected" if done else "Match the seasons")
		practice.text = state+"    /    Keys down    %d    •    Gold with %d"%[count,par]
		queue_redraw()
		return
	cab.label.text = "All four connected    /    Send the message" if done else "Match each season to its socket    /    Click a switch or press 1–%d"%pairs.size()
	if not done and mechanism>=0:
		var wire = cab.game.service.council.midnight
		cab.label.text = wire.TOOLS[mechanism]+"    /    "+wire.RULES[mechanism]
	cab.report.text = cab.game.service.council.NAMES[town]+"    •    Train waiting"
	if relief:
		cab.report.text = relief+" crew    •    %d/%d keys for gold"%[distance(setting),par]
	handoff.text = "Esc    Send with crew    •    Gold" if assisted() else "Esc    Leave board"
	send.disabled = not done
	queue_redraw()

func assisted() -> bool:
	return relief!="" and distance(setting)==par and setting in solutions

func transmit(crew := false):
	if sent or setting not in solutions: return
	sent = true
	var s = cab.game.service
	var note: String = s.council.midnight.settle(s.council,town,index,crew and assisted(),mechanism)
	s.register.entries[0].notes.append(note)
	cab.game.store_progress()
	hide()
	handoff.text = "Esc    Crew"
	for i in cab.buttons.get_child_count():
		cab.buttons.get_child(i).visible = i<3 or i==cab.buttons.get_child_count()-1
	cab.offset_top = -159
	cab.scale_line.show()
	cab.game.engine_bell.pull()
	cab.instruments()

func key(code: int):
	if practice and code not in [KEY_H,KEY_X] and code-KEY_1 not in range(pairs.size()): return
	if code==KEY_ESCAPE:
		if not sent and assisted(): transmit(true)
		cab.delegate()
		return
	if sent: return
	hint = -1
	if code==KEY_H: hint = suggest(true)
	elif code==KEY_X: setting = 0
	elif code in [KEY_ENTER,KEY_KP_ENTER]:
		transmit()
		return
	elif code-KEY_1 in range(pairs.size()):
		setting ^= 1<<(code-KEY_1)
		if cab: cab.game.desk_sound(preload("res://audio/clack.wav"))
	refresh()

func centre(i: int) -> Vector2:
	return Vector2(119+(i+.5)*(size.x-238.)/pairs.size(),34.+pairs[i]*36.)

func preview(i: int):
	if hover==i: return
	hover = i
	queue_redraw()

func _gui_input(event):
	if not event is InputEventMouse: return
	var bit := -1
	for i in pairs.size():
		if absf(event.position.x-centre(i).x)<=36. and (event.position.y>=137. or absf(event.position.y-centre(i).y)<=29.):
			bit = i
			break
	preview(bit)
	if bit>=0 and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		key(KEY_1+bit)
		accept_event()

func _draw():
	var bits := crossed(setting)
	var focus := hint if hint>=0 else hover
	var affected: int = links[1<<focus] if focus>=0 else 0
	var font := get_theme_default_font()
	for i in pairs.size():
		draw_rect(Rect2(centre(i)-Vector2(36,29),Vector2(72,58)),Color("422e22") if affected&(1<<i) else Color("293f40"))
	for lane in 4:
		var y := 16.+lane*36.
		var from := Vector2(104,y)
		var color := Color(COLORS[start[lane]])
		draw_string(font,Vector2(4,y+6),NAMES[start[lane]],HORIZONTAL_ALIGNMENT_LEFT,96,17,color)
		var row := lane
		for i in pairs.size():
			var j: int = pairs[i]
			if row not in [j,j+1]: continue
			var p := centre(i)
			var a := Vector2(p.x-29,16.+row*36.)
			draw_line(from,a,color,3,true)
			if bits&(1<<i): row = 2*j+1-row
			var b := Vector2(p.x+29,16.+row*36.)
			draw_line(a,b,Color("15262a"),8,true)
			draw_line(a,b,color,3,true)
			from = b
		draw_line(from,Vector2(size.x-104,from.y),color,3,true)
		var matched: bool = goal[row]==start[lane]
		draw_circle(Vector2(size.x-100,from.y),7,Color(COLORS[goal[row]]),matched,-1 if matched else 2,true)
		draw_string(font,Vector2(size.x-89,from.y+6),NAMES[goal[row]],HORIZONTAL_ALIGNMENT_LEFT,88,17,Color(COLORS[goal[row]]))
	for i in pairs.size():
		var p := centre(i)
		var color := Color("ffcc69") if affected&(1<<i) else Color("b6d2c4") if bits&(1<<i) else Color("ceab77")
		draw_rect(Rect2(p-Vector2(36,29),Vector2(72,58)),color,false,3 if affected&(1<<i) else 1)
		for x in [-29,29]:
			for y in [-18,18]:
				draw_circle(p+Vector2(x,y),4,Color("ffe1a3"),true,-1,true)
		var down := bool(setting&(1<<i))
		var tab := Rect2(p.x-29,138,58,27)
		draw_rect(tab,Color("b8e1c6") if down else Color("2b4b4c"))
		if focus==i: draw_rect(tab,Color("ffcc69"),false,3)
		draw_string(font,Vector2(p.x-31,158),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,62,18,Color("142e32") if down else Color("fff1c8"))
