extends Node

# Both calculations run on one private yard. The route search touches
# neither live crews nor the desk, even when an offer is closed mid-search.
const Guide = preload("res://engine_route.gd")
var worker := Thread.new()
var cancel := Semaphore.new()
var buttons := {}
var results := {}
var ready_to_read := false
var council
var origin: int
var yard
var view: Button

static func yard_for(c,town: int) -> Dictionary:
	var live = c.winter
	if c.built.size()!=9 or live.job>=0 or town in live.supplied: return {}
	var w = live.get_script().new()
	w.sister_line = live.sister_line
	w.snow = live.snow
	w.supplied = live.supplied.duplicate()
	w.roster = live.roster.duplicate()
	w.job = town
	w.credit = live.credit or c.plans.school_town()==town
	w.pact_partner = c.peddler.partners[town]
	w.fit_store(c)
	w.prepare(c)
	w.tracks = w.initial(c,town)
	return {"winter":w,"plans":{"partner":c.plans.partner,"host":c.plans.host},"built":c.built.duplicate()}

static func solve(model: Dictionary,cancelled: Semaphore) -> Dictionary:
	var w = model.winter
	var town: int = w.job
	var existing: int = w.trade_stops[town]
	var quotes := {}
	var by_stop := {}
	for partner in 3:
		if partner==town: continue
		w.trade_stops[town] = existing | (1<<partner)
		var stops: int = w.engine_stops(model.built)
		if not by_stop.has(stops):
			var guide := Guide.new()
			guide.find(model,false,false,cancelled)
			var engine := guide.trains
			guide.find(model,true,false,cancelled)
			if cancelled.try_wait(): return {}
			var crew := -1
			for step in guide.route:
				if step>=Guide.WORK: crew = step-Guide.WORK
			by_stop[stops] = {"engine":engine,"all":guide.trains,"crew":crew,"guide":guide}
		quotes[partner] = by_stop[stops]
	w.trade_stops[town] = existing
	return quotes

static func tactic(c,action: int) -> String:
	var w = c.winter
	if action<0: return "Engine only"
	if action<3: return c.WORKS[c.built[0]][0]+" + "+c.NAMES[action]
	if action==w.PACT: return "Trade pact"
	if action==w.STORE: return "Company store"
	if action<w.BUILDERS: return "Stage crew"
	if action==w.BUILDERS: return "Builders"
	if action==w.TEAMSTERS: return "Teamsters"
	if action==w.BAY or action==w.DOUBLE_BAY: return "Spare bay"
	if action==w.REUNION: return "Reunion"
	if action==w.SISTERS: return "Sisters ×4"
	if action==w.SIX: return "Sisters ×6"
	return "Relay"

func compare(ui,town: int,choices: Dictionary,footer):
	name = "TradeForecast"
	buttons = choices
	origin = town
	council = ui.s.council
	view = ui.button(footer,"A    Compare moves",preview.bind(ui),ui.GREEN)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.disabled = true
	var model := yard_for(council,town)
	yard = model.winter
	ui.sheet.add_child(self)
	if worker.start(solve.bind(model,cancel))!=OK: results = solve(model,cancel)

func _exit_tree():
	if worker.is_started():
		cancel.post()
		worker.wait_to_finish()

func _process(_delta):
	if worker.is_started():
		if worker.is_alive(): return
		results = worker.wait_to_finish()
	set_process(false)
	for partner in results:
		var row: Dictionary = results[partner]
		var note := "Engine %d    •    All crews %d    /    "%[row.engine,row.all]+tactic(council,row.crew)
		if row.all<results[3-origin-partner].all: note = "★ "+note
		buttons[partner].text = buttons[partner].text.replace("Comparing crews…",note)
	ready_to_read = true
	view.disabled = false

func preview(ui):
	if not ready_to_read or ui.page!="order_offer": return
	ui.open("yard_timetable",{"yard":yard,"partners":results.keys(),"quotes":results,"base":yard.trade_stops[origin]})
