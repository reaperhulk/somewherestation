extends RefCounted

# A paid single-stop service prepares each half of the show. The
# through train's coach decides who sees the premiere.
const TITLES := ["A River of Blue","The Moon Thief","A Spur for Sunday"]
const KEYS := [[6,5],[2,7],[0,4]]
const PROMPTS := [
	["Sew the river","Teach the rain song"],
	["Paint the moon","Rehearse the owl"],
	["Build the rocking horse","Practice the gallop"]
]
const SCENES := [
	["Ramón lends the players two rollers. A bolt of blue silk winds from one to the other across the stage.",
	"Mrs. Reed has each child drop one pea into a tin cup. Together they make a fine summer shower."],
	["Edith cuts a round hole in the sky cloth. A boy behind it pushes a white plate along a wire.",
	"Inés teaches the smallest player to hoot into her hands. A real owl answers from the orchard."],
	["The blacksmith fits a saddle to a barrel. With one boot on the treadle he can make it buck.",
	"Three pupils beat out a gallop on the school steps with six halves of a gourd."]
]
const REVIEWS := [
	"The miners threw their hats into the silk river. Every hat came back downstream with a paper trout pinned to the brim.",
	"The children saved their last handful of peas for the curtain call. The rain went on so long the players took their bows under a parasol.",
	"The moon stuck over the painted hill. A surveyor called out the grade and the boy at the wire hauled it up to a round of cheers.",
	"The thief had the moon in his sack when a second owl called from the rafters. He put it straight back. Nobody saw who made that sound.",
	"The blacksmith rode the barrel through two encores. His mare watched from the door, chewing the ribbon on his prize.",
	"The barrel broke loose. The children kept up the gallop all the way to the school gate, where the rider finally dismounted."
]
const MUSIC := ["Rain on Tin","The Orchard Owl","Six Half Gourds"]
const SOUNDS := [
	"Listen for peas falling on tin as the river winds across the stage.",
	"An owl calls from the orchard between the hammered notes.",
	"Two halves of a gourd give the wooden horse its gallop."
]
const CURTAIN := 25.6

func paired(show: int) -> bool:
	return dates[show*2]>0 and dates[show*2+1]>0

func recording(i: int, duet := false) -> AudioStream:
	if i not in range(6) or not dates[i]: return null
	if duet and not paired(i/2): return null
	return load("res://audio/play_%d_%d.ogg"%[i/2,2 if duet else i%2])

func perform(game, i: int, offset: float, duet := false):
	var score := recording(i,duet)
	if score: game.porch_music.begin(game,score,offset)

var prep := [0,0]
var dates := [0,0,0,0,0,0]

func play() -> int:
	return (dates.find(dates.max())/2+1)%3 if dates.max() else 0

func task(key: int, train: String) -> int:
	if not prep.has(0):
		return 2+key/3 if train=="limited" and key in [1,3] else -1
	var side := ["west","east"].find(train)
	if side<0 or prep[side] or KEYS[play()][side]!=key: return -1
	return side

func title(i: int) -> String:
	if i<2: return PROMPTS[play()][i]
	var repeat: bool = dates[play()*2+i-2]>0
	return ("Encore for " if repeat else "Premiere for ")+["Red Bluff","Cottonwood"][i-2]

func note(show: int, i: int) -> String:
	var job: String = PROMPTS[show][i] if i<2 else ["Red Bluff premiere","Cottonwood premiere"][i-2]
	return TITLES[show]+"    •    "+job

func travel(s, west: bool, east: bool, notes: Array):
	if not s.celebrated or s.album.selected>=0 or s.district.pledge>=0: return
	var train := "limited" if west and east else ("west" if west else ("east" if east else ""))
	var i := task(s.manifest[0]*3+s.manifest[1],train)
	if i<0: return
	var show := play()
	notes.append(note(show,i))
	if i<2: prep[i] = s.day
	else:
		dates[2*show+i-2] = s.day
		prep.fill(0)

