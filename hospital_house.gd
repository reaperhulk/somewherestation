extends "res://founders_village.gd"

# An open-front model built a room at a time on the headgate shelf.
const MID := Vector3(0,3.25,-1.19)
const WHITE := "fff0c9"
const OAK := "944e2a"
const GLASS := "80c8cd"
const RUST := "ac3320"
const GREEN := "18675c"

var lanterns := 0
var from_shift := false

func visit(ui,index := -1):
	if ui.page and ui.page!="market_story": from_shift = ui.page=="mixed_shift"
	super.visit(ui,index)

func key(ui,code: int):
	if from_shift and code==KEY_ESCAPE and not ui.page and ui.game.focus.is_equal_approx(ui.game.headgate.position+centre()):
		from_shift = false
		ui.open("mixed_shift")
	else:
		super.key(ui,code)

func centre() -> Vector3:
	return MID+Vector3.UP*.22 if lanterns else MID

func lot(i: int) -> Vector3:
	return MID+Vector3((i%3-1)*.8,(i/3-.5)*.5,0)

func view(g,index: int):
	g.yaw = .07 if index<0 else -.13
	g.pitch = .09 if index<0 else .16
	g.distance = ((4.87 if lanterns else 3.97) if index<0 else 1.6)*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())

func target(v: Vector3) -> int:
	if lanterns: v.y += .22
	if absf(v.x)>=1.2 or absf(v.y)>=.5: return -1
	return floori(v.x/.8+1.5)+3*int(v.y>=0.)

func menu(ui) -> String:
	return "valley_hospital" if preload("res://sunday_book.gd").complete(ui.s.council) else "council"

