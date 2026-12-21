extends RefCounted

# The coach passes the crane before even the shorter of the two west
# approaches enters its braking window. Heights are in coach coordinates.
const Model = preload("res://model.gd")
const AT := 12.4
const END := 15.3
const BOTTOM := .69
const TRAVEL := 1.64
const REACH := .144
const COLORS := ["276863","99382b","274981"]
var spacing := 0.
var front: Node3D
var front_hook: Node3D
var sweep := 0.
var sight: MultiMesh
var bright := false
var open_after := 0.
var post: Node3D
var guide: Node3D
var hook: Node3D
var bags := []
var heights := []
var slots := []
var lift := 0.
var raising := false
var locked := false
var crossed := false
var caught := -1
var control: Button
var label := ""
var list := ""

func begin(cab, letters: Array):
	var g = cab.game
	spacing = g.CAR_OFFSETS[3]-g.CAR_OFFSETS[2]
	slots = letters
	var book = g.service.mailbag
	var names := PackedStringArray()
	for i in slots: names.append(book.PACKETS[i][book.dates[i].size()])
	list = "Low to high    /    "+"    •    ".join(names) if names.size()>1 else names[0]
	var frame: Transform3D = cab.line.route.sample_baked_with_rotation(g.PARKED+AT-g.CAR_OFFSETS[2],true).rotated_local(Vector3.UP,-PI/2)
	# Measure along the same curve the coach uses. Leave room for the
	# blades, the lamp and a cap on the turnout before swinging out.
	var stand = g.bluff.stand
	var lamp: Vector3 = stand.transform*stand.BASE
	open_after = cab.line.route.get_closest_offset(lamp)+g.CAR_OFFSETS[2]-g.PARKED+.58
	var mast := Model.new()
	post = mast
	g.add_child(post)
	post.transform = frame
	mast.part(Vector3(0,.99,1.8),Vector3(.14,3.13,.14),"804127")
	mast.part(Vector3(0,2.58,1.8),Vector3(.192,.104,.192),mast.BRASS)
	mast.part(Vector3(0,2.72,1.8),Vector3(.64,.23,.08),"4f2a21")
	var board := Label3D.new()
	board.position = Vector3(0,2.72,1.848)
	board.text = "MAIL"
	board.pixel_size = .003
	board.font_size = 56
	board.outline_size = 0
	board.modulate = Color("ffe6ab")
	mast.add_child(board)
	for j in slots.size():
		var height := 1.61+(j-(slots.size()-1)*.5)*.61
		heights.append(height)
		mast.part(Vector3(0,height+.125,1.52),Vector3(.052,.052,.58),mast.IRON)
		mast.part(Vector3(0,height+.11,1.24),Vector3(.06,.105,.064),mast.BRASS)
		mast.part(Vector3(0,height+.123,1.8),Vector3(.164,.092,.164),mast.BRASS)
		var bag := Model.new()
		bags.append(bag)
		post.add_child(bag)
		bag.position = Vector3(0,height,1.24)
		pouch(bag,slots[j])
	mast.finish()
	mount(g.cars[2])
	cab.add_key("Hold C    Lift hook",func(): pass,g.desk.RED)
	control = cab.buttons.get_child(-1)
	control.button_down.connect(hold.bind(true))
	control.button_up.connect(hold.bind(false))
	update_height(0.)

func mount(car: Node3D):
	var upright := Model.new()
	guide = upright
	car.add_child(guide)
	guide.hide()
	upright.part(Vector3(0,1.45,.657),Vector3(.058,1.86,.064),upright.IRON)
	for y in [.87,1.84]:
		upright.part(Vector3(0,y,.606),Vector3(.13,.105,.196),upright.BRASS)
	var arm := Model.new()
	hook = arm
	guide.add_child(arm)
	arm.position.z = .666
	arm.rotation.y = PI*.5
	arm.part(Vector3.ZERO,Vector3(.118,.136,.114),upright.BRASS)
	arm.part(Vector3(0,0,.264),Vector3(.061,.057,.52),upright.IRON)
	arm.part(Vector3(-.057,0,.524),Vector3(.155,.047,.051),upright.BRASS)
	arm.strut(Vector3(-.127,0,.524),Vector3(-.167,.086,.524),.036,upright.BRASS)
	if front:
		# Square sleeve on the moving shaft, visible folded and extended.
		arm.part(Vector3(0,0,.204),Vector3(.116,.17,.164),"a82c18",Vector3.ZERO,0,2)
	arm.finish(front!=null)
	if front: sight = arm.batches[0]
	upright.finish()

func offset() -> float:
	return spacing if front else 0.

func missed(cab):
	front = guide
	front_hook = hook
	mount(cab.game.cars[3])
	guide.show()
	raising = false
	locked = false
	lift = 0.
	update_height(0.)

