extends "res://tests/town_plans.gd"

func audit():
	var tables := {}
	var total := 0
	var different := 0
	var longest := 0
	var extra := 0
	var savings := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for first in 3:
				for direction in [1,2]:
					var done := []
					for stage in 3:
						var town: int = (first+stage*direction)%3
						var costs := []
						for partner in 3:
							var key := [c.winter.wagons(c.built.count(0)),c.winter.wagons(c.built.count(1)),stage,town if stage==2 else -1,partner]
							if not tables.has(key):
								var y = preload("res://winter_freight.gd").new()
								y.supplied = done.duplicate()
								y.prepare(c)
								y.tariff(partner)
								assert(y.prices.size()==y.distances.size())
								tables[key] = y
							var w = tables[key]
							w.supplied = done.duplicate()
							var at: Array = w.initial(c,town)
							var n: int = w.distances[at]
							var price: int = w.prices[at]
							costs.append(price/w.TRAIN)
							savings = maxi(savings,n-price/w.TRAIN)
							longest = maxi(longest,price%w.TRAIN)
							if price%w.TRAIN>n: extra += 1
							assert(price/w.TRAIN<=n and price%w.TRAIN>=n)
							while at!=w.goal:
								var line: int = w.economical(at)
								assert(line>=0)
								at = w.step(at,line)
								price -= 1+(0 if line==partner else w.TRAIN)
								assert(price==w.prices[at])
							assert(price==0)
						done.append(town)
						if costs.min()!=costs.max(): different += 1
						total += 1
	print("Partner crew ",different," of ",total," deliveries change cost, up to ",savings," departures saved, ",extra," longer solutions, longest ",longest)
	assert(total==3456 and different>0 and extra>0 and longest<=18)

func run():
	if not render: audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.plans.partner = 0
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	ui.open("winter")
	press("Red Bluff")
	var board = ui.sheet.get_node("WinterBoard")
	assert(w.legal(w.tracks,0) and w.economical(w.tracks)==0 and w.prices[w.tracks]/w.TRAIN==3)
	case_key(KEY_H)
	assert(board.hint.text=="Try "+str(w.economical(w.tracks)+1))
	await capture("partner-guide")
	case_key(KEY_1)
	assert(w.can_shunt(c) and not w.credit)
	await capture("partner-crew")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	w.credit = true
	c.outings.begin(c,0)
	ui.open("winter")
	board = ui.sheet.get_node("WinterBoard")
	assert(board.prediction.extra==1 and board.shunt.text.contains("Gold possible") and board.shunt.tooltip_text)
	case_key(KEY_B)
	assert(not board.shunt.tooltip_text)
	case_key(KEY_B)
	await capture("partner-riders")
	var after: Array = w.preview()
	var day: int = s.day
	case_key(KEY_S)
	assert(w.tracks==after and not w.plan and not w.runs and w.credit and day==s.day)
	assert(c.outings.at==[0,0,0])
	var restored = reload_game(s).council
	assert(restored.winter.pack()==w.pack() and restored.plans.partner==0)
	w.credit = false
	for other in [1,2]:
		if not w.legal(w.tracks,other): continue
		case_key(KEY_1+other)
		case_key(KEY_S)
		assert(w.plan==[other])
		case_key(KEY_Z)
	ui.close()
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Partner crew tests passed")
	quit()
