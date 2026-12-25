extends RefCounted

const Letters = preload("res://platform_letters.gd")
var index := -1
var kind := -1
var paused := false
var panel: HBoxContainer
var progress := -1.
var success := false
var spoiled := false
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
	for i in 2:
		var reward: String = cab.game.service.council.GOODS[Letters.goods(index/3,i)]
		var action := "Whistle in blue" if i==0 else "Coast across blue"
		var text := "%d    %s    +3 %s\n%s, then brake on gold"%[i+1,Letters.REQUESTS[index][i],reward,action]
		var b: Button = ui.button(panel,text,choose.bind(cab,i),ui.GREEN if i==0 else ui.RED)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	ui.button(panel,"Esc    Leave it",choose.bind(cab,-1),ui.INK).focus_mode = Control.FOCUS_NONE

func choose(cab,i: int):
	if not paused: return
	paused = false
	panel.hide()
	panel.queue_free()
	cab.buttons.show()
	kind = i
	cab.label.text = "Next stop    /    "+cab.second_town
	cab.report.text = "Regular service" if i<0 else Letters.REQUESTS[index][i]+" aboard"
	if i==0:
		cab.add_key("X   Whistle",cab.sound_call,cab.game.desk.RED)
		call = cab.buttons.get_child(-1)

func whistle():
	if kind==0 and progress>=START and progress<=END: success = true

func sample_leg(cab):
	if kind<0 or not cab.second_leg: return
	progress = (cab.metres-cab.line.stop)/(cab.target-cab.line.stop)
	if kind==1:
		if progress>=START and progress<=END and cab.lever!=cab.Lever.COAST: spoiled = true
		if progress>END and not spoiled: success = true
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
		elif kind==0: cab.label.text = "X    Whistle now!" if progress>=START else "Whistle when the dot reaches blue"
		else: cab.label.text = "→    Keep coasting through blue" if progress>=START else "→    Coast before blue and hold through it"

func settle(cab) -> String:
	if not success or kind<0: return ""
	var s = cab.game.service
	return s.council.letters.deliver(s,index,kind)
