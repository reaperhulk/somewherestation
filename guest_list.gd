extends RefCounted

# The save holds only the hosts and the lending town (-1 for shared
# depots). Recompute all remaining promises from actual order receipts.
static func restore(c,value):
	if not value is Array or value.size()!=2 or c.home<0: return
	if not value[0] is int or not value[1] is int: return
	if value[0] not in range(1,8) or value[1] not in range(-1,3): return
	if value[1]==c.home or (value[1]>=0 and value[0]&(1<<value[1])): return
	c.orders.guests = value.duplicate()

static func fits(pin: Array,sites: Array) -> bool:
	if not pin or sites.size()!=9: return false
	if pin[1]>=0: return sites.count(pin[1])>=4
	return sites.count(0)==3 and sites.count(1)==3 and sites.count(2)==3

static func title(c,pin: Array,buyer: int) -> String:
	var edition := 0 if pin[1]<0 else posmod(pin[1]-buyer,3)
	return c.coach.TITLES[c.coach.works.FIRST+buyer*3+edition]

static func due(c,pin: Array,town: int) -> Array:
	var buyers := []
	if not pin or pin[1] not in [-1,town]: return buyers
	var sent: Array = c.orders.sent[town].slice(c.tour.linked[town]) if c.built.size()==9 else []
	for buyer in 3:
		if buyer==town or not pin[0]&(1<<buyer): continue
		for i in (1 if pin[1]<0 else 2)-sent.count(buyer):
			buyers.append(buyer)
	return buyers

static func summary(c,pin: Array,sites: Array) -> String:
	var names := []
	for town in 3:
		if pin[0]&(1<<town): names.append(title(c,pin,town))
	var text := "★    "+"    /    ".join(names)
	if not fits(pin,sites): return text+"    •    Building plan changed"
	for town in 3:
		if sites.count(town)-c.orders.sent[town].size()<due(c,pin,town).size():
			return text+"    •    Short of "+c.NAMES[town]+" orders"
	return text

static func advice(c,town: int) -> String:
	var pin: Array = c.orders.guests
	if not pin: return ""
	var early: bool = c.built.size()<9
	var sites: Array = c.sites if early else c.built
	if not fits(pin,sites): return "★    Railway changed    /    Review evenings" if early else "★    Railway changed    /    Check invitations"
	var buyers := due(c,pin,town)
	if not buyers: return ""
	var spare: int = sites.count(town)-c.orders.sent[town].size()-buyers.size()
	var names := []
	for buyer in 3:
		var n := buyers.count(buyer)
		if n: names.append((title(c,pin,buyer) if early else c.NAMES[buyer])+(" ×2" if not early and n==2 else ""))
	var text := " + ".join(names)
	if spare<0: return "★    Short by %d    /    "%(-spare)+text
	if early:
		if spare: return "★    %d spare    /    Keep %d for "%[spare,buyers.size()]+text
		return "★    Hold %d until work nine    /    "%buyers.size()+text
	return "★    "+("Last orders" if not spare else "%d spare"%spare)+"    /    Send to "+text

static func clear(ui):
	ui.s.council.orders.guests = []
	ui.game.store_progress()
	ui.open("work_orders")
