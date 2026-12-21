extends RefCounted

# Drive the real simulation on routes available at this point in a charter.
# Prefer a two-stop booking if both towns still have lamps waiting.
static func send(s) -> int:
	var options := preload("res://branch_jobs.gd").new().stops(s,false)
	var route := "local"
	var best := 0
	for train in options:
		var count: int = s.new_lamps(train).size()
		if count>best:
			best = count
			route = train
	match route:
		"west": return s.dispatch(true)
		"east": return s.dispatch(false,true)
		"bend": return s.dispatch(false,false,false,false,false,true)
		"limited": return s.dispatch(true,true)
		"canyon": return s.dispatch(true,false,true)
	return s.dispatch()
