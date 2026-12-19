extends RefCounted

# Each freight destination supplies the ingredient absent from the
# passenger town's bottle. Every menu uses each kitchen exactly once.
const ROUTES := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const DISHES := ["Chile stew","Honey cakes","Spiced pears"]
const MENUS := [
	["The long table","Edith lays a yard of clean newsprint down the center of the table. Between bowls of stew, the children draw the whole railway in drops of cider."],
	["A supper by lamplight","The wind puts out the lamps. Inés lights one inside a pear crate. Little bars of gold fall across every plate, as straight as ties on the grade."],
	["The honey train","The cook has stamped a little engine into every honey cake. A girl joins them nose to tail along the bench and charges her father a penny to cross."],
	["The spare chair","Someone sets a fourth place at the head of the table. The old conductor comes down the steps in his Sunday coat, carrying his own fork."],
	["The pear auction","The last pear goes up for auction. A coin, a button and a promise to wash the cups all change hands before Inés cuts it into six."],
	["Midnight at the depot","The station clock strikes twelve. Nobody gets up. A spoon taps the rim of a cup and soon the whole table is playing a waltz."]
]
const LAST := [
	"The printers, last off the train, leave a little card under your plate. It says “Reserved for the stationmaster.”",
	"The orchard hands arrive with a sapling. They plant it beside the platform, just where the table will need shade next year.",
	"The bridge crew arrives on the last whistle. Before they sit down they mend the short leg of your chair."
]
const GIFTS := ["place card","sapling","mended chair"]
const CODA := "You sit under the first two leaves of shade. The chair holds steady. On the back of your place card, in three different hands, someone has written “Supper again tomorrow?”"
var gifts := 0
var menu := -1
var served := 0
# Keep the last passenger town for each finished menu across replays.
var guests := [-1,-1,-1,-1,-1,-1]

func active() -> bool:
	return menu>=0 and served!=7

func begin(cider, index: int) -> bool:
	if cider.tasted!=511 or index not in range(MENUS.size()) or active(): return false
	menu = index
	served = 0
	return true

func matches(s, p: int, f: int) -> bool:
	return active() and s.district.pledge<0 and p in range(3) and not (served & (1<<p)) and ROUTES[menu][p]==f

func deliver(p: int) -> String:
	served |= 1<<p
	if served==7:
		guests[menu] = p
		gifts |= 1<<p
		return "Supper is served    /    "+MENUS[menu][0]
	return "Platform supper    /    "+DISHES[ROUTES[menu][p]]

func restore(cider, data: Variant):
	if cider.tasted!=511 or not data is Array or data.size() not in [8,9]: return
	for i in 8:
		if not data[i] is int: return
		if i>=2 and data[i] not in range(-1,3): return
	if data[0] not in range(6) or data[1] not in range(8): return
	if data[1]==7 and data[2+data[0]]<0: return
	menu = data[0]
	served = data[1]
	guests = data.slice(2,8)
	# Older stations only remember the last ending for each menu.
	gifts = 0
	for town in guests:
		if town>=0: gifts |= 1<<town
	if gifts and data.size()==9 and data[8] is int and data[8] in range(8):
		gifts |= data[8]

func gift_note(ui):
	if gifts==7:
		ui.copy(CODA)
		return
	var missing := []
	for p in 3:
		if not (gifts & (1<<p)): missing.append(ui.s.TOWNS[p]+" for the "+GIFTS[p])
	if gifts: ui.copy("To keep another gift, finish a supper with "+" or ".join(missing)+".")
	else: ui.copy("Each town leaves a different gift when its passengers arrive last.")

func catalog(ui):
	ui.heading("Platform supper    /    %d of 6"%(6-guests.count(-1)))
	ui.copy("“Three towns, three dishes,” says Inés. “Pick a menu and I’ll set the table.” Each supper takes three paid trains.")
	for i in MENUS.size():
		ui.button(ui.sheet,MENUS[i][0]+("    /    Served" if guests[i]>=0 else ""),inspect_menu.bind(ui,i))
	ui.button(ui.sheet,"Back to tastings",ui.open.bind("tastings"),ui.INK)

func inspect_menu(ui, index: int):
	ui.supper_choice = index
	ui.open("supper")

func start(ui, index: int):
	if begin(ui.s.cider,index):
		ui.game.refresh()
		ui.game.store_progress()
		inspect_menu(ui,index)

func page(ui, index: int):
	ui.heading(MENUS[index][0])
	if guests[index]>=0 and not active():
		ui.copy(MENUS[index][1])
		ui.copy(LAST[guests[index]])
	else:
		ui.copy("Send passengers to each town for its bottle. The freight stop supplies the missing flavor as a dish. The last guests bring a surprise.")
		if ui.s.district.pledge>=0: ui.copy("Finish or cancel the donation before sending a supper train.")
	for p in 3:
		var f: int = ROUTES[index][p]
		var row: String = ui.s.TOWNS[p]+" → "+ui.s.TOWNS[f]+"    /    "+ui.s.cider.BLENDS[p*3+f][0]+" + "+DISHES[f]
		if not active():
			ui.label(ui.sheet,row,17,ui.GREEN,true)
		elif served & (1<<p):
			ui.label(ui.sheet,"Served    /    "+row,17,ui.GREEN,true)
		else:
			ui.button(ui.sheet,"Preview "+row,ui.preview_route.bind(p*3+f)).disabled = ui.s.district.pledge>=0
	if index==menu and (gifts!=7 or not active()): gift_note(ui)
	if index==menu: ui.button(ui.sheet,"See the table",ui.view.bind(ui.game.supper_view))
	if active():
		ui.button(ui.sheet,"Back to tastings",ui.open.bind("tastings"),ui.INK)
	else:
		ui.button(ui.sheet,"Set the table again" if guests[index]>=0 else "Set the table",start.bind(ui,index),ui.RED)
		ui.button(ui.sheet,"All menus",ui.open.bind("menus"),ui.INK)
