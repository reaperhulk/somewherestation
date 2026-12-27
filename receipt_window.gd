extends "res://clerk_window.gd"

const Sign = preload("res://loading_sill.gd")
const CARGO_NOTES := [
	["I can lift a coal from the fire without singeing a finger.", "The apprentices strike the same pattern into every blank.", "These hold the joints together over the river.", "Every platform shows the same minute now.", "The wheels turn together with each stroke of the piston.", "We can weigh a pinch of silver against a brass weight."],
	["The fruit arrived crisp, each one wrapped in paper.", "Keep it under sawdust or we’ll have a puddle by noon.", "We planted them before their roots could dry out.", "The fruit was so soft we made preserves that afternoon.", "Just a pinch from each packet will sow a whole row.", "The baker emptied two sacks before sunrise."],
	["I can haul rope all morning without a blister.", "We had to roll the mountains up to fit through the door.", "The actors cast long shadows up the back wall.", "The chorus can finally learn the second verse.", "We unpacked three gowns and a soldier’s uniform.", "The heavy red folds keep the stage hidden until the bell."]
]
const BUYER_REPLY := [
	"Marta pinned the receipt beside the night roster.",
	"Inés put the receipt between the pages of her catalogue.",
	"Mr. Bell wrote your name on tonight’s playbill."
]
var ranks := []
var cargo_rank := -1

func open_counter(cab):
	begin_visit(cab)
	origin = cab.receipt[0]
	cargo_rank = cab.receipt[1]
	relay = cab.receipt[2]
	center = -.19
	stop = (cargo_rank+relay+1)%3
	for i in 3: ranks.append((cargo_rank+posmod(i-stop,3))%6)
	draw_counter()
	var g = cab.game
	for i in 3:
		var title: String = "%d    "%(i+1)+g.service.council.orders.shipment(origin,ranks[i])
		var b = g.desk.button(controls,title,postmark.bind(i),g.desk.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	g.desk.button(controls,"I    Back to driving",leave,g.desk.RED).focus_mode = Control.FOCUS_NONE
	cab.label.text = g.service.TOWNS[relay]+"    /    "+CARGO_NOTES[origin][cargo_rank]
	cab.report.text = "Match the shipment"
	frame_counter(g)

func tile(i: int) -> Vector3:
	return Vector3(center+.081*(i-1),1.303,.646)

func carving(p: Vector3,rank: int):
	var first: int = groups[0].size()
	match origin:
		0: Sign.iron(self,Vector3.ZERO,rank)
		1: Sign.produce(self,Vector3.ZERO,rank)
		2: Sign.theatre(self,Vector3.ZERO,rank)
	var mount := Transform3D(Basis.from_scale(Vector3.ONE*.60),p)
	for i in range(first,groups[0].size()): groups[0][i][0] = mount*groups[0][i][0]

func draw_tiles():
	for i in 3:
		var p := tile(i)
		part(p-Vector3.BACK*.007,Vector3(.078,.056,.009),BRASS)
		part(p-Vector3.BACK*.003,Vector3(.071,.049,.005),Sign.INK)
		carving(p+Vector3.BACK*.002,ranks[i])

func draw_seal():
	var p := Vector3(center-.007,1.387,.64)
	part(p,Vector3(.077,.039,.004),Sign.INK)
	carving(p+Vector3.BACK*.005,cargo_rank)

func click_window(event: InputEventMouseButton):
	if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	var camera: Camera3D = driver.game.camera
	var eye := to_local(camera.project_ray_origin(event.position))
	var ray := global_basis.inverse()*camera.project_ray_normal(event.position)
	if ray.z>=0.: return
	var hit := eye+ray*((tile(0).z-eye.z)/ray.z)
	for i in 3:
		var d := hit-tile(i)
		if absf(d.x)<.04 and absf(d.y)<.03: postmark(i)

func record_seal(g):
	var c = g.service.council
	var book = c.mail.receipts
	var line: int = driver.receipt[3]
	if not book.signed[origin]&(1<<cargo_rank):
		book.signed[origin] |= 1<<cargo_rank
		driver.tip += book.TIP
		g.store_progress()
	driver.receipt.clear()
	driver.receipt_button.hide()
	driver.label.text = BUYER_REPLY[relay]
	driver.report.text = c.NAMES[line]+"    +$%d per smooth stop"%book.bonus(c,line)

func key(code: int):
	if code in [KEY_ESCAPE,KEY_I]: leave()
	elif code in range(KEY_1,KEY_4): postmark(code-KEY_1)
