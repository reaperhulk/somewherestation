extends HBoxContainer

# Either keep the teacher's full load or coast four yards to trade.
# The choice becomes permanent only when the player brakes on gold.
const TRADE := 3
const DISTANCE := 4.
const LABELS := ["5 iron","5 food","5 hands","1 iron, 1 food, 1 hand"]
const START := ["Steel aboard","Fruit aboard","Tour 1 of 3"]
var town := -1
var coast := 0.
var crate: Label
var cue: Label
var meter: ProgressBar
var button: Button
var sheet: GridContainer
var lift := 0.
var coupled := false

static func contents(kind: int) -> Array:
	if kind==TRADE: return [1,1,1]
	var stock := [0,0,0]
	if kind in range(3): stock[kind] = 5
	return stock

# Applied once at founding. Saved railways restore their current charge.
static func unload(c,kind: int):
	c.stock = contents(kind)
	if kind==c.home and kind in range(3):
		c.charge = 4 if kind==2 else 1

static func offer(cab):
	var s = cab.game.service
	if cab.first_load or cab.line or cab.automatic or cab.pennants or cab.guided or cab.flags.calls: return
	if s.celebrated or s.council.home>=0 or s.cab_ticket<0 or s.first_load>=0: return
	var box = new()
	cab.first_load = box
	box.town = s.cab_teacher()
	var ui = cab.game.desk
	var stack = cab.buttons.get_parent()
	stack.add_child(box)
	stack.move_child(box,0)
	cab.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cab.offset_top -= 40
	box.add_theme_constant_override("separation",16)
	box.crate = ui.label(box,"",17,ui.HONEY,true)
	box.meter = ProgressBar.new()
	box.meter.show_percentage = false
	box.meter.max_value = DISTANCE
	box.meter.step = .01
	box.meter.custom_minimum_size = Vector2(120,10)
	box.meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.meter.add_theme_stylebox_override("background",ui.box("3a5756",5,0))
	box.meter.add_theme_stylebox_override("fill",ui.box(ui.HONEY,5,0))
	box.add_child(box.meter)
	box.cue = ui.label(box,"",16,ui.CREAM)
	if cab.speed==0. and cab.lever==cab.Lever.BRAKE:
		box.button = ui.button(box,"B    Compare loads",box.compare.bind(cab))
		box.button.custom_minimum_size.y = 32
		box.button.focus_mode = Control.FOCUS_NONE
	box.refresh(cab)
	# A second passenger bay or a booked return car owns the last coupling.
	if not cab.game.tail_car() and cab.speed==0.:
		box.coupled = true
		box.pack(cab)
		cab.add_key("W    "+cab.wagon_title(),cab.toggle_wagon)
		cab.wagon_button = cab.buttons.get_child(-1)

func pack(cab):
	var game = cab.game
	var previous := 1.
	if game.return_car:
		previous = game.return_car.weight()
		game.return_car.hide()
		game.return_car.queue_free()
	var wagon = game.TransferCar.new()
	wagon.build(town,0,contents(choice()))
	game.return_car = wagon
	game.return_start = cab.metres
	game.add_child(wagon)
	var ratio: float = previous/wagon.weight()
	cab.thrust *= ratio
	cab.resistance *= ratio
	wagon.place(game.path,game.PARKED-game.CAR_OFFSETS[3]+cab.metres,0.,game.cars[3].transform)
	if cab.wagon_button and not cab.watching_wagon:
		cab.wagon_button.text = "W    "+cab.wagon_title()

func choice() -> int:
	return TRADE if coast>=DISTANCE else town

func refresh(cab):
	var s = cab.game.service
	var use: String = s.TOWNS[town]+" home • "+START[town] if choice()!=TRADE else "Any first work"
	crate.text = s.CabSchool.PEOPLE[town]+"  •  "+LABELS[choice()]+"  /  "+use
	meter.value = coast
	if choice()==TRADE:
		cue.text = "Traded    •    Brake on gold to keep all three supplies"
	else:
		cue.text = "Brake on gold   /   → Coast %.1f yd for 1 each"%maxf(.1,DISTANCE-coast)

func sample(cab,travel: float):
	if cab.lever!=cab.Lever.COAST or coast>=DISTANCE or travel<=0.: return
	coast = minf(DISTANCE,coast+travel)
	refresh(cab)
	if coast>=DISTANCE:
		if coupled: pack(cab)
		cab.game.desk_sound(preload("res://audio/clack.wav"))

func deliver(s) -> String:
	s.first_load = choice()
	var note: String = "Saved for your railway    •    "+LABELS[s.first_load]
	s.register.entries.front().notes.append(note)
	return note

func depart(cab):
	if not button or not button.visible: return
	if sheet and sheet.visible: compare(cab)
	button.hide()

func compare(cab):
	if not button or not button.visible: return
	if not sheet:
		sheet = GridContainer.new()
		sheet.columns = 5
		sheet.add_theme_constant_override("h_separation",20)
		var stack = get_parent()
		stack.add_child(sheet)
		stack.move_child(sheet,0)
		fill(cab.game.desk)
		sheet.hide()
	if sheet.visible:
		sheet.hide()
		cab.offset_top += lift
		button.text = "B    Compare loads"
	else:
		sheet.show()
		lift = sheet.get_combined_minimum_size().y+8.
		cab.offset_top -= lift
		button.text = "B    Close"

func fill(ui):
	var c = ui.s.council
	for title in ["Home","First workshop","What it unlocks","Keep "+LABELS[town],"Trade for one each"]:
		ui.label(sheet,title,17,ui.HONEY,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plan = ui.chapter.board.guide.get_script().new()
	for base in 3:
		plan.town = base
		for target in 3:
			if base==target: continue
			plan.target = target
			var home: String = c.NAMES[base]
			if base==town: home += "  ★"
			ui.label(sheet,home,16,ui.CREAM)
			ui.label(sheet,c.WORKS[target][0],16,ui.CREAM,true)
			ui.label(sheet,c.first.PROMISE[target],16,ui.CREAM)
			var counts := []
			var outcomes := []
			for kind in [town,TRADE]:
				plan.proposed_load = kind
				plan.route = plan.suggest(ui.s)
				var trial = plan.rehearsal(ui.s)
				var bill: Array = trial.price(target)
				var left := 0
				for i in 3: left += trial.stock[i]-bill[i]
				counts.append(plan.route.size())
				outcomes.append(("1 train" if plan.route.size()==1 else "%d trains"%plan.route.size())+"    •    %d left"%left)
			for i in 2:
				var faster: bool = counts[i]<counts[1-i]
				ui.label(sheet,outcomes[i],16,ui.HONEY if faster else ui.CREAM,faster)
	for text in ["★ Keep here",START[town],"After night train","Gold saves a trip","↑    Depart"]:
		ui.label(sheet,text,15,ui.HONEY)
