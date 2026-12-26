extends RefCounted

const CODES := [
	"Power iron   /   Coast food   /   Brake hands",
	"Below 3 iron   /   3–5 food   /   Above 5 hands",
	"One call iron   /   Two food   /   Three hands"
]
var owner: int
var amount: int
var button: Button
var gold_caption: String
var partner_button: Button
var partner := -1
var sheet: PanelContainer
var base_top := 0.
var rows := {}
var headers := []
var last_choice := -2
var last_call := -2

func _init(cab,c):
	owner = c.built[0]
	gold_caption = cab.game.transfer_car.gold_load()
	amount = c.first.call_units(c)
	cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
	button = cab.buttons.get_child(-1)
	button.visible = false
	button.tooltip_text = CODES[owner]
	partner = 3-c.home-owner
	if partner in c.built:
		cab.add_key("B    "+c.NAMES[partner]+" +%d"%c.built.count(partner),handoff.bind(cab))
		partner_button = cab.buttons.get_child(-1)
		partner_button.hide()
		partner_button.tooltip_text = "Keep the first call and switch to "+c.NAMES[partner]+"    /    "+CODES[partner]

func handoff(cab):
	if not partner_button or not partner_button.visible or not cab.watching_wagon: return
	var car = cab.game.transfer_car
	if car.called<0 or car.first_call>=0: return
	car.first_call = car.called
	car.first_units = car.called_units
	car.called = -1
	car.called_units = 0
	owner = partner
	amount = cab.game.service.council.built.count(owner)
	button.tooltip_text = CODES[owner]
	last_choice = -2
	cab.instruments()

func available(cab,aim: float) -> bool:
	return (cab.second_leg or cab.selected!=2) and not cab.automatic and not cab.assist and cab.waiting<=0. and aim>4. and cab.speed>0.

func choice(cab) -> int:
	var prior: int = cab.game.transfer_car.called
	if owner==2: return prior+1 if prior<2 else -1
	if prior>=0: return -1
	if owner==0: return cab.lever
	var speed := roundi(cab.speed*10.)
	return 0 if speed<30 else (1 if speed<=50 else 2)

func whistle(cab):
	if not cab.watching_wagon or not available(cab,cab.aim_distance()-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)): return
	var supply := choice(cab)
	if supply<0: return
	var car = cab.game.transfer_car
	car.called = supply
	car.called_units = amount
	gold_caption = car.gold_load()
	cab.wagon_button.tooltip_text = car.title()+"    •    Final gold "+gold_caption
	cab.instruments()

func display(cab,aim: float):
	var active := available(cab,aim)
	var car = cab.game.transfer_car
	var supply := choice(cab) if active else -1
	button.visible = cab.watching_wagon and supply>=0
	if partner_button:
		partner_button.visible = cab.watching_wagon and active and car.called>=0 and car.first_call<0
	if cab.watching_wagon and active: compare(cab,supply)
	else: hide_sheet(cab)
	if not cab.watching_wagon:
		var title: String = "W    Choose +%d"%amount if supply>=0 and car.called<0 else "W    "+cab.wagon_title()
		if cab.wagon_button.text!=title: cab.wagon_button.text = title
		if cab.dairy or cab.booking.index>=0: return
	if not active: return
	if car.called>=0:
		cab.label.text = "Final gold    •    "+gold_caption
	elif not cab.watching_wagon:
		cab.label.text = cab.destination+"    /    W    Choose +%d supplies for final gold"%amount
	if not button.visible: return
	button.disabled = not cab.game.whistle_ready()
	var caption: String = "X    +%d "%amount+(car.SINGLE[supply] if amount==1 else car.UNITS[supply])
	if button.text!=caption: button.text = caption
	if car.called<0:
		var hint: String = cab.game.service.council.NAMES[owner] if car.first_call>=0 else "Then brake on gold"
		cab.label.text = "X    "+CODES[owner]+"    •    "+hint
	else: cab.label.text += "    /    X again for "+car.UNITS[supply]

# Dispatch has already credited the manifest. Compare only the contingent
# final-stop supplies, including any packing star on the same deck.
static func remaining(c,town: int,car,supply: int,units: int) -> Array:
	var need: Array = c.missing(town)
	var goods: Array = car.gold_goods(supply,units)
	for i in 3: need[i] = maxi(0,need[i]-goods[i])
	return need

func create_sheet(cab):
	var ui = cab.game.desk
	var c = ui.s.council
	var stack = cab.buttons.get_parent()
	sheet = ui.panel(stack,"213e3c",9)
	stack.move_child(sheet,0)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",26)
	grid.add_theme_constant_override("v_separation",3)
	sheet.add_child(grid)
	for heading in ["Still needed after gold","",""]:
		var cell = ui.label(grid,heading,16,ui.HONEY,true)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		headers.append(cell)
	var towns: Array = c.options()
	if c.goal()!=towns[0]: towns.reverse()
	for town in towns:
		var title: String = c.NAMES[town]+"    /    "+c.name_for(town)
		if c.bid_pin and c.bid_pin[1]==town: title += "    •    Bid"
		ui.label(grid,title,16,ui.CREAM,true)
		rows[town] = [ui.label(grid,"",16),ui.label(grid,"",16)]

func hide_sheet(cab):
	if not sheet or not sheet.visible: return
	sheet.hide()
	cab.offset_top = base_top

func compare(cab,supply: int):
	var ui = cab.game.desk
	var car = cab.game.transfer_car
	if not sheet or not sheet.visible:
		base_top = cab.offset_top
		if not sheet: create_sheet(cab)
		sheet.show()
		cab.offset_top = base_top-sheet.get_combined_minimum_size().y-8
	if last_choice==supply and last_call==car.called: return
	last_choice = supply
	last_call = car.called
	# Once locked, retain the original offer beside the chosen load.
	var locked := supply<0
	var kept_supply: int = car.origin if locked else car.gold_supply()
	var kept_units: int = int(car.first_call<0) if locked else car.called_units
	if locked: supply = car.called
	headers[1].text = (("First call    " if car.first_call>=0 else "Original    ") if locked else "Keep    ")+car.gold_load(kept_supply,kept_units)
	headers[2].text = ("Called    " if locked else "X now    ")+car.gold_load(supply,amount)
	var c = ui.s.council
	for town in rows:
		var kept := remaining(c,town,car,kept_supply,kept_units)
		var offer := remaining(c,town,car,supply,amount)
		for i in 2:
			var need: Array = offer if i else kept
			var cell: Label = rows[town][i]
			cell.text = c.quantities(need) if need.max() else "Fully supplied"
			cell.add_theme_color_override("font_color",Color(ui.CREAM if need.max() else "98edbd"))