func page(ui):
	var c = ui.s.council
	var m = c.markets
	var h = m.hospital
	var town: int = h.hosts[selected%2]
	ui.heading("Valley Hospital    /    "+m.DAYS[12+selected])
	ui.copy(h.LETTERS[selected])
	ui.label(ui.sheet,"Delivered    /    "+"    •    ".join(m.ORDERS[12+selected]),17,ui.INK,true)
	ui.label(ui.sheet,"Best %d trains    /    Gold in %d    •    %s passengers +$%d"%[scores[selected],h.targets[selected],c.NAMES[town],h.fee(town)],17,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"←    Previous",turn.bind(ui,-1),ui.INK).disabled = scores.count(0)==5
	ui.button(row,"See room",visit.bind(ui,selected),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Next    →",turn.bind(ui,1),ui.INK).disabled = scores.count(0)==5
	ui.button(ui.sheet,"Hospital orders" if menu(ui)=="valley_hospital" else "Council",ui.open.bind(menu(ui)),ui.RED)

func frame(m,h):
	if not h.best.max(): return
	scores = h.best.duplicate()
	selected = h.last if h.last>=0 else 0
	for sign in [-1,1]:
		m.part(MID+Vector3(sign*1.36,-.82,.16),Vector3(.05,.58,.064),m.WOOD)
	m.part(MID+Vector3.DOWN*.53,Vector3(2.84,.056,.54),GREEN)
	m.part(MID+Vector3.DOWN*.505,Vector3(2.87,.016,.56),IVORY)
	for i in 6:
		if not scores[i]: continue
		var p := lot(i)
		var trim: String = TRIM[h.hosts[i%2]]
		m.part(p+Vector3.FORWARD*.219,Vector3(.799,.48,.028),["e2b770","eab175","90bcbc","91b5a4","efb476","80aeb3"][i])
		m.part(p+Vector3.DOWN*.234,Vector3(.799,.032,.484),OAK,Vector3.ZERO,0,m.DECKING,5)
		m.part(p+Vector3.DOWN*.233+Vector3.BACK*.248,Vector3(.799,.04,.02),trim)
		for sign in [-1,1]:
			m.part(p+Vector3(sign*.39,0,0),Vector3(.019,.49,.46),WHITE)
			m.part(p+Vector3(sign*.39,0,.232),Vector3(.019,.49,.022),OAK)
		m.part(p+Vector3.UP*.241,Vector3(.799,.018,.48),trim)
		m.part(p+Vector3(-.167,.05,-.198),Vector3(.215,.252,.018),WHITE)
		m.part(p+Vector3(-.167,.05,-.186),Vector3(.184,.221,.01),GLASS if i!=5 else SLATE)
	if scores[5]:
		m.part(MID+Vector3.UP*.523,Vector3(2.54,.05,.54),GREEN)
		for side in [-1,1]:
			m.part(MID+Vector3(0,.602,.136*side),Vector3(2.59,.042,.327),RUST,Vector3(.45*side,0,0))
		m.part(MID+Vector3(0,.686,0),Vector3(2.61,.045,.058),OAK)

func ornament(m,h):
	if lanterns: roof_lights(m,h)
	if selected<0: return
	for i in 6:
		if not scores[i]: continue
		var p := lot(i)
		var trim: String = TRIM[h.hosts[i%2]]
		var w := p+Vector3(-.167,.05,-.174)
		m.part(w,Vector3(.014,.232,.009),WHITE)
		m.part(w,Vector3(.19,.014,.012),WHITE)
		m.part(w+Vector3.DOWN*.13,Vector3(.239,.02,.071),WHITE)
		for side in [-1,1]:
			m.part(w+Vector3(side*.1,0,.006),Vector3(.041,.26,.032),trim,Vector3(0,0,side*.074))
		m.part(p+Vector3(0,-.041,-.195),Vector3(.76,.015,.016),OAK)
		m.part(p+Vector3(0,.212,.228),Vector3(.795,.028,.023),IVORY)
		if scores[i]==h.targets[i]:
			for j in 4:
				m.part(p+Vector3(0,-.234,.264),Vector3(.012,.055,.008),m.BRASS,Vector3(0,0,j*PI/4))
		var floor_at := p+Vector3.DOWN*.218
		m.part(floor_at+Vector3(.08,.004,.127),Vector3(.48,.007,.15),trim)
		for side in [-1,1]:
			m.part(floor_at+Vector3(.08+side*.18,.009,.127),Vector3(.022,.004,.15),IVORY)
		match i:
			0,4,5: bed(m,floor_at,i,trim)
			1: stove(m,floor_at)
			2: laundry(m,floor_at)
			3: pharmacy(m,floor_at)
		doll(m,floor_at+Vector3(.25,0,.09),i)
	if scores[5]:
		for j in range(-13,14):
			m.part(MID+Vector3(j*.09,.622,.146),Vector3(.022,.022,.324),"e2713c",Vector3(.45,0,0))
		m.part(MID+Vector3(0,.578,.306),Vector3(.23,.225,.035),WHITE)
		for a in [0.,PI/2]: m.part(MID+Vector3(0,.578,.328),Vector3(.055,.165,.016),GREEN,Vector3(0,0,a))

func bed(m,p: Vector3,i: int,trim: String):
	var b := p+Vector3(-.114,0,-.015)
	for side in [-1,1]:
		for end in [-1,1]:
			var leg := b+Vector3(.205*side,0,.088*end)
			m.part(leg+Vector3.UP*.104,Vector3(.017,.208,.017),m.BRASS)
			m.part(leg+Vector3.UP*.211,Vector3(.03,.03,.03),m.BRASS,Vector3.ZERO,2)
		m.part(b+Vector3(.205*side,.18,0),Vector3(.018,.016,.181),m.BRASS)
	m.part(b+Vector3.UP*.088,Vector3(.416,.025,.207),OAK)
	m.part(b+Vector3.UP*.12,Vector3(.395,.047,.19),WHITE)
	m.part(b+Vector3(-.131,.157,0),Vector3(.132,.053,.177),WHITE,Vector3(0,0,-.13),2)
	for j in 5:
		m.part(b+Vector3(-.04+.052*j,.144,0),Vector3(.052,.024,.202),trim if j%2==0 else IVORY)
		m.part(b+Vector3(-.04+.052*j,.114,.101),Vector3(.052,.083,.015),trim if j%2==0 else IVORY)
	if i==4:
		for j in 3:
			m.part(p+Vector3(-.22+j*.066,.039,.16),Vector3(.062,.064,.065),[RUST,GLASS,m.BRASS][j])
			for s in [-1,1]: m.part(p+Vector3(-.22+j*.066+s*.018,.02,.194),Vector3(.027,.014,.027),SLATE,Vector3(PI/2,0,0),1)
	elif i==5:
		var lamp := p+Vector3(.172,.333,-.15)
		m.part(lamp,Vector3(.081,.1,.075),"ffb536",Vector3.ZERO,1)
		for sign in [-1,1]: m.part(lamp+Vector3.UP*.055*sign,Vector3(.1,.017,.098),SLATE)
		m.part(lamp+Vector3.UP*.09,Vector3(.014,.069,.014),m.BRASS)
	else:
		m.part(p+Vector3(.18,.326,-.175),Vector3(.154,.153,.02),WHITE)
		for a in [0.,PI/2]: m.part(p+Vector3(.18,.326,-.161),Vector3(.033,.116,.013),GREEN,Vector3(0,0,a))

func stove(m,p: Vector3):
	var s := p+Vector3(-.09,0,-.02)
	m.part(s+Vector3.UP*.103,Vector3(.39,.185,.203),SLATE)
	m.part(s+Vector3.UP*.2,Vector3(.419,.024,.23),m.IRON)
	m.part(s+Vector3(.123,.33,-.051),Vector3(.074,.24,.074),SLATE,Vector3.ZERO,1)
	m.part(s+Vector3(0,.107,.108),Vector3(.271,.117,.017),m.IRON)
	m.part(s+Vector3(0,.14,.123),Vector3(.19,.014,.023),m.BRASS)
	for n in 7: m.part(s+Vector3(.024*(n-3),.086,.12),Vector3(.012,.044,.012),"ff7631")
	m.part(s+Vector3(-.09,.265,0),Vector3(.142,.109,.142),"c7552a",Vector3.ZERO,1)
	m.part(s+Vector3(-.09,.32,0),Vector3(.168,.016,.168),m.BRASS,Vector3.ZERO,1)
	m.part(s+Vector3(-.09,.34,0),Vector3(.036,.027,.036),SLATE,Vector3.ZERO,2)

func laundry(m,p: Vector3):
	var tub := p+Vector3(-.119,.081,.053)
	m.part(tub,Vector3(.254,.16,.24),OAK,Vector3.ZERO,1)
	for side in [-1,1]: m.part(tub+Vector3.UP*.053*side,Vector3(.26,.022,.246),SLATE,Vector3.ZERO,1)
	m.part(tub+Vector3.UP*.081,Vector3(.227,.01,.216),GLASS,Vector3.ZERO,1)
	m.part(p+Vector3(0,.373,-.098),Vector3(.76,.009,.01),OAK)
	for i in 4:
		var at := p+Vector3(-.277+.167*i,.293,-.087)
		m.part(at,Vector3(.137,.17,.012),WHITE if i%2 else "ffe497",Vector3(0,0,.046*i-.08))
		for sign in [-1,1]: m.part(at+Vector3(sign*.039,.081,.01),Vector3(.013,.039,.012),OAK)

func pharmacy(m,p: Vector3):
	for i in 3:
		m.part(p+Vector3(-.053,.079+.122*i,-.116),Vector3(.595,.023,.12),OAK)
		for j in 6:
			var bottle := p+Vector3(-.299+j*.097,.129+.122*i,-.097)
			m.part(bottle,Vector3(.057,.079,.055),[GREEN,"ca5d23","326181"][j%3],Vector3.ZERO,1)
			m.part(bottle+Vector3.UP*.048,Vector3(.038,.017,.037),m.BRASS)
			m.part(bottle+Vector3.BACK*.028,Vector3(.038,.029,.007),WHITE)
	m.part(p+Vector3(-.114,.081,.079),Vector3(.445,.156,.118),GREEN)
	m.part(p+Vector3(-.114,.166,.079),Vector3(.477,.021,.14),IVORY)

func doll(m,p: Vector3,i: int):
	var coat: String = [WHITE,GLASS,GREEN,SLATE,RUST,WHITE][i]
	var skin: String = ["da9458","ac602e","e5a669"][i%3]
	m.part(p+Vector3.UP*.104,Vector3(.126,.196,.108),coat,Vector3.ZERO,1)
	m.part(p+Vector3(0,.106,.055),Vector3(.039,.118,.009),GREEN if i in [0,5] else WHITE)
	for side in [-1,1]:
		m.part(p+Vector3(.069*side,.133,0),Vector3(.036,.122,.036),coat,Vector3(0,0,.23*side),1)
		m.part(p+Vector3(.082*side,.076,0),Vector3(.041,.041,.041),skin,Vector3.ZERO,2)
	var face := p+Vector3.UP*.255
	m.part(face,Vector3(.144,.14,.14),skin,Vector3.ZERO,2)
	m.part(face+Vector3(0,.039,-.012),Vector3(.15,.097,.14),SLATE,Vector3.ZERO,2)
	for side in [-1,1]:
		m.part(face+Vector3(.026*side,0,.062),Vector3(.013,.021,.012),m.IRON)
	m.part(face+Vector3(0,-.027,.062),Vector3(.024,.006,.01),OAK)
	for sign in [-1,1]:
		m.part(face+Vector3(.041*sign,-.017,.05),Vector3(.018,.01,.012),"bd6439",Vector3.ZERO,2)
	if i in [0,5]:
		m.part(face+Vector3.UP*.083,Vector3(.161,.038,.133),WHITE,Vector3(0,0,.1),1)
		for a in [0.,PI/2]: m.part(face+Vector3(0,.081,.068),Vector3(.009,.029,.004),GREEN,Vector3(0,0,a))
	elif i==1:
		m.part(face+Vector3.UP*.081,Vector3(.129,.051,.111),WHITE,Vector3.ZERO,1)
		for j in [-1,0,1]:
			m.part(face+Vector3(.043*j,.112,.008),Vector3(.079,.067,.115),WHITE,Vector3.ZERO,2)
	elif i==3:
		for j in 3: m.part(p+Vector3(0,.078+.033*j,.062),Vector3(.012,.012,.006),m.BRASS)
		m.part(face+Vector3(0,-.022,.065),Vector3(.062,.014,.009),SLATE)
	else:
		m.part(face+Vector3.UP*.076,Vector3(.154,.037,.127),RUST if i==2 else GLASS,Vector3(0,0,-.11),1)
		m.part(face+Vector3(.061,.077,.018),Vector3(.057,.067,.059),IVORY,Vector3.ZERO,2)

# This entire assembly belongs to the near-only ornament batches.
func roof_lights(m,h):
	for i in 4:
		var trim: String = TRIM[h.hosts[i/2]]
		var p := MID+Vector3([-.99,-.51,.51,.99][i],.72,0.)
		var on := bool(lanterns&(1<<i))
		m.part(p,Vector3(.208,.034,.152),SLATE)
		m.part(p+Vector3.UP*.029,Vector3(.171,.036,.14),trim)
		m.part(p+Vector3.UP*.116,Vector3(.124,.145,.106),"ffb524" if on else "486061")
		if on:
			m.part(p+Vector3(0,.113,.054),Vector3(.089,.123,.009),"fff7a7")
			m.part(p+Vector3(0,.108,.062),Vector3(.044,.082,.018),"fffce1",Vector3.ZERO,2)
		for side in [-1,1]:
			m.part(p+Vector3(side*.065,.114,.054),Vector3(.012,.149,.016),m.BRASS)
		m.part(p+Vector3.UP*.188,Vector3(.18,.022,.155),SLATE)
		m.part(p+Vector3.UP*.211,Vector3(.133,.032,.122),trim)
		m.part(p+Vector3.UP*.236,Vector3(.048,.036,.048),m.BRASS,Vector3.ZERO,2)
	if not lanterns&16: return
	var b := MID+Vector3.UP*.714
	m.part(b,Vector3(.424,.033,.204),GREEN)
	for side in [-1,1]:
		m.part(b+Vector3(.164*side,.151,0),Vector3(.036,.304,.067),WHITE)
		m.part(b+Vector3(.164*side,.048,0),Vector3(.061,.078,.087),OAK)
		m.part(b+Vector3(.113*side,.344,0),Vector3(.275,.039,.248),RUST,Vector3(0,0,-side*.44))
	m.part(b+Vector3.UP*.284,Vector3(.399,.034,.141),GREEN)
	m.part(b+Vector3.UP*.411,Vector3(.054,.054,.054),m.BRASS,Vector3.ZERO,2)
	m.part(b+Vector3.UP*.237,Vector3(.027,.094,.028),SLATE)
	m.part(b+Vector3.UP*.076,Vector3(.054,.054,.054),OAK,Vector3.ZERO,2)
	for i in 6:
		var d: float = [.237,.204,.171,.159,.146,.106][i]
		m.part(b+Vector3.UP*(.105+i*.022),Vector3(d,.023,d),m.BRASS,Vector3.ZERO,1)
