extends "res://flatcar.gd"

const GOODS := ["Tin","Fruit","Cloth"]
const MASS := [.036,.023,.012]
var slots := []
var brake_percent := 0

func braking() -> float:
	return 1.+brake_percent*.01

var band := -1
var reward := 0
var returning
var order := ""
var small_load := false

func weight() -> float:
	var mass := 1.06
	for item in slots: mass += MASS[item]
	return mass

func title() -> String:
	return "%d / 5 crates"%count+("  •  Brake +%d%%"%brake_percent if brake_percent else "") if count else "Empty wagon"

func waybill() -> String:
	var cargo := []
	for i in slots.size():
		cargo.append(GOODS[slots[i]]+(" ★" if band==i else ""))
	return "  ·  ".join(cargo) if cargo else "Market complete"

func book(m,day: int,line: int,before: Array):
	if line<3:
		reward = m.sizes[line]
		build(m.supplier,m.state.slice(1),false)
	else:
		order = m.ORDERS[day][line-3]
		build(m.supplier,before.slice(1),false)
		# The rules settle the booking on dispatch. Stage both manifests
		# before departure so even an unattended run changes at the halt.
		returning = get_script().new()
		var final: bool = m.job<0
		returning.build(m.supplier,[] if final else m.state.slice(1),not final)
		var bill: int = m.BILLS[day][line-3]
		reward = bill/10+bill%10
		returning.brake_percent = m.boost(returning.slots)
		returning.reward = reward
		returning.order = order
		add_child(returning)
		returning.hide()
	brake_percent = m.boost(slots)

func bay(i: int) -> Vector3:
	return Vector3(-1.214+.5*i,.87,0)

func build(owner: int,goods: Array,gift: bool):
	slots = goods
	count = slots.size()
	band = count-1 if gift else -1
	deck(LIVERY[owner])
	brake_wheel()
	for i in 5:
		var p := bay(i)
		# Brass separators mark empty places as well as loaded ones.
		part(p+Vector3(-.246,.006,0),Vector3(.012,.012,.839),BRASS)
		if i>=count: continue
		part(p+Vector3.UP*.168,Vector3(.448,.336,.808),LIVERY[slots[i]],Vector3.ZERO,0,DECKING,4)
		if i==band:
			for side in [-1,1]: part(p+Vector3(0,.236,side*.416),Vector3(.085,.464,.014),BRASS)
			part(p+Vector3.UP*.468,Vector3(.085,.016,.845),BRASS)
			part(p+Vector3.UP*.469,Vector3(.466,.016,.071),BRASS)
			part(p+Vector3.UP*.482,Vector3(.109,.013,.109),"ac281e",Vector3(0,PI/4,0))
			part(p+Vector3.UP*.492,Vector3(.061,.01,.061),BRASS,Vector3(0,PI/4,0))
		match slots[i]:
			0:
				part(p+Vector3.UP*.383,Vector3(.384,.094,.739),"97a5a7",Vector3.ZERO,0,2)
			1:
				for j in 10:
					var at := p+Vector3((j%2-.5)*.173,.37+.011*sin(4*i+j),(j/2-2)*.15)
					part(at,Vector3(.149,.153,.144),["bb2f18","db5016","edac29","8ca442"][(j+i)%4],Vector3.ZERO,2)
			2:
				for s in [-1,1]:
					part(p+Vector3(s*.096,.37,0),Vector3(.159,.731,.159),"c86a44" if s==1 else "f2d5a3",Vector3(PI/2,0,0),1)
	running_parts()
	for i in count: trim(i)
	finish(true)
	prepare_small()
	if batches.has(2):
		for child in get_children():
			if child.multimesh==batches[2]: child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func trim(i: int):
	var p := bay(i)
	for side in [-1,1]:
		part(p+Vector3(.215*side,.221,0),Vector3(.026,.442,.815),"b47841",Vector3.ZERO,0,DECKING,2)
		part(p+Vector3(0,.387,.394*side),Vector3(.409,.103,.021),LIVERY[slots[i]])
		for x in [-.162,.162]:
			part(p+Vector3(x,.217,.415*side),Vector3(.036,.434,.018),"774328")
			part(p+Vector3(x,.392,.427*side),Vector3(.016,.016,.008),BRASS)
		match slots[i]:
			0:
				part(p+Vector3(0,.433,.244*side),Vector3(.397,.012,.048),IRON)
				for j in 3:
					part(p+Vector3(.191*side,.348+.03*j,0),Vector3(.009,.009,.728),IRON)
			2:
				for k in [-1,1]:
					part(p+Vector3(.096*k,.37,side*.22),Vector3(.168,.037,.168),"3b5267",Vector3(PI/2,0,0),1)

func select_detail(depth: float,pixels: float):
	super.select_detail(depth,pixels)
	var small := depth*(32. if small_load else 26.)>pixels
	if small==small_load: return
	small_load = small
	batches[1].mesh = small_drum if small else part_mesh(1)
	if batches.has(2): batches[2].mesh = small_round if small else part_mesh(2)
