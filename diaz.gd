extends RefCounted

# The brothers share the plaza batches. Store just the slots that move,
# with head details in the same frame as the brim and painted face.
const LINEN := "ffe8bd"
const HAIR := "34221b"
var frame: Transform3D
var head := []
var arms := []
var side: float
var last_cheer := -1.
var fingers := -1
var last_look := Vector2(99,99)

func build(m, feet: Vector3, sign_x: float):
	side = sign_x
	var ramon := side<0
	var size := 1.04 if ramon else .96
	frame = Transform3D(Basis(Vector3.UP,-side*.97).scaled(Vector3.ONE*size),feet)
	var coat := "245452" if ramon else "904323"
	var skin := "bb784c" if ramon else "aa623a"
	var start := []
	for group in m.groups: start.append(group.size())
	var sleeves := []
	m.figure(Vector3.ZERO,coat,"ddad57" if ramon else "b98144",skin,1.,false,HAIR,sleeves,true)
	var heads := [[m.HEAD,start[m.HEAD]],[1,start[1]+6],[1,start[1]+7]]
	for i in range(2,5): heads.append([2,start[2]+i])
	heads.append([1,m.groups[1].size()])
	m.part(Vector3.UP*.901,Vector3(.231,.031,.231),"623123" if ramon else "254843",Vector3.ZERO,1)
	for s in [-1.,1.]:
		if ramon:
			heads.append([2,m.groups[2].size()])
			m.part(Vector3(s*.028,.75,.105),Vector3(.074,.026,.029),HAIR,Vector3(0,s*.21,-s*.26),2)
		# Worn leather braces with brass clips on the shirt front.
		m.part(Vector3(s*.079,.54,.098),Vector3(.031,.272,.013),"623629",Vector3(.044,s*.39,-s*.1),5)
		m.part(Vector3(s*.07,.469,.111),Vector3(.034,.038,.012),m.BRASS,Vector3(0,s*.32,0),5)
		m.part(Vector3(s*.048,.656,.111),Vector3(.089,.072,.024),LINEN,Vector3(0,s*.22,s*.54),5)
		m.part(Vector3(s*.041,.64,.129),Vector3(.098,.036,.026),"ae3223" if ramon else "255879",Vector3(0,s*.29,s*.41),5)
		m.part(Vector3(s*.076,.122,0),Vector3(.116,.137,.135),"543426",Vector3.ZERO,1)
	for i in 3:
		m.part(Vector3(0,.47+.049*i,.118),Vector3(.014,.014,.009),LINEN,Vector3.ZERO,5)
	m.part(Vector3.UP*.415,Vector3(.293,.048,.236),"482d20",Vector3.ZERO,1)
	m.part(Vector3(0,.416,.121),Vector3(.056,.036,.017),m.BRASS,Vector3.ZERO,5)
	for j in 2:
		var forearm: int = m.groups[1].size()
		m.part(Vector3.ZERO,Vector3.ONE,coat,Vector3.ZERO,1)
		m.part(Vector3.ZERO,Vector3.ONE,LINEN,Vector3.ZERO,1)
		var elbow: int = m.groups[2].size()
		m.part(Vector3.ZERO,Vector3.ONE,coat,Vector3.ZERO,2)
		m.part(Vector3.ZERO,Vector3.ONE,skin,Vector3.ZERO,2)
		arms.append([sleeves[j][0],forearm,elbow,sleeves[j][2]])
	if ramon:
		fingers = m.groups[5].size()
		for digit in 4: m.part(Vector3.ZERO,Vector3.ONE,skin,Vector3.ZERO,5)
	for shape in m.groups.size():
		for i in range(start[shape],m.groups[shape].size()):
			var piece: Array = m.groups[shape][i]
			if [shape,i] in heads: head.append([shape,i,piece[0]])
			piece[0] = frame*piece[0]

func watch(batches: Dictionary, target: Vector3, cheer: float):
	var toward := frame.affine_inverse()*target
	var look := Vector2(clampf(atan2(toward.x,toward.z),-.88,.88),clampf(.33/toward.length(),.12,.31))
	look.x *= 1.-cheer*.73
	look.y -= cheer*(.24 if side<0 else .125)
	if not last_look.is_equal_approx(look):
		last_look = look
		var neck := Vector3.UP*.694
		var pivot := Transform3D(Basis.from_euler(Vector3(look.y,look.x,0)),neck)
		pivot.origin -= pivot.basis*neck
		for piece in head:
			batches[piece[0]].set_instance_transform(piece[1],frame*pivot*piece[2])
	if cheer==last_cheer: return
	for j in 2:
		var s := 2.*j-1.
		var hand := Vector3(s*.146,.456,.152)
		if j==1:
			if side<0:
				hand = Vector3(.133,.55,.327).lerp(Vector3(.237,.89,.184),cheer)
				var wrist := Transform3D(Basis(Vector3.RIGHT,1.42*(1.-cheer)),hand)
				for digit in 4:
					var x := (digit-1.5)*.021
					var joint := Transform3D(Basis(Vector3.BACK,-x*5.*cheer),Vector3(x,.061,0))
					joint.basis = joint.basis.scaled_local(Vector3(.018,.056 if digit!=3 else .041,.026))
					batches[5].set_instance_transform(fingers+digit,frame*wrist*joint)
			else:
				hand = hand.lerp(Vector3(.175,.838,.092),cheer)
		elif last_cheer>=0.:
			continue
		sleeve(batches,j,s,hand)
	last_cheer = cheer

func sleeve(batches: Dictionary, j: int, s: float, hand: Vector3):
	var shoulder := Vector3(s*.132,.649,0)
	var span := hand-shoulder
	var bend := Vector3(.69*s,-1.,-.22).slide(span.normalized()).normalized()
	var elbow := shoulder.lerp(hand,.5)+bend*sqrt(.194*.194-span.length_squared()*.25)
	var part: Array = arms[j]
	var coat: MultiMesh = batches[1]
	var skin: MultiMesh = batches[2]
	coat.set_instance_transform(part[0],frame*link(shoulder,elbow,.096))
	coat.set_instance_transform(part[1],frame*link(elbow,hand,.082))
	coat.set_instance_transform(part[1]+1,frame*link(elbow.lerp(hand,.66),elbow.lerp(hand,.79),.088))
	skin.set_instance_transform(part[2],frame*Transform3D(Basis.from_scale(Vector3.ONE*.094),elbow))
	skin.set_instance_transform(part[3],frame*Transform3D(Basis.from_scale(Vector3(.082,.105,.092)),hand))
	skin.set_instance_transform(part[2]+1,frame*Transform3D(Basis.from_scale(Vector3(.039,.061,.047)),hand+Vector3(-s*.035,.009,.021)))

static func link(a: Vector3,b: Vector3,width: float) -> Transform3D:
	var axis := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	return Transform3D(axis.scaled_local(Vector3(width,a.distance_to(b)+.014,width)),a.lerp(b,.5))
