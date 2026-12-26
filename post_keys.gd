extends RefCounted

# American Morse. A space separates parts of a spaced letter.
const CALLS := ["RB","CW","SB"]
const CODE := [". ..|-...", ".. .|.--", "...|-..."]
const CENTER := Vector3(0,.886,.369)
const BLACK := "1c1820"
const COPPER := "ab4924"
var start := 0
var levers := []
var bases := []
var studs := []
var moving_parts := 0
var rest := []
var earned := -1
var current := -1
var step := 0
var wait := 0.
var down := false

func center(i: int) -> Vector3:
	return CENTER+Vector3.RIGHT*((i-1)*.316)

# Build into the detail tail of the existing shadowless brass batch.
func build(b):
	start = b.groups[5].size()
	for i in 3:
		bases.append(b.groups[5].size())
		var p := center(i)
		var paint: String = b.PAINT[i]
		b.part(p-Vector3.UP*.036,Vector3(.258,.023,.207),"643222",Vector3.ZERO,5)
		b.part(p-Vector3.UP*.023,Vector3(.246,.006,.198),b.BRASS,Vector3.ZERO,5)
		b.part(p-Vector3.UP*.016,Vector3(.24,.009,.191),paint,Vector3.ZERO,5)
		for side in [-1,1]:
			var base := p+Vector3(.071*side,0,-.046)
			b.part(base,Vector3(.024,.031,.036),b.BRASS,Vector3.ZERO,5)
			b.part(base+Vector3.UP*.016,Vector3(.029,.007,.038),COPPER,Vector3.ZERO,5)
			b.part(base+Vector3.UP*.022,Vector3(.018,.006,.018),b.BRASS,Vector3.ZERO,5)
			b.part(base+Vector3.UP*.025,Vector3(.003,.002,.015),BLACK,Vector3(0,.44*side,0),5)
		# Fixed fulcrum, axle, and contact under the moving arm.
		b.part(p+Vector3(0,.012,-.046),Vector3(.147,.014,.014),b.BRASS,Vector3(.785,0,0),5)
		b.part(p+Vector3(0,-.006,.057),Vector3(.028,.012,.024),COPPER,Vector3.ZERO,5)
		b.part(p+Vector3(0,.001,.057),Vector3(.021,.004,.019),b.BRASS,Vector3.ZERO,5)
		# Binding posts with slotted heads and a brass return spring.
		for side in [-1,1]:
			var end := p+Vector3(.092*side,.003,-.075)
			b.part(end,Vector3(.021,.029,.022),BLACK,Vector3.ZERO,5)
			b.part(end+Vector3.UP*.015,Vector3(.024,.007,.025),b.BRASS,Vector3.ZERO,5)
			b.part(end+Vector3.UP*.021,Vector3(.013,.006,.013),COPPER,Vector3.ZERO,5)
		for k in 4:
			b.part(p+Vector3(0,-.008+k*.006,.004),Vector3(.018,.004,.019),b.BRASS,Vector3(0,k*.51,0),5)
		b.part(p+Vector3(-.075,-.008,.044),Vector3(.05,.006,.054),b.BRASS,Vector3(0,.785,0),5)
		b.part(p+Vector3(-.075,-.004,.044),Vector3(.041,.004,.045),BLACK,Vector3(0,.785,0),5)
		for n in i+1:
			b.part(p+Vector3(-.075+.009*(n-i*.5),-.001,.044),Vector3(.005,.003,.024),b.CREAM,Vector3.ZERO,5)
		studs.append(b.groups[5].size())
		for k in 3:
			b.part(p+Vector3(.078,-.009,.014+k*.029),Vector3(.016,.006,.016),BLACK,Vector3(0,.785,0),5)
		levers.append(b.groups[5].size())
		b.part(p+Vector3(0,.022,.001),Vector3(.027,.011,.169),b.BRASS,Vector3.ZERO,5)
		b.part(p+Vector3(0,.012,.057),Vector3(.016,.009,.016),COPPER,Vector3.ZERO,5)
		b.part(p+Vector3(0,.034,.061),Vector3(.023,.019,.023),b.BRASS,Vector3.ZERO,5)
		for k in 4:
			# Nest the faces slightly to avoid coincident top planes.
			var angle := Vector3(0,k*PI/8,0)
			b.part(p+Vector3(0,.05,.061),Vector3(.05,.018+k*.0003,.05),BLACK,angle,5)
			b.part(p+Vector3(0,.06,.061),Vector3(.044,.004+k*.0003,.044),"493938",angle,5)
		b.part(p+Vector3(0,.063,.061),Vector3(.014,.003,.014),b.BRASS,Vector3(0,.785,0),5)
		moving_parts = b.groups[5].size()-levers[i]
	for j in range(start,b.groups[5].size()): rest.append(b.groups[5][j][0])

