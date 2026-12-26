extends "res://tests/early_services.gd"

func fits():
	var panel = ui.sheet.get_parent()
	assert(panel.size.y<=720 and panel.size.x<=1280)

# Replay every shorter sequence on a fresh council without the hint
# search's state merging or route preferences.
func shorter(s,plan):
	var probe = plan.get_script().new()
	probe.today = plan.today
	probe.town = plan.town
	probe.target = plan.target
	for length in range(1,plan.route.size()):
		for sequence in int(pow(6,length)):
			var code: int = sequence
			probe.route = []
			for i in length:
				var line := code%6
				if probe.today and probe.Early.platform(s,line,probe.town): break
				probe.route.append(line)
				code /= 6
			if probe.route.size()!=length: continue
			if probe.today and s.town_lamps and probe.lamps(s)!=7: continue
			if not probe.rehearsal(s).missing(probe.target).max(): return true
	return false

func check_paths(s,guide):
	var plans = s.council.plans
	var runs := 0
	var changed := 0
	var baseline := []
	var fastest := 99
	for early in [false,true]:
		for partner in range(-1,3):
			plans.partner = partner
			for links in [0,7]:
				plans.links = links
				guide.today = early
				guide.fill_starts(ui)
				for i in 6:
					var plan = guide.starts[i]
					var c = plan.rehearsal(s)
					assert(not c.missing(plan.target).max() and not shorter(s,plan))
					assert(not early or plan.lamps(s)==7)
					assert(plan.town!=plan.target and plan.town==i/2)
					if partner<0 and not links: baseline.append(plan.route)
					if plan.route!=baseline[int(early)*6+i]:
						print("Changed ",early," ",partner," ",i," ",baseline[int(early)*6+i]," to ",plan.route)
						changed += 1
					fastest = mini(fastest,plan.route.size())
					runs += 1
	print("Routes ",runs," changed ",changed," fastest ",fastest)
	assert(runs==96 and changed>0)
	plans.partner = -1
	plans.links = 0

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = start()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	game.build_shop(2)
	game.refresh()
	var guide = ui.chapter.board.guide
	var before: Array = c.pack().duplicate(true)
	var stamps: Array = s.stamps.duplicate()
	if not render: check_paths(s,guide)
	ui.open("council")
	await capture("six-homes")
	fits()
	case_key(KEY_C)
	assert(ui.page=="six_starts" and guide.today and guide.starts.size()==6)
	await capture("six-today")
	fits()
	case_key(KEY_T)
	assert(not guide.today)
	await capture("six-night")
	fits()
	for i in 6:
		case_key(KEY_1+i)
		assert(ui.page=="home_preview" and guide.town==i/2)
		assert(guide.route==guide.starts[i].route and guide.target==guide.starts[i].target)
		assert(not guide.rehearsal(s).missing(guide.target).max())
		case_key(KEY_Z)
		assert(guide.route.size()+1==guide.starts[i].route.size())
		case_key(KEY_ESCAPE)
		assert(ui.page=="six_starts" and not guide.today)
	case_key(KEY_ESCAPE)
	assert(ui.page=="council" and c.pack()==before and s.stamps==stamps)
	s.stamps = [2,0,0]
	press("C    Compare")
	await capture("six-locked")
	fits()
	case_key(KEY_4)
	guide.confirm(ui)
	assert(c.home<0)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	s.stamps = stamps
	ui.open("council")
	case_key(KEY_C)
	case_key(KEY_5)
	var route: Array = guide.route.duplicate()
	await capture("six-preview")
	press("Confirm permanent home")
	assert(c.home==2 and c.goal()==0 and c.morning==route and not guide.starts)
	assert(reload_game(s).council.morning==route)
	for line in route: trip(line)
	assert(not c.morning and not c.missing(0).max())
	DirAccess.remove_absolute(slot)
	game.free()
	print("Six starts tests passed")
	quit()
