extends RefCounted

# Keep the trial load separate from the actual train and its physics.
var car
var ticket := 0
var diverted := false
var close := false
var elapsed := 0.
var hidden_car

func begin(ui):
	var g = ui.game
	var c = ui.s.council
	var f = c.shift
	if ui.page!="founders_shift" or g.moving or c.built.size() not in range(2,9) or f.step>=2 or ui.s.done&3: return
	ticket = maxi(0,f.ticket)
	diverted = f.shop.diverted
	ui.close()
	g.reset_view()
	hidden_car = g.tail_car()
	if hidden_car: hidden_car.hide()
	show_load(g)

func show_load(g):
	if car: car.free()
	var c = g.service.council
	var f = c.shift
	var partners := [c.built[ticket],c.built[1-ticket]]
	var guild: bool = partners[0]==partners[1]
	var origin: int = f.shop.goods(c,ticket) if guild else partners[0]
	var load: Array = f.ticket_load(c,ticket,diverted and f.shop.owner<0)
	car = g.TransferCar.new()
	car.wagon_number = ticket+1
	car.build(origin,0,load,"Guild" if guild else "Co-op",-1,0,partners,f.deck)
	g.add_child(car)
	car.place(g.path,g.PARKED-g.CAR_OFFSETS[3],0.,g.cars[3].transform)
	g.focus = aim()
	g.yaw = car.rotation.y+(.08 if close else .29)
	g.pitch = .16 if close else .39
	g.distance = (2.53 if close else 4.56)*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	g.desk.chapter.sync()

func aim() -> Vector3:
	return car.transform*(Vector3(.36,1.17,.46) if close else Vector3(-.1,1.,0))

func clear():
	if not car: return
	car.free()
	car = null
	if is_instance_valid(hidden_car): hidden_car.show()
	hidden_car = null
	close = false

func action(ui,i: int):
	if not car: return
	var g = ui.game
	var c = ui.s.council
	var f = c.shift
	if i==0:
		if not f.step: ticket = 1-ticket
		elif f.shop.eligible(c,ticket): diverted = not diverted
		else: close = not close
		show_load(g)
		return
	if i==1:
		if not f.step: f.ticket = ticket
		elif f.step==1 and f.shop.eligible(c,ticket): f.shop.diverted = diverted
		g.store_progress()
	clear()
	g.reset_view()
	g.update_view()
	ui.update()
	ui.open("founders_shift")

func panel(h,ui):
	ui.site_button.hide()
	ui.neighbors_button.hide()
	h.relief_button.hide()
	h.toggle.hide()
	var c = ui.s.council
	var f = c.shift
	var lines: Array = f.run(c,c.built,ticket)
	if diverted: lines[1] = f.shop.line(c,ticket)
	var name: String = car.source+" #%d    /    "%(ticket+1)+c.NAMES[lines[0]]+" → "+c.NAMES[lines[1]]
	var change := "1    Compare wagon %d"%(2-ticket)
	var keep := "2    Reserve wagon %d"%(ticket+1)
	if f.step:
		if f.shop.eligible(c,ticket):
			change = "1    See regular run" if diverted else "1    See store run"
			keep = "2    Use store route" if diverted else "2    Use regular route"
			if diverted and f.shop.owner<0:
				keep = "2    Open store on delivery    /    Spend 1 "+c.Bids.SINGLE[f.shop.goods(c,ticket)]
		else:
			change = "1    Whole wagon" if close else "1    Inspect plate"
			keep = "2    Back to shift"
	ui.instruction.text = name
	ui.left.text = ("Store" if diverted else "Loaded" if f.step else "Preview")+"    /    "+car.title()+"    •    W    "+("Wagon" if close else "Plate")+"    •    Esc    Back"
	h.keys = [-1,-1]
	for j in 2:
		h.trains[j].get_parent().show()
		h.shunts[j].hide()
		h.trains[j].text = keep if j else change
		h.trains[j].tooltip_text = "Spend one supply to open your only store when this train runs." if j and diverted and f.shop.owner<0 else h.trains[j].text

func wave(g,delta: float):
	if not car.arms: return
	elapsed = fmod(elapsed+delta,10.)
	car.greet(elapsed+1.,g.camera.position)
