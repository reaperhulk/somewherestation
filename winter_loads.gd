extends RefCounted

# Each cart stands for one side of the exchange. Two pallets travel
# side by side on an express. Keep the aisle beside the winch line free.
static func build(m,p: Vector3,loads: Array,numbers := []):
	for i in loads.size():
		if numbers: plate(m,p+Vector3((.5-i)*.268 if loads.size()==2 else 0,.003,-.334),numbers[i])
		var base := p
		if loads.size()==2:
			base += Vector3((.5-i)*.268,.109,0)
			m.part(base-Vector3.UP*.055,Vector3(.259,.11,.44),"b57037",Vector3.ZERO,0,m.DECKING,3)
		var first := [m.groups[0].size(),m.groups[1].size(),m.groups[2].size()]
		match loads[i]:
			"Rails": rails(m,base)
			"Posts": posts(m,base)
			"Rope": rope(m,base)
			"Stoves": stove(m,base)
			"Flour": flour(m,base)
			"Blankets": blankets(m,base)
			"Lamps": m.red_lantern(base)
			"Cider": m.cask(base+Vector3.UP*.267,.514,.534,"bc6e32",.48,1)
			"Costumes": trunk(m,base)
		if loads.size()==2:
			for shape in 3:
				for j in range(first[shape],m.groups[shape].size()):
					var local: Transform3D = m.groups[shape][j][0]
					local.origin = base+(local.origin-base)*.487
					local.basis = local.basis.scaled(Vector3.ONE*.487)
					m.groups[shape][j][0] = local

static func rails(m,p: Vector3):
	for i in 9:
		var q := p+Vector3((i%3-1)*.162,(i/3)*.128,0)
		m.part(q+Vector3.UP*.014,Vector3(.151,.028,.58),"434047")
		m.part(q+Vector3.UP*.064,Vector3(.032,.081,.58),"633b2b")
		m.part(q+Vector3.UP*.113,Vector3(.084,.028,.58),"716968",Vector3.ZERO,0,2)
	straps(m,p,.48,.384)

static func straps(m,p: Vector3,width: float,h: float):
	for z in [-.16,.16]:
		m.part(p+Vector3(0,h+.007,z),Vector3(width+.031,.016,.04),m.IRON)
		for side in [-1,1]:
			m.part(p+Vector3(side*(width*.5+.008),h*.5,z),Vector3(.016,h,.04),m.IRON)
			m.part(p+Vector3(side*(width*.5+.016),h*.65,z),Vector3(.01,.034,.021),m.BRASS)

static func posts(m,p: Vector3):
	for i in 12:
		var pos := p+Vector3((i%4-1.5)*.124,.061+.123*(i/4),0)
		m.part(pos,Vector3(.121,.121,.574),["d78d46","b36533","dcaa69"][i%3])
		for side in [-1,1]:
			m.part(pos+Vector3(0,0,.236*side),Vector3(.122,.122,.062),"8e331e")
	straps(m,p,.494,.369)

static func rope(m,p: Vector3):
	for layer in 3:
		var q := p+Vector3.UP*(layer*.13+.066)
		m.part(q,Vector3(.377,.124,.377),"875224",Vector3.ZERO,1)
		for j in 4:
			m.part(q+Vector3.UP*(j-1.5)*.031,Vector3(.458+.008*sin(layer+j),.028,.458+.008*sin(layer+j)),"d7994c",Vector3.ZERO,1)
		for i in 4:
			var angle := i*PI/2+.3*layer
			var orient := Vector3(0,angle,0)
			m.part(q+Vector3(.207,0,0).rotated(Vector3.UP,angle),Vector3(.061,.133,.046),m.WOOD,orient)
	m.part(p+Vector3.UP*.393,Vector3(.123,.012,.123),"44281c",Vector3.ZERO,1)

