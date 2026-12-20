extends RefCounted

# Recompute from live jobs. Only count deliveries and visits that can
# happen on this departure, never a possible fare or a later reward.
const PER_PAGE := 3
var page := 0

func errands(s, p: int, f: int) -> Array:
	var items := []
	if s.district.pledge>=0:
		return items
	if not s.celebrated:
		for town in 3:
			if s.charter.held[town] and s.charter.after(s,town,p,f)==s.charter.COMPLETE:
				items.append(s.TOWNS[town]+" stamp")
	if s.sketchbook.rides(s,p,f): items.append("Sketchbook page %d"%(s.sketchbook.pages.size()+1))
	if s.letters.rides(s,p,f): items.append("Reply to "+s.letters.WRITERS[s.letters.draft/2])
	if s.spares.carries_paper(s,p,f): items.append("Local news")
	if s.spares.rides(s,p,f): items.append("Second use")
	if s.yard.openings.rides(s,p,f): items.append(s.yard.openings.task())
	if s.yard.openings.atlas.rides(s,p,f): items.append(s.yard.openings.atlas.task())
	if s.yard.lending.rides(s,p,f): items.append(s.yard.lending.task())
	if s.yard.repairs.pending(s,p,f)>=0: items.append("Switch crew")
	if s.yard.pending(s,p,f)>=0: items.append("Lantern show")
	if not s.celebrated: return items
	if s.relay.next()==p*3+f: items.append(s.relay.GLASS[p]+" tender star")
	var pip: int = s.register.seed_for(p,f)
	if pip>=0: items.append(s.register.PIP_NAMES[pip])
	if s.picnic.matches(s,p,f): items.append("Picnic guest")
	elif s.introductions.rides(s,p,f): items.append("Shared carriage")
	if s.keepsakes.rides(s,p,f): items.append("Porter’s visit" if s.keepsakes.ticket>=0 else "Keepsake")
	if s.supper.matches(s,p,f): items.append("Platform supper")
	if s.cider.sent in range(7) and s.cider.rides(s,p,f): items.append("Cider order")
	if s.return_pay(p,f): items.append("Lost property")
	var room: int = s.hotel_job(1,f)
	if room>=0: items.append(s.hotel.task(room))
	if s.hotel.rooms[p]==s.hotel.PACKED: items.append(s.hotel.GUEST[p]+" home")
	if s.show.leg and s.show_bonus(p,f): items.append("Exhibition")
	for town in s.wire.targets(p,f): items.append("Wire to "+s.TOWNS[town])
	if s.library.funded and s.library.sends(p,f): items.append("Library parcel")
	return items

func ranked(s) -> Array:
	var rows := []
	for key in 9:
		var p := key/3
		var f := key%3
		var jobs := errands(s,p,f)
		if jobs.is_empty(): continue
		var change: bool = s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]
		# Preserve existing bookings first, then combine as many jobs as possible.
		var score := jobs.size()*10-key
		if not change: score += 1000
		rows.append({"key":key,"jobs":jobs,"change":change,"score":score})
	rows.sort_custom(func(a,b): return a.score>b.score)
	return rows

func turn(ui, step: int):
	page += step
	ui.open("errands")

func build(ui, previous: String):
	var rows := ranked(ui.s)
	var pages := maxi(1,ceili(float(rows.size())/PER_PAGE))
	page = clampi(page,0,pages-1) if previous=="errands" else 0
	ui.sheet.add_theme_constant_override("separation",8)
	ui.heading("Errands by train    /    %d of %d"%[page+1,pages])
	ui.copy("Passengers on the left, freight on the right. Choose a train to preview it. Your bookings stay in place until you confirm.")
	for i in range(page*PER_PAGE,mini(rows.size(),(page+1)*PER_PAGE)):
		var row = rows[i]
		var p: int = row.key/3
		var f: int = row.key%3
		var ticket := "    •    Changes ticket" if row.change else ""
		var title := "%s    →    %s    /    $%d%s"%[ui.s.TOWNS[p],ui.s.TOWNS[f],ui.s.pair_quote(p,f),ticket]
		ui.button(ui.sheet,title,ui.notes.visit.bind(ui,ui.preview_route.bind(row.key)),ui.RED if row.change else ui.GREEN)
		var line := "    •    ".join(row.jobs.slice(0,3))
		if row.jobs.size()>3: line += "    +%d more"%(row.jobs.size()-3)
		ui.copy(line)
	if page+1<pages: ui.button(ui.sheet,"Next trains",turn.bind(ui,1))
	if page>0: ui.button(ui.sheet,"Previous trains",turn.bind(ui,-1))
	ui.button(ui.sheet,"Station notes    /    Esc",ui.open.bind("notes"),ui.INK)
