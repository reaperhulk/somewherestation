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
	print("Service tests passed")
	quit()
