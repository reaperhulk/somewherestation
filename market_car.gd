extends "res://flatcar.gd"

const GOODS := ["Tin","Fruit","Cloth"]
const MASS := [.036,.023,.012]
var slots := []
var brake_percent := 0
var certificates := 0
var far_fruit := 0

func braking() -> float:
	return 1.+brake_percent*.01

var band := -1
var double_band := false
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
		cargo.append(GOODS[slots[i]]+(" ★" if band==i or (double_band and i==band-1) else ""))
	return "  ·  ".join(cargo) if cargo else "Market complete"

func book(m,day: int,line: int,before: Array):
	if line<3:
		reward = m.sizes[line]
		build(m.supplier,m.state.slice(1),false,m.brakes)
	else:
		order = m.ORDERS[day][line-3]
		build(m.supplier,before.slice(1),false,m.brakes)
		# The rules settle the booking on dispatch. Stage both manifests
		# before departure so even an unattended run changes at the halt.
		returning = get_script().new()
		var final: bool = m.job<0
		var cargo: Array = [] if final else m.state.slice(1)
		if final and m.returning_book>=0:
			cargo.append(m.returning_book)
			order = "School "+GOODS[m.returning_book].to_lower()
		returning.build(m.supplier,cargo,not final,m.brakes,day>=6)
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

func build(owner: int,goods: Array,gift: bool,earned := 0,pair := false):
	double_band = gift and pair
	certificates = earned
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
		if i==band or (double_band and i==band-1):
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
	# Interleave the apples on each lid. At a distance retain a checkerboard
	# across every crate, including the last, with one instance limit.
	if groups[2]:
		var rest := []
		var top := []
		for i in groups[2].size():
			if (i%2+i/2)%2: rest.append(groups[2][i])
			else: top.append(groups[2][i])
		far_fruit = top.size()
		groups[2] = top+rest
	running_parts()
	for kind in 3:
		if earned&(1<<kind): badge(kind)
	for i in count: trim(i)
	finish(true)
	prepare_small()
	if batches.has(2):
		for child in get_children():
			if child.multimesh==batches[2]: child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# One painted plate per qualification. The lever beneath each plate
# points up when that type of cargo is riding on the wagon.
func badge(kind: int):
	var engaged := kind in slots
	for side in [-1,1]:
		var p := Vector3([-1.112,-.185,.71][kind],1.054,side*.505)
		var front: Vector3 = Vector3.BACK*side
		part(p,Vector3(.36,.276,.042),IRON)
		part(p+front*.026,Vector3(.342,.259,.018),BRASS)
		part(p+front*.039,Vector3(.313,.232,.013),LIVERY[kind])
		for x in [-.132,.132]:
			part(p+front*.048+Vector3.RIGHT*x,Vector3(.019,.019,.008),"ffdf95")
		var q := p+front*.054
		match kind:
			0: # Stacked sheets with a bright turned edge.
				for j in 3:
					var sheet := q+Vector3(.009*j-.01,.048*j-.049,0)
					part(sheet,Vector3(.175,.038,.013),"abc9d0",Vector3(0,0,.12),0,2)
					part(sheet+front*.009,Vector3(.175,.009,.006),"fff6dc",Vector3(0,0,.12))
			1: # A red apple with a hand-painted leaf.
				for x in [-.03,.03]:
					part(q+Vector3(x,-.014,0),Vector3(.098,.024,.132),"ec4020",Vector3(PI/2,0,0),1)
				part(q+Vector3(0,.053,0),Vector3(.013,.051,.012),"ffdfa1")
				part(q+Vector3(.037,.075,0),Vector3(.071,.033,.013),"bcdb4b",Vector3(0,0,.35))
				part(q+Vector3(-.044,.007,side*.014),Vector3(.018,.032,.006),"ffca81",Vector3(0,0,-.22))
			2: # Spool of scarlet thread.
				part(q,Vector3(.116,.128,.02),"e9532e")
				for y in [-.073,.073]:
					part(q+Vector3.UP*y,Vector3(.17,.025,.029),"ffe2a0")
				for j in range(-1,2):
					part(q+front*.013+Vector3.UP*(.031*j),Vector3(.114,.009,.006),"ffb952",Vector3(0,0,.16))
		var pivot := p+Vector3(0,-.249,side*.09)
		var tilt := .65 if engaged else -.65
		part(pivot,Vector3(.24,.075,.028),IRON)
		part(pivot+front*.019,Vector3(.16,.021,.017),BRASS,Vector3(0,0,tilt))
		part(pivot+front*.023+Vector3.RIGHT.rotated(Vector3.BACK,tilt)*.081,Vector3(.058,.043,.026),"ffce45" if engaged else "993e27")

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
	if batches.has(2):
		batches[2].mesh = small_round if small else part_mesh(2)
		batches[2].visible_instance_count = far_fruit if small else -1
