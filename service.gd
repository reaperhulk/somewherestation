extends RefCounted

const TASKS = ["Board passengers", "Load freight", "Fill tender"]
const PROJECTS = ["Freight office", "General store", "Hotel", "Main Street lamps"]
const COSTS = [16, 30, 45, 60]
var day := 1
var funds := 0
var level := 0
var done := 0

func serve(index: int) -> bool:
	if index < 0 or index >= TASKS.size() or done & (1 << index):
		return false
	done |= 1 << index
	return true

func dispatch() -> int:
	if done != 7:
		return 0
	var revenue := 16 + 4 * level
	funds += revenue
	day += 1
	done = 0
	return revenue

func improve() -> bool:
	if level >= COSTS.size() or funds < COSTS[level]:
		return false
	funds -= COSTS[level]
	level += 1
	return true

func save_game(path: String, quality: int) -> Error:
	var data := ConfigFile.new()
	data.set_value("station","service",[day,funds,level,done,quality])
	var result := data.save(path+".tmp")
	if result != OK:
		return result
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))

func restore(path: String) -> int:
	var data := ConfigFile.new()
	if data.load(path) != OK:
		return 1
	var state = data.get_value("station","service",[])
	if not state is Array or state.size()!=5:
		return 1
	for value in state:
		if not value is int:
			return 1
	if state[0]<1 or state[1]<0 or state[2] not in range(5) or state[3] not in range(8) or state[4] not in range(3):
		return 1
	day = state[0]
	funds = state[1]
	level = state[2]
	done = state[3]
	return state[4]
