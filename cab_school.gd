extends "res://cab_teacher.gd"

# The first pickup sets the course. Railways opened without a flag use
# their permanent home. A second instructor needs a local workshop pair.
const Feeder = preload("res://feeder.gd")
var partner := -1
var qualified := false
var lead := -1

static func principal(s) -> int:
	var founder := Flags.founder(s)
	return founder if founder>=0 else s.council.home

static func eligible(s) -> bool:
	return s.celebrated and s.council.home>=0

static func restore(s,bits):
	if not eligible(s) or not bits is int or bits not in range(8): return
	var base := principal(s)
	if not bits&(1<<base): return
	for i in 3:
		if i==base or s.council.built.count(i)>=2: s.cab_grades |= bits&(1<<i)

static func active(s,pair := []) -> int:
	if not pair: pair = s.manifest
	var base: int = s.cab_teacher()
	if base>=0 and base in pair: return base
	var passenger: int = pair[0]
	if passenger>=0 and s.cab_grades&(1<<passenger):
		if passenger==pair[1] or s.council.built.count(passenger)>=4: return passenger
	return -1

static func blocked(s) -> bool:
	var c = s.council
	return s.done&3 or s.district.pledge>=0 or s.album.selected>=0 or s.parcels.handcar>=0 or s.reminder()>=0 or c.outings.host>=0 or c.markets.job>=0 or c.winter.job>=0 or c.coach.job>=0 or c.morning or (c.built.size()==9 and not c.finished())

static func page(ui):
	var s = ui.s
	var c = s.council
	var base := principal(s)
	ui.heading("Cab school    /    "+s.TOWNS[base])
	ui.copy("Two stops on one paid train. At the first, follow "+PEOPLE[base]+"’s lesson. At the second, help a local crew qualify. Drive both stops yourself.").custom_minimum_size.x = 770
	var status := "Learn" if s.cab_teacher()<0 else "Earned"
	ui.label(ui.sheet,PEOPLE[base]+"    •    "+GOALS[base],19,ui.RED,true)
	ui.copy(status+"    /    "+PRIZES[base]+" on every train carrying "+s.TOWNS[base]+" passengers or freight. This takes priority on shared trains.")
	for i in 3:
		if i==base: continue
		var n: int = c.built.count(i)
		var line: int = c.orders.corridor(c,base,i)
		var state := "Trained" if s.cab_grades&(1<<i) else "Ready" if n>=2 else "Needs %d more workplace"%(2-n)+("s" if n==0 else "")
		ui.label(ui.sheet,"%s    /    %d %s    •    %s"%[s.TOWNS[i],n,"workplace" if n==1 else "workplaces",state],18,ui.GREEN,true)
		ui.copy(PEOPLE[i]+"    •    "+GOALS[i]+"    /    "+PRIZES[i])
		var goal := "Both lessons" if n>=2 else "First lesson only"
		var route: String = ["Red Bluff → Cottonwood","Red Bluff → Silver Bend","Silver Bend → Cottonwood"][line-3]
		var btn = ui.button(ui.sheet,"%d    %s    /    %s    •    %s"%[i+1,c.NAMES[line],route,goal],drive.bind(ui,i),ui.GREEN)
		btn.disabled = blocked(s) or (n<2 and s.cab_teacher()>=0)
	ui.copy("Finish the current booking or service to drive." if blocked(s) else "Two workplaces let a trained crew run its local. Four also cover its passengers with another town’s freight.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if Feeder.available(s):
		ui.button(row,"R    Feeder trains",ui.open.bind("feeders"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Work orders",ui.open.bind("work_orders"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func drive(ui,i: int):
	var s = ui.s
	if ui.page!="cab_school" or not eligible(s) or blocked(s) or ui.game.moving: return
	var base := principal(s)
	if i not in range(3) or i==base or (s.council.built.count(i)<2 and s.cab_teacher()>=0): return
	ui.chapter.depart(3*base+i)
	var cab = ui.game.driver
	if not cab or not cab.junction or cab.second_town=="": return
	cab.school = new()
	cab.school.lead = base
	cab.school.partner = i
	cab.choose(2)

func start(cab):
	town = lead
	if town==2 or partner==2:
		cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
		whistle_button = cab.buttons.get_child(-1)

func next_stop(cab):
	reset()
	town = partner if qualified and cab.game.service.council.built.count(partner)>=2 else -1

func display(cab,aim: float):
	cab.scale_line.survey = town==0
	if whistle_button: whistle_button.visible = town==2 and not called and cab.waiting<=0.
	if town<0 or cab.waiting>0.: return
	cab.label.text = cab.destination+"    /    "+("Brake now" if absf(aim)<=(.25 if town==0 else cab.TOLERANCE) else "Brake in blue" if town==0 else "Brake on gold")+"    •    "+("Second lesson" if cab.second_leg else "First lesson")
	if cab.lever==cab.Lever.BRAKE: cab.label.text = cab.destination+"    /    "+("Hold the brake" if cab.speed>0. else "↑ Power to roll closer")
	cue(cab,aim)

func settle(cab,gap: float) -> String:
	if town<0: return ""
	var s = cab.game.service
	if not passed(gap): return PEOPLE[town]+"    •    Try again at cab school"
	qualified = true
	var prize: String = s.TOWNS[town]+"    •    "+PRIZES[town]
	if s.cab_grades&(1<<town) or s.cab_teacher()==town:
		return PEOPLE[town]+"    •    Lesson passed"
	s.cab_grades |= (1<<town)|(1<<lead)
	s.register.entries.front().notes.append("Cab school    /    "+prize)
	return prize
