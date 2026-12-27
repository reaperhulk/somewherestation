extends "res://tests/tour_crew.gd"

func survey():
	var stories := {}
	var replies := {}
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
					var match_slot: int = t.reunions.match_bit(t,t.cursor,line)
					assert(t.arrive(c,line))
					assert(t.reunion_aboard()==bool(match_slot))
					if match_slot:
						assert(t.reunions.earned&match_slot)
						var guest: Array = t.aboard.front()
						for sentence in book.REUNION[guest[0]][guest[1]]: replies[sentence] = true
					for seat in t.aboard:
						var story: String = [book.GUEST,book.LOAD][seat[2]][seat[0]][seat[1]]
						assert(story not in visitors)
						visitors[story] = true
						stories[story] = true
				assert(visitors.size()==18)
	assert(stories.size()==36)
	assert(replies.size()==36)
	print("Saw ",replies.size()," lines of reunion dialogue on recommended routes")
	for town in 3:
		for rank in 6: assert(book.REUNION[town][rank].size()==2)

func run():
	profile_turns()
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
	var meetings := 0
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
				var story: String = cab.label.text
				case_key(KEY_R)
				assert(view.reading_pin and cab.label.text==c.STORY[seat[0]][seat[1]] and c.WORKS[seat[0]][seat[1]] in cab.report.text)
				if t.aboard.size()==1:
					case_key(KEY_RIGHT)
					assert(view.reading_pin)
				case_key(KEY_R)
				assert(not view.reading_pin and cab.label.text==story)
				seen[seat[2]].append(cab.label.text)
				for tick in 6: game._process(.04)
				assert(cab.metres==pos)
				if t.runs.size()==1 and not kind: await capture("tour-agent" if i else "tour-guest")
				if not kind and seat[2] and seat[0] not in photographed:
					photographed.append(seat[0])
					if seat[0]!=1: await capture("tour-bluff" if not seat[0] else "tour-bend")
				assert(view.get_child_count()==4)
				if render: assert(view.controls.get_parent().get_global_rect().end.x<=1280)
			assert(view.reunion_pair==t.reunion_aboard())
			if view.reunion_pair:
				meetings += 1
				var guest: Array = t.aboard.front()
				assert(view.voices==[0,1])
				for i in 2:
					case_key(KEY_3)
					for tick in 14: game._process(.04)
					assert(cab.metres==pos and view.speaker==i)
					assert(cab.label.text==view.Stories.REUNION[guest[0]][guest[1]][i])
					assert("Spring seat reserved" in cab.report.text)
					case_key(KEY_R)
					assert(view.reading_pin)
					case_key(KEY_R)
					assert(view.speaker==i and cab.label.text==view.Stories.REUNION[guest[0]][guest[1]][i])
					if meetings==1: await capture("tour-reunion-%d"%i)
					if meetings==1 and not i and render and "--profile" in OS.get_cmdline_user_args(): await profile_view(view)
					assert(view.controls.get_parent().get_global_rect().end.x<=1280)
				case_key(KEY_1)
				assert(view.speaker<0 and view.pact_button.text=="3    Spring seat")
			case_key(KEY_P)
			assert(not cab.spring_view and game.camera.near==near and cab.buttons.visible)
			finish_leg()
			ui.open("council")
		assert(seen[0].size()==9 and seen[1].size()==9 and single==[true,true])
		assert(not reload_game(s).council.tour.aboard)
	assert(meetings>0)
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Tour guests tests passed")
	quit()

# Exercise every casting, including replies interrupted while both figures
# are turning. The reference applies the relief to each finished piece.
func profile_turns():
	var pieces := 0
	var turns := 0
	var frames := 0
	for town in 3:
		for rank in 6:
			var v = preload("res://spring_windows.gd").new()
			v.tour = true
			v.reunion_pair = true
			v.build([[town,rank,0],[town,rank,1]])
			for length in [9,16,84]:
				v.start_angles.assign(v.angles)
				v.start_heights.assign(v.heights)
				v.speaker = 1 if v.speaker==0 else 0
				v.conversation_time = 0.
				for frame in length:
					var prior: Array = v.angles.duplicate()
					v.wave(1./60.)
					frames += 1
					for i in 2:
						if prior[i]==v.angles[i]: continue
						turns += 1
						pieces += v.carvings[i].size()
						if not render: continue
						var angle: Vector2 = v.angles[i]
						var neck := Vector3(-.57+.38*i,1.13+.545*.704,0.)
						var spin := Basis(Vector3.UP,angle.x)*Basis(Vector3.RIGHT,angle.y)
						var turn := Transform3D(spin,neck-spin*neck)
						for part in v.carvings[i]:
							var actual: Transform3D = v.batches[part[0]].get_instance_transform(part[1])
							assert(actual.is_equal_approx(v.relief(turn*part[2])))
					if render:
						for i in 2:
							if not v.lifting[i]: continue
							var arm: Array = v.gestures[i]
							var shoulder: Vector3 = arm[1]*Vector3(0,.5,0)
							var direction := signf(arm[3].origin.x-shoulder.x)
							var time: float = v.phase*(5.7+.39*i)+i
							var height: float = v.heights[i]
							var spin := Basis(Vector3.BACK,direction*height*(.09+.132*sin(time)))*Basis(Vector3.RIGHT,-2.35*height)
							var motion := Transform3D(spin,shoulder-spin*shoulder)
							var sleeve: Transform3D = arm[1].scaled_local(Vector3(1.,1.-.27*height,1.)).translated(Vector3.UP*.024*height)
							assert(v.batches[1].get_instance_transform(arm[0]).is_equal_approx(v.relief(motion*sleeve)))
							assert(v.batches[2].get_instance_transform(arm[2]).is_equal_approx(v.relief(motion*arm[3].translated(Vector3.UP*.048*height))))
			assert(not v.lifting.has(true))
			v.free()
	assert(pieces>turns*8 and turns>0)
	print("Reunion frames ",frames," head relief products ",pieces," -> ",turns)

func profile_view(view):
	var saved: int = game.quality
	for level in 3:
		game.quality = level
		game.configure()
		game.update_view()
		var stats := []
		for shown in [false,true]:
			view.visible = shown
			for frame in 4: await RenderingServer.frame_post_draw
			var counts := []
			for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					counts.append(root.get_render_info(kind,metric))
			stats.append(counts)
		print("Reunion ",level," ",stats)
		assert(stats[1][0]-stats[0][0]==4 and stats[0].slice(2)==stats[1].slice(2))
	game.quality = saved
	game.configure()
	game.update_view()
