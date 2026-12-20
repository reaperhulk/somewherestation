extends RefCounted

const KEYS := [5,7,4]
const JOBS := ["Bring the flute teacher","Send tins and a harmonica","Fill the school porch"]
const LETTERS := [
	"Mrs. Reed gave the flute teacher the only chair. By the second verse he was on his feet, showing Ben how to breathe.",
	"We put six beans in each tin. One tin sounded better than the rest. It had five beans and a shirt button.",
	"The porch was full, so the latecomers sat on the steps. Ben says he could feel the tune coming up through his boots."
]
const TRACKS := ["res://audio/reel_coach.ogg","res://audio/reel_tins.ogg"]
const LEADS := ["flute","harmonica"]
# Indexed by job. The first two arrivals set the order of the soloists.
var dates := [0,0,0]

func pending(s) -> int:
	if s.seeds.dates.size()!=4 or s.district.pledge>=0 or s.album.selected>=0: return -1
	var job := KEYS.find(s.manifest[0]*3+s.manifest[1])
	if job<0 or dates[job] or (job==2 and dates.count(0)!=1): return -1
	return job

func entry(i: int) -> String:
	return "Seed Tin Reel    •    "+JOBS[i]

func deliver(s, notes: Array):
	var i := pending(s)
	if i<0: return
	dates[i] = s.day
	notes.append(entry(i))

func restore(s, data: Variant):
	if s.seeds.dates.size()!=4 or not s.integers(data,3,0): return
	for i in 3:
		var day: int = data[i]
		if not day: continue
		if day<=s.seeds.dates.back() or day>=s.day or data.count(day)!=1: return
		if i==2 and (data.has(0) or day!=data.max()): return
		if not s.parcels.consistent(s,day,KEYS[i]): return
		for row in s.register.entries:
			if row.day==day and entry(i) not in row.notes: return
	dates = data.duplicate()

func lead() -> int:
	return int(dates[1]>0 and (not dates[0] or dates[1]<dates[0]))

func play(game):
	if not dates[2] or game.porch_music.unavailable(game): return
	game.porch_music.begin(game,load(TRACKS[lead()]))

func watch(game):
	play(game)
	game.players_view()
	game.distance = 4.13
	game.pitch = .248
	game.yaw = -.245

func page(ui):
	var s = ui.s
	ui.heading("The Seed Tin Reel    /    %d of 3"%(3-dates.count(0)))
	if dates.count(0)==3:
		ui.copy("“We saved some beans for planting. Can we shake the rest?”    — Ben")
		ui.copy("The first train chooses who starts the reel. Bring the flute teacher first for flute or the tins first for harmonica.")
	else:
		for i in [lead(),1-lead(),2]:
			if dates[i]: ui.copy("Day %d    •    "%dates[i]+LETTERS[i])
		ui.copy("The "+LEADS[lead()]+" opens the reel.")
	if dates[2]:
		var player = ui.game.porch_music
		ui.button(ui.sheet,"Watch the reel",ui.view.bind(watch.bind(ui.game)),ui.RED).disabled = player.unavailable(ui.game)
		ui.button(ui.sheet,"Stop music",player.silence)
	elif s.album.selected>=0 or s.district.pledge>=0:
		ui.copy("Finish the photograph or donation first.")
	else:
		ui.copy("Take the direct Schoolhouse Run. When both deliveries arrive, bring the audience and benches together.")
		for row in ui.branch_jobs.ranked(s):
			if row.has("reel"): ui.button(ui.sheet,JOBS[row.reel],ui.branch_jobs.choose.bind(ui,row))
	ui.button(ui.sheet,"Listen to the class",ui.open.bind("school_music"),ui.INK)
