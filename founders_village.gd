extends RefCounted

const CENTER := Vector3(0,2.31,-.94)
const STREET := ["Glasshouse","Gazette office","Portrait studio","Paper mill","Bandstand","Supper house"]
const NOTES := [
	"At first the panes steamed over each morning. The glazier left one on a hinge. Now the children take turns opening it before the first whistle.",
	"The second sheet went to the station. They set our departures in type so that anyone with a penny could take a timetable home.",
	"The photographer came back after supper and made a second plate. This time the engineer got down and stood beside his daughter.",
	"Each bird carried a few words. When the last one was unfolded, the children had a whole story to read on the ride home.",
	"The players had to lean in to fit under the little roof. They liked the sound so much they asked the carpenter to leave it just as it was.",
	"Someone took the crew’s table out onto the porch. On warm nights they still lay it with six plates and a blue enamel pot."
]
const IVORY := "ffdfa1"
const SLATE := "23303a"
const LIGHT := "ffad46"
const TRIM := ["c04424","148164","345699"]
const HEIGHT := [.216,.262,.234,.245,.215,.21]
var scores := [0,0,0,0,0,0]
var selected := -1

func lot(i: int) -> Vector3:
	return CENTER+Vector3((i-2.5)*.46,0,0)

func frame(m,w):
	if not w.best.max(): return
	scores = w.best.duplicate()
	selected = w.last if w.last>=0 else scores.find_custom(func(n): return n>0)
	for sign in [-1,1]:
		m.part(Vector3(sign*1.36,1.89,-.934),Vector3(.054,.51,.066),m.WOOD)
		m.part(Vector3(sign*1.36,1.652,-.826),Vector3(.067,.046,.226),m.WOOD)
	m.part(CENTER+Vector3.DOWN*.217,Vector3(2.86,.043,.317),SLATE)
	m.part(CENTER+Vector3.DOWN*.19,Vector3(2.89,.013,.333),IVORY)
	for i in 6:
		if not scores[i]: continue
		var p := lot(i)+Vector3.DOWN*.182
		var color: String = TRIM[w.partners[i%2]]
		var h: float = HEIGHT[i]
		m.part(p+Vector3.UP*.015,Vector3(.398,.03,.285),color)
		if i!=4: m.part(p+Vector3.UP*(h+.03)*.5,Vector3(.338,h-.03,.213),["78b4b3","eaa552","e2c696","b35d37","ffffff","f4c070"][i])
		else:
			for x in [-.148,.148]:
				for z in [-.095,.095]: m.part(p+Vector3(x,.121,z),Vector3(.023,.194,.023),IVORY)
		m.part(p+Vector3.UP*h,Vector3(.396,.026,.265),color)
		if i in [0,3,4]:
			for side in [-1,1]:
				m.part(p+Vector3(side*.099,h+.057,0),Vector3(.226,.019,.272),"86cdd1" if i==0 else color,Vector3(0,0,-side*.45))
		if i in [0,3]:
			for n in 5:
				m.part(p+Vector3.UP*(h+.021+.016*n),Vector3(.33-.066*n,.016,.211),"78b4b3" if not i else "b35d37")
		if i==3:
			m.part(p+Vector3(.123,.325,-.052),Vector3(.062,.205,.062),"793727")
		if i in [1,2,5]:
			m.part(p+Vector3(0,h+.037,.096),Vector3(.353,.087,.03),color)

# Fine ornament shares the toy train's near-only tail in each MultiMesh.
func ornament(m,w):
	for i in 6:
		if not scores[i]: continue
		var p := lot(i)+Vector3.DOWN*.182
		var color: String = TRIM[w.partners[i%2]]
		var h: float = HEIGHT[i]
		if i!=4:
			for x in [-.111,.111]:
				var at := p+Vector3(x,.123,.112)
				m.part(at,Vector3(.092,.123,.014),color)
				for side in [-1,1]:
					m.part(at+Vector3(side*.019,0,.009),Vector3(.032,.105,.006),LIGHT if i else "b8e9df")
				m.part(at+Vector3(0,.01,.014),Vector3(.079,.009,.006),IVORY)
				m.part(at+Vector3(0,-.061,.014),Vector3(.106,.013,.029),IVORY)
			m.part(p+Vector3(0,.1,.113),Vector3(.084,.142,.019),IVORY)
			m.part(p+Vector3(0,.096,.125),Vector3(.066,.131,.01),color)
			m.part(p+Vector3(-.02,.094,.134),Vector3(.012,.012,.008),m.BRASS)
		if i in [1,2,5]:
			m.part(p+Vector3(0,h+.081,.094),Vector3(.38,.014,.047),IVORY)
			for side in [-1,1]:
				m.part(p+Vector3(.107*side,h+.042,.114),Vector3(.105,.009,.006),IVORY)
		match i:
			0:
				for j in range(-2,3): ribs(m,p,h,j)
			1:
				for j in 3: m.part(p+Vector3(-.109,.042+.012*j,.133),Vector3(.071,.011,.053),IVORY if j!=1 else "cdad87",Vector3(0,.15*j,0))
			2:
				var lens := p+Vector3(0,h+.041,.125)
				m.part(lens,Vector3(.092,.059,.031),SLATE)
				m.part(lens+Vector3.BACK*.02,Vector3(.052,.018,.052),m.BRASS,Vector3(PI/2,0,0),1)
				m.part(lens+Vector3.BACK*.031,Vector3(.034,.008,.034),SLATE,Vector3(PI/2,0,0),1)
			3:
				m.part(p+Vector3(.123,.421,-.052),Vector3(.076,.024,.076),SLATE)
				var hub := p+Vector3(.121,.108,.154)
				for n in 8:
					var a := n*TAU/8
					m.part(hub+Vector3.UP.rotated(Vector3.BACK,a)*.071,Vector3(.065,.016,.033),m.WOOD,Vector3(0,0,a))
					m.part(hub+Vector3.UP.rotated(Vector3.BACK,a)*.034,Vector3(.009,.067,.019),IVORY,Vector3(0,0,a))
				m.part(hub+Vector3.FORWARD*.013,Vector3(.035,.081,.035),m.BRASS,Vector3(PI/2,0,0),1)
			4:
				for j in range(-4,5): m.part(p+Vector3(j*.034,.065,.094),Vector3(.01,.07,.011),IVORY)
				m.part(p+Vector3(0,.1,.094),Vector3(.327,.014,.024),color)
				for j in range(-1,2):
					m.part(p+Vector3(j*.088,.084,0),Vector3(.061,.106,.055),[SLATE,"a03422",SLATE][j+1],Vector3.ZERO,1)
					m.part(p+Vector3(j*.088,.155,0),Vector3(.052,.053,.052),"dc9852",Vector3.ZERO,2)
					for side in [-1,1]: m.part(p+Vector3(j*.088+side*.01,.158,.024),Vector3(.006,.008,.004),SLATE)
					m.part(p+Vector3(j*.088,.18,0),Vector3(.075,.014,.075),m.BRASS,Vector3.ZERO,1)
			5:
				for j in range(-4,5): m.part(p+Vector3(j*.04,.191,.149),Vector3(.04,.018,.092),IVORY if j%2 else color,Vector3(.34,0,0))
		if scores[i]==w.targets[i]:
			var top: float = h+(.102 if i in [0,3,4] else .082)
			var mast := p+Vector3.BACK*(0. if i in [0,3,4] else .095)
			m.part(mast+Vector3(0,top+.042,0),Vector3(.012,.102,.012),m.BRASS)
			m.part(mast+Vector3(.046,top+.066,0),Vector3(.087,.049,.012),"ffbd26")
			m.part(mast+Vector3(0,top+.098,0),Vector3(.023,.023,.023),m.BRASS,Vector3.ZERO,2)

