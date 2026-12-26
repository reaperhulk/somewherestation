extends "res://tests/tour_crew.gd"

func survey():
	var stories := {}
	var book = preload("res://tour_stories.gd")
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var t = c.tour
			t.prepare(c)
			for kind in 2:
				if kind: t.restart(true)
				var visitors := {}
				for i in 18:
					if c.finished(): break
					var line: int = t.recommended()
					assert(t.arrive(c,line))
					for seat in t.aboard:
						var story: String = [book.GUEST,book.LOAD][seat[2]][seat[0]][seat[1]]
						assert(story not in visitors)
						visitors[story] = true
						stories[story] = true
				assert(visitors.size()==18)
	assert(stories.size()==36)

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,2,1,0,1,2,0]
	c.yard.host = 1
	c.first.seals = 5
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	ui.open("council")
	for kind in 2:
		if kind: press("Guild express")
		var photographed := []
		var seen := [[],[]]
		var single := [false,false]
		while not c.finished():
			var line: int = t.recommended()
			var loadout: String = t.cargo(line)
			ui.chapter.board.choose(ui,line)
			var cab = game.driver
			assert(cab)
			for i in 500:
				if not cab.junction: break
				game._process(.03)
			assert(cab.spring_seats and cab.spring_seats==t.aboard)
			if t.aboard.size()==1: single[t.aboard[0][2]] = true
			var pos: float = cab.metres
			var near: float = game.camera.near
			case_key(KEY_P)
			var view = cab.spring_view
			assert(view and view.tour and view.chosen==0 and view.stage_ticket<0)
			for i in t.aboard.size():
				if i: case_key(KEY_RIGHT)
				var seat: Array = t.aboard[i]
				var title: String = (t.GUESTS if not seat[2] else t.FREIGHT)[seat[0]][seat[1]]
				assert(title in loadout and title in view.controls.get_child(i).text)
				assert(view.chosen==i and cab.label.text not in seen[seat[2]])
				seen[seat[2]].append(cab.label.text)
				for tick in 6: game._process(.04)
				assert(cab.metres==pos)
				if t.runs.size()==1 and not kind: await capture("tour-agent" if i else "tour-guest")
				if not kind and seat[2] and seat[0] not in photographed:
					photographed.append(seat[0])
					if seat[0]!=1: await capture("tour-bluff" if not seat[0] else "tour-bend")
				assert(view.get_child_count()==4)
				if render: assert(view.controls.get_parent().get_global_rect().end.x<=1280)
			case_key(KEY_P)
			assert(not cab.spring_view and game.camera.near==near and cab.buttons.visible)
			finish_leg()
			ui.open("council")
		assert(seen[0].size()==9 and seen[1].size()==9 and single==[true,true])
		assert(not reload_game(s).council.tour.aboard)
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Tour guests tests passed")
	quit()
