extends CenterContainer

const JOBS := ["Rails for the orchard","Supper for the crew","A gang for the harvest"]
const OFFERS := [
	"Marta will take apples and a picking crew in payment for rails.",
	"Inés needs iron for crates and hands to pack them. She’ll pay in food.",
	"Mr. Bell can send a crew if you supply their tools and meals."
]
var cab
var loads := []

static func quotes(goods: Array) -> Array:
	# The two nonzero lots grow with works in the opposite town.
	var outside := goods.find(0)
	var a := (outside+1)%3
	var b := (outside+2)%3
	var pairs := mini(goods[a],goods[b])
	var options := [goods.duplicate()]
	for count in range(1,pairs+1):
		var loadout := goods.duplicate()
		loadout[a] -= count
		loadout[b] -= count
		loadout[outside] = count*(2 if pairs>=2 else 1)
		options.append(loadout)
	return options

static func needs(c,town: int,goods: Array) -> String:
	var left: Array = c.missing(town)
	for i in 3: left[i] = maxi(0,left[i]-goods[i])
	return c.quantities(left)

func open(driver):
	cab = driver
	cab.hide()
	var ui = cab.game.desk
	var c = ui.s.council
	var outside: int = cab.sister_base.find(0)
	loads = quotes(cab.sister_base)
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",12)
	ui.panel(self,"142925fa",22).add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	ui.label(header,c.NAMES[outside].to_upper()+"    /    FREIGHT OFFER    •    TRAIN PAUSED",15,ui.HONEY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(header,"Esc    Back to train",choose.bind(-1),ui.GREEN).focus_mode = Control.FOCUS_NONE
	ui.label(box,JOBS[outside],27,ui.CREAM,true)
	ui.label(box,OFFERS[outside],17)
	var payment := [0,0,0]
	payment[outside] = loads[1][outside]
	var rate: String = "One pair buys "+c.quantities(payment)+(". Both sister towns have built works." if loads.size()>2 else ". Build a work in each sister town to double the rate.")
	ui.label(box,rate,16,ui.HONEY)
	ui.label(box,"Stores now    •    "+c.quantities(c.stock),16)
	var grid := GridContainer.new()
	grid.columns = 1+c.options().size()
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",8)
	box.add_child(grid)
	ui.label(grid,"Two gold stops earn",16,ui.HONEY)
	for town in c.options(): ui.label(grid,c.name_for(town)+"    /    Still needed",16,ui.HONEY)
	for n in loads.size():
		var title := "Keep" if n==0 else ("Trade 1 pair" if n==1 else "Trade %d pairs"%n)
		var b = ui.button(grid,str(n+1)+"    "+title+"    •    "+c.quantities(loads[n]),choose.bind(n),ui.RED if cab.sister_pairs==n else ui.GREEN)
		b.focus_mode = Control.FOCUS_NONE
		for town in c.options():
			var left := needs(c,town,loads[n])
			ui.label(grid,left,16,ui.HONEY if left=="Ready" else ui.CREAM)
	ui.label(box,"Press J to change your choice before the first stop. Miss either gold and the extra load stays here.",15)

func choose(n: int):
	if n>=loads.size() or not cab: return
	if n>=0:
		cab.sister_pairs = n
		cab.sister_load = loads[n]
		cab.sister_label = "+"+cab.game.service.council.quantities(loads[n])
		cab.sister_button.text = "J    Trade %d"%n if n else "J    Trade"
		cab.sister_button.tooltip_text = "Two gold stops    •    "+cab.sister_label
		cab.buttons.get_child(2).tooltip_text = cab.sister_button.tooltip_text
	cab.sister_trade = null
	cab.show()
	cab = null
	hide()
	queue_free()