func pouch(m, slot: int):
	for side in [-1,1]:
		m.strut(Vector3(side*.13,-.151,0),Vector3(0,.09,0),.032,"673923")
	m.part(Vector3(0,-.287,0),Vector3(.368,.302,.17),COLORS[slot])
	m.part(Vector3(0,-.164,0),Vector3(.39,.062,.189),"88472a")
	m.part(Vector3(0,-.296,.088),Vector3(.224,.131,.012),"fff0c9")
	for side in [-1,1]:
		m.part(Vector3(.049*side,-.277,.098),Vector3(.121,.01,.009),"985735",Vector3(0,0,.6*side))
	m.part(Vector3(0,-.31,.105),Vector3.ONE*.038,"b32617",Vector3.ZERO,2)
	m.finish()

func hold(value: bool):
	if crossed: return
	if front:
		if not value: return
		if locked:
			locked = false
		elif aligned()>=0:
			locked = true
			hook.position.y = heights[aligned()]
		update_height(0.)
		return
	raising = value
	var j := aligned()
	if not raising and j>=0:
		var h: float = heights[j]-BOTTOM
		lift = h if fposmod(lift,2.*TRAVEL)<=TRAVEL else 2.*TRAVEL-h
	update_height(0.)

func aligned() -> int:
	for j in heights.size():
		if absf(heights[j]-hook.position.y)<=REACH: return j
	return -1

func update_height(delta: float):
	if front:
		if not locked:
			sweep += delta
			hook.position.y = BOTTOM+pingpong(maxf(0.,sweep-1.03)*.59,TRAVEL)
		var on_target := aligned()>=0
		if bright!=on_target:
			bright = on_target
			sight.set_instance_color(sight.instance_count-1,Model.linear_paint("ffdb44" if bright else "a82c18"))
		control.text = "C    Reset" if locked else ("C    Lock now" if on_target else "Wait for gold")
		control.modulate = Color("ffcf74") if on_target else Color.WHITE
		return
	if raising: lift += delta*.85
	hook.position.y = BOTTOM+pingpong(lift,TRAVEL)
	var j := aligned()
	locked = j>=0 and not raising
	control.text = "Release C    Set hook" if raising else ("Hook set" if locked else "Hold C    Lift hook")
	control.modulate = Color("ffcf74") if j>=0 else Color.WHITE

func approach(cab, delta: float) -> float:
	if not guide.visible and cab.metres>=6.: guide.show()
	if (raising or front) and not crossed: update_height(delta)
	if front:
		front_hook.rotation.y = PI*.5*smoothstep(AT+.28,AT+1.15,cab.metres)
		return delta*lerpf(.105,1.,smoothstep(1.,2.9,cab.metres-AT-spacing))
	var gap: float = absf(cab.metres-AT)
	return delta*lerpf(.135,1.,smoothstep(2.,5.2,gap))

func cross(cab):
	var position: float = cab.metres-offset()
	if crossed:
		# Bring the pouch back against the coach before leaving the shot.
		if caught>=0:
			var ease := smoothstep(AT+.62,END-.25,position)
			bags[aligned()].position.z = .554-.445*ease
		return
	hook.rotation.y = PI*.5*(1.-smoothstep(open_after,AT-.48,position))
	if position<AT: return
	if not front and not locked:
		missed(cab)
		return
	crossed = true
	control.hide()
	var j := aligned()
	var game = cab.game
	var s = game.service
	if not locked or j<0 or not s.mailbag.catch_letter(s,slots[j]):
		label = "Mail left on the crane    •    Try again next trip"
		return
	caught = slots[j]
	var bag = bags[j]
	bag.reparent(hook,false)
	bag.position = Vector3(-.068,0,.554)
	label = s.mailbag.PACKETS[caught][s.mailbag.dates[caught].size()-1]+" aboard    •    Shift V to read at home"
	game.desk_sound(game.CHECK_MARK)
	game.store_progress()

func display(cab):
	if crossed:
		cab.label.text = label
		return
	var book = cab.game.service.mailbag
	if front:
		var slot := aligned()
		if slot<0: cab.label.text = "Boxcar rescue    /    Tap C when the sleeve turns gold"
		else:
			var packet: int = slots[slot]
			cab.label.text = book.PACKETS[packet][book.dates[packet].size()]+("    /    Boxcar hook set" if locked else "    /    Tap C now to lock")
		cab.report.text = "Last chance    •    %.1f yd"%(AT+spacing-cab.metres)
		return
	var j := aligned()
	if j>=0:
		var i: int = slots[j]
		cab.label.text = book.PACKETS[i][book.dates[i].size()]+("    /    Hook set. Let the coach run." if locked else "    /    Release now to catch")
	else:
		cab.label.text = "Hold C to lift the hook. Let go at a pouch."
	cab.report.text = list if j<0 else "Mail crane    •    %.1f yd"%(AT-cab.metres)

func clear():
	if front: front.queue_free()
	guide.queue_free()
	post.queue_free()
	control.hide()
