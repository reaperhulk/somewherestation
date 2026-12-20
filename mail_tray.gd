extends RefCounted

# Build into the existing freight batches, before the caster indices.
# Local -Z is the face seen from the depot platform.
const LININGS := ["204944","713128","243952"]
const PAPER := "ffe2aa"
const RED := "aa281b"
const BRASS := "e6a343"
const BLUE := "28508c"
const SILVER := "c1b5a2"
const INK := "2b2423"

static func build(m, base: Vector3, packet: int, address: int, shared: bool):
	var velvet: String = LININGS[packet/4]
	if not shared:
		m.part(base+Vector3.UP*.105,Vector3(.536,.21,.526),"723725")
		m.part(base+Vector3.UP*.213,Vector3(.568,.035,.554),"b06c39")
		m.part(base+Vector3.UP*.234,Vector3(.51,.017,.502),velvet)
		for side in [-1,1]:
			m.part(base+Vector3(side*.226,.103,0),Vector3(.04,.205,.545),BRASS)
		m.part(base+Vector3(0,.113,-.275),Vector3(.38,.105,.024),BRASS)
		m.part(base+Vector3(0,.113,-.291),Vector3(.354,.083,.014),PAPER,Vector3.ZERO,0,m.ADDRESS,address)
		enclosure(m,base+Vector3(0,.243,.075),packet)
	# On a lost-property trip the original case keeps its full footprint.
	# Clip the envelope to its side instead of adding a fourth truck.
	var p := base+Vector3(0,.12,-.288) if shared else base+Vector3(0,.251,-.176)
	var angle := PI*.5 if shared else 0.
	var frame := Basis(Vector3.RIGHT,-angle)
	m.part(p,Vector3(.253,.011,.136),PAPER,Vector3(-angle,0,0))
	for side in [-1,1]:
		var fold := frame*Basis(Vector3.UP,side*.48)
		m.part(p+frame*Vector3(side*.061,.006,.03),Vector3(.137,.003,.005),"b58357",fold.get_euler())
	m.part(p+frame*Vector3.UP*.011,Vector3(.049,.012,.049),RED,Vector3(-angle,0,0),1)
	m.part(p+frame*Vector3.UP*.018,Vector3(.022,.003,.022),BRASS,Vector3(-angle,0,0),1)

