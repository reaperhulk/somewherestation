extends Control

const COLORS := ["9cd7ff","9ade97","ffcd66","ff9978"]
const NAMES := ["Winter","Spring","Summer","Autumn"]
var start := []
var goal := []
var pairs := []
var solutions := []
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

func trace(bits: int) -> Array:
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

func prepare(c,stop: int,slot: int):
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

func suggest() -> int:
	var diff := -1
	for answer in solutions:
		var change: int = setting^answer
		if diff<0 or distance(change)<distance(diff): diff = change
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
	refresh()

func refresh():
	var done := setting in solutions
	cab.label.text = "All four connected    /    Send the message" if done else "Match each season to its socket    /    Click a switch or press 1–%d"%pairs.size()
	cab.report.text = cab.game.service.council.NAMES[town]+"    •    Train waiting"
	if relief:
		cab.report.text = relief+" crew    •    %d/%d crossings for gold"%[distance(setting),par]
	handoff.text = "Esc    Send with crew    •    Gold" if assisted() else "Esc    Leave board"
	send.disabled = not done
	queue_redraw()

func assisted() -> bool:
	return relief!="" and distance(setting)==par and setting in solutions

func transmit(crew := false):
	if sent or setting not in solutions: return
	sent = true
	var s = cab.game.service
	var note: String = s.council.midnight.settle(s.council,town,index,crew and assisted())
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
	if code==KEY_ESCAPE:
		if not sent and assisted(): transmit(true)
		cab.delegate()
		return
	if sent: return
	hint = -1
	if code==KEY_H: hint = suggest()
	elif code==KEY_X: setting = 0
	elif code in [KEY_ENTER,KEY_KP_ENTER]:
		transmit()
		return
	elif code-KEY_1 in range(pairs.size()):
		setting ^= 1<<(code-KEY_1)
		cab.game.desk_sound(preload("res://audio/clack.wav"))
	refresh()

func centre(i: int) -> Vector2:
	return Vector2(119+(i+.5)*(size.x-238.)/pairs.size(),34.+pairs[i]*36.)

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for i in pairs.size():
			if absf(event.position.x-centre(i).x)<=36. and (event.position.y>=137. or absf(event.position.y-centre(i).y)<=29.):
				key(KEY_1+i)
				accept_event()
				return

func _draw():
	var font := get_theme_default_font()
	for i in pairs.size():
		draw_rect(Rect2(centre(i)-Vector2(36,29),Vector2(72,58)),Color("422e22") if i==hint else Color("293f40"))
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
			if setting&(1<<i): row = 2*j+1-row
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
		var color := Color("ffcc69") if i==hint else Color("b6d2c4") if setting&(1<<i) else Color("ceab77")
		draw_rect(Rect2(p-Vector2(36,29),Vector2(72,58)),color,false,3 if i==hint else 1)
		for x in [-29,29]:
			for y in [-18,18]:
				draw_circle(p+Vector2(x,y),4,Color("ffe1a3"),true,-1,true)
		draw_string(font,Vector2(p.x-31,159),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,62,18,color)
