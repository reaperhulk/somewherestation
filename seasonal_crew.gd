extends RefCounted

# The saved schedule belongs to the job. Permission to run it ends when
# the player leaves, interrupts a journey, or opens another screen.
var banner: Button
enum Duty { MAIL, FREIGHT, COACH }
var duty := Duty.MAIL
var expected := 0
var total := 0
var switching := false
var departures := 0

func cancel():
	if not banner: return
	banner.hide()
	banner.queue_free()
	banner = null
	expected = 0
	switching = false

func start(ui,service: Duty,use_yard := false):
	var c = ui.s.council
	if banner or not c.finished() or ui.game.driver or ui.game.moving: return
	if service==Duty.COACH:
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
	if switching: total -= c.winter.switches(c).size()
	duty = service
	banner = ui.button(ui,"",cancel,ui.INK)
	banner.focus_mode = Control.FOCUS_NONE
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 89
	banner.offset_bottom = 133
	var half := 364 if duty==Duty.COACH else 255
	banner.offset_left = -half
	banner.offset_right = half
	next_leg(ui)

func next_leg(ui):
	if not banner: return
	var s = ui.s
	var c = s.council
	var plan: Array = [c.mail.plan,c.winter.plan,c.coach.plan.steps][duty]
	# A changed switch leaves the job in place. Do not repeat a train
	# or run past a new story or a conflicting booking.
	var page: String = ["autumn_mail","winter","last_coach"][duty]
	if not plan or (expected and plan.size()!=expected-1) or ui.page not in ["",page] or s.done&3 or s.reminder()>=0 or s.parcels.handcar>=0 or s.district.pledge>=0 or s.album.selected>=0:
		cancel()
		return
	var free: Array = c.winter.switches(c) if switching else []
	if 0 in free:
		for i in free.size():
			if free[i]!=i or not c.winter.shunt(c): break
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
	var caption: String
	if duty==Duty.COACH:
		var w = c.coach
		var riders: String = w.riders(w.choices(c,w.state)[step])
		caption = ("Relief" if step>=16 else "Main")+"    •    "+riders+" → "+w.STOPS[step%4]
	else: caption = c.NAMES[step]
	banner.text = "%d/%d    %s    •    3×    /    Esc   Stop after this trip"%[departures,total,caption]
	match duty:
		Duty.COACH: c.coach.send(ui,step)
		Duty.FREIGHT: ui.chapter.board.choose(ui,step)
		Duty.MAIL: c.mail.send(ui,step)
	if ui.game.driver: ui.game.driver.delegate()
	else: cancel()
