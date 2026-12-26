extends RefCounted

const Tickets := preload("res://garden_tickets.gd")
const CENTER := Vector3(.91,1.12,-.51)
const NAMES := ["Schoolbooks","Brass bell","Stage moon","Peaches","Bridge model","Blue lantern"]
const WOOD := "784126"
const EDGE := "bf783d"
var lamps := []
var fair_page := false
var records := []
var awards := []
var selected := -1
var pressed := -1
var down := Vector2.INF

func slot(i: int) -> Vector3:
	return CENTER+Vector3((i%3-1)*.328,.162-.324*(i/3),0)

func build(m,coach):
	lamps = coach.fair.display().duplicate(true)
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
		if i<lamps.size(): hang(m,i,coach.fair)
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

func bulb(i: int) -> Vector3:
	return slot(i)+Vector3(-.119,.086,.111)

func hang(m,i: int,fair):
	var p := bulb(i)
	var town: int = lamps[i][0]
	var enamel: String = ["ce4124","14996a","357aca"][town]
	var trim: String = m.BRASS if lamps[i][1]==fair.times[i][town] else m.IRON
	# Each signal hangs from a pin under the shelf. The square lamp
	# uses the same silvered reflector and moving wick as the locomotive.
	m.part(p+Vector3.UP*.055,Vector3(.009,.019,.009),trim)
	m.part(p+Vector3.UP*.045,Vector3(.038,.014,.036),trim)
	m.part(p,Vector3(.063,.067,.048),enamel)
	for side in [-1,1]:
		m.part(p+Vector3.UP*(.034*side),Vector3(.075,.009,.057),trim)
		m.part(p+Vector3(side*.029,0,.025),Vector3(.006,.06,.006),enamel)
	m.part(p+Vector3.BACK*.025,Vector3(.049,.004,.049),m.BRASS,Vector3(PI/2,0,0),0,6)
	# The notches are readable without relying on color alone.
	for j in town+1:
		m.part(p+Vector3((j-town*.5)*.013,-.028,.026),Vector3(.007,.006,.005),"ffedb5")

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
			if ui.game.at_cabinet():
				var g = ui.game
				var center: Vector2 = g.camera.unproject_position(g.headgate.to_global(bulb(i)))
				var edge: Vector2 = g.camera.unproject_position(g.headgate.to_global(bulb(i)+Vector3.RIGHT*.056))
				read_entry(ui,i,i<lamps.size() and center.distance_to(event.position)<=center.distance_to(edge))
			else: visit(ui)
		pressed = -1
	return i>=0

func read_entry(ui,i: int,fair := false):
	if i not in range(6) or not records[i]: return
	fair_page = fair and i<lamps.size()
	selected = i
	ui.open("keepsakes")

func turn(ui,step: int):
	for n in range(1,7):
		var i := posmod(selected+step*n,6)
		if records[i] and (not fair_page or i<lamps.size()):
			read_entry(ui,i,fair_page)
			return

func page(ui):
	var coach = ui.s.council.coach
	var i := selected
	var entry := i+6 if fair_page else i
	if fair_page:
		var town: int = lamps[i][0]
		var source := "Current fair" if i<coach.fair.nights.size() else "Best fair"
		ui.heading(coach.TITLES[entry]+"    /    "+coach.STOPS[town])
		ui.label(ui.sheet,source+"    •    %d trains    /    Gold in %d"%[lamps[i][1],coach.fair.times[i][town]],18,ui.GREEN,true)
		ui.copy(coach.LETTERS[entry])
	else:
		ui.heading(coach.TITLES[i]+"    /    "+NAMES[i])
		ui.label(ui.sheet,("Gold    •    Best" if coach.gold[i] else "Best")+"    •    %d trains    /    "%records[i]+coach.LETTERS[i],16,ui.GREEN,true)
	for person in 3:
		ui.label(ui.sheet,coach.GUESTS[person]+"    /    "+coach.STOPS[person],18,ui.RED,true)
		ui.copy("“"+Tickets.OUT[entry][person]+"”    →    “"+Tickets.HOME[entry][person]+"”")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var single := lamps.size()==1 if fair_page else records.count(0)==5
	ui.button(row,"←   Previous",turn.bind(ui,-1),ui.INK).disabled = single
	ui.button(row,"Back to cabinet",visit.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Next   →",turn.bind(ui,1),ui.INK).disabled = single
	if i<lamps.size():
		ui.button(ui.sheet,"F    "+coach.TITLES[i if fair_page else i+6]+"    /    "+("Original evening" if fair_page else "Lantern Fair"),read_entry.bind(ui,i,not fair_page),ui.GREEN)
	if fair_page and coach.job<0 and coach.available(ui.s.council):
		ui.button(ui.sheet,"Lantern Fair    /    Crew schedule",ui.open.bind("lantern_fair"),ui.RED)
	else:
		ui.button(ui.sheet,"Last coach    /    Choose an evening" if coach.job<0 else "Last coach    /    Resume "+coach.TITLES[coach.job],ui.open.bind("last_coach"),ui.RED)
