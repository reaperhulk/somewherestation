extends RefCounted

const Early = preload("res://early_services.gd")
const TASK := ["Coast across blue","Keep 3–5½ yd/s in blue","Whistle in blue"]
const PARTNER := ["Marta","Inés","Mr. Bell"]
var paused := false
var panel: HBoxContainer
var accepted := false
var home := -1

static func unit(town: int) -> int:
	return (town+2)%3

static func reward(c) -> String:
	return "+1 "+("hand" if unit(c.home)==2 else c.GOODS[unit(c.home)])+" on "+c.NAMES[Early.SPECIAL[c.home]]+" until work nine"

func pause(cab):
	var s = cab.game.service
	var c = s.council
	home = c.home
	paused = true
	cab.buttons.hide()
	cab.label.text = PARTNER[home]+" offers a trade    /    "+reward(c)
	cab.report.text = "Paused    •    Choose one"
	panel = HBoxContainer.new()
	cab.buttons.get_parent().add_child(panel)
	var ui = cab.game.desk
	var need: Array = c.missing(c.goal())
	var item := unit(home)
	var safe: String = "1    Keep 2 "+c.GOODS[home]+" now\n"+c.name_for(c.goal())+" needs %d"%need[home]
	var risk: String = "2    Risk it for 4 "+c.GOODS[item]+" and the contract\n"+TASK[home]+", then brake on gold"
	for i in 2:
		var b = ui.button(panel,[safe,risk][i],choose.bind(cab,i),ui.GREEN if i==0 else ui.RED)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	ui.button(panel,"Esc    Pass",choose.bind(cab,-1),ui.INK).focus_mode = Control.FOCUS_NONE

func choose(cab,i: int):
	if not paused: return
	paused = false
	panel.hide()
	panel.queue_free()
	cab.buttons.show()
	var s = cab.game.service
	accepted = i==1
	cab.report.text = "Next stop    /    "+cab.second_town
	if i==0:
		s.council.stock[home] += 2
		cab.label.text = PARTNER[home]+"    /    +2 "+s.council.GOODS[home]+" in stores"
		s.register.entries[0].notes.append(cab.label.text)
		cab.game.store_progress()
	else:
		cab.label.text = TASK[home]+", then brake on gold" if accepted else "Regular service"

func begin(cab):
	cab.pilot = preload("res://pilot_run.gd").new()
	cab.buttons.get_parent().add_child(cab.pilot)
	cab.buttons.get_parent().move_child(cab.pilot,1)
	cab.pilot.begin(cab)
	cab.seed_button.hide()

func award(s) -> String:
	var c = s.council
	if c.contract or not accepted: return ""
	c.contract = true
	c.stock[unit(home)] += 4
	var text: String = "+4 "+c.GOODS[unit(home)]+"    •    "+reward(c)
	s.register.entries[0].notes.append(text)
	c.report = text
	return text
