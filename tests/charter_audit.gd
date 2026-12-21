extends SceneTree

# Design probe. Report how different habits fare without pinning the
# economy to today's numbers. Re-run after changing rewards or routes.
const Service = preload("res://service.gd")

func ticket(s, policy: String) -> int:
	var i: int = s.day-1
	match policy:
		"Rotate pairs": return (i%3)*4
		"Town suggestion": return s.project_train()
		"Split and reverse": return [1,3,8][i%3]
		"Red Bluff only": return 0
	var best := -1
	var price := -1
	for key in 9:
		var p := key/3
		var f := key%3
		if policy=="Best matching" and (p!=f or s.stamps[p]>s.stamps.min()): continue
		var fare: int = s.pair_quote(p,f)
		if fare>price:
			best = key
			price = fare
	return best

func _init():
	for policy in ["Rotate pairs","Best matching","Split and reverse","Town suggestion","Highest fare","Red Bluff only"]:
		var s = Service.new()
		var projects := []
		var route := PackedStringArray()
		while s.level<4 and s.day<=24:
			var key := ticket(s,policy)
			if key<0 or not s.book_pair(key/3,key%3) or not s.serve(2) or s.dispatch()<=0:
				printerr("Could not run ",policy," on day ",s.day)
				quit(1)
				return
			route.append("RCS"[key/3]+"RCS"[key%3])
			if s.improve(): projects.append(s.day-1)
		print(policy," | trips ",s.day-1," | stamps ",s.stamps," | built ",projects,
			" | cash $",s.funds," | split stamps ",s.charter.connections()," | ",", ".join(route))
	quit()