func restore(s, raw: Variant):
	if not s.celebrated or not s.integers(raw,8,0): return
	var archive: Array = raw.slice(0,6)
	var latest: int = archive.max()
	var next := (archive.find(latest)/2+1)%3 if latest else 0
	for idx in 8:
		var day: int = raw[idx]
		if not day: continue
		if day>=s.day or raw.count(day)!=1: return
		var show := idx/2 if idx<6 else next
		var i := 2+idx%2 if idx<6 else idx-6
		if idx>=6 and day<=latest: return
		var key: int = KEYS[show][i] if i<2 else [1,3][i-2]
		for row in s.register.entries:
			if row.day==day and (row.pair!=[key/3,key%3] or note(show,i) not in row.notes): return
	dates = archive
	prep = raw.slice(6)

func page(ui):
	var s = ui.s
	ui.heading(TITLES[play()])
	if prep.has(0):
		ui.copy("The players need a set at Red Bluff and a rehearsal at Cottonwood. Do either first. Then bring an audience on the Valley Limited.")
	elif paired(play()):
		ui.copy("Both towns have seen the play. The flute and hammered strings will play together on the ride home. Choose whose letter to renew.")
	else:
		ui.copy("Choose the audience for "+MUSIC[play()]+". Red Bluff brings hammered strings for the last verse. Cottonwood brings a flute.")
	for side in 2:
		if prep[side]:
			ui.copy("Day %d    •    "%prep[side]+SCENES[play()][side])
	if s.district.pledge>=0 or s.album.selected>=0:
		ui.copy("Finish the donation or photograph before taking the players.")
	else:
		for row in ui.branch_jobs.ranked(s):
			var i := task(row.key,row.train)
			if i<0: continue
			var caption: String = title(i)+"    /    "+s.TOWNS[row.key/3]+" + "+s.TOWNS[row.key%3]
			if i>=2:
				var reward := "New letter"
				if paired(play()): reward = "Duet"
				elif dates[play()*2+i-2]: reward = "Renew letter"
				caption = title(i)+"    /    "+reward
			ui.button(ui.sheet,caption,ui.branch_jobs.choose.bind(ui,row),ui.RED)
	ui.button(ui.sheet,"Audience letters    /    %d of 6"%(6-dates.count(0)),ui.open.bind("reviews")).disabled = not dates.max()
	ui.button(ui.sheet,"Town work",ui.open.bind("branch_jobs"),ui.INK)

func letters(ui):
	ui.heading("Audience letters")
	if not dates.has(0):
		ui.copy("Six letters fill the lid of the costume trunk. At every stop the players prop it open so the crowd can read what happened in the other town.")
	for i in 6:
		if not dates[i]: continue
		var caption := "%s    /    %s    •    Day %d"%[TITLES[i/2],ui.s.TOWNS[i%2],dates[i]]
		ui.button(ui.sheet,caption,read.bind(ui,i))
	ui.button(ui.sheet,"The players",ui.open.bind("playbill"),ui.INK)

func read(ui, i: int):
	ui.review_index = i
	ui.open("review")

func review(ui):
	var i: int = ui.review_index
	ui.heading(TITLES[i/2])
	ui.copy("From "+ui.s.TOWNS[i%2]+"    •    Day %d"%dates[i])
	ui.copy(REVIEWS[i])
	var music = ui.game.porch_music
	ui.label(ui.sheet,MUSIC[i/2]+"    /    "+("Flute" if i%2 else "Hammered strings"),20,ui.GREEN,true)
	ui.copy(SOUNDS[i/2])
	if music.unavailable(ui.game):
		if ui.game.muted: ui.copy("Press M to turn sound back on.")
		elif not music.level: ui.copy("Turn on Station music in Settings to listen.")
		else: ui.copy("Come back after the concert.")
	else:
		var both := paired(i/2)
		if not both:
			ui.copy("Bring "+ui.s.TOWNS[1-i%2]+" next time this play returns to hear the duet.")
		for duet in [false,true]:
			if duet and not both: break
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			var full := "Play the duet" if duet else "Play the score"
			var verse := "Duet last verse" if duet else "Hear the last verse"
			ui.button(row,full+"    /    39 seconds",perform.bind(ui.game,i,0.,duet),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.button(row,verse,perform.bind(ui.game,i,CURTAIN,duet)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(ui.sheet,"Stop music",music.silence)
	ui.button(ui.sheet,"Visit the hotel playbill",ui.view.bind(ui.game.playbill_view.bind(i)))
	ui.button(ui.sheet,"Audience letters",ui.open.bind("reviews"),ui.INK)
