extends Control

# Draw the two strips together so the paper, ink and lettering each batch.
const LEFT := 112
const PITCH := 86
const HEIGHT := 55
const PAPER := Color("f8e6bf")
const INK := Color("162a2c")
const GREEN := Color("1c423c")
const RED := Color("963e27")
const GOLD := Color("eab264")
const USED := Color("e4cda6")
var ui
var c
var t
var at := []
var numbers := [[],[]]
var rewards := {}
var future := 0
var loans := 0
var status: Label
var advice: Button
var crew: Button
var routes: Button
var drives := {}
var active := -1

func setup(desk):
	name = "TourBoard"
	ui = desk
	c = ui.s.council
	t = c.tour
	custom_minimum_size = Vector2(LEFT+9*PITCH,HEIGHT*2)
	ui.sheet.add_child(self)
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	advice = ui.button(tools,"Ask the dispatcher",suggest,ui.INK)
	advice.name = "Advice"
	advice.size_flags_horizontal = SIZE_EXPAND_FILL
	routes = ui.button(tools,"F   Routes",key.bind(KEY_F),ui.RED)
	var reunion = ui.button(tools,"R   Reunions",key.bind(KEY_R),ui.GREEN)
	reunion.tooltip_text = "Pair guests with their own cargo to earn reserved seats in spring."
	if t.pilots:
		var loan = ui.button(tools,"W   Engine",key.bind(KEY_W),ui.GREEN)
		loan.tooltip_text = "Find a relay to open both stops to the winter switch engine."
	if t.meetings: ui.button(tools,"B   Loads",key.bind(KEY_B),ui.RED)
	var mail = ui.button(tools,"L   Mail" if t.meetings else "L   Mail hint",key.bind(KEY_L),ui.INK)
	mail.tooltip_text = "Find the shortest finish that adds a two-way autumn mail route. Repeat after each ticket."
	ui.button(tools,"Z   Undo",key.bind(KEY_Z),ui.GREEN)
	ui.button(tools,"X   Clear",key.bind(KEY_X),ui.GREEN)
	crew = ui.button(tools,"C    Crew 3×",key.bind(KEY_C),ui.RED)
	crew.tooltip_text = "Plan all remaining guests and loads. Esc stops after a trip. D lets you drive the next train."
	for line in t.choices(c):
		drives[line] = ui.button(ui.sheet,"",ui.chapter.board.choose.bind(ui,line),ui.RED if line==t.next(t.cursor,0) else ui.GREEN)
	mouse_exited.connect(hover.bind(-1))
	refresh()

func refresh():
	at = t.cursor.duplicate()
	for row in numbers:
		row.resize(9)
		row.fill(0)
	future = t.post
	loans = t.relay_stops
	rewards.clear()
	var crews: int = t.loading_stops(t.freight_stars)
	for step in t.plan.size():
		var line: int = t.plan[step]
		future |= t.connection(at,line)
		var endpoint: int = t.relay_stop(at,line)
		if endpoint>=0 and not loans&(1<<endpoint):
			loans |= 1<<endpoint
			rewards[step+1] = ["LOAN","Winter engine at "+c.NAMES[c.built[0]]+" and "+c.NAMES[endpoint]]
		var star: int = t.star_at(at,line)
		if star:
			var stop: int = t.loading_stops(star)
			if stop and not crews&stop:
				crews |= stop
				rewards[step+1] = ["CREW","Extra winter pull at "+c.winter.stop_names(c,stop)]
		for row in 2:
			if t.carries(at,row,line): numbers[row][at[row]] = step+1
		at = t.advance(at,line)
	var total: int = t.runs.size()+t.plan.size()+t.remaining(at)
	var shared: int = at[0]+at[1]-t.cursor[0]-t.cursor[1]-t.plan.size()
	status.text = "%d planned  •  %d shared  •  Best %d trains / +$%d"%[t.plan.size(),shared,total,18-total]
	if t.tickets and at!=[9,9]: status.text += "  •  Yard %d"%t.left(at)
	if future:
		status.text += "  •  Mail ↔ "+t.post_names(future)+(" *" if future!=t.post else "")
	else: status.text += "  •  Pair different towns for two-way mail"
	status.tooltip_text = "Pair a guest and freight from different towns to open both directions for autumn mail. * includes planned links. Permanent links: "+(t.post_names(t.post) if t.post else "none")
	crew.disabled = at!=[9,9]
	routes.disabled = not crew.disabled
	advice.tooltip_text = ""
	advice.text = "Ask the dispatcher" if crew.disabled else "Plan ready    /    Drive or send crew"
	for line in drives:
		var note: String = t.hint(line)
		if t.plan: note = "Next in plan" if t.plan.front()==line else "Change course and clear plan"
		var link: int = t.connection(t.cursor,line)&~t.post
		if t.reunions.match_bit(t,t.cursor,line)&~t.reunions.earned: note = "Reserve spring seat"
		if link: note += "  •  Mail ↔ "+t.post_names(link)
		var stop: int = t.relay_stop(t.cursor,line)
		if stop>=0 and not t.relay_stops&(1<<stop):
			note = "Winter engine    •    "+t.ABBR[c.built[0]]+" + "+t.ABBR[stop]
		drives[line].text = "Drive "+c.NAMES[line]+"    /    "+t.cargo(line)+"    •    "+note
	queue_redraw()

