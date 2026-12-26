extends "res://tests/founders_week.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,true)
	var c = s.council
	var m = c.markets
	game.build_shop(4)
	m.prepare(c)
	m.supplier = 2
	m.best = m.targets[2].duplicate()
	var w = m.week
	var old = w.get_script().new()
	m.week = old
	old.prepare(c,m)
	m.week = w
	c.shift.restore_passes(c,[true,0,3,2,1,-3,"1"])
	assert(c.shift.passes==[-1,-1,-1,2,1,-1,-1])
	c.shift.restore_passes(c,[1,2,1,2,1,2,1])
	w.prepare(c,m)
	print("Before ",old.targets," after ",w.targets," access ",w.priority)
	var chosen := -1
	for i in 6:
		assert(w.targets[i]<=old.targets[i])
		if w.targets[i]<old.targets[i]: chosen = i
		for line in range(3,6):
			var permitted: bool = line==w.first[i] or c.MASK[line]&2 or c.MASK[line]&(1<<c.shift.passes[i])
			assert(bool(w.priority[i]&(1<<(line-3)))==permitted)
	assert(chosen>=0)
	game.refresh()
	ui.open("founders_week")
	await shot("passes-week")
	case_key(KEY_1+chosen)
	assert(m.job==chosen+6)
	await shot("passes-start")
	case_key(KEY_P)
	for i in w.targets[chosen]:
		case_key(KEY_H)
		assert(m.hint in range(6))
		case_key(KEY_1+m.hint)
	assert(m.solved())
	await shot("passes-plan")
	ui.close()
	var first_stop := true
	while m.job>=0:
		m.pending = m.plan.front()
		if m.pending>=3 and first_stop:
			assert(m.pending!=w.first[chosen])
			first_stop = false
		dispatch(s,m.pending)
		var resumed = reload_game(s).council
		assert(resumed.shift.passes==c.shift.passes)
		assert(resumed.markets.pack()==m.pack())
	assert(w.best[chosen]==w.targets[chosen])
	DirAccess.remove_absolute(slot)
	game.free()
	print("Packing passes tests passed")
	quit()
