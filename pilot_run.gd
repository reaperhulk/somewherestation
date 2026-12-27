extends Control

const TITLES := ["Marta’s trestles","Inés’s apple crates","Mr. Bell’s watchmen"]
const RULES := ["Coast across both spans. Power between them.","Keep 3–5½ yd/s across the blue band.","Whistle once inside each blue band."]
var workshop := -1
var route := -1
var apprentice := false
var double_trial := false
var pickup := false
var market := false
var trade := false
var start := 0.
var span := 0.
var progress := 0.
var bands := []
var cleared := 0
var missed := false
var powered := false
var call_button: Button

func begin(cab):
	var first = cab.game.service.council.first
	trade = cab.trade!=null
	var c = cab.game.service.council
	apprentice = not trade and not c.built and cab.pilot_line in range(3) and cab.pickup_trial<0
	if apprentice:
		workshop = cab.pilot_line
		route = c.home
		double_trial = first.double_trial(cab.game.service,workshop)
	else:
		workshop = cab.trade.home if trade else c.built[0]
		route = first.target
	pickup = cab.pickup_trial>=0
	if pickup:
		workshop = cab.pickup_trial
		route = workshop
	market = cab.brake_test>=0
	if market:
		workshop = cab.game.service.council.markets.supplier
		route = cab.brake_test
	start = cab.metres
	span = maxf(1.,cab.target-start-14.)
	bands = [[Vector2(.27,.41),Vector2(.69,.84)],[Vector2(.35,.8)],[Vector2(.16,.33),Vector2(.43,.60),Vector2(.7,.87)]][workshop]
	if trade: bands = [Vector2(.35,.68)]
	if market:
		bands = bands.duplicate()
		for i in bands.size():
			bands[i] += Vector2.ONE*.04*(route-1)
	custom_minimum_size.y = 51
	mouse_filter = MOUSE_FILTER_IGNORE
	if workshop==2:
		cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
		call_button = cab.buttons.get_child(-1)

func active() -> bool:
	return not missed and cleared<bands.size()

func inside() -> bool:
	return active() and progress>=bands[cleared].x and progress<=bands[cleared].y

func whistle():
	if workshop==2 and inside():
		cleared += 1
		queue_redraw()

func pace(delta: float) -> float:
	if not active(): return delta
	return minf(delta,.06)*lerpf(.38,1.,smoothstep(.02,.14,absf(progress-bands[cleared].x)))

func sample(cab):
	if not active(): return
	var prior := progress
	progress = (cab.metres-start)/span
	var zone: Vector2 = bands[cleared]
	if workshop==0 and cleared==1 and prior<zone.x and cab.lever==cab.Lever.POWER: powered = true
	if progress>=zone.x and prior<=zone.y:
		match workshop:
			0: missed = cab.lever!=cab.Lever.COAST or (cleared==1 and not powered)
			1: missed = cab.speed<3. or cab.speed>5.5
	if progress>zone.y and not missed:
		if workshop==2: missed = true
		else: cleared += 1
	queue_redraw()

func prompt(cab) -> String:
	if workshop==0:
		if inside(): return "Hold coast across the trestle"
		if cab.speed<1.5: return "↑ Build speed before coasting"
		if cleared==1 and not powered: return "↑ Power between trestles"
		return "→ Coast before the blue span"
	if workshop==1:
		if cab.speed<3.: return "↑ Power to 5 yd/s"
		if cab.speed>5.5: return "Space to slow below 5½ yd/s"
		return "→ Coast    •    Keep 3–5½ yd/s" if cab.speed>=4.4 else "↑ Ease back up to 5 yd/s"
	return "X    Whistle now" if inside() else "X    Whistle in each blue band"

func display(cab,aim: float):
	visible = active()
	cab.offset_top = -234 if active() else -159
	cab.offset_bottom = -18
	if call_button: call_button.visible = active()
	if active():
		cab.label.text = ("Brake test    /    " if market else TITLES[workshop]+"    /    ")+prompt(cab)
		cab.report.text = "%.1f yd/s    •    %d / %d"%[cab.speed,cleared,bands.size()]
	elif double_trial and not missed:
		cab.scale_line.survey = true
		cab.label.text = "Gold trains home    /    Blue trains both crews"
		if absf(aim)<=.25:
			cab.label.text = "Both crews    /    "+("Hold the brake" if cab.lever==cab.Lever.BRAKE else "Brake now")
		elif aim<-.25:
			cab.label.text = "Brake for home crew" if aim>=-cab.TOLERANCE else "Running long    /    Brake now"
		cab.report.text = "%.2f yd %s"%[absf(aim),"short" if aim>=0. else "long"]
	elif aim>4. and (cab.speed>0. or cab.lever==cab.Lever.POWER):
		if apprentice:
			cab.label.text = "Try again in Council    /    Brake for the fare" if missed else "Brake on gold to train the "+cab.game.service.council.NAMES[route]+" crew"
			return
		if pickup:
			cab.label.text = "Pickup safe    /    Try again next shift" if missed else "Brake on gold to qualify the "+cab.destination+" crew"
			return
		cab.label.text = "Trial missed    /    Brake for the fare" if missed else "Brake on gold at "+cab.destination+" to earn the route bonus"

func award(cab,gap := INF) -> String:
	if missed or active(): return ""
	var s = cab.game.service
	var c = s.council
	if apprentice:
		var bit := 1<<workshop
		var both := double_trial and absf(gap)<=.25
		if c.built or c.home!=route or c.first.both_crews&bit: return ""
		if not both and c.first.apprentices&bit: return ""
		c.first.apprentices |= bit
		if both: c.first.both_crews |= bit
		var training: String = ("Both crews" if both else c.NAMES[route]+" crew")+" trained    •    Open "+c.name_for(workshop)+" first"
		s.register.entries[0].notes.append(training)
		return training
	if pickup: return c.shift.school.qualify(s,workshop)
	if trade: return cab.trade.award(s)
	if market:
		var m = c.markets
		if m.brakes&(1<<route): return ""
		m.brakes |= 1<<route
		var earned: String = "Brake test passed    /    +10% with "+m.GOODS[route].to_lower()+" aboard"
		s.register.entries[0].notes.append(earned)
		return earned
	if not c.first.active(c) or c.first.target!=route or c.first.qualified(route): return ""
	c.first.seals |= 1<<route
	var note: String = TITLES[workshop]+"    •    "+c.NAMES[route]+"    /    "+c.first.reward(c)
	s.register.entries[0].notes.append(note)
	if c.first.paired(c):
		note = "Both crews    /    "+c.first.UNLOCK[workshop]
		s.register.entries[0].notes.append(note)
	return note

func _draw():
	var width := size.x-24.
	var text: String = preload("res://home_contract.gd").TASK[workshop]+"    •    Brake on gold to win the contract" if trade else RULES[workshop]+"    Then brake on gold at the first stop."
	if apprentice: text = RULES[workshop]+("    Gold trains home. Blue trains both." if double_trial else "    Brake on gold to train the home crew.")
	draw_string(get_theme_default_font(),Vector2(12,16),text,HORIZONTAL_ALIGNMENT_CENTER,width,16,Color("fff1ce"))
	draw_rect(Rect2(12,34,width,4),Color("50776f"))
	for i in bands.size():
		var zone: Vector2 = bands[i]
		draw_rect(Rect2(12+zone.x*width,25,(zone.y-zone.x)*width,22),Color("51aa83" if i<cleared else "377cc6"))
	var p := Vector2(12+width*progress,36)
	draw_circle(p,9,Color("132624"))
	draw_circle(p,6,Color("ffcf6a"))
