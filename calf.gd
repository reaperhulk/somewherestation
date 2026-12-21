extends RefCounted

# Animate only the foreground calf during Ben's visit. Keep both in the
# corral's ordinary batches so the board view has no extra draw calls.
var head := []
var ears := []
var pivot: Vector3
var poll: Vector3

func mark(m) -> Array:
	return m.groups.map(func(items): return items.size())

func remember(m, start: Array, parts: Array):
	for shape in start.size():
		for slot in range(start[shape],m.groups[shape].size()):
			parts.append([shape,slot,m.groups[shape][slot][0]])

func build(m, p: Vector3, coat: String, near_gate: bool):
	var cream := "ffe7bd"
	m.part(p+Vector3.UP*.55,Vector3(.5,.48,1.02),coat,Vector3.ZERO,2)
	m.part(p+Vector3(0,.56,-.27),Vector3(.51,.48,.49),coat,Vector3.ZERO,2)
	m.part(p+Vector3(0,.54,-.095),Vector3(.508,.477,.26),cream,Vector3(.22,0,0),2)
	for side in [-1,1]:
		for end in [-1,1]:
			var foot := p+Vector3(.155*side,0,.295*end+.035*side)
			m.part(foot+Vector3.UP*.403,Vector3(.159,.392,.18),coat,Vector3.ZERO,2)
			m.part(foot+Vector3.UP*.211,Vector3(.084,.24,.092),coat,Vector3.ZERO,1)
			m.part(foot+Vector3.UP*.104,Vector3(.086,.112,.095),cream,Vector3.ZERO,1)
			m.part(foot+Vector3(0,.034,.018),Vector3(.108,.079,.137),"39262a",Vector3.ZERO,2)
	m.part(p+Vector3(0,.685,.35),Vector3(.41,.436,.53),coat,Vector3(-.65,0,0),2)
	var start := mark(m)
	var h := p+Vector3(0,.883,.57)
	m.part(h,Vector3(.398,.435,.429),coat,Vector3.ZERO,2)
	m.part(h+Vector3(0,-.042,.135),Vector3(.204,.37,.265),cream,Vector3(-.45,0,0),2)
	m.part(h+Vector3(0,-.108,.253),Vector3(.287,.166,.179),"b8715b",Vector3.ZERO,2)
	m.part(h+Vector3(0,-.168,.215),Vector3(.219,.086,.14),"623631",Vector3.ZERO,2)
	for side in [-1,1]:
		m.part(h+Vector3(.072*side,-.096,.326),Vector3(.042,.031,.019),"371c1c",Vector3(0,.39*side,.37*side),2)
		var eye := h+Vector3(.143*side,.032,.137)
		m.part(eye,Vector3.ONE*.064,"21161b",Vector3.ZERO,2)
		m.part(eye+Vector3(.013*side,.012,.024),Vector3.ONE*.014,"fffadd",Vector3.ZERO,2)
	if near_gate:
		pivot = p+Vector3(0,.68,.36)
		poll = h+Vector3.UP*.124
		remember(m,start,head)
	start = mark(m)
	for side in [-1,1]:
		var ear := h+Vector3(side*.245,.137,0)
		var angle := Vector3(0,0,side*.37)
		m.part(ear,Vector3(.265,.113,.093),coat,angle,2)
		m.part(ear+Vector3.BACK*.029,Vector3(.196,.072,.051),"df9169",angle,2)
	if near_gate: remember(m,start,ears)

func around(point: Vector3, rotation: Basis) -> Transform3D:
	return Transform3D(rotation,point-rotation*point)

func pose(m, bow: float, turn: float, flick: float):
	var nod := around(pivot,Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,bow))
	var twitch := nod*around(poll,Basis(Vector3.RIGHT,flick))
	for part in head: m.batches[part[0]].set_instance_transform(part[1],nod*part[2])
	for part in ears: m.batches[part[0]].set_instance_transform(part[1],twitch*part[2])