func ribs(m,p: Vector3,h: float,j: int):
	for side in [-1,1]:
		m.part(p+Vector3(side*.099,h+.069,.062*j),Vector3(.226,.009,.008),IVORY,Vector3(0,0,-side*.45))

func centre() -> Vector3:
	return CENTER

func view(g,index: int):
	g.yaw = .06 if index<0 else -.26
	g.pitch = .12 if index<0 else .24
	g.distance = (3.72 if index<0 else 1.36)*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())

func target(v: Vector3) -> int:
	if absf(v.x)>1.41 or v.y<-.24 or v.y>.27: return -1
	return clampi(floori(v.x/.46+3.),0,5)

func here(g) -> bool:
	return selected>=0 and (g.focus.is_equal_approx(g.headgate.position+centre()) or g.focus.is_equal_approx(g.headgate.position+lot(selected)))

func visit(ui,index := -1):
	if selected<0 or (index>=0 and not scores[index]): return
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	if index>=0: selected = index
	g.focus = g.headgate.position+(centre() if index<0 else lot(index))
	view(g,index)
	g.update_view()
	ui.chapter.sync()

func hit(ui,event,origin: Vector3,ray: Vector3) -> bool:
	if selected<0: return false
	var g = ui.game
	var v := origin+ray*((centre().z+.11-origin.z)/ray.z)-centre()
	var i := target(v)
	if i<0: return false
	if not event.pressed and g.headgate.toys.down.distance_to(event.position)<5.:
		if not here(g): visit(ui)
		elif i in range(6) and scores[i]:
			if g.focus.is_equal_approx(g.headgate.position+lot(i)): ui.open("market_story")
			else: visit(ui,i)
	return true

func turn(ui,step: int):
	for n in range(1,7):
		var i := posmod(selected+step*n,6)
		if scores[i]:
			var read: bool = ui.page=="market_story"
			visit(ui,i)
			if read: ui.open("market_story")
			return

func menu(ui) -> String:
	return "founders_week" if preload("res://sunday_book.gd").complete(ui.s.council) else "council"

func key(ui,code: int):
	if code in [KEY_LEFT,KEY_RIGHT]: turn(ui,-1 if code==KEY_LEFT else 1)
	elif code in [KEY_ENTER,KEY_KP_ENTER]: ui.open("market_story")
	elif code==KEY_ESCAPE:
		if ui.page=="market_story": visit(ui,selected)
		elif ui.game.focus.is_equal_approx(ui.game.headgate.position+centre()): ui.open(menu(ui))
		else: visit(ui)
	elif code-KEY_1 in range(6): visit(ui,code-KEY_1)

func page(ui):
	var c = ui.s.council
	var w = c.markets.week
	var i := selected
	var town: int = w.partners[i%2]
	ui.heading(STREET[i]+"    /    "+c.NAMES[town])
	ui.label(ui.sheet,"Best %d trains    /    Gold in %d    •    %s freight +$%d"%[scores[i],w.targets[i],c.NAMES[town],w.fee(town)],17,ui.GREEN,true)
	ui.copy(w.LETTERS[i])
	ui.copy(NOTES[i])
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"←    Previous",turn.bind(ui,-1),ui.INK).disabled = scores.count(0)==5
	ui.button(row,"See this building",visit.bind(ui,i),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Next    →",turn.bind(ui,1),ui.INK).disabled = scores.count(0)==5
	ui.button(ui.sheet,"Founders’ Week" if menu(ui)=="founders_week" else "Council",ui.open.bind(menu(ui)),ui.RED)
