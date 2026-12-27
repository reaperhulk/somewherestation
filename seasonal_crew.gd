extends RefCounted

# The saved schedule belongs to the job. Permission to run it ends when
# the player leaves, interrupts a journey, or opens another screen.
var banner: Button
enum Duty { MAIL, FREIGHT, COACH, TOUR, MARKET, SPRING, MIXED, MESA }
var next_button: Button
var take_over := false
var next_label := ""
var duty := Duty.MAIL
var expected := 0
var total := 0
var switching := false
# Tail-relative slots keep an unexpected braking bonus in the pocket.
# This approval belongs to one uninterrupted run and is never saved.
var credit_slots := 0
var departures := 0
# Absolute departure number, zero based. This is a live instruction only.
var board_at := -1

func blocked(s) -> bool:
	return bool(s.done&3) or s.reminder()>=0 or s.parcels.handcar>=0 or s.district.pledge>=0 or s.album.selected>=0

func cancel():
	if not banner: return
	banner.hide()
	banner.queue_free()
	banner = null
	if next_button:
		next_button.hide()
		next_button.queue_free()
		next_button = null
	take_over = false
	board_at = -1
	expected = 0
	switching = false
	credit_slots = 0

func start(ui,service: Duty,use_yard := false,ride := -1,spend_credits := false):
	var c = ui.s.council
	if banner or ui.game.driver or ui.game.moving: return
	if service==Duty.TOUR:
		var t = c.tour
		if c.built.size()!=9 or t.legacy or c.finished() or not t.plan or t.replay(t.runs+t.plan)!=[9,9]: return
		total = t.plan.size()
		board_at = ride
	elif not c.finished(): return
	elif service in [Duty.MIXED,Duty.MESA]:
		var mixed = c.markets.mixed if service==Duty.MIXED else c.connections
		if not mixed.ready(c) or not mixed.plan or mixed.history.size()+mixed.plan.size()!=8: return
		total = mixed.plan.size()
	elif service==Duty.SPRING:
		if not c.outings.plan.ready(c): return
		total = c.outings.plan.steps.size()
	elif service==Duty.MARKET:
		if not c.markets.available(c) or not c.markets.solved(): return
		total = c.markets.plan.size()
	elif service==Duty.COACH:
		if not c.coach.available(c) or not c.coach.plan.complete(c): return
		total = c.coach.plan.steps.size()
	elif service==Duty.FREIGHT:
		if c.winter.job<0 or not c.winter.plan or c.winter.preview()!=c.winter.goal: return
		total = c.winter.plan.size()
	else:
		if c.mail.job<0 or not c.mail.plan or c.mail.trace(c.mail.plan).back()!=c.mail.END: return
		total = c.mail.plan.size()
	switching = service==Duty.FREIGHT and use_yard
	departures = 0
	credit_slots = 0
	if switching:
		var free: Array = c.winter.switches(c,spend_credits)
		if spend_credits:
			for i in free:
				if c.winter.plan[i]!=c.plans.partner: credit_slots |= 1<<(total-i-1)
		total -= free.size()
	duty = service
	banner = ui.button(ui,"",cancel,ui.INK)
	banner.focus_mode = Control.FOCUS_NONE
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 89
	banner.offset_bottom = 133
	var half := 364 if duty in [Duty.COACH,Duty.MARKET,Duty.MIXED,Duty.MESA] else 255
	banner.offset_left = -half
	banner.offset_right = half
	if duty in [Duty.TOUR,Duty.SPRING]:
		banner.offset_left = -476
		banner.offset_right = 268
		next_button = ui.button(ui,"D    Drive next",toggle_drive,ui.GREEN)
		next_button.focus_mode = Control.FOCUS_NONE
		next_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
		next_button.offset_top = 89
		next_button.offset_bottom = 133
		next_button.offset_left = 274
		next_button.offset_right = 476
	next_leg(ui)

func toggle_drive():
	if not next_button or next_button.disabled: return
	take_over = not take_over
	next_button.text = "D    Keep crew" if take_over else next_label
	next_button.modulate = Color("ffce78") if take_over else Color.WHITE