static func stove(m,p: Vector3):
	for side in [-1,1]:
		for z in [-.13,.13]: m.part(p+Vector3(.153*side,.054,z),Vector3(.066,.109,.063),m.IRON,Vector3(0,0,.22*side))
	m.part(p+Vector3.UP*.265,Vector3(.423,.342,.38),"363438",Vector3.ZERO,0,2)
	for y in [.102,.436]:
		m.part(p+Vector3.UP*y,Vector3(.472,.038,.436),m.IRON)
	m.part(p+Vector3(0,.264,-.196),Vector3(.315,.224,.036),"5c5551",Vector3.ZERO,0,2)
	m.part(p+Vector3(0,.264,-.217),Vector3(.279,.188,.025),m.IRON)
	for i in 5: m.part(p+Vector3((i-2)*.043,.241,-.232),Vector3(.017,.065,.013),"93512e")
	m.part(p+Vector3(.115,.295,-.25),Vector3(.051,.053,.051),m.BRASS,Vector3.ZERO,2)
	m.part(p+Vector3(0,.5,.121),Vector3(.132,.102,.132),m.IRON,Vector3.ZERO,1)
	m.part(p+Vector3(0,.549,.121),Vector3(.152,.021,.152),"756754",Vector3.ZERO,1)
	m.part(p+Vector3(0,.459,-.077),Vector3(.217,.018,.217),"514b4b",Vector3.ZERO,1)

static func flour(m,p: Vector3):
	for i in 3:
		var q := p+Vector3(.118*(i-1),.121+.19*int(i==1),0)
		m.part(q,Vector3(.269,.258,.525),"ffe2a4",Vector3.ZERO,2)
		m.part(q+Vector3.FORWARD*.23,Vector3(.098,.107,.111),"eec180",Vector3.ZERO,2)
		m.part(q+Vector3.FORWARD*.211,Vector3(.126,.045,.125),"9b4f2c",Vector3(PI/2,0,0),1)
		m.part(q+Vector3.UP*.118,Vector3(.043,.019,.218),"af4e2a")

static func blankets(m,p: Vector3):
	for i in 5:
		var q := p+Vector3.UP*(.042+i*.084)
		var color: String = ["932925","c58033","1c5a5c","823c32","31546a"][i]
		m.part(q,Vector3(.483,.081,.516),color,Vector3.ZERO,0,m.CANVAS)
		for side in [-1,1]:
			m.part(q+Vector3(side*.118,0,0),Vector3(.038,.083,.519),"ffe0ab")
			m.part(q+Vector3(side*.161,0,0),Vector3(.018,.083,.52),"302635")
	straps(m,p,.483,.42)

static func trunk(m,p: Vector3):
	m.part(p+Vector3.UP*.218,Vector3(.509,.435,.479),"522630")
	for y in [.041,.319,.411]:
		m.part(p+Vector3.UP*y,Vector3(.526,.034,.494),"b78447",Vector3.ZERO,0,2)
	for side in [-1,1]:
		m.part(p+Vector3(side*.168,0.221,0),Vector3(.049,.449,.502),"342627")
		for y in [.105,.342]:
			m.part(p+Vector3(side*.168,y,-.257),Vector3(.028,.028,.012),m.BRASS)
	m.part(p+Vector3(0,.294,-.256),Vector3(.105,.095,.023),m.BRASS)
	m.part(p+Vector3(0,.294,-.271),Vector3(.013,.038,.009),m.IRON)
	m.part(p+Vector3(0,.153,-.264),Vector3(.201,.032,.051),"995233")

# Brass-edged enamel labels share the cart's box batch. The camera sees
# the negative Z side, so the strokes run right to left in model space.
const DIGITS := [0x24,0x5d,0x6d,0x2e,0x6b,0x7b,0x25,0x7f,0x6f]
static func plate(m,p: Vector3,id: int):
	m.part(p,Vector3(.138,.119,.016),"e5a753")
	m.part(p+Vector3.FORWARD*.009,Vector3(.122,.103,.006),"102932")
	for side in [-1,1]:
		m.part(p+Vector3(side*.048,0,-.014),Vector3(.009,.009,.005),"ffda8a")
	for k in 7:
		if not (DIGITS[id] & (1<<k)): continue
		var bar := k%3==0
		var x := 0. if bar or id==0 else (.019 if k%3==1 else -.019)
		var y := .034-k*.034/3. if bar else (.017 if k<3 else -.017)
		m.part(p+Vector3(x,y,-.014),Vector3(.051,.013,.005) if bar else Vector3(.013,.034,.005),"fff1bf")
