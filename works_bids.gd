extends RefCounted

# A bid only changes the bill for one building. Nothing enters the player's
# stores, so trades cannot be chained or used to mint supplies for other jobs.
const TERMS := ["2 iron for 1 hand","2 food for 1 iron","2 hands for 1 food"]
const LETTERS := [
	"Marta can spare a pair of screw jacks. One worker can now lift a beam alone.",
	"Inés found a scrap dealer who’ll take two crates of apples for a length of rail.",
	"Mr. Bell offers two stagehands to pick a cart of produce before the matinee."
]
const Guide = preload("res://home_guide.gd")
var source := -1
var units := 0

# The first two workshops sign one reciprocal contract. Its two
# inputs buy two supplies, once per construction bill.
const PACT := 3
const SINGLE := ["iron","food","hand"]

static func terms(sites: Array) -> String:
	var a: int = sites[0]
	var b: int = sites[1]
	if a==b:
		return "2 "+["iron","food","hands"][a]+" for 1 "+SINGLE[(a+1)%3]+" + 1 "+SINGLE[(a+2)%3]
	return "1 "+SINGLE[a]+" + 1 "+SINGLE[b]+" for 2 "+["iron","food","hands"][3-a-b]

# Works five and eight each give their town two reverse trades per bill.
# Repeated hosts share one larger offer. Rebuild from the permanent sites
# so old saves receive exactly the routes their building order earned.
const EXCHANGE := 4
const HOST_SITES := [4,7]
const EXCHANGE_NOTES := [
	"Marta lends the orchard her iron presses. The growers send back crates of apples.",
	"Inés packs supper for the touring company. The players stay to help raise the roof.",
	"Mr. Bell sends his stagehands to the foundry. They come back with lengths of rail."
]

static func host(sites: Array,who: int) -> int:
	if who not in [4,5] or sites.size()<=HOST_SITES[who-EXCHANGE]: return -1
	if who==5 and sites[4]==sites[7]: return -1
	return sites[HOST_SITES[who-EXCHANGE]]

static func capacity(sites: Array,who: int) -> int:
	if host(sites,who)<0: return 0
	return 4 if sites.size()>=8 and sites[4]==sites[7] else 2

static func exchange_terms(sites: Array,who: int) -> String:
	var i := host(sites,who)
	return "1 "+SINGLE[i]+" for 1 "+SINGLE[(i+1)%3]

static func promise(sites: Array) -> String:
	var who := 4 if sites.size()==5 or sites[4]==sites[7] else 5
	return "Exchange    •    "+exchange_terms(sites,who)+" ×"+str(capacity(sites,who))

static func summary(c,who: int) -> String:
	if who>=EXCHANGE: return exchange_terms(c.built,who)
	return terms(c.built) if who==PACT else TERMS[who]

static func name_of(c,who: int) -> String:
	if who>=EXCHANGE: return c.NAMES[host(c.built,who)]+" exchange"
	return c.NAMES[who] if who!=PACT else ("Guild" if c.built[0]==c.built[1] else "Co-op")

static func bill(c,town: int,who: int,n: int) -> Array:
	var price: Array = c.price(town)
	if who==-1 and n==0: return price
	if who==PACT:
		if n!=1 or c.built.size()<2: return []
		var a: int = c.built[0]
		var b: int = c.built[1]
		price[a] += 1
		price[b] += 1
		if a==b:
			price[(a+1)%3] -= 1
			price[(a+2)%3] -= 1
		else: price[3-a-b] -= 2
		return price if price.min()>=0 else []
	if who>=EXCHANGE:
		if n<1 or n>capacity(c.built,who): return []
		var supplier := host(c.built,who)
		price[supplier] += n
		price[(supplier+1)%3] -= n
		return price if price.min()>=0 else []
	if who not in range(3) or n<1 or n>c.built.count(who): return []
	var replaced := (who+2)%3
	if n>price[replaced]: return []
	price[who] += 2*n
	price[replaced] -= n
	return price

