extends RefCounted

const Tickets := preload("res://garden_tickets.gd")
const CENTER := Vector3(.91,1.12,-.51)
const NAMES := ["Schoolbooks","Brass bell","Stage moon","Peaches","Bridge model","Blue lantern"]
const WOOD := "784126"
const EDGE := "bf783d"
var records := []
var awards := []
var selected := -1
var pressed := -1
var down := Vector2.INF

func slot(i: int) -> Vector3:
	return CENTER+Vector3((i%3-1)*.328,.162-.324*(i/3),0)

func build(m,coach):
	records = coach.best.duplicate()
	awards = coach.gold.duplicate()
	selected = records.find_custom(func(n): return n>0)
	if selected<0: return
	# Two stiles are bolted to the rear wall of the water channel.
	for side in [-1,1]:
		var x: float = CENTER.x+.428*side
		m.part(Vector3(x,.523,-.755),Vector3(.064,.661,.065),WOOD)
		m.part(Vector3(x,.304,-.755),Vector3(.075,.112,.074),m.IRON)
		m.part(Vector3(x,.765,-.644),Vector3(.071,.061,.30),WOOD)
		m.part(CENTER+Vector3(side*.5,0,0),Vector3(.041,.69,.224),WOOD)
		m.part(CENTER+Vector3(side*.5,0,.116),Vector3(.012,.672,.009),EDGE)
	for j in 3:
		var top := j==0
		var p := CENTER+Vector3(0,(1-j)*.324,0)
		m.part(p,Vector3(1.087 if top else 1.042,.041,.24),WOOD)
		m.part(p+Vector3(0,0,.121),Vector3(1.087 if top else 1.042,.01,.007),EDGE)
		if top:
			m.part(p+Vector3.UP*.03,Vector3(1.061,.022,.223),EDGE)
			m.part(p+Vector3.UP*.048,Vector3(1.016,.019,.205),WOOD)
	for side in [-1,1]:
		m.part(CENTER+Vector3(side*.164,0,0),Vector3(.024,.622,.214),WOOD)
	for i in 6:
		var at := slot(i)
		m.part(at+Vector3(0,0,-.098),Vector3(.323,.298,.022),["203b3d","293747","493239"][i%3],Vector3.ZERO,0,m.DECKING,4)
		m.part(at+Vector3(0,-.119,0),Vector3(.276,.044,.181),"a86538")
		m.part(at+Vector3(0,-.119,.092),Vector3(.236,.032,.006),"42271b")
		if not records[i]: continue
		# Reuse the exact carved pieces from the coach at display scale.
		var starts := []
		for group in m.groups: starts.append(group.size())
		Tickets.keepsake(m,.047,i)
		var scale := 1.78
		var stand := at+Vector3(0,-.097,0)-scale*Vector3(0,1.341,.627)
		var mount := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),stand)
		for shape in m.groups.size():
			for j in range(starts[shape],m.groups[shape].size()):
				var item: Array = m.groups[shape][j]
				item[0] = mount*item[0]
		for side in [-1,1]:
			m.part(at+Vector3(side*.071,-.119,.097),Vector3(.07,.005,.004),m.BRASS)
		if coach.gold[i]:
			for arm in 5:
				var angle := TAU*arm/5.
				m.part(at+Vector3(0,-.119,.099)+Vector3.UP.rotated(Vector3.BACK,angle)*.007,Vector3(.008,.02,.004),m.BRASS,Vector3(0,0,angle))

func visit(ui):
	if selected<0: return
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	g.focus = g.headgate.position+CENTER
	g.yaw = .12
	g.pitch = .105
	g.distance = 2.08*maxf(1.,1.52/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	ui.chapter.sync()

func pick(g,pixel: Vector2) -> int:
	var origin: Vector3 = g.headgate.to_local(g.camera.project_ray_origin(pixel))
	var ray: Vector3 = g.headgate.global_basis.inverse()*g.camera.project_ray_normal(pixel)
	if ray.z>=-.001: return -1
	var hit := origin+ray*((CENTER.z+.09-origin.z)/ray.z)
	for i in 6:
		var d := hit-slot(i)
		if absf(d.x)<=.164 and absf(d.y)<=.162: return i
	return -1

func click(ui,event) -> bool:
	var i := pick(ui.game,event.position)
	if event.pressed:
		pressed = i
		down = event.position
	else:
		if i>=0 and i==pressed and down.distance_to(event.position)<5.:
			if ui.game.at_cabinet(): read_entry(ui,i)
			else: visit(ui)
		pressed = -1
	return i>=0

func read_entry(ui,i: int):
	if i not in range(6) or not records[i]: return
	selected = i
	ui.open("keepsakes")

func turn(ui,step: int):
	for n in range(1,7):
		var i := posmod(selected+step*n,6)
		if records[i]:
			read_entry(ui,i)
			return

func page(ui):
	var coach = ui.s.council.coach
	var i := selected
	ui.heading(coach.TITLES[i]+"    /    "+NAMES[i])
	ui.label(ui.sheet,("Gold    •    Best" if coach.gold[i] else "Best")+"    •    %d trains    /    "%records[i]+coach.LETTERS[i],16,ui.GREEN,true)
	for person in 3:
		ui.label(ui.sheet,coach.GUESTS[person]+"    /    "+coach.STOPS[person],18,ui.RED,true)
		ui.copy("“"+Tickets.OUT[i][person]+"”    →    “"+Tickets.HOME[i][person]+"”")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"←   Previous",turn.bind(ui,-1),ui.INK).disabled = records.count(0)==5
	ui.button(row,"Back to cabinet",visit.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Next   →",turn.bind(ui,1),ui.INK).disabled = records.count(0)==5
	ui.button(ui.sheet,"Last coach    /    Choose an evening" if coach.job<0 else "Last coach    /    Resume "+coach.TITLES[coach.job],ui.open.bind("last_coach"),ui.RED)
