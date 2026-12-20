extends RefCounted

# Two supplies per household, in the same order as the cart's six liveries.
const ASK := [
	"Rosa has a press and one blank page for the clinic. Which picture should she print?",
	"Inés is piecing a quilt for the baby. Which cloth should she use for the border?",
	"Mateo is packing honey for the nurses. What should he wrap the combs in?"
]
const GOODS := ["A moon block","A quail block","Indigo cotton","Red calico","Mint leaves","Corn husks"]
const REPLIES := [
	"Rosa sends a stack of blue moons. Dr. Chen pins one to the ceiling where the baby can see it.",
	"Rosa sends six little quail prints. A nurse hides them along the hall for the older children to find.",
	"Inés sends a quilt edged in indigo. The night nurse sews a star into it after each quiet shift.",
	"Inés sends a red quilt. The baby gets her fingers round one corner and hangs on all the way home.",
	"Mateo sends mint-wrapped combs. The nurses steep the leaves in the pot and split the honey over toast.",
	"Mateo sends honey in corn husks. After breakfast the day nurse folds the husks into a tiny doll."
]
const TAKES := ["ffpp","ppff","fpfp","pfpf","fppf","pffp"]
var choices := [-1,-1,-1]

func restore(s, data: Variant):
	if s.mailbag.post.dates.size()!=4 or not s.integers(data,3,-1) or data.max()>1: return
	choices = data.duplicate()

func select(office, job: int, supply: int) -> bool:
	if office.dates.size()!=4 or job not in range(3) or supply not in [0,1]: return false
	if choices[job]!=-1: return false
	choices[job] = supply
	return true

func send(ui, job: int, supply: int):
	if ui.page!="arroyo_letters" or ui.game.moving: return
	var office = ui.s.mailbag.post
	if choices[job]==-1:
		if not select(office,job,supply): return
		if not ui.game.store_progress():
			choices[job] = -1
			return
	elif choices[job]!=supply: return
	ui.view(office.crossing.bind(ui.game,job*2+supply))

func page(ui):
	ui.heading("Return mail    /    %d of 3"%(3-choices.count(-1)))
	if -1 not in choices:
		ui.copy("The nurses play Three Good Nights at the clinic. Rosa’s print sets the flute tune, the quilt picks the strings and Mateo’s parcel gives the last verse.")
	else:
		ui.copy("Choose a parcel to send across the arroyo. Lucía keeps your choice and the reply. The tram runs between trains, free of charge.")
	for job in 3:
		var choice: int = choices[job]
		if choice<0:
			ui.copy(ASK[job])
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for supply in 2:
				var button = ui.button(row,GOODS[job*2+supply],send.bind(ui,job,supply))
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			var index := job*2+choice
			ui.copy(REPLIES[index])
			ui.button(ui.sheet,"Replay    /    "+GOODS[index],send.bind(ui,job,choice))
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if choices.max()>=0:
		ui.button(footer,"Visit the clinic",ui.view.bind(visit.bind(ui.game))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var from_map: bool = ui.map_return=="atlas"
	ui.button(footer,"Railway map    /    Esc" if from_map else "Hill post office    /    Esc",ui.open.bind("atlas" if from_map else "hill_post"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func recording() -> String:
	if -1 in choices: return preload("res://porch_music.gd").CLINIC
	return "res://audio/good_nights_%d%d%d.ogg"%choices

func visit(game):
	game.reset_view()
	game.porch_music.begin(game,load(recording()))
	game.focus = game.view_book.GIFTS_FOCUS
	game.distance = 3.44
	game.pitch = .28
	game.yaw = .15