static func need(c,cost: Array) -> Array:
	var left := [0,0,0]
	for i in 3: left[i] = maxi(0,cost[i]-c.stock[i])
	return left

static func offer(c,town: int) -> int:
	var shortage: Array = c.missing(town)
	if c.bid_pin and c.bid_pin[1]==town: return -1 if shortage.max() else c.bid_pin[2]
	if not shortage.max(): return -1
	for who in [4,5]:
		var swap := bill(c,town,who,shortage.max())
		if swap and not need(c,swap).max(): return who
	var deal := bill(c,town,PACT,1)
	if deal and not need(c,deal).max(): return PACT
	return local_offer(c,town,shortage)

static func local_offer(c,town: int,shortage: Array) -> int:
	if shortage.count(0)!=2: return -1
	var who := (shortage.find(shortage.max())+1)%3
	var cost := bill(c,town,who,shortage.max())
	return who if cost and not need(c,cost).max() else -1

func begin(ui):
	var c = ui.s.council
	if c.bid_pin:
		source = c.bid_pin[2]
		units = c.bid_pin[3]
		ui.open("works_bids")
		return
	source = offer(c,c.goal())
	units = 1 if source==PACT else c.missing(c.goal()).max() if source>=0 else 0
	ui.open("works_bids")

func select(ui,who: int):
	var c = ui.s.council
	if who==PACT:
		if c.built.size()<2: return
		source = -1 if source==PACT else PACT
		units = int(source==PACT)
		ui.open("works_bids")
		return
	if who>=EXCHANGE:
		var limit := capacity(c.built,who)
		if not limit: return
		units = (units+1)%(limit+1) if source==who else 1
		source = who if units else -1
		ui.open("works_bids")
		return
	var cap: int = mini(c.built.count(who),c.price(c.goal())[(who+2)%3])
	if not cap: return
	units = (units+1)%(cap+1) if source==who else 1
	source = who if units else -1
	ui.open("works_bids")

func pinned(c) -> bool:
	return c.bid_pin==[c.built.size(),c.goal(),source,units]

func pin(ui):
	var c = ui.s.council
	if source<0 and not c.bid_pin: return
	if pinned(c) or source<0: c.bid_pin.clear()
	else: c.pin_bill([c.built.size(),c.goal(),source,units])
	if ui.game.store_progress(): ui.close()

func key(ui,code: int):
	if code==KEY_P:
		pin(ui)
		return
	if code==KEY_ESCAPE: ui.open("council")
	elif code==KEY_X:
		source = -1
		units = 0
		ui.open("works_bids")
	elif code in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]: select(ui,code-KEY_1)

func accept(ui):
	var c = ui.s.council
	var cost := bill(c,c.goal(),source,units)
	if not cost or need(c,cost).max(): return
	ui.chapter.board.project(ui,c.goal(),source,units)

# Mirror invest's next site and leftover stock without paying or touching the tour.
static func next_work(c,cost: Array,site := -1) -> String:
	if c.built.size()>=8 or need(c,cost).max(): return ""
	var future = c.get_script().new()
	future.home = c.home
	future.built = c.built.duplicate()
	if site<0: site = c.goal()
	future.built.append(site)
	if c.sites: future.focus = c.sites[future.built.size()]
	elif c.partnership and not c.built and site==c.partnership[0]: future.focus = c.partnership[1]
	for i in 3: future.stock[i] = c.stock[i]-cost[i]
	var town: int = future.goal()
	return future.name_for(town)+"    •    "+future.quantities(future.missing(town))

