extends RefCounted

# Fit the lead truck's .58 by .657 deck. Use the same three batches
# and local axle frame as the rest of the freight.
const LOADS := ["Jam tins","Sun chart","Seed packets","Harvest tins"]
const PAPER := "ffe2a3"
const INK := "254955"
const RED := "b4371c"
const TIN := "c1b5a2"

static func build(m, base: Vector3, job: int):
	m.part(base+Vector3.UP*.084,Vector3(.55,.168,.548),"ab602e",Vector3.ZERO,0,m.DECKING,4)
	m.part(base+Vector3.UP*.17,Vector3(.57,.025,.566),"da9651")
	m.part(base+Vector3.UP*.185,Vector3(.548,.012,.539),"6b3f26")
	for side in [-1,1]:
		m.part(base+Vector3(.218*side,.087,0),Vector3(.033,.174,.561),"754025")
		for end in [-1,1]:
			m.part(base+Vector3(0,.087,end*.284),Vector3(.272,.097,.011),PAPER)
			m.part(base+Vector3(.218*side,.087,end*.284),Vector3(.019,.019,.013),m.BRASS)
			m.part(base+Vector3(.074*side,.087,end*.292),Vector3(.082,.014,.006),INK)
	for end in [-1,1]:
		m.part(base+Vector3(0,.087,end*.293),Vector3(.051,.051,.008),RED,Vector3(0,0,PI/4))
	var floor := base+Vector3.UP*.191
	match job:
		0,3:
			for i in 4:
				tin(m,floor+Vector3(.259*(i%2-.5),0,.251*(i/2-.5)),i,job==3)
		1: chart(m,floor)
		2: packets(m,floor)

static func tin(m, p: Vector3, i: int, full: bool):
	var dye: String = [INK,RED,"cc8929",INK][i]
	for ring in [[.012,.224,.024,TIN],[.11,.213,.185,PAPER],[.038,.216,.018,dye],
			[.171,.216,.018,dye],[.203,.224,.029,TIN],[.219,.197,.006,"51351e"]]:
		m.part(p+Vector3.UP*ring[0],Vector3(ring[1],ring[2],ring[1]),ring[3],Vector3.ZERO,1)
	for end in [-1,1]:
		m.part(p+Vector3(0,.109,end*.107),Vector3(.062,.062,.008),dye,Vector3(0,0,PI/4))
	if full:
		for j in 8:
			var a := j*TAU/7.
			var offset := Vector3(.066 if j else 0,.228+.012*cos(j*4),0).rotated(Vector3.UP,a)
			m.part(p+offset,Vector3(.059,.041,.036),"eab54a" if i%2 else "983326",Vector3(.2,a+.89,.4),2)

static func chart(m, p: Vector3):
	# A fold-out sun chart propped on a hinged board.
	var tilt := Basis(Vector3.RIGHT,-.84)
	var mid := p+Vector3(0,.191,0)
	m.part(mid,Vector3(.502,.034,.451),INK,tilt.get_euler())
	m.part(mid+tilt.y*.019,Vector3(.456,.009,.41),PAPER,tilt.get_euler())
	for side in [-1,1]:
		m.part(mid+tilt.z*.22*side,Vector3(.522,.056,.049),"a25e32",tilt.get_euler())
		m.part(p+Vector3(.176*side,.132,.082),Vector3(.034,.279,.032),"975027",Vector3(.17,0,0))
	for j in 6:
		var h := .039+.068*sin(j*.6)
		m.part(mid+tilt*Vector3((j-2.5)*.06,.026,-.167+h*.5),Vector3(.037,.006,h),INK,tilt.get_euler())
	var sun := mid+tilt*Vector3(0,.029,.078)
	m.part(sun,Vector3(.089,.009,.089),RED,tilt.get_euler(),1)
	for j in 10:
		var ray := tilt*Basis(Vector3.UP,j*TAU/10)
		m.part(sun+ray.x*.072,Vector3(.032,.009,.011),"e88415",ray.get_euler())

static func packets(m, p: Vector3):
	for j in 3:
		var q := p+Vector3(0,.06+.119*j,0)
		var turn := Basis(Vector3.UP,.21*sin(j*4.))
		m.part(q,Vector3(.417,.118,.29),PAPER,turn.get_euler())
		for side in [-1,1]:
			m.part(q+turn.x*.099*side,Vector3(.017,.127,.303),"925735",turn.get_euler())
			m.part(q+turn.z*.148*side,Vector3(.113,.053,.009),RED,turn.get_euler())
			m.part(q+turn*Vector3(.229*side,0,0),Vector3(.073,.072,.17),"d99f61",Vector3(.75,0,.24*side))
	m.part(p+Vector3.UP*.367,Vector3(.087,.019,.087),RED,Vector3.ZERO,1)