func suggest():
	if at==[9,9]: return
	var lines: Array = t.options(at)
	if t.meeting(at):
		advice.text = "Meet crew on "+c.NAMES[lines[0]] if t.recommended(at)==lines[0] else "Send freight alone on "+c.NAMES[lines[1]]
		return
	if t.pact(at):
		advice.text = "Use pact on "+c.NAMES[lines[0]] if t.recommended(at)==lines[0] else "Send freight alone on "+c.NAMES[lines[1]]
		return
	if t.feeder(at)>=0:
		advice.text = "Collect at "+c.NAMES[t.feeder(at)] if t.recommended(at)==lines[0] else "Send freight alone on "+c.NAMES[lines[1]]
		return
	if t.pilot(at):
		advice.text = "Free relay on "+c.NAMES[lines[0]] if t.recommended(at)==lines[0] else "Send freight alone on "+c.NAMES[lines[1]]
		return
	if t.transfer(at):
		advice.text = "Transfer both on "+c.NAMES[lines[0]] if t.recommended(at)==lines[0] else "Send freight alone on "+c.NAMES[lines[1]]
		return
	if lines.size()==1:
		advice.text = ("Match both on " if t.shared(at) else "Finish with ")+c.NAMES[lines[0]]
		return
	var a: int = t.remaining(t.advance(at,lines[0]))
	var b: int = t.remaining(t.advance(at,lines[1]))
	advice.text = "Either keeps the shortest route open." if a==b else "Try "+c.NAMES[lines[0] if a<b else lines[1]]+" next to save one trip."

func edit(row: int,cut := -1):
	if cut>=0: t.plan.resize(cut)
	elif at[row]<9: t.plan.append(t.next(at,row))
	else: return
	refresh()
	ui.chapter.board.sync(ui)
	ui.game.store_progress()

func key(code: Key):
	if code in [KEY_1,KEY_2]: edit(code-KEY_1)
	elif code==KEY_Z and t.plan: edit(0,t.plan.size()-1)
	elif code==KEY_X and t.plan: edit(0,0)
	elif code==KEY_B and t.meetings: ui.chapter.board.loads.begin(ui)
	elif code==KEY_R: t.reunions.open(ui,false)
	elif code==KEY_F and not routes.disabled: ui.chapter.board.dispatch_map.begin(ui,at,future)
	elif code==KEY_H: suggest()
	elif code==KEY_W and t.pilots:
		var tip: Array = t.link_hint(at,loans,{},true)
		if not tip:
			advice.text = "No more relays here"
		else:
			var extra: int = tip[0]-t.remaining(at)
			var target: int = [1,2,4].find(tip[2])
			advice.text = ("1 Coach" if tip[1]==t.next(at,0) else "2 Freight")+" → "+t.ABBR[target]+"    +%d trip"%extra+("" if extra==1 else "s")
			advice.tooltip_text = "Repeat W after each ticket. The number counts extra trips to earn this loan."
	elif code==KEY_L:
		var tip: Array = t.mail_hint(at,future,{})
		if tip:
			var row := "1  Coach" if tip[1]==t.next(at,0) else "2  Freight"
			var extra: int = tip[0]-t.remaining(at)
			advice.text = row+" for "+t.post_names(tip[2])+" mail   •   "+("No extra trips" if not extra else ("+1 train" if extra==1 else "+%d trains"%extra))
		else:
			advice.text = "All mail lines paired" if future==7 else "No new link from here"
	elif code==KEY_C and not crew.disabled:
		c.dispatcher.start(ui,c.dispatcher.Duty.TOUR)
		if not c.dispatcher.banner and ui.page=="council":
			advice.text = "Finish your station booking first"

func cell(p: Vector2) -> int:
	var col := floori((p.x-LEFT)/PITCH)
	var row := floori(p.y/HEIGHT)
	if row not in range(2) or col not in range(9) or fmod(p.x-LEFT,PITCH)>=PITCH-5 or fmod(p.y,HEIGHT)>=HEIGHT-5: return -1
	return row*9+col

