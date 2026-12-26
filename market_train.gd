extends RefCounted

const CENTER := Vector3(0,1.87,-.64)
const CREAM := "ffdc91"
const RED := "bd3625"
const TEAL := "167576"
const STORIES := [
	"Miss Abbott asked us to make a lid with little holes. The children drew the plans at recess. They left a place for a handle, two eyes and a smile.",
	"The cook put the first pot on the stove before we left Red Bluff. At the next siding a boy came running with a spoon. He could smell the stew from his porch.",
	"Annie lit her first lantern with a match from the engineer. By the time he climbed back into the cab she had passed the flame down the whole platform.",
	"The judge cut the winning peach in three. One piece for the grower, one for the driver and one for the little girl who had carried it in her hat.",
	"The fiddler tied his bow to the brake wheel while he danced. When the sun came up, he played a slow tune for the men who had to take the floor apart.",
	"We found a second engine in the parcel of toys. The carpenter set it over the waterwheel. On quiet mornings the children give it the right of way."
]
const Gifts := preload("res://school_gifts.gd")
var gifts := {}
var gift := -1
var house := preload("res://hospital_house.gd").new()
var village := preload("res://founders_village.gd").new()
var books := 0
var letters := 0
var answers := 0
var mail := {}
var reading := false
var records := [0,0,0,0,0,0]
var selected := -1
var down := Vector2.INF
var cutoff := []
var detailed := true
var gift_cutoff := []
var carved := true

func slot(i: int) -> Vector3:
	return CENTER+Vector3((i-2)*.419,0,0)

func build(m,market):
	if not market or market.best.count(0)==6: return
	records = market.best.duplicate()
	books = market.books
	letters = market.pals.earned
	answers = market.pals.replies
	selected = market.last if market.last>=0 else records.find_custom(func(n):return n>0)
	var trim: String = market.PAINT[market.supplier]
	# Warm bounce from the shelf, limited to the immediate display.
	var fill := OmniLight3D.new()
	fill.position = CENTER+Vector3(-.58,.52,.83)
	fill.light_color = Color("ffe3c2")
	fill.light_energy = .86
	fill.light_specular = .2
	fill.omni_range = 1.95
	fill.distance_fade_enabled = true
	fill.distance_fade_begin = 6.
	fill.distance_fade_length = 2.
	m.add_child(fill)
	for sign in [-1,1]:
		var post := Vector3(1.32*sign,.93,-.748)
		m.part(post,Vector3(.074,1.39,.07),m.WOOD)
		m.part(post+Vector3.UP*.593,Vector3(.109,.057,.14),trim)
		m.part(post+Vector3.UP*.639,Vector3(.09,.037,.105),m.BRASS)
	m.part(CENTER+Vector3.DOWN*.242,Vector3(3.01,.057,.287),trim)
	m.part(CENTER+Vector3.DOWN*.207,Vector3(3.04,.015,.306),CREAM)
	for side in [-1,1]:
		m.part(CENTER+Vector3(0,-.185,.086*side),Vector3(2.995,.027,.025),m.IRON)
	for i in range(-1,6):
		var p := slot(i)
		m.part(p+Vector3.DOWN*.094,Vector3(.382,.049,.213),trim if i<0 or records[i] else m.WOOD)
		if i<0: engine(m,p,trim)
		elif records[i]: cargo(m,p,i)
	village.frame(m,market.week)
	house.lanterns = market.mixed.lanterns
	house.frame(m,market.hospital)
	for group in m.groups: cutoff.append(group.size())
	village.ornament(m,market.week)
	house.ornament(m,market.hospital)
	for i in range(-1,6):
		var p := slot(i)
		if i<5: m.part(p+Vector3(.21,-.11,0),Vector3(.079,.012,.034),m.IRON)
		if i>=0 and not records[i]:
			for axle in [-1,1]:
				m.part(p+Vector3(.118*axle,-.123,0),Vector3(.098,.18,.098),m.IRON,Vector3(PI/2,0,0),1)
			continue
		for side in [-1,1]:
			for axle in [-1,1]:
				var hub := p+Vector3(.118*axle,-.123,.087*side)
				for t in [[0.,.098,m.IRON],[.014,.078,RED],[.018,.031,m.BRASS]]:
					m.part(hub+Vector3.BACK*side*t[0],Vector3(t[1],.024 if not t[0] else .007,t[1]),t[2],Vector3(PI/2,0,0),1)
			m.part(p+Vector3(0,-.074,.109*side),Vector3(.365,.009,.006),CREAM)
		if i<0: continue
		if books&(1<<i):
			# Tiny open primer on the sill. Cull with the wheels and gold star.
			var place := p+Vector3(-.091,-.099,.12)
			m.part(place,Vector3(.075,.047,.008),market.PAINT[market.requests[i]])
			for side in [-1,1]:
				m.part(place+Vector3(side*.017,0,.007),Vector3(.031,.039,.006),"ffebbc",Vector3(0,.16*side,0))
			m.part(place+Vector3(.015,-.012,.012),Vector3(.006,.033,.004),RED)
			var town: int = market.requests[i]
			for other in 3:
				if not market.pals.fee(town,other): continue
				if not mail.has(i): mail[i] = []
				var center := envelope(i,mail[i].size())
				mail[i].append(other)
				var received: bool = market.pals.received(town,other)
				seal(m,center,market.PAINT[other],received)
				if received:
					var id := town*3+other
					if not gifts.has(i): gifts[i] = []
					gifts[i].append(id)
		if records[i]==market.targets[market.supplier][i]:
			for n in 5:
				var angle := TAU*n/5.
				m.part(p+Vector3(0,-.101,.115)+Vector3.UP.rotated(Vector3.BACK,angle)*.011,Vector3(.014,.034,.008),m.BRASS,Vector3(0,0,angle))

	# Put the carvings last in each shared mesh so normal garden views
	# can keep wheels and letters while skipping these smaller pieces.
	if gifts:
		for group in m.groups: gift_cutoff.append(group.size())
		for i in gifts:
			for id in gifts[i]: Gifts.build(m,stand(i,id),id,market.PAINT[id%3])