func page(ui):
	var s = ui.s
	var c = s.council
	var town: int = c.goal()
	var cost := bill(c,town,source,units)
	ui.sheet.add_theme_constant_override("separation",3 if c.built.size()>=5 else 6)
	ui.heading(c.name_for(town)+"    /    Neighbours’ offers")
	ui.copy("Repeat a town to add trades. Pin a bill to guide supply trains until you build or change sites.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for i in 3:
		var n: int = mini(c.built.count(i),c.price(town)[(i+2)%3])
		var title: String = "%d    %s\n%s\n"%[i+1,c.NAMES[i],TERMS[i]]
		title += ("%d of %d trades"%[units if source==i else 0,n]) if n else "Build here to unlock"
		var b: Button = ui.button(row,title,select.bind(ui,i),ui.RED if source==i else ui.GREEN)
		b.disabled = not n
		b.custom_minimum_size.x = 262
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var photo := AtlasTexture.new()
		photo.atlas = load("res://art/home_"+Guide.PHOTOS[i]+".jpg")
		photo.region = Guide.CROPS[i]
		b.icon = photo
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width",238)
		b.tooltip_text = LETTERS[i]
	if c.built.size()>=2:
		var pact := name_of(c,PACT)
		ui.button(ui.sheet,"4    "+pact+"    /    "+terms(c.built)+"    •    Once per work",select.bind(ui,PACT),ui.RED if source==PACT else ui.INK)
	if c.built.size()>=5:
		var exchanges := HBoxContainer.new()
		ui.sheet.add_child(exchanges)
		for who in [4,5]:
			var limit := capacity(c.built,who)
			if not limit: continue
			var text := "%d    %s    /    %s    •    %d of %d"%[who+1,name_of(c,who),exchange_terms(c.built,who),units if source==who else 0,limit]
			ui.button(exchanges,text,select.bind(ui,who),ui.RED if source==who else ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if source>=EXCHANGE:
		ui.copy(EXCHANGE_NOTES[host(c.built,source)])
	elif source==PACT:
		var first: String = c.NAMES[c.built[0]]
		ui.copy(first+"’s first two workshops share a purchasing fund." if c.built[0]==c.built[1] else first+" and "+c.NAMES[c.built[1]]+" pool their goods to bring supplies to "+c.NAMES[c.home]+".")
	else: ui.copy(LETTERS[source] if source>=0 else "Standard construction uses the listed supplies. You can keep running trains while you decide.")
	var table := GridContainer.new()
	table.columns = 5
	table.add_theme_constant_override("h_separation",36)
	ui.sheet.add_child(table)
	for title in ["Supply","In store","Standard","Your bill","After building"]:
		ui.label(table,title,17,ui.INK,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var base: Array = c.price(town)
	for i in 3:
		var balance: int = c.stock[i]-cost[i]
		ui.label(table,c.GOODS[i].capitalize(),17,ui.INK,true)
		ui.label(table,str(c.stock[i]),17,ui.INK)
		ui.label(table,str(base[i]),17,ui.INK)
		ui.label(table,str(cost[i]),17,ui.GREEN,true)
		ui.label(table,("%d left"%balance if balance>=0 else "Need %d"%-balance),17,ui.GREEN if balance>=0 else ui.RED,true)
	var missing := need(c,cost)
	var next := next_work(c,cost)
	var note := "Still needed next    /    "+next if next else "Nothing is spent until you build."
	if missing.max():
		var line: int = c.suggestions(s,missing).front()
		note = "Need "+c.quantities(missing)+"    /    Next train    •    "+c.NAMES[line]+"    +"+c.quantities(c.yield_for(line))
	elif c.needs_fair(s): note = "Open the valley fair to begin the next round."
	ui.label(ui.sheet,note,17,ui.RED,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"Esc    Council",ui.open.bind("council"),ui.INK)
	ui.button(tools,"X    Standard bill",key.bind(ui,KEY_X),ui.INK)
	var label := "P    Unpin" if pinned(c) or source<0 else ("P    Replace pin" if c.bid_pin else "P    Pin bill")
	if source>=0 or c.bid_pin:
		ui.button(tools,label,pin.bind(ui),ui.GREEN)
	var action: String = ui.chapter.board.job.TITLES[town] if c.needs_job(town) else "Build "+c.name_for(town)
	var go: Button = ui.button(tools,action,accept.bind(ui),ui.RED)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = missing.max()>0 or c.needs_fair(s) or not s.celebrated
