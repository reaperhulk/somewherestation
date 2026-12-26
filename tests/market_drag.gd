extends "res://tests/market_days.gd"
func click(pos: Vector2,down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event,true)


func move(pos: Vector2,relative: Vector2):
	var event := InputEventMouseMotion.new()
	event.position = pos
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event,true)

func pull(from: Vector2,to: Vector2):
	click(from,true)
	move(from+Vector2(0,16),Vector2(0,16))
	move(to,to-from-Vector2(0,16))
	assert(root.gui_is_dragging())

func rack():
	for i in 3: await process_frame
	return ui.sheet.get_node("MarketWagon")

func order(name: String) -> Vector2:
	for b in ui.sheet.find_children("*","Button",true,false):
		if name in b.text: return b.get_global_rect().get_center()
	assert(false)
	return Vector2.ZERO

func check_bays():
	var m = preload("res://market_days.gd").new()
	var checks := 0
	m.sizes = [1,2,3]
	for code in 243:
		var at := [0]
		var n: int = code
		for i in 5:
			at.append(n%3)
			n /= 3
		for day in 6:
			for direct in [-1,0,1,2]:
				m.direct = direct
				for line in 6:
					var removed := []
					var next: Array = m.step(day,1,at,line,removed)
					if not next: continue
					var expected := []
					if line<3: expected = range(m.sizes[line])
					else:
						var need := [0,0,0]
						var bill: int = m.BILLS[day][line-3]
						need[m.PAIRS[line-3][0]] = bill/10
						need[m.PAIRS[line-3][1]] = bill%10
						for i in 5:
							if need[at[i+1]]>0:
								expected.append(i)
								need[at[i+1]] -= 1
					assert(removed==expected)
					checks += 1
	print("Verified ",checks," full wagon previews")

func run():
	if not render: check_bays()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	var m = c.markets
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		assert(not m.available(c))
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	assert(m.available(c))
	game.build_shop(4)
	game.refresh()
	assert(ui.chapter.keys.front()==-19)
	case_key(KEY_1)
	assert(ui.page=="market_days")
	case_key(KEY_3)
	case_key(KEY_1)
	case_key(KEY_P)
	assert(m.editing and not m.plan)
	for i in [1,0]:
		var w = await rack()
		var pos: Vector2 = w.get_global_rect().get_center()
		var pickup: Vector2 = w.pickups[i].get_global_rect().get_center()
		var old: Array = m.pack().duplicate(true)
		pull(pickup,pos)
		assert(w.loading==i and m.pack()==old)
		click(pos,false)
		assert(m.plan==old[7]+[i])
	var w = await rack()
	assert(w.end==[0,1,1,1,0,0] and w.orders[3]==[0,1,3])
	var point: Vector2 = w.global_position+Vector2(216,24)
	var local: Vector2 = w.pickups[2].get_global_rect().get_center()
	pull(local,point)
	assert(w.removed==[0] and w.after==[0,1,1,0,0,2])
	await capture("freight-overflow")
	move(Vector2(12,12),Vector2(12,12)-point)
	click(Vector2(12,12),false)
	assert(m.plan==[1,0])
	var bad := order("Sun shades")
	pull(point,bad)
	click(bad,false)
	assert(m.plan==[1,0])
	var target := order("Lunch pails")
	pull(point,target)
	assert(w.removed==[0,1,3] and w.after==[1,1,0,2])
	await capture("freight-ship")
	click(target,false)
	assert(m.plan==[1,0,3] and m.state==[0] and not game.driver)
	assert(reload_game(s).council.markets.plan==m.plan)
	w = await rack()
	assert(w.before==[1,1,0,2] and w.ticket<0)
	await capture("freight-dropped")
	case_key(KEY_Z)
	assert(m.plan==[1,0])
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Market drag tests passed")
	quit()
