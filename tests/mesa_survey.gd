extends "res://tests/town_plans.gd"

func check_routes():
	var survey = preload("res://mesa_survey.gd").new()
	var drafts := 0
	var offers := 0
	for home in 3:
		var paths := []
		for path in 64:
			var sites := []
			for i in 6:
				sites.append((home+1+((path>>i)&1))%3)
				if i%2: sites.append(home)
			paths.append(sites)
		for draft in paths:
			for n in 9:
				survey.compare(home,draft,n)
				drafts += 1
				var best := {}
				for option in paths:
					if option.slice(0,n)!=draft.slice(0,n): continue
					var stops := []
					var count := [0,0,0]
					var cost := 0
					for i in 9:
						count[option[i]] += 1
						if count[option[i]]==2: stops.append(option[i])
						if option[i]!=draft[i]: cost += 1
					var key := [stops,count.find(count.max()) if count.max()>=4 else -1]
					best[key] = mini(cost,best.get(key,7))
				if not n: assert(survey.choices.size()==6 and best.size()==12)
				for row in survey.choices:
					for offer in row.plans:
						var key := [row.stops,offer.rack]
						assert(offer.sites.slice(0,n)==draft.slice(0,n))
						assert(best[key]==offer.changes.size())
						for j in row.stops.size():
							var town: int = row.stops[j]
							assert(offer.sites.slice(0,offer.dates[j]).count(town)==2 and offer.sites[offer.dates[j]-1]==town)
						best.erase(key)
						offers += 1
				assert(not best)
	print("Mesa surveys ",drafts," drafts, ",offers," nearest layouts")

func shot(title: String):
	await capture(title)
	if not render: return
	var paper = ui.sheet.get_parent()
	assert(root.get_visible_rect().encloses(paper.get_global_rect()),str(title," ",paper.get_global_rect()))
	if ui.page=="atlas":
		var chart = ui.sheet.get_child(2)
		for item in chart.links:
			assert(chart.get_global_rect().encloses(item.get_global_rect()),item.text)
			for other in chart.links:
				if item!=other: assert(not item.get_global_rect().intersects(other.get_global_rect()),item.text+" overlaps "+other.text)

func run():
	if not render: check_routes()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var p = ui.chapter.board.planner
	case_key(KEY_A)
	assert(ui.page=="atlas" and not ui.sheet.get_child(2).show_mesa)
	case_key(KEY_A)
	assert(c.found(s,2))
	case_key(KEY_A)
	await shot("atlas-survey")
	case_key(KEY_M)
	assert(ui.page=="mesa_survey")
	await shot("atlas-routes")
	var initial = p.draft.duplicate()
	var wide := -1
	for i in p.survey.choices.size():
		if p.survey.choices[i].plans.size()==3: wide = i
	assert(wide>=0)
	case_key(KEY_1+wide)
	await shot("atlas-bays")
	case_key(KEY_3)
	assert(ui.page=="works_plan" and p.draft!=initial and not c.sites)
	await shot("atlas-review")
	var edited: Array = p.draft.duplicate()
	case_key(KEY_Z)
	assert(p.draft==initial)
	case_key(KEY_V)
	assert(ui.page=="mesa_survey")
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan")
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas" and not c.sites)
	case_key(KEY_V)
	case_key(KEY_1+wide)
	case_key(KEY_3)
	press("Save building order")
	assert(c.sites==edited and ui.page=="atlas")
	assert(reload_game(s).council.sites==edited)
	assert(root.gui_get_focus_owner().name=="MesaReview")
	await shot("atlas-plan")
	ui.close()
	for i in 9:
		var town: int = c.goal()
		c.stock = c.price(town)
		assert(c.invest(s,town,solve(town,c.built.count(town)/2) if c.needs_job(town) else null))
		game.build_shop(4)
		game.refresh()
		case_key(KEY_A)
		var chart = ui.sheet.get_child(2)
		assert(chart.mesa==game.MesaLine.itinerary(edited))
		assert(chart.operating==game.MesaLine.itinerary(c.built).size())
		if i==4:
			await shot("atlas-building")
			press("1    "+game.MesaLine.NAMES[chart.mesa[0]])
			assert(ui.page=="mesa_line" and root.gui_get_focus_owner().name=="MesaStop0")
			case_key(KEY_ESCAPE)
			assert(ui.page=="atlas")
		if i<8: ui.close()
	await shot("atlas-service")
	press("Try First delivery")
	var m = game.mesa_line
	assert(m.yard and c.cable.job==0)
	case_key(KEY_H)
	case_key(KEY_1+c.cable.hint()%4)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas")
	await shot("atlas-resume")
	press("Resume First delivery")
	assert(m.yard and c.cable.history.size()==1)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	case_key(KEY_A)
	assert(ui.page=="")
	s.bluff_street.dates = [3,4,5,6,7]
	s.mailbag.post.dates = [1,2,3,4]
	case_key(KEY_A)
	await shot("atlas-full")
	case_key(KEY_M)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas" and root.gui_get_focus_owner().name=="MesaTimetable")
	DirAccess.remove_absolute(slot)
	game.free()
	print("Mesa survey tests passed")
	quit()
