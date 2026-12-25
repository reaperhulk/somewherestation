extends RefCounted

# The saved schedule belongs to the job. Permission to run it ends when
# the player leaves, interrupts a journey, or opens another screen.
var banner: Button
var freight := false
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

func start(ui,winter: bool,use_yard := false):
	var c = ui.s.council
	if banner or not c.finished() or ui.game.driver or ui.game.moving: return
	if winter:
		if c.winter.job<0 or not c.winter.plan or c.winter.preview()!=c.winter.goal: return
		total = c.winter.plan.size()
	else:
		if c.mail.job<0 or not c.mail.plan or c.mail.trace(c.mail.plan).back()!=c.mail.END: return
		total = c.mail.plan.size()
	switching = winter and use_yard
	departures = 0
	if switching: total -= c.winter.switches(c).size()
	freight = winter
	banner = ui.button(ui,"",cancel,ui.INK)
	banner.focus_mode = Control.FOCUS_NONE
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 89
	banner.offset_bottom = 133
	banner.offset_left = -255
	banner.offset_right = 255
	next_leg(ui)

func next_leg(ui):
	if not banner: return
	var s = ui.s
	var c = s.council
	var plan: Array = c.winter.plan if freight else c.mail.plan
	# A changed switch leaves the job in place. Do not repeat a train
	# or run past a new story or a conflicting booking.
	var page := "winter" if freight else "autumn_mail"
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
	var line: int = plan.front()
	banner.text = "%d/%d    %s    •    3×    /    Esc   Stop after this trip"%[departures,total,c.NAMES[line]]
	if freight: ui.chapter.board.choose(ui,line)
	else: c.mail.send(ui,line)
	if ui.game.driver: ui.game.driver.delegate()
	else: cancel()
