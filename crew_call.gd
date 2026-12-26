extends RefCounted

const CODES := [
	"Power iron   /   Coast food   /   Brake hands",
	"Below 3 iron   /   3–5 food   /   Above 5 hands",
	"One call iron   /   Two food   /   Three hands"
]
var owner: int
var amount: int
var button: Button

func _init(cab,c):
	owner = c.built[0]
	amount = c.first.call_units(c)
	cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
	button = cab.buttons.get_child(-1)
	button.visible = false
	button.tooltip_text = CODES[owner]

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
	cab.wagon_button.tooltip_text = car.title()+"    •    Final gold "+car.gold_load()
	cab.instruments()

func display(cab,aim: float):
	var active := available(cab,aim)
	var car = cab.game.transfer_car
	var supply := choice(cab) if active else -1
	button.visible = cab.watching_wagon and supply>=0
	if not cab.watching_wagon:
		var title: String = "W    Choose +%d"%amount if supply>=0 and car.called<0 else "W    "+cab.wagon_title()
		if cab.wagon_button.text!=title: cab.wagon_button.text = title
		if cab.dairy or cab.booking.index>=0: return
	if not active: return
	if car.called>=0:
		cab.label.text = "Final gold    •    "+car.gold_load()
	elif not cab.watching_wagon:
		cab.label.text = cab.destination+"    /    W    Choose +%d supplies for final gold"%amount
	if not button.visible: return
	button.disabled = not cab.game.whistle_ready()
	var caption: String = "X    +%d "%amount+car.UNITS[supply]
	if button.text!=caption: button.text = caption
	if car.called<0: cab.label.text = "X    "+CODES[owner]+"    •    Then brake on gold"
	else: cab.label.text += "    /    X again for "+car.UNITS[supply]
