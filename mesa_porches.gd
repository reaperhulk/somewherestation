extends "res://model.gd"

# Batch each porch separately so a close-up can cull the other stops.
# Keep the east end of
# every platform free for passengers boarding and the freight crane.
var hosts := []
var count := 0
var waving := -1

func build(stops: Array,step: float,n: int):
	count = n
	street_details = true
	for i in mini(stops.size(),n):
		var town: int = stops[i]
		var floor := Vector3(step*(i+1)-.49,.19,-.906)
		var p := floor+Vector3(-.248,0,-.027)
		var sleeves := []
		figure(p,["efe1c2","2e6768","9a2440"][town],["50362c","edc27f","553067"][town],["9f593c","753d2b","cc8157"][town],.852,town!=0,"341d13",sleeves,true)
		tailor(p,.852,"341d13",[1,0,2][town])
		var stand := floor+Vector3(-.767,0,.031)
		match town:
			0:
				part(p+Vector3(0,.326,.107),Vector3(.217,.397,.027),"783a20")
				for side in [-1,1]:
					part(p+Vector3(.07*side,.548,.094),Vector3(.031,.117,.021),"70351e")
					part(p+Vector3(.07*side,.498,.126),Vector3.ONE*.023,BRASS)
				camera_box(stand)
			1: pie_stall(stand)
			2: costumes(stand)
		finish(true)
		hosts.append([p+Vector3(.125,.57,-.012),sleeves[1],batches[1],batches[2]])
	for node in get_children():
		node.visibility_range_end = 11.
		node.visibility_range_end_margin = 1.

func wave(index: int,t: float):
	if index>=hosts.size(): return
	if t<=0. and waving<0: return
	var pivot: Vector3 = hosts[index][0]
	var parts: Array = hosts[index][1]
	var tilt := Basis(Vector3.RIGHT,(-2.24+.33*cos(t*8.))*smoothstep(0.,.46,t))
	var move := Transform3D(tilt,pivot-tilt*pivot)
	hosts[index][2].set_instance_transform(parts[0],move*parts[1])
	hosts[index][3].set_instance_transform(parts[2],move*parts[3])
	waving = index if t>0. else -1

func camera_box(p: Vector3):
	for leg in [Vector3(-.194,0,.164),Vector3(.194,0,.164),Vector3(0,0,-.215)]:
		strut(p+leg,p+Vector3.UP*.511,.036,"ae682e",0)
	part(p+Vector3.UP*.508,Vector3(.346,.041,.297),WOOD)
	for i in 6:
		part(p+Vector3(0,.657,-.088+.029*i),Vector3(.299-.008*i,.224-.008*i,.024),"382730")
	for z in [-.126,.104]:
		part(p+Vector3(0,.657,z),Vector3(.348,.277,.045),"c67934")
		for x in [-.141,.141]:
			part(p+Vector3(x,.657,z+.024),Vector3(.026,.266,.011),BRASS)
	for lens in [[.145,.128,BRASS],[.212,.151,BRASS],[.226,.119,IRON],[.234,.074,"335565"]]:
		part(p+Vector3(0,.657,lens[0]),Vector3(lens[1],.073 if lens[0]==.145 else .018,lens[1]),lens[2],Vector3(PI/2,0,0),1,2)

func pie_stall(p: Vector3):
	for x in [-.17,.17]:
		for z in [-.13,.13]:
			part(p+Vector3(x,.181,z),Vector3(.047,.362,.047),WOOD)
	part(p+Vector3.UP*.365,Vector3(.47,.052,.384),"f2d9a1")
	part(p+Vector3(0,.311,.187),Vector3(.47,.125,.024),"a92d20")
	for j in 6:
		part(p+Vector3((j-2.5)*.078,.311,.202),Vector3(.038,.123,.01),"ffdfac",Vector3.ZERO,5)
	part(p+Vector3.UP*.405,Vector3(.337,.032,.337),"476178",Vector3.ZERO,1)
	part(p+Vector3.UP*.436,Vector3(.316,.042,.316),"ce722c",Vector3.ZERO,1)
	part(p+Vector3.UP*.456,Vector3(.259,.012,.259),"8a3023",Vector3.ZERO,1)
	for i in range(-2,3):
		for j in 2:
			var a := i*.051
			var b := sqrt(.149*.149-a*a)*2.
			part(p+Vector3(a if j else 0,.464+j*.006,0 if j else a),Vector3(.022,.012,b) if j else Vector3(b,.012,.022),"ffba5b",Vector3.ZERO,5)

func costumes(p: Vector3):
	part(p+Vector3.UP*.158,Vector3(.459,.316,.344),"31525c")
	for y in [.03,.249,.318]:
		part(p+Vector3.UP*y,Vector3(.471,.025,.354),BRASS)
	for x in [-.153,.153]:
		part(p+Vector3(x,.161,.178),Vector3(.04,.316,.02),"ce8641")
	part(p+Vector3(0,.242,.189),Vector3(.071,.096,.019),BRASS)
	part(p+Vector3.UP*.412,Vector3(.241,.164,.241),"9c273c",Vector3.ZERO,1)
	for y in [.354,.421]:
		part(p+Vector3.UP*y,Vector3(.28,.035,.28),BRASS,Vector3.ZERO,1)
	for j in 8:
		var angle := TAU*j/8.
		var edge := Vector3(sin(angle),0,cos(angle))*.126
		part(p+edge+Vector3.UP*.471,Vector3(.092,.092,.023),BRASS,Vector3(0,angle,PI/4))
		part(p+edge+Vector3.UP*.543,Vector3.ONE*.043,"ffedb5",Vector3.ZERO,2)