func envelope(i: int,n: int) -> Vector3:
	return slot(i)+Vector3(.068+n*.068,-.099,.119)

func seal(m,p: Vector3,paint: String,opened: bool):
	m.part(p,Vector3(.062,.042,.008),paint)
	m.part(p+Vector3.BACK*.005,Vector3(.056,.036,.004),"ffeabe")
	for side in [-1,1]:
		m.part(p+Vector3(.013*side,.009,.008),Vector3(.033,.003,.003),"a3643c",Vector3(0,0,.54*side))
	m.part(p+Vector3.BACK*.011,Vector3(.012,.005,.012),m.BRASS if opened else RED,Vector3(PI/2,0,0),1)
	if opened:
		m.part(p+Vector3(.016,-.004,.014),Vector3(.019,.026,.003),paint,Vector3(0,0,-.15))
		for y in [-.004,.003]:
			m.part(p+Vector3(.016,y-.004,.016),Vector3(.013,.002,.002),CREAM,Vector3(0,0,-.15))

func detail(m,nearby: bool,close := true):
	var show_gifts: bool = nearby and (close or not gift_cutoff)
	if not cutoff or (nearby==detailed and carved==show_gifts): return
	detailed = nearby
	carved = show_gifts
	for shape in m.batches:
		m.batches[shape].visible_instance_count = -1 if carved else gift_cutoff[shape] if nearby else cutoff[shape]

