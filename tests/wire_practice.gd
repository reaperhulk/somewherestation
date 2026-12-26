extends "res://tests/home_guide.gd"

func inspect_board(maker: int,watch: int):
	var sample = ui.sheet.find_child("WireSample",true,false)
	assert(sample.mechanism==maker and sample.pairs.size()==5+2*watch)
	assert(sample.solutions and sample.goal!=sample.start)
	case_key(KEY_2)
	case_key(KEY_H)
	assert(sample.hint>=0)
	if maker==0:
		await capture("rods-%d"%watch)
		if render: fits()
	for step in 9:
		if sample.hint<0: break
		case_key(KEY_1+sample.hint)
		case_key(KEY_H)
	assert(sample.setting in sample.solutions and sample.distance(sample.setting)==sample.par)
	print("Wire practice ",maker," watch ",watch," par ",sample.par)
	case_key(KEY_X)
	assert(not sample.setting)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var c = s.council
	var p = ui.chapter.board.planner
	for town in 3:
		p.base = town
		p.draft = []
		p.fill(1)
		var original: Array = p.draft.duplicate()
		ui.open("works_plan")
		if town==2:
			await capture("rods-plan")
			if render: fits()
		case_key(KEY_W)
		assert(ui.page=="wire_practice")
		for watch in [1,2]:
			await inspect_board((town+1)%3,watch)
			case_key(KEY_D)
			await inspect_board((town+2)%3,watch)
			assert(p.draft==original)
			if watch==1: case_key(KEY_W)
		case_key(KEY_P)
		assert(ui.page=="works_plan" and p.draft[6]==(town+2)%3)
		assert(c.home<0 and not c.built and not c.midnight.visits)
		case_key(KEY_Z)
		assert(p.draft==original)
	c.home = 2
	c.built = p.draft.slice(0,4)
	case_key(KEY_W)
	case_key(KEY_D)
	assert(not p.wire.compare)
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and p.draft.slice(0,4)==c.built)
	game.free()
	print("Wire practice tests passed")
	quit()