func _get_tooltip(p: Vector2) -> String:
	var i := cell(p)
	if i<0: return ""
	var call: Array = t.queues[i/9][i%9]
	var partner := ""
	var number: int = numbers[i/9][i%9]
	if rewards.has(number): partner = "\nTrain %d    /    "%number+rewards[number][1]
	if call[2]<t.linked[call[1]]:
		partner += "\nTrade partner    /    "+c.NAMES[c.orders.sent[call[1]][call[2]]]
	if i>=9 and t.feeders[call[1]]>=0:
		partner += "\nFeeder    /    Collect on any coach calling at "+c.NAMES[t.feeders[call[1]]]
	if i>=9 and t.meeting_line(call)>=0:
		partner += "\nLoading crew    /    Click ring to plan with "+c.NAMES[t.meeting_line(call)]
	return c.NAMES[call[0]]+"    /    "+c.WORKS[call[1]][call[2]]+"    /    "+t.load_name(i/9,i%9)+partner

func hover(i: int):
	if i==active: return
	active = i
	var live: bool = i>=0 and i%9>=t.cursor[i/9] and i%9<=at[i/9]
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if live else CURSOR_ARROW
	queue_redraw()

func over_ring(i: int,p: Vector2) -> bool:
	return i>=9 and t.meeting_line(t.queues[1][i%9])>=0 and p.distance_to(origin(i)+Vector2(PITCH-12,7))<=10.

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover(cell(event.position))
		if active>=9 and t.meeting_line(t.queues[1][active%9])>=0 and active%9>at[1]:
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if over_ring(active,event.position) else CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var i := cell(event.position)
		if i<0: return
		if over_ring(i,event.position):
			ui.chapter.board.loads.begin(ui,i%9)
		elif i%9==at[i/9]: edit(i/9)
		elif numbers[i/9][i%9]: edit(i/9,numbers[i/9][i%9]-1)
		accept_event()

func origin(i: int) -> Vector2:
	return Vector2(LEFT+i%9*PITCH,(i/9)*HEIGHT)

func _draw():
	if not at: return
	var font := get_theme_default_font()
	var selected: int = t.queues[active/9][active%9][0] if active>=0 else -1
	var ticket: int = numbers[active/9][active%9] if active>=0 else 0
	for i in 18:
		var row := i/9
		var col := i%9
		var pos := origin(i)
		var shade := USED if col<t.cursor[row] else (GOLD if col<at[row] else (RED if col==at[row] else GREEN))
		draw_rect(Rect2(pos,Vector2(PITCH-5,HEIGHT-5)),shade)
		var call: Array = t.queues[row][col]
		if call[2]<t.linked[call[1]]:
			var mark := pos+Vector2(PITCH-12,7)
			var tint := INK if col<at[row] else GOLD
			if row==1 and t.meeting_line(call)>=0:
				draw_circle(mark,4,tint,false,2.)
			else: draw_circle(mark,3,tint)
		if (ticket and ticket==numbers[row][col]) or (not ticket and selected==call[0]):
			draw_rect(Rect2(pos+Vector2(3,45),Vector2(PITCH-11,3)),Color.WHITE)
	for row in 2:
		draw_string(ui.title_font,Vector2(1,row*HEIGHT+31),["1   Coach","2   Freight"][row],HORIZONTAL_ALIGNMENT_LEFT,LEFT,17,INK)
	for i in 18:
		var row := i/9
		var col := i%9
		var pos := origin(i)
		var ink := INK if col<at[row] else PAPER
		if col>at[row]: continue
		var tag := "DONE" if col<t.cursor[row] else ("#"+str(numbers[row][col]) if col<at[row] else "+ ADD")
		var number: int = numbers[row][col]
		if rewards.has(number):
			tag += " "+rewards[number][0]
			ink = RED
		if col==at[row] and t.transfer(at): tag = ("+ CREW" if t.meeting(at) else "+ PACT" if t.pact(at) else "+ FEED" if t.feeder(at)>=0 else "+ FREE" if t.pilot(at) else "+ BOTH") if row==0 else "+ SOLO"
		draw_string(font,pos+Vector2(0,17),tag,HORIZONTAL_ALIGNMENT_CENTER,PITCH-5,12,ink)
	for i in 18:
		var row := i/9
		var col := i%9
		var pos := origin(i)
		var ink := INK if col<at[row] else PAPER
		draw_string(font,pos+Vector2(0,31 if col>at[row] else 37),t.ABBR[t.queues[row][col][0]],HORIZONTAL_ALIGNMENT_CENTER,PITCH-5,16,ink)