func next_leg(ui):
	if not banner: return
	var s = ui.s
	var c = s.council
	var plan: Array = [c.mail.plan,c.winter.plan,c.coach.plan.steps,c.tour.plan,c.markets.plan,c.outings.plan.steps,c.markets.mixed.plan,c.connections.plan][duty]
	# A changed switch leaves the job in place. Do not repeat a train
	# or run past a new story or a conflicting booking.
	var page: String = ["autumn_mail","winter","last_coach","council","market_days","spring_plan","mixed_shift","mesa_connections"][duty]
	if duty==Duty.SPRING:
		if not plan and expected==1 and ui.page=="":
			cancel()
			ui.open("excursions")
			return
		if not c.outings.plan.ready(c):
			cancel()
			return
	var shift = c.connections if duty==Duty.MESA else c.markets.mixed
	if duty in [Duty.MIXED,Duty.MESA]:
		if not shift.ready(c):
			cancel()
			return
		if not plan and expected==1 and ui.page=="":
			cancel()
			ui.open(page)
			return
	if duty==Duty.MARKET and not plan and c.markets.job<0 and expected==1 and ui.page=="":
		cancel()
		ui.open(page)
		return
	if duty==Duty.TOUR and not plan and c.finished() and expected==1 and ui.page=="":
		cancel()
		ui.open("council")
		return
	if not plan or (expected and plan.size()!=expected-1) or ui.page not in ["",page] or blocked(s):
		cancel()
		return
	var moved := false
	while switching and plan:
		var slot := 1<<(plan.size()-1)
		var paid := bool(credit_slots&slot)
		if not paid and plan.front()!=c.plans.partner: break
		var o = c.outings
		if o.host>=0 and not c.winter.freight_only(plan.front()) and o.riders(c,o.at,plan.front()): break
		if not c.winter.shunt(c): break
		credit_slots &= ~slot
		moved = true
	if moved:
		ui.game.play_effect(preload("res://audio/clack.wav"))
		ui.game.store_progress()
		ui.game.refresh()
		if not plan:
			cancel()
			ui.open("winter")
			return
	expected = plan.size()
	departures += 1
	var step: int = plan.front()
	if duty==Duty.MAIL and c.mail.parcels.handoff==1:
		cancel()
		c.mail.send(ui,step)
		return
	var caption: String
	if duty in [Duty.TOUR,Duty.SPRING]:
		if duty==Duty.TOUR and board_at==c.tour.runs.size() and not take_over:
			cancel()
			if not c.tour.meeting(c.tour.cursor) or step!=c.tour.next(c.tour.cursor,0):
				ui.open("council")
				return
			ui.chapter.board.choose(ui,step)
			var cab = ui.game.driver
			if cab:
				if cab.junction: cab.board_meeting = true
				elif c.tour.loading_crew()>=0: cab.visit_spring()
			return
		if take_over:
			cancel()
			ui.chapter.board.choose(ui,step)
			return
		next_button.disabled = expected==1
		next_label = "Last departure" if next_button.disabled else "D    Drive next · "+c.tour.ABBR[plan[1]]
		if board_at==c.tour.runs.size()+1:
			next_button.disabled = true
			next_label = "Boarding next"
		next_button.text = next_label
		next_button.tooltip_text = "" if next_button.disabled else "Take the controls on the next train to "+c.NAMES[plan[1]]+". Press D again to leave it with the crew."
		if duty==Duty.SPRING:
			var o = c.outings
			var seats: Array = o.riders(c,o.at,step)
			caption = c.NAMES[step]+"    /    %d groups"%seats.size() if seats.size()>1 else c.NAMES[step]+"    /    "+o.names(o.at,seats)
			banner.tooltip_text = o.names(o.at,seats)
		else: caption = c.NAMES[step]+"    /    "+c.tour.cargo(step)
	elif duty in [Duty.MIXED,Duty.MESA]:
		var ticket: int = shift.pair(shift.trace(c,shift.history),step)
		caption = c.NAMES[ticket/3]+" passengers    /    "+c.NAMES[ticket%3]+" freight"
	elif duty==Duty.MARKET:
		var m = c.markets
		caption = c.NAMES[step]+"  /  "+("Load "+m.GOODS[step] if step<3 else m.ORDERS[m.job][step-3])
	elif duty==Duty.COACH:
		var w = c.coach
		var riders: String = w.riders(w.choices(c,w.state)[step])
		caption = ("Relief" if step&16 else "Main")+"    •    "+riders+" → "+w.STOPS[step%4]
	else: caption = c.NAMES[step]
	banner.text = "%d/%d    %s    •    3×    /    Esc   Stop after this trip"%[departures,total,caption]
	if duty in [Duty.TOUR,Duty.SPRING]: banner.text = "%d/%d   %s   •   3×   /   Esc   Stop at depot"%[departures,total,caption]
	if board_at>=0:
		banner.text = "Crew %d/%d    •    Board #%d    •    %s    /    Esc   Stop at depot"%[departures,total,board_at+1,c.NAMES[step]]
	match duty:
		Duty.COACH: c.coach.send(ui,step)
		Duty.FREIGHT,Duty.TOUR,Duty.SPRING: ui.chapter.board.choose(ui,step)
		Duty.MAIL: c.mail.send(ui,step)
		Duty.MARKET: c.markets.send(ui,step)
		Duty.MIXED,Duty.MESA: shift.drive(ui)
	if ui.game.driver: ui.game.driver.delegate()
	else: cancel()
