extends RefCounted

const Letters = preload("res://platform_letters.gd")
var index := -1
var kind := -1
var paused := false
var visiting := false
const Windows = preload("res://booking_windows.gd")
var windows: Windows
var return_shot := -1
var near := .05
var caption := ""
var detail := ""
var panel: HBoxContainer
var progress := -1.
var success := false
var spoiled := false
var sounded := false
var call: Button
const START := .22
const END := .48

func offer(cab):
	var s = cab.game.service
	if not s.celebrated or not s.register.entries: return
	var route := Letters.TRAINS.find(s.register.entries[0].train)
	index = s.council.letters.request(s.council,route)

func pause(cab):
	paused = true
	var ui = cab.game.desk
	cab.buttons.hide()
	cab.label.text = cab.game.service.council.letters.intro(index)
	cab.report.text = "One space to "+cab.second_town+"    •    Paused"
	panel = HBoxContainer.new()
	cab.buttons.get_parent().add_child(panel)
	var c = cab.game.service.council
	var mixed := Letters.shared(c,index)
	if mixed: cab.report.text = "Shared coach available    •    Paused"
	for i in (3 if mixed else 2):
		var reward: String = cab.game.service.council.GOODS[Letters.goods(index/3,i)]
		var action := "Whistle in blue" if i==0 else "Coast across blue"
		var text := "%d    %s    +3 %s\n%s, then brake on gold"%[i+1,Letters.REQUESTS[index][i],reward,action]
		if i==2:
			var perk := "+1 each now & on returns" if c.built.size()<9 else "+1 each"
			if not c.winter_crew(3+index/3) and c.winter.supplied.size()<3: perk = "+1 each & winter crew"
			text = "3    Both    "+perk+"\nCoast through blue and whistle"
		var b: Button = ui.button(panel,text,choose.bind(cab,i),[ui.GREEN,ui.RED,ui.GREEN][i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	ui.button(panel,"Esc    Leave it",choose.bind(cab,-1),ui.INK).focus_mode = Control.FOCUS_NONE

func choose(cab,i: int):
	if not paused or i not in [-1,0,1,2]: return
	if i==2 and not Letters.shared(cab.game.service.council,index): return
	paused = false
	panel.hide()
	panel.queue_free()
	cab.buttons.show()
	kind = i
	cab.label.text = "Next stop    /    "+cab.second_town
	if cab.sister_first: cab.label.text = "Gold at "+cab.second_town+" for "+cab.sister_label
	cab.report.text = "Regular service" if i<0 else Letters.REQUESTS[index][i]+" aboard"
	if i==2: cab.report.text = "Shared coach aboard"
	if i in [0,2]:
		cab.add_key("X   Whistle",cab.sound_call,cab.game.desk.RED)
		call = cab.buttons.get_child(-1)

	if i>=0:
		windows = Windows.new()
		cab.game.cars[2].add_child(windows)
		windows.mount(index,i)
		cab.add_key("V    Visit coach",visit.bind(cab))

func visit(cab):
	if not windows: return
	visiting = not visiting
	if visiting:
		return_shot = cab.game.coach_shot
		caption = cab.label.text
		detail = cab.report.text
		cab.buttons.hide()
		cab.scale_line.hide()
		cab.label.text = Letters.REQUESTS[index][kind] if kind<2 else Letters.REQUESTS[index][0]+"    •    "+Letters.REQUESTS[index][1]
		cab.report.text = "Paused    /    "+cab.second_town
		panel = HBoxContainer.new()
		cab.buttons.get_parent().add_child(panel)
		cab.game.desk.button(panel,"V    Back to driving",visit.bind(cab)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Clip the platform posts between the eye and the coach.
		near = cab.game.camera.near
		cab.game.camera.near = 1.085
		windows.illuminate()
		cab.game.coach_view(2)
	else:
		panel.hide()
		panel.queue_free()
		cab.game.camera.near = near
		windows.glow.hide()
		cab.buttons.show()
		cab.scale_line.visible = cab.second_leg
		cab.label.text = caption
		cab.report.text = detail
		if return_shot>=0: cab.game.coach_view(return_shot)
		else:
			cab.game.engine_view()
			cab.game.update_view()

func whistle():
	if progress<START or progress>END: return
	if kind==0: success = true
	if kind==2: sounded = true

func sample_leg(cab):
	if kind<0 or not cab.second_leg: return
	progress = (cab.metres-cab.line.stop)/(cab.target-cab.line.stop)
	if kind in [1,2]:
		if progress>=START and progress<=END and cab.lever!=cab.Lever.COAST: spoiled = true
		if progress>END and not spoiled and (kind==1 or sounded): success = true
	if progress>END and call and call.visible: call.hide()
	cab.scale_line.transfer = progress if progress<=END else -1.

func prompt(cab,aim: float):
	if index<0 or (cab.speed==0. and cab.lever!=cab.Lever.POWER): return
	if not cab.second_leg:
		if aim>4. and not cab.crane and not cab.dairy: cab.label.text = "Brake on gold at "+cab.destination+" for an extra booking"
		return
	if kind<0: return
	if aim>3.:
		if success: cab.label.text = "Ready    /    Brake on gold at "+cab.destination
		elif spoiled or progress>END: cab.label.text = "Missed the booking    /    Regular service to "+cab.destination
		elif kind==2 and not sounded:
			cab.label.text = "X    Whistle now while coasting!" if progress>=START else "→    Coast before blue, then X in blue"
		elif kind==0: cab.label.text = "X    Whistle now!" if progress>=START else "Whistle when the dot reaches blue"
		else: cab.label.text = "→    Keep coasting through blue" if progress>=START else "→    Coast before blue and hold through it"

func settle(cab) -> String:
	if not success or kind<0: return ""
	var s = cab.game.service
	return s.council.letters.deliver(s,index,kind)