func sync(b,c):
	var mask: int = c.mail.riders.earned
	var batch: MultiMesh = b.batches[5]
	if earned!=mask:
		earned = mask
		for j in rest.size():
			var pose: Transform3D = rest[j]
			if not mask&(1<<(bases.bsearch(start+j,false)-1)): pose.origin -= Vector3(0,.34,.39)
			batch.set_instance_transform(start+j,pose)
		if b.near_rail: batch.visible_instance_count = -1 if earned else start
	for i in 3:
		if not earned&(1<<i): continue
		var visits: Array = c.midnight.visits
		var k := 0
		for n in visits.size():
			if visits[n]!=i: continue
			batch.set_instance_color(studs[i]+k,b.linear_paint("ffd263" if c.midnight.gold&(1<<n) else "b1c3c5"))
			k += 1

func pick(b,camera: Camera3D,pixel: Vector2) -> int:
	if not earned or not b.near_rail: return -1
	var o: Vector3 = b.to_local(camera.project_ray_origin(pixel))
	var d: Vector3 = b.global_basis.inverse()*camera.project_ray_normal(pixel)
	if d.z>=0.: return -1
	for i in 3:
		if earned&(1<<i) and AABB(center(i)-Vector3(.135,.047,.102),Vector3(.27,.115,.204)).intersects_ray(o,d)!=null: return i
	return -1

func next() -> int:
	for offset in range(1,4):
		var i := (current+offset)%3
		if earned&(1<<i): return i
	return -1

func strike(b,pressed: bool):
	down = pressed
	var pivot := center(current)+Vector3(0,.012,-.046)
	var turn := Basis(Vector3.RIGHT,.044 if pressed else 0.)
	for j in range(levers[current],levers[current]+moving_parts):
		var pose: Transform3D = rest[j-start]
		pose.origin = pivot+turn*(pose.origin-pivot)
		pose.basis = turn*pose.basis
		b.batches[5].set_instance_transform(j,pose)

func stop(b):
	if down: strike(b,false)
	current = -1
	wait = 0.

func ring(g,i: int):
	if i<0 or not earned&(1<<i): return
	stop(g.night_office)
	current = i
	step = 0
	wait = .18
	g.focus = g.night_office.to_global(center(i))
	g.yaw = g.night_office.rotation.y+.64
	g.pitch = .63
	g.distance = .54*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	g.desk.chapter.sync()

func advance(g,delta: float):
	wait -= delta
	if g.desk.page!="":
		if down: strike(g.night_office,false)
		wait = 0.
		return
	if wait>0.: return
	var code: String = CODE[current]
	if down:
		strike(g.night_office,false)
		g.desk_sound(preload("res://audio/clack.wav"),1.7)
		wait = .116
		if step==code.length(): wait = 0.
		elif code[step] in [" ","|"]:
			wait *= 2 if code[step]==" " else 4
			step += 1
	else:
		strike(g.night_office,true)
		g.desk_sound(preload("res://audio/clack.wav"),1.12)
		wait = .116 if code[step]=="." else .348
		step += 1
