extends RefCounted

# Recompute from live jobs. Only count deliveries and visits that can
# happen on this departure, never a possible fare or a later reward.
const PER_PAGE := 3
var page := 0
enum { BOOKED, JOBS, FARE }
const ORDERS := ["Booked first","Most jobs","Highest fare"]
var order := BOOKED

func results(s, routes: Array) -> Array:
	var rows := matching(routes)
	for row in rows:
		row.fare = s.pair_quote(row.key/3,row.key%3)
	if order!=BOOKED:
		rows.sort_custom(func(a,b):
			if order==FARE and a.fare!=b.fare: return a.fare>b.fare
			if a.jobs.size()!=b.jobs.size(): return a.jobs.size()>b.jobs.size()
			if a.change!=b.change: return not a.change
			if a.fare!=b.fare: return a.fare>b.fare
			return a.key<b.key)
	return rows

func reorder(ui, mode: int):
	order = mode
	page = 0
	ui.open("errands")

func errands(s, p: int, f: int) -> Array:
	var items := []
	if s.district.pledge>=0:
		return items
	if not s.celebrated:
		for town in 3:
			if s.charter.held[town] and s.charter.after(s,town,p,f)==s.charter.COMPLETE:
				items.append(s.TOWNS[town]+" stamp")
	var play: String = s.register.theatre.job(s,p,f)
	if play: items.append(play)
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
	var flag: int = s.fair.flags.aboard(s,p,f)
	if flag>=0: items.append("Pennant · "+s.fair.flags.STORIES[flag][0])
	if s.relay.next()==p*3+f: items.append(s.relay.GLASS[p]+" tender star")
	var pip: int = s.register.seed_for(p,f)
	if pip>=0: items.append(s.register.PIP_NAMES[pip])
	if s.sundays.rides(s,p,f): items.append("Sunday · "+s.letters.WRITERS[s.sundays.invited])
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

# The sheet stays open over a paused station. Match the same job names
# the player sees, and discard the selection on a fresh visit from Notes.
const JOBS_PER_PAGE := 5
var wanted := []
var job_page := 0
var return_key := -1
var last_job := ""

func matching(rows: Array) -> Array:
	return rows.filter(func(row): return wanted.all(func(job): return job in row.jobs))

func options(rows: Array) -> Dictionary:
	var counts := {}
	for row in matching(rows):
		for job in row.jobs:
			if job not in wanted: counts[job] = counts.get(job,0)+1
	counts.sort()
	return counts

func turn(ui, step: int):
	page += step
	ui.open("errands")

func pick(ui, index := 0):
	job_page = index
	ui.open("errand_pick")

func choose(ui, job: String):
	wanted.append(job)
	page = 0
	ui.open("errands")

func back(ui):
	if wanted.is_empty():
		ui.open("notes")
		return
	last_job = wanted.pop_back()
	var index := options(ranked(ui.s)).keys().find(last_job)
	pick(ui,maxi(0,index)/JOBS_PER_PAGE)

func picker(ui):
	var counts := options(ranked(ui.s))
	var jobs := counts.keys()
	var pages := maxi(1,ceili(float(jobs.size())/JOBS_PER_PAGE))
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Find by errand    /    %d of %d"%[job_page+1,pages])
	if wanted.is_empty():
		ui.copy("Choose a job to see which trains can carry it today.")
	else:
		ui.copy("First errand    /    "+wanted[0]+"\nChoose a second job for the same train.")
	for i in range(job_page*JOBS_PER_PAGE,mini(jobs.size(),(job_page+1)*JOBS_PER_PAGE)):
		var job: String = jobs[i]
		var count: int = counts[job]
		ui.button(ui.sheet,"%s    /    %d train%s"%[job,count,"" if count==1 else "s"],choose.bind(ui,job))
	if job_page+1<pages: ui.button(ui.sheet,"Next errands",pick.bind(ui,job_page+1))
	if job_page>0: ui.button(ui.sheet,"Previous errands",pick.bind(ui,job_page-1))
	ui.button(ui.sheet,"Back to trains    /    Esc",ui.open.bind("errands"),ui.INK)

func inspect_trip(ui,key: int):
	return_key = key
	ui.preview_route(key)

func build(ui, previous: String):
	if previous not in ["errands","errand_pick","planner"]:
		wanted.clear()
		order = BOOKED
		page = 0
	var all_rows := ranked(ui.s)
	var rows := results(ui.s,all_rows)
	var pages := maxi(1,ceili(float(rows.size())/PER_PAGE))
	page = clampi(page,0,pages-1)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Errands by train    /    %d of %d"%[page+1,pages])
	if wanted.is_empty():
		ui.copy("Passengers on the left, freight on the right. Preview any train. Bookings stay in place until you confirm.")
	else:
		ui.copy("Requested    /    "+"    +    ".join(wanted))
		ui.label(ui.sheet,"Passengers    →    Freight         •         Preview only",16,ui.GREEN,true)
	for i in range(page*PER_PAGE,mini(rows.size(),(page+1)*PER_PAGE)):
		var row = rows[i]
		var p: int = row.key/3
		var f: int = row.key%3
		var ticket := "   •   Changes ticket" if row.change else ""
		var title := "%s   →   %s   /   $%d   /   %d job%s%s"%[ui.s.TOWNS[p],ui.s.TOWNS[f],row.fare,row.jobs.size(),"" if row.jobs.size()==1 else "s",ticket]
		var link = ui.button(ui.sheet,title,ui.notes.visit.bind(ui,inspect_trip.bind(ui,row.key)),ui.RED if row.change else ui.GREEN)
		link.set_meta("train",row.key)
		var jobs: Array = row.jobs.filter(func(job): return job not in wanted)
		var line := "    •    ".join(jobs.slice(0,3))
		if jobs.size()>3: line += "    +%d more"%(jobs.size()-3)
		if line: ui.copy(line if wanted.is_empty() else "Also    /    "+line)
	if rows.size()>1:
		var sorts := HBoxContainer.new()
		ui.sheet.add_child(sorts)
		for mode in ORDERS.size():
			var sort_button = ui.button(sorts,ORDERS[mode],reorder.bind(ui,mode),ui.INK)
			sort_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if mode==order:
				sort_button.disabled = true
				sort_button.add_theme_stylebox_override("disabled",ui.box(ui.HONEY,6,11))
				sort_button.add_theme_color_override("font_disabled_color",Color(ui.INK))
	var nav := HBoxContainer.new()
	ui.sheet.add_child(nav)
	if wanted.size()<2 and not options(all_rows).is_empty():
		var label := "Find by errand" if wanted.is_empty() else "Add an errand"
		ui.button(nav,label,pick.bind(ui)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if page+1<pages: ui.button(nav,"Next trains",turn.bind(ui,1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if page>0: ui.button(nav,"Previous trains",turn.bind(ui,-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not nav.get_child_count(): nav.free()
	var exit := "Station notes" if wanted.is_empty() else "Change errand"
	ui.button(ui.sheet,exit+"    /    Esc",back.bind(ui),ui.INK)

func focus(ui,choices: Array):
	var target: Button = choices[0]
	for choice in choices:
		if ui.page=="errands" and return_key>=0 and choice.get_meta("train",-1)==return_key:
			target = choice
		elif ui.page=="errand_pick" and last_job and choice.text.begins_with(last_job+"    /"):
			target = choice
	last_job = ""
	return_key = -1
	target.grab_focus()
