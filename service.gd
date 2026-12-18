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
