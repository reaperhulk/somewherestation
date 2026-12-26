extends "res://stage_road.gd"

# First colour is the town that provides the driver. The destination
# supplies the paint on the body. Only the completed routes send a team.
static func route(c) -> Array:
	var p = c.plans
	if p.express_from>=0: return [p.express_from,p.express_to,1+int(c.built.count(p.express_from)>=2)]
	if p.stage_hub>=0: return [p.stage_hub,p.stage_hub,3]
	if p.double_stage:
		for i in 3:
			if p.stage_source(i)>=0: return [p.stage_source(i),i,2]
	return []

var booking := []
var watching := false
var close := false
var fill: OmniLight3D

func park(assignment: Array):
	booking = assignment
	dispatch_town = booking[0]
	town = booking[1]
	for i in booking[2]:
		var origin: int = (town+i)%3 if booking[2]==3 else town if i==0 else dispatch_town
		travelers.append([origin,i])
	# Keep the team parallel to the boardwalk, clear of the hotel porch.
	position = Vector3(6.,-.013,1.12)
	rotation.y = PI
	scale = Vector3.ONE*.89
	assemble_stage()
	pose_team(0.)
	for batch in carriage.get_children():
		batch.visibility_range_end = 16.
		batch.visibility_range_end_margin = 1.

func aim() -> Vector3:
	return to_global(Vector3(.06,1.04,.19) if close else Vector3(.93,.78,0))

func visit(g,detail := false):
	if g.moving: return
	if g.desk.page: g.desk.close()
	g.reset_view()
	watching = true
	close = detail
	if not fill:
		lamp(self,Vector3(.33,1.96,1.6),4.,1.14)
		fill = get_child(-1)
	fill.visible = true
	g.focus = aim()
	g.yaw = rotation.y+(.16 if close else PI+.25)
	g.pitch = .09 if close else .64
	g.distance = 2.25 if close else 3.65
	g.update_view()
	g.desk.chapter.sync()

func leave(g):
	watching = false
	fill.hide()
	g.reset_view()
	g.update_view()
	g.desk.update()
	g.desk.open("town_plans")

func greet(delta: float):
	elapsed = fmod(elapsed+delta,9.)
	for i in waving.size():
		var pose := window_pose(i,elapsed)
		var arm: Array = waving[i]
		carriage.batches[1].set_instance_transform(arm[0],pose*arm[1])
		carriage.batches[2].set_instance_transform(arm[2],pose*arm[3])

func panel(h,ui):
	ui.site_button.hide()
	ui.neighbors_button.hide()
	h.relief_button.hide()
	var c = ui.s.council
	var p = c.plans
	var origin: String = c.NAMES[dispatch_town]
	var end: String = c.NAMES[town]
	var label := origin+" → "+end
	var rule := "Express stage    •    "+("Two groups" if booking[2]==2 else "One group    •    Build two works in "+origin+" for two")
	if p.stage_hub>=0:
		label = origin+"    /    Large stage"
		rule = "Local seats three    •    Two can change for either neighbour"
	elif p.double_stage:
		label = origin+" and "+end
		rule = "Double stage    •    Two groups in either direction"
	ui.instruction.text = label+"    •    D   Drive"
	ui.left.text = rule
	h.keys = [-1,-1]
	for i in 2:
		h.trains[i].get_parent().show()
		h.shunts[i].hide()
		h.trains[i].text = ("1    See the horses" if close else "1    Meet the passengers") if not i else "2    Back to town plans"
		h.trains[i].tooltip_text = h.trains[i].text