func engine(m,p: Vector3,trim: String):
	m.part(p+Vector3(-.065,.016,0),Vector3(.165,.235,.165),trim,Vector3(0,0,PI/2),1)
	for x in [-.179,-.12,.024]:
		m.part(p+Vector3(x,.016,0),Vector3(.17,.014,.17),m.BRASS,Vector3(0,0,PI/2),1)
	m.part(p+Vector3(-.134,.144,0),Vector3(.059,.119,.059),m.IRON,Vector3.ZERO,1)
	m.part(p+Vector3(-.134,.201,0),Vector3(.099,.043,.099),RED,Vector3.ZERO,1)
	m.part(p+Vector3(-.035,.114,0),Vector3(.067,.064,.067),m.BRASS,Vector3.ZERO,1)
	m.part(p+Vector3(.115,.046,0),Vector3(.145,.232,.18),RED)
	m.part(p+Vector3(.115,.099,0),Vector3(.098,.094,.19),CREAM)
	m.part(p+Vector3(.115,.099,0),Vector3(.079,.075,.194),m.IRON)
	m.part(p+Vector3(.115,.173,0),Vector3(.191,.032,.231),trim)
	m.part(p+Vector3(.115,.194,0),Vector3(.165,.011,.212),m.BRASS)

func cargo(m,p: Vector3,i: int):
	match i:
		0: # Frog in a tin lunch pail
			m.part(p,Vector3(.189,.141,.189),"799baf",Vector3.ZERO,1)
			for h in [-.055,.069]:
				m.part(p+Vector3.UP*h,Vector3(.202,.016,.202),CREAM,Vector3.ZERO,1)
			m.part(p+Vector3.UP*.103,Vector3(.175,.092,.127),"87b634",Vector3.ZERO,2)
			for j in range(-3,4):
				m.part(p+Vector3(.012*j,.094+.0012*j*j,.061-.0007*j*j),Vector3(.014,.006,.006),"432825",Vector3(0,0,.18*j))
			for side in [-1,1]:
				m.part(p+Vector3(.052*side,.075,.078),Vector3(.052,.026,.054),"70ab31",Vector3.ZERO,2)
				var eye := p+Vector3(.043*side,.144,.028)
				m.part(eye,Vector3(.061,.062,.059),"56822c",Vector3.ZERO,2)
				m.part(eye+Vector3.BACK*.024,Vector3(.041,.041,.023),CREAM,Vector3.ZERO,2)
				m.part(eye+Vector3.BACK*.034,Vector3(.02,.025,.019),m.IRON,Vector3.ZERO,2)
		1: # Enamel stove and covered pot
			m.part(p,Vector3(.197,.14,.148),TEAL)
			m.part(p+Vector3.UP*.072,Vector3(.221,.018,.164),m.IRON)
			m.part(p+Vector3.BACK*.077,Vector3(.122,.086,.01),m.IRON)
			for x in [-.035,0,.035]: m.part(p+Vector3(x,0,.084),Vector3(.012,.058,.005),"f88424")
			m.part(p+Vector3.UP*.122,Vector3(.136,.082,.136),RED,Vector3.ZERO,1)
			m.part(p+Vector3.UP*.164,Vector3(.151,.012,.151),CREAM,Vector3.ZERO,1)
			m.part(p+Vector3.UP*.179,Vector3(.036,.025,.036),m.IRON,Vector3.ZERO,1)
			for side in [-1,1]: m.part(p+Vector3(.08*side,.134,0),Vector3(.037,.017,.031),m.IRON)
		2:
			for side in [-1,0,1]:
				var h: float = .146 if side else .224
				var base := p+Vector3(.104*side,-.07,0)
				m.part(base+Vector3.UP*h*.5,Vector3(.087,h,.087),"ffa63a" if side else CREAM,Vector3.ZERO,1)
				for y in [0,h]: m.part(base+Vector3.UP*(y+.009),Vector3(.102,.021,.102),RED,Vector3.ZERO,1)
				for k in [-1,1]: m.part(base+Vector3(.032*k,h*.5,.032),Vector3(.008,h,.008),m.BRASS)
				m.part(base+Vector3.UP*(h+.031),Vector3(.048,.026,.048),m.IRON,Vector3.ZERO,1)
		3:
			for side in [-1,1]:
				m.part(p+Vector3(.032*side,.033,0),Vector3(.172,.21,.193),"ff9140" if side<0 else "ef6130",Vector3(0,0,-.17*side),2)
			m.part(p+Vector3.UP*.153,Vector3(.021,.063,.019),m.WOOD,Vector3(0,0,.3))
			m.part(p+Vector3(.052,.164,0),Vector3(.148,.044,.068),"528733",Vector3(0,0,.36),2)
			m.part(p+Vector3(0,.023,.094),Vector3(.071,.017,.071),"294f9c",Vector3(PI/2,0,0),1)
			m.part(p+Vector3(0,.023,.105),Vector3(.04,.013,.04),m.BRASS,Vector3(PI/2,0,0),1)
		4:
			for j in 2:
				m.part(p+Vector3.UP*(.001+.079*j),Vector3(.154-.04*j,.141-.026*j,.076),"bb5523",Vector3.ZERO,2)
			m.part(p+Vector3.UP*.132,Vector3(.033,.194,.031),m.IRON)
			for x in [-.009,.009]: m.part(p+Vector3(x,.095,.04),Vector3(.004,.212,.006),CREAM)
			for y in [.165,.199]: m.part(p+Vector3.UP*y,Vector3(.073,.012,.018),m.BRASS)
			m.part(p+Vector3(0,.013,.039),Vector3(.064,.011,.011),m.IRON)
			for side in [-1,1]:
				m.part(p+Vector3(.048*side,.015,.027),Vector3(.009,.042,.009),m.IRON,Vector3(0,0,.25*side))
			m.part(p+Vector3(.097,.075,0),Vector3(.009,.291,.009),m.WOOD,Vector3(0,0,-.31))
			m.part(p+Vector3(.11,.071,0),Vector3(.012,.29,.017),CREAM,Vector3(0,0,-.31))
		5:
			for x in [-.072,.072]:
				var base := p+Vector3(x,0,0)
				m.part(base,Vector3(.134,.14,.135),RED if x<0 else TEAL)
				m.part(base+Vector3.UP*.062,Vector3(.14,.023,.14),CREAM)
				m.part(base,Vector3(.024,.154,.146),m.BRASS)
				for side in [-1,1]: m.part(base+Vector3(.029*side,.094,0),Vector3(.08,.03,.039),m.BRASS,Vector3(0,0,.56*side),2)

