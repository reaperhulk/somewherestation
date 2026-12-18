extends SceneTree

func _init():
	var s = preload("res://service.gd").new()
	assert(not s.improve())
	for trip in 10:
		assert(s.dispatch() == 0)
		for task in 3:
			assert(s.serve(task))
			assert(not s.serve(task))
		assert(s.dispatch() > 0)
		s.improve()
	assert(s.level == 4 and s.day == 11 and not s.improve())
	var slot := "user://test-station.cfg"
	assert(s.serve(2))
	assert(s.save_game(slot,2)==OK)
	var saved_funds = s.funds
	s = preload("res://service.gd").new()
	assert(s.restore(slot)==2)
	assert(s.day==11 and s.level==4 and s.funds==saved_funds and s.done==4)
	assert(s.save_game(slot,0)==OK)
	assert(s.restore(slot)==0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	print("Service tests passed")
	quit()
