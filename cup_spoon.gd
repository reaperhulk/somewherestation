extends RefCounted

# The player's right sleeve, hand and spoon share the counter batches.
const SHOULDER := Vector3(.352,.876,-.06)
var sleeve: int
var hand: int
var stem: int
var bowl: int
var rims := []
var home := []
var paint: Color

func setup(m):
	sleeve = m.groups[1].size()+1
	hand = m.groups[2].size()
	stem = m.groups[0].size()
	bowl = m.groups[2].size()
	m.part(Vector3(0,.63,.36),Vector3.ONE*.001,"bab8a6")
	m.part(Vector3(0,.63,.36),Vector3.ONE*.001,"b9b4a2",Vector3.ZERO,2)
	hand += 1

func register(m):
	rims.append(m.groups[1].size()+1)

func remember(m):
	for pair in [[1,sleeve],[2,hand],[0,stem],[2,bowl]]:
		home.append(m.batches[pair[0]].get_instance_transform(pair[1]))
	paint = m.batches[1].get_instance_color(rims[0])

func clear(m):
	var i := 0
	for pair in [[1,sleeve],[2,hand],[0,stem],[2,bowl]]:
		m.batches[pair[0]].set_instance_transform(pair[1],home[i])
		i += 1
	for rim in rims: m.batches[1].set_instance_color(rim,paint)

func stick(a: Vector3,b: Vector3,r: float) -> Transform3D:
	var axis := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	return Transform3D(axis.scaled_local(Vector3(r,a.distance_to(b),r)),(a+b)*.5)

func reach(m, place: float, lift: float):
	var tip := Vector3(.02+.27*place,.855+.126*lift,.326)
	var delta := tip-SHOULDER
	# Two fixed lengths meet at the wrist. Bend toward the top of
	# the counter so the spoon clears the nearer rims on the way over.
	var bend := Vector3.UP.slide(delta.normalized()).normalized()
	var wrist := (tip+SHOULDER)*.5+bend*sqrt(maxf(0.,.28*.28-.25*delta.length_squared()))
	m.batches[1].set_instance_transform(sleeve,stick(SHOULDER,wrist,.083))
	m.batches[2].set_instance_transform(hand,Transform3D(Basis.from_scale(Vector3.ONE*.092),wrist))
	m.batches[0].set_instance_transform(stem,stick(wrist,tip,.015))
	m.batches[2].set_instance_transform(bowl,Transform3D(Basis.from_scale(Vector3(.054,.035,.049)),tip))
