extends RefCounted

const BASE := Vector3(-7.84,0,1.17)
const POSTS := [Vector3(-8.27,0,-0.13),Vector3(-9.04,0,1.92),Vector3(-8.12,0,3.88),Vector3(-6.32,0,5.19)]
const PAINT := "235054"
const TRIM := "f0c07c"

static func build(m, wire, books, almanac):
	# All parts share the town batches. The central sounder and key sit
	# on the counter, with a lit indicator for each line.
	var p := BASE
	for x in [-0.98,0.94]:
		for z in [-0.75,0.75]:
			m.part(p+Vector3(x,-0.836,z),Vector3(0.143,1.86,0.143),m.WOOD)
	for i in 13:
		m.part(p+Vector3((i-6)*0.18,0.089,0),Vector3(0.174,0.29,1.76),m.WOOD if i%2 else "a66a41")
	for i in 13:
		m.part(p+Vector3((i-6)*0.16,1.23,-0.64),Vector3(0.155,2.05,0.12),PAINT)
	for side in [-1,1]:
		m.part(p+Vector3(side*0.951,1.23,0.47),Vector3(0.092,2.03,0.092),PAINT)
		m.part(p+Vector3(side*0.789,1.926,0.47),Vector3(0.061,0.536,0.062),TRIM,Vector3(0,0,side*0.8))
		m.part(p+Vector3(side*0.95,1.23,-0.19),Vector3(0.09,2.04,0.8),PAINT)
	m.part(p+Vector3(0,2.26,-0.05),Vector3(2.32,0.12,1.79),m.ROOF,Vector3(0.13,0,0))
	m.part(p+Vector3(0,2.102,0.78),Vector3(2.32,0.117,0.062),TRIM)
	for i in 11:
		m.part(p+Vector3((i-5)*0.217,2.33,-0.05),Vector3(0.034,0.045,1.79),m.WOOD,Vector3(0.13,0,0),5)
	m.part(p+Vector3(0,0.588,0.346),Vector3(1.82,0.739,0.42),"7f4126")
	m.part(p+Vector3(0,0.99,0.35),Vector3(1.94,0.081,0.592),"bb7447")
	for i in 3:
		var x := (i-1)*0.57
		m.part(p+Vector3(x,0.604,0.57),Vector3(0.507,0.514,0.041),PAINT)
		m.part(p+Vector3(x,0.604,0.602),Vector3(0.408,0.41,0.038),"346660")
		if books.funded:
			# Three pigeonholes, one per town, with a spine for each telegram.
			m.part(p+Vector3(x,0.604,0.625),Vector3(0.39,0.352,0.024),"392320")
			for j in 3:
				if books.read_before(i,j):
					var spine := p+Vector3(x+(j-1)*0.113,0.586,0.653)
					m.part(spine,Vector3(0.106,0.29,0.068),books.COVERS[j])
					for y in [-0.09,0.074]:
						m.part(spine+Vector3(0,y,0.036),Vector3(0.102,0.018,0.01),TRIM,Vector3.ZERO,5)
		var slot := p+Vector3(x,1.642,-0.544)
		m.part(slot,Vector3(0.505,0.492,0.114),m.WOOD)
		m.part(slot+Vector3.BACK*0.071,Vector3(0.442,0.43,0.039),"291d1c")
		m.part(slot+Vector3.BACK*0.107,Vector3(0.212,0.067,0.212),m.BRASS,Vector3(PI/2,0,0),1)
		var live: bool = wire.stage[i]==wire.LIVE
		m.part(slot+Vector3.BACK*0.152,Vector3(0.119,0.124,0.042),"ffb354" if live else "392829",Vector3.ZERO,4 if live else 0)
		for j in i+1:
			m.part(slot+Vector3((j-i*0.5)*0.07,-0.15,0.103),Vector3(0.036,0.044,0.019),TRIM)
	m.part(p+Vector3(0.06,1.063,0.389),Vector3(0.67,0.06,0.352),m.IRON)
	for x in [-0.18,-0.045]:
		m.part(p+Vector3(x,1.205,0.365),Vector3(0.117,0.236,0.117),"b0502e",Vector3.ZERO,1)
		for y in [1.106,1.322]:
			m.part(p+Vector3(x,y,0.365),Vector3(0.129,0.03,0.129),m.BRASS,Vector3.ZERO,1)
	m.part(p+Vector3(-0.11,1.365,0.362),Vector3(0.355,0.031,0.077),m.IRON)
	m.part(p+Vector3(0.156,1.15,0.38),Vector3(0.062,0.122,0.08),m.BRASS)
	m.part(p+Vector3(0.246,1.22,0.38),Vector3(0.31,0.029,0.06),m.BRASS,Vector3(0,0,0.11))
	m.part(p+Vector3(0.374,1.269,0.38),Vector3(0.117,0.06,0.117),m.IRON,Vector3.ZERO,1)
	if books.seen==511:
		var gift := p+Vector3(-0.59,1.129,0.348)
		m.part(gift,Vector3(0.448,0.089,0.346),"f0d196")
		for y in [-0.052,0.052]:
			m.part(gift+Vector3.UP*y,Vector3(0.466,0.021,0.364),"782e26")
		for i in 3:
			m.part(gift+Vector3.RIGHT*(i-1)*0.041,Vector3(0.026,0.137,0.371),["4988bd","e67b52","63ad78"][i])
		# Bound copies stack above the children's manuscript, spine to the street.
		for i in almanac.volumes():
			var cover := gift+Vector3(0,0.116+0.091*i,0)
			m.part(cover,Vector3(0.409,0.061,0.309),"ecd195",Vector3.ZERO,5)
			for side in [-1,1]:
				m.part(cover+Vector3.UP*0.038*side,Vector3(0.43,0.015,0.324),almanac.COVERS[i],Vector3.ZERO,5)
			m.part(cover+Vector3.BACK*0.154,Vector3(0.429,0.088,0.019),almanac.COVERS[i],Vector3.ZERO,5)
			for j in i+1:
				m.part(cover+Vector3((j-i*0.5)*0.033,0,0.166),Vector3(0.012,0.046,0.006),TRIM,Vector3.ZERO,5)
	for j in 4:
		m.part(p+Vector3(-0.593,1.036+0.009*j,0.338),Vector3(0.39,0.012,0.324),"f8dc9a",Vector3(0,j*0.14,0))
	m.part(p+Vector3(0.702,1.184,0.309),Vector3(0.181,0.307,0.181),"b96832",Vector3.ZERO,1)
	for y in [1.053,1.337]:
		m.part(p+Vector3(0.702,y,0.309),Vector3(0.25,0.046,0.25),m.WOOD,Vector3.ZERO,1)
	for i in wire.active()+1:
		var pole: Vector3 = POSTS[i]
		m.part(pole+Vector3.UP*1.43,Vector3(0.105,3.58,0.105),m.WOOD)
		m.part(pole+Vector3.UP*2.966,Vector3(0.882,0.091,0.097),"91633c")
		for side in [-1,1]:
			var end := pole+Vector3(side*0.345,3.082,0)
			m.part(end,Vector3(0.103,0.174,0.105),"55998a",Vector3.ZERO,1)
			if i==0:
				continue
			var start: Vector3 = end+POSTS[i-1]-pole
			var a := start
			for k in range(1,7):
				var t := k/6.0
				var b := start.lerp(end,t)-Vector3.UP*0.85*t*(1-t)
				var span := b-a
				var rot := Basis(Quaternion(Vector3.UP,span.normalized())).get_euler()
				m.part((a+b)/2,Vector3(0.017,span.length()+0.003,0.017),m.IRON,rot,5)
				a = b
