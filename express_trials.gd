extends RefCounted

const JOBS := ["Coal ration","Orchard china","Flying mail","Double warrant"]
const RULES := [
	"Save coal. Cut power when the coast gauge turns green, then roll to the braking mark.",
	"Protect the cups. Keep below the speed limit. Coast, then add power if you slow down.",
	"Catch the mail. Match the pickup speed halfway to each platform. Coast through the post."
]
var medals := 0

func restore(w,value: Variant):
	if w.supplied.size()==3 and value is int and value in [0,1,2,3,7]: medals = value

func premium() -> int:
	return 8+2*((medals&1)+((medals>>1)&1)+(medals>>2))

func page(ui):
	var c = ui.s.council
	var order: Array = c.winter.supplied
	if not c.finished() or order.size()!=3: return
	ui.heading(c.NAMES[c.orders.corridor(c,order[0],order[1])]+"    /    Express trials")
	ui.copy("Stop on gold twice. Each seal adds $2 to the current $%d premium. Each town you qualify lends a coach in Last Coach."%premium())
	for i in 3:
		var title: String = JOBS[order[i]] if i<2 else JOBS[3]
		var locked := i==2 and medals<3
		var status := "Earn both seals first" if locked else ("Sealed    /    Replay" if medals&(1<<i) else "Drive")
		ui.button(ui.sheet,"%d    %s    /    %s"%[i+1,title,status],choose.bind(ui,i),ui.GREEN if medals&(1<<i) else ui.RED).disabled = locked
		ui.copy(RULES[order[i]] if i<2 else "Tighter limits. First leg   "+JOBS[order[0]]+".    Second leg   "+JOBS[order[1]]+".")
	ui.button(ui.sheet,"Esc    Winter freight",ui.open.bind("winter"),ui.INK)

func choose(ui,i: int):
	var c = ui.s.council
	var order: Array = c.winter.supplied
	if ui.page!="express_trials" or not c.finished() or order.size()!=3 or i not in range(3) or (i==2 and medals<3): return
	ui.chapter.board.choose(ui,c.orders.corridor(c,order[0],order[1]))
	var cab = ui.game.driver
	if cab and cab.junction: cab.warrant = i