static func enclosure(m, p: Vector3, packet: int):
	match packet:
		0: # Bent cornet lever with a pearl button
			m.part(p+Vector3(.082,.025,0),Vector3(.205,.042,.049),BRASS)
			m.part(p+Vector3(-.055,.056,0),Vector3(.157,.04,.05),BRASS,Vector3(0,0,-.5))
			m.part(p+Vector3(-.139,.105,0),Vector3(.153,.041,.153),BRASS,Vector3.ZERO,1)
			m.part(p+Vector3(-.139,.13,0),Vector3(.118,.018,.118),"fff2d7",Vector3.ZERO,1)
			m.part(p+Vector3(.178,.047,0),Vector3(.071,.125,.071),INK,Vector3(PI/2,0,0),1)
		1: # The clock spring, resting between two dark end plates
			for i in 9:
				m.part(p+Vector3(.039*(i-4),.093,0),Vector3(.186,.018,.186),BRASS,Vector3(0,0,PI/2),1)
			for side in [-1,1]:
				m.part(p+Vector3(side*.18,.1,0),Vector3(.2,.023,.2),INK,Vector3(0,0,PI/2),1)
		2,10: # A child's traced hand or a survey of the mine
			m.part(p+Vector3.UP*.012,Vector3(.422,.024,.303),PAPER)
			if packet==2:
				m.part(p+Vector3(0,.027,-.036),Vector3(.132,.005,.117),"a26642")
				for j in 5:
					m.part(p+Vector3((j-2)*.039,.028,.043-abs(j-2)*.011),Vector3(.022,.005,.131-.033*abs(j-2)),"a26642",Vector3(0,.14*(j-2),0))
			else:
				for j in 3:
					m.part(p+Vector3((j-1)*.117,.028,0),Vector3(.19,.005,.012),INK,Vector3(0,.8*(-1 if j==1 else 1),0))
				m.part(p+Vector3(.136,.028,-.093),Vector3(.091,.005,.009),RED)
		3: # Velvet instrument case
			m.part(p+Vector3.UP*.072,Vector3(.423,.144,.256),"592239")
			m.part(p+Vector3.UP*.099,Vector3(.434,.017,.268),BRASS)
			for side in [-1,1]:
				m.part(p+Vector3(.138*side,.091,-.138),Vector3(.047,.078,.018),BRASS)
			m.part(p+Vector3(0,.073,-.15),Vector3(.144,.029,.041),INK)
		4: # Glazed yeast crock
			m.part(p+Vector3.UP*.123,Vector3(.246,.246,.246),"f6d597",Vector3.ZERO,1)
			for y in [.065,.19]:
				m.part(p+Vector3.UP*y,Vector3(.254,.024,.254),BLUE,Vector3.ZERO,1)
			m.part(p+Vector3.UP*.252,Vector3(.277,.035,.277),"a84a2b",Vector3.ZERO,1)
			m.part(p+Vector3.UP*.286,Vector3(.074,.044,.074),"75331d",Vector3.ZERO,1)
		5:
			for j in 7:
				var angle := (j-3)*.128
				var stem := Basis(Vector3.UP,angle)
				m.part(p+Vector3.UP*(.016+j*.009),Vector3(.408,.013,.014),"a7944b",Vector3(0,angle,0))
				m.part(p+Vector3.UP*(.024+j*.009)+stem*Vector3.RIGHT*.121,Vector3(.153,.022,.071),"68824c" if j%2 else "9aa765",Vector3(0,angle,0))
			m.part(p+Vector3(-.077,.056,0),Vector3(.032,.114,.157),RED)
		6:
			m.part(p+Vector3.UP*.012,Vector3(.386,.024,.234),INK)
			for side in [-1,1]:
				m.part(p+Vector3(0,.077,side*.114),Vector3(.402,.155,.015),SILVER)
				m.part(p+Vector3(side*.194,.077,0),Vector3(.015,.155,.24),SILVER)
				m.part(p+Vector3(side*.22,.125,0),Vector3(.045,.023,.098),INK)
		7:
			for side in [-1,1]:
				m.part(p+Vector3(.112*side,.018,0),Vector3(.222,.029,.069),BLUE,Vector3(0,side*.29,0))
			m.part(p+Vector3.UP*.043,Vector3(.202,.051,.202),BLUE,Vector3.ZERO,1)
			m.part(p+Vector3.UP*.074,Vector3(.13,.017,.13),BRASS,Vector3.ZERO,1)
		8:
			m.part(p+Vector3.UP*.022,Vector3(.26,.044,.227),"e5bd75")
			m.part(p+Vector3.UP*.07,Vector3(.216,.054,.054),RED,Vector3(0,.43,0))
			m.part(p+Vector3(.108,.07,-.05),Vector3(.049,.034,.036),INK,Vector3(0,.43,0))
		9:
			m.part(p+Vector3.UP*.052,Vector3(.45,.104,.305),"894120")
			for j in 12:
				m.part(p+Vector3((j%4-1.5)*.104,.119,(j/4-1)*.091),Vector3(.089,.057,.075),SILVER if j%3 else INK)
		11:
			m.part(p+Vector3.UP*.102,Vector3(.404,.204,.281),PAPER)
			for j in 4:
				m.part(p+Vector3(0,.207,.094-j*.051),Vector3(.32,.006,.032 if not j else .009),INK)
			for side in [-1,1]:
				m.part(p+Vector3(.133*side,.111,0),Vector3(.022,.222,.305),"a56732")