func stand(i: int,id: int) -> Vector3:
	var side := 1 if id%3==(id/3+1)%3 else -1
	return slot(i)+Vector3(side*.151,-.0695,.111)

func inspecting(g) -> bool:
	return gift>=0 and g.focus.is_equal_approx(g.headgate.position+stand(selected,gift)+Vector3.UP*.055)

func inspect(ui,i: int,id: int):
	if not gifts.has(i) or not id in gifts[i]: return
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	selected = i
	gift = id
	reading = false
	g.focus = g.headgate.position+stand(i,id)+Vector3.UP*.055
	g.yaw = .19 if id%3==(id/3+1)%3 else -.19
	g.pitch = .15
	g.distance = .332*maxf(1.,1.25/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	ui.chapter.sync()

func next_gift(ui,step: int):
	var ids := []
	var cars := []
	for i in gifts:
		for id in gifts[i]:
			if not id in ids:
				ids.append(id)
				cars.append(i)
	if ids.size()<2: return
	var n := posmod(ids.find(gift)+step,ids.size())
	inspect(ui,cars[n],ids[n])

func closeup(i: int) -> Vector3:
	return slot(i)+Vector3.UP*.012

func here(g) -> bool:
	if inspecting(g) or house.here(g) or village.here(g):
		return true
	return selected>=0 and (g.focus.is_equal_approx(g.headgate.position+CENTER) or g.focus.is_equal_approx(g.headgate.position+closeup(selected)))

func visit(ui,index := -1):
	if selected<0 or (index>=0 and not records[index]): return
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	reading = false
	gift = -1
	if index>=0: selected = index
	g.focus = g.headgate.position+(CENTER if index<0 else closeup(index))
	g.yaw = .11 if index<0 else .23
	g.pitch = .21
	g.distance = (4.28 if index<0 else 1.22)*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	ui.chapter.sync()

func click(ui,event) -> bool:
	var g = ui.game
	var origin: Vector3 = g.headgate.to_local(g.camera.project_ray_origin(event.position))
	var ray: Vector3 = g.headgate.global_basis.inverse()*g.camera.project_ray_normal(event.position)
	if ray.z>=-.001: return false
	var offset := origin+ray*((CENTER.z+.06-origin.z)/ray.z)-CENTER
	if event.pressed: down = event.position
	if here(g) and gifts:
		var face := origin+ray*((CENTER.z+.111-origin.z)/ray.z)
		var car := roundi(face.x/.419)+2
		if gifts.has(car):
			for id in gifts[car]:
				var delta := face-stand(car,id)
				if absf(delta.x)<.043 and delta.y>=0 and delta.y<.115:
					if not event.pressed and down.distance_to(event.position)<5.:
						if inspecting(g) and gift==id and car==selected: ui.open("market_story")
						else: inspect(ui,car,id)
					return true
	if house.hit(ui,event,origin,ray): return true
	if village.hit(ui,event,origin,ray): return true
	if absf(offset.x)>1.478 or offset.y<-.239 or offset.y>.236: return false
	if not event.pressed and down.distance_to(event.position)<5.:
		var i := roundi(offset.x/.419)+2
		var face := origin+ray*((CENTER.z+.13-origin.z)/ray.z)
		if here(g) and mail.has(i):
			for n in mail[i].size():
				var delta := face-envelope(i,n)
				if absf(delta.x)<.033 and absf(delta.y)<.028:
					visit(ui,i)
					read_letters(ui)
					return true
		if not here(g) or i<0: visit(ui)
		elif i in range(6) and records[i]:
			if i==selected and g.focus.is_equal_approx(g.headgate.position+closeup(i)): ui.open("market_story")
			else: visit(ui,i)
	return true

func turn(ui,step: int):
	for n in range(1,7):
		var i := posmod(selected+step*n,6)
		if records[i]:
			if ui.page=="market_story":
				visit(ui,i)
				ui.open("market_story")
			else: visit(ui,i)
			return

func key(ui,code: int):
	if house.here(ui.game):
		house.key(ui,code)
		return
	if village.here(ui.game):
		village.key(ui,code)
		return
	if inspecting(ui.game):
		if code==KEY_ESCAPE or code==KEY_G:
			if ui.page=="market_story": ui.close()
			else: visit(ui,selected)
		elif code in [KEY_ENTER,KEY_KP_ENTER]: ui.open("market_story")
		elif code==KEY_R:
			visit(ui,selected)
			read_letters(ui)
		elif code in [KEY_LEFT,KEY_RIGHT]: next_gift(ui,-1 if code==KEY_LEFT else 1)
		elif code-KEY_1 in range(6): visit(ui,code-KEY_1)
		return
	if code==KEY_G and gifts.has(selected): inspect(ui,selected,gifts[selected].front())
	elif code==KEY_R and mail.has(selected): read_letters(ui)
	elif reading and ui.page=="market_story" and code in [KEY_D,KEY_F]: carry(ui,int(code==KEY_F))
	elif code in [KEY_LEFT,KEY_RIGHT]: turn(ui,-1 if code==KEY_LEFT else 1)
	elif code in [KEY_ENTER,KEY_KP_ENTER]: ui.open("market_story")
	elif code==KEY_ESCAPE:
		if ui.page=="market_story": visit(ui,selected)
		elif ui.game.focus.is_equal_approx(ui.game.headgate.position+CENTER): ui.s.council.ditch.visit(ui)
		else: visit(ui)
	elif code-KEY_1 in range(6): visit(ui,code-KEY_1)

func page(ui):
	if house.here(ui.game):
		house.page(ui)
		return
	if village.here(ui.game):
		village.page(ui)
		return
	var c = ui.s.council
	var m = c.markets
	var i := selected
	if inspecting(ui.game):
		ui.heading(Gifts.TITLES[gift]+"    /    "+c.NAMES[gift/3]+" school")
		ui.copy("From "+c.NAMES[gift%3]+"    •    “"+m.pals.REPLIES[gift/3][gift%3]+"”").custom_minimum_size.x = 680
		ui.copy(Gifts.NOTES[gift])
		ui.button(ui.sheet,"R    Read both letters",key.bind(ui,KEY_R),ui.GREEN)
		ui.button(ui.sheet,"Esc    See the gift",ui.close,ui.INK)
		return
	if reading and mail.has(i):
		postbag(ui,c,m,i)
		return
	ui.heading(m.DAYS[i]+"    /    "+c.NAMES[m.supplier])
	var target: int = m.targets[m.supplier][i]
	ui.label(ui.sheet,"Best %d trains    /    Gold in %d    •    "%[records[i],target]+"   ·   ".join(m.ORDERS[i]),16,ui.GREEN,true)
	ui.copy(m.LETTERS[i])
	ui.copy(STORIES[i])
	if books&(1<<i):
		ui.label(ui.sheet,c.NAMES[m.requests[i]]+" school    /    "+m.GOODS[m.requests[i]],17,ui.RED,true)
		ui.copy(m.SCHOOL[i][m.requests[i]])
		if mail.has(i): ui.button(ui.sheet,"R    School letters",read_letters.bind(ui),ui.GREEN)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"←    Previous",turn.bind(ui,-1),ui.INK).disabled = records.count(0)==5
	ui.button(row,"See this wagon",visit.bind(ui,i),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Next    →",turn.bind(ui,1),ui.INK).disabled = records.count(0)==5
	ui.button(ui.sheet,"Market days",ui.open.bind("market_days"),ui.RED)

func read_letters(ui):
	reading = true
	ui.open("market_story")

func free_to_drive(s) -> bool:
	var m = s.council.markets
	return not s.done&3 and s.district.pledge<0 and s.album.selected<0 and s.parcels.handcar<0 and m.job<0 and m.available(s.council)

func carry(ui,n: int):
	var s = ui.s
	var m = s.council.markets
	if ui.page!="market_story" or not reading or not free_to_drive(s): return
	if not mail.has(selected) or n not in range(mail[selected].size()): return
	var school: int = m.requests[selected]
	var other: int = mail[selected][n]
	if not m.pals.fee(school,other) or m.pals.received(school,other): return
	var key := school*3+other
	ui.chapter.depart(key)
	var cab = ui.game.driver
	if cab and cab.junction:
		cab.letter_run = key
		cab.choose(2)

func postbag(ui,c,m,i: int):
	var town: int = m.requests[i]
	ui.heading("Letters from "+c.NAMES[town]+" school")
	ui.copy("Take both stops. Brake on gold at the second platform to bring back a reply and earn $2 extra on reverse bookings.").custom_minimum_size.x = 740
	for n in mail[i].size():
		var other: int = mail[i][n]
		ui.label(ui.sheet,"To "+c.NAMES[other]+"    /    "+c.NAMES[town+other+2],18,m.PAINT[other],true)
		ui.copy("“"+m.pals.LETTERS[town][other]+"”")
		if m.pals.received(town,other):
			ui.label(ui.sheet,"Reply    •    "+c.NAMES[other]+" passengers with "+c.NAMES[town]+" freight  +$2",16,ui.GREEN,true)
			ui.copy("“"+m.pals.REPLIES[town][other]+"”")
		elif free_to_drive(ui.s):
			ui.button(ui.sheet,("F" if n else "D")+"    Drive with "+c.NAMES[town]+" passengers and "+c.NAMES[other]+" freight",carry.bind(ui,n),ui.RED)
		else: ui.copy("Finish the current booking or service to carry this letter.")
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if gifts.has(i):
		for id in gifts[i]:
			var name: String = ("G    " if id==gifts[i].front() else "")+Gifts.TITLES[id]
			ui.button(footer,name,inspect.bind(ui,i,id),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Esc    See this wagon",visit.bind(ui,i),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
