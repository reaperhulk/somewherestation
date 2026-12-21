extends RefCounted

# One evening edition per trio. The passenger in column three supplies
# the last line once the player has answered their window-seat question.
const TALES := [
	["A pass for the band","Tomás can get a mare over the ridge. Mr. Bell wants to know if she can carry a bass drum. Marta makes a quick survey on the back of the program.",0,
	"Your little dip in the skyline is just wide enough. The drummer will have to walk.","She folds the program into a range of hills. The drum goes through sideways."],
	["The fourth spring","Ramón draws three springs on Marta’s map. Tomás puts a fourth beside his barn. Ramón gives him a long look. “A bucket,” Tomás admits.",3,
	"Ben adds a little circle for the oats. A horse ought to know where supper is.","Ben whispers the directions into his hat. Tomorrow he’ll tell the mare."],
	["The shortest round","Dr. Chen asks Marta for a short road between two distant patients. Tomás offers his fastest horse. The doctor laughs. Both patients are sitting in this coach.",8,
	"The nurse makes the round with a mint for each of them and two for herself.","The nurse knows both names. She also knows which of them will try to hide."],
	["A mile of music","Marta unrolls her survey across three laps. Mr. Bell reads the fence posts as notes. Mrs. Reed’s class insists on singing the whole mile.",4,
	"The chalk mouse conducts from the hub of a wheel.","Nine pencils carry the beat across a stretch of open pasture."],
	["Which way is down?","A drop escapes Ramón’s canteen and runs uphill on Marta’s map. Mrs. Reed tilts her slate the other way. The class has discovered the grade of the railway.",7,
	"The drop stops in the cottonwoods, right between the two springs.","A boy draws a thirsty mule at the end of the trail."],
	["The high bed","Mrs. Reed’s youngest pupil is taking the moon’s temperature against the pane. Dr. Chen prescribes a night in bed. Marta finds a place for it to sleep.",0,
	"The moon settles into your little pass, with half a blanket of cloud.","She pleats a mountain out of paper and tucks the moon behind it."],
	["Windfall","Inés loses an apple at the first bend. Marta calls out its course under the seats. It rolls into the bell of a cornet and Mr. Bell offers it a place in the band.",6,
	"Everyone turns to the window so the little player can coax it out in private.","The girl tries your second note. Out comes the apple."],
	["An orchard by rail","Ramón measures the distance from the ditch to the last tree in spoonfuls. Inés pours the tea. Marta draws a smaller orchard on the tablecloth.",0,
	"The tea finds the pass you traced and waters every row.","A fold in the cloth makes a fine dam. The sugar stays dry."],
	["An apple a day","Marta wants a week’s provisions for the survey. Dr. Chen prescribes seven apples. Inés opens her basket. One apple, seven pockets, and a very sharp little knife.",5,
	"The seventh piece has a star in it. Marta saves that one for the night watch.","The peel ties the parcels together in one long string."],
	["A roof for the drummer","Mr. Bell wants a dry place to practice. Elena offers the new porch. Tomás warns him that the mare next door keeps better time than most men.",3,
	"Ben pays her an oat for every bar. The march gets faster.","Ben asks her very softly for a waltz. Three hoofbeats answer."],
	["The rain barrel","Elena needs a barrel under the eaves. Tomás offers a trough. Ramón sketches a pipe that will fill both and still leave a little water for the road.",7,
	"Two cottonwoods at the bend get the last of it.","Ramón labels the last outlet with a single hoofprint."],
	["A patient on the step","Tomás brings news of a dog with a limp. Dr. Chen offers a bandage. Elena knows the cure. Leave the kitchen door open and stand well back.",1,
	"The dog clears the blue tile in a single bound.","He lands under the stove and studies the little blue sky above it."],
	["The tin rehearsal","Elena lends Mrs. Reed a scrap of roof. The class makes rain with dry peas. Mr. Bell waits for the storm to pass before he brings in the cornet.",6,
	"The girl plays to the dark glass. One by one the peas fall still.","She begins with your stray note. The children answer with thunder."],
	["A lesson in blue","Mrs. Reed wants a piece of the sky for tomorrow’s lesson. Ramón offers a saucer of spring water. Elena says she can show the class a blue that never spills.",1,
	"The whole class will have to sit on the front step.","They vote to hold the lesson over tortillas in the kitchen."],
	["The waiting room","Dr. Chen’s waiting room needs a clock. Elena has a round tin lid. Mrs. Reed has a box of chalk and several volunteers who can tell the time.",4,
	"Somehow the clock has eight wheels and a mouse at the controls.","A row of tapping pencils supplies the missing tick."],
	["Supper in three parts","Mr. Bell beats time on his knee while Inés calls out a recipe for baked apples. Elena invites the whole band to supper, provided they bring their own spoons.",1,
	"Her boy will count the guests as they step across the blue tile.","She’ll know the apples are ready when steam clouds the tile above the stove."],
	["A small canal","Elena folds a gutter from a strip of tin. Ramón balances it between two seats. Inés sends the first cargo down the new canal.",5,
	"A five-pointed apple star makes a surprisingly good boat.","A curl of peel unrolls all the way to the sea, which is Ramón’s hat."],
	["Visiting hours","Elena offers her porch to the clinic for visiting hours. Inés promises fruit for every visitor. Dr. Chen adds a chair for the nurse, who has been on her feet since dawn.",8,
	"Two peppermints are waiting on the seat.","The children have written the nurse’s name on the chair in nine different hands."],
	["The quietest parade","Edith needs a name for tomorrow’s parade. Tomás says the calves are asleep beside the road. Mr. Bell proposes a procession of one very small musician.",6,
	"The audience agrees to look the other way until the last note.","The girl asks you to lead. She says she can fix the second note as you go."],
	["Water rights","Ramón and Tomás agree to share a trough. Edith drafts the agreement on a scrap of paper. There is space at the bottom for a signature from each horse.",2,
	"The apprentice presses a backward E on your ticket. “Equine,” she explains.","She finds a spare E beside the eastbound timetable. Even the mule is entitled to a copy."],
	["The evening bulletin","Edith takes down Dr. Chen’s advice for a good night’s sleep. Tomás tries it before she can finish the sentence. His hat slips over his eyes.",3,
	"Ben takes a handful of oats from the hat without waking him.","Ben finishes the interview in a whisper."],
	["A rest in print","Mrs. Reed asks how to print silence. Mr. Bell draws a rest. Edith leaves a space in the middle of a sentence and hands the proof to her apprentice.",2,
	"The girl fills the space with the E from your ticket. She was afraid it would get lonely.","She leaves a matching gap in the timetable. The eastbound gets a minute to itself."],
	["Counting the drops","Ramón bets a drop from his canteen can cross the table before Edith finishes setting a headline. Mrs. Reed appoints the class as timekeepers.",4,
	"The result is eight turns of a chalk wheel. The mouse declares a tie.","The pencils stop on the whistle. Edith still has one letter in her hand."],
	["Names in the paper","Edith and Mrs. Reed are making a list of people who keep the town awake at night. Dr. Chen points out that the night nurse belongs at the very top.",8,
	"Her prize is a tin of peppermints. This time she takes the lot.","The nurse sends back a list of her own. Every child on the ward is in it."],
	["The orchard song","Edith asks Mr. Bell for a tune short enough to fit below the apple prices. Inés offers to illustrate it on the spot.",5,
	"A star cut across the core marks the high note.","A ribbon of peel curls into a treble clef."],
	["The missing orchard","Inés discovers that her orchard is missing from Edith’s new valley map. Ramón borrows the green pencil and begins at the water line.",7,
	"Two rows of cottonwoods lead straight to the gate.","The mule’s tracks end at the sweetest tree."],
	["Fine print","Dr. Chen reads the smallest type on Edith’s proof from across the aisle. Inés offers an apple if she can read it upside down. The doctor turns the paper.",2,
	"Only one letter gives her trouble. The apprentice has tried your ticket trick again.","The doctor reads the eastbound timetable by heart. Edith awards her the apple anyway."]
]

var printed := 0

func number(picks: Array) -> int:
	if -1 in picks: return -1
	return 9*picks[0]+3*(picks[1]-3)+picks[2]-6

func guests(n: int) -> Array:
	return [n/9,3+n/3%3,6+n%3]

func publish(picks: Array) -> bool:
	var n := number(picks)
	if n<0 or printed & (1<<n): return false
	printed |= 1<<n
	return true

func count() -> int:
	var total := 0
	for n in 27: total += (printed>>n)&1
	return total

func restore(s, mask: Variant):
	if s.level==4 and mask is int and mask>=0 and mask<1<<27: printed = mask

func next(n: int, want_printed: bool) -> int:
	for step in range(1,28):
		var candidate := (n+step)%27
		if bool(printed & (1<<candidate))==want_printed: return candidate
	return -1

func cover(picks: Array) -> String:
	var n := number(picks)
	if n<0: return "Lantern tales    /    %d of 27"%count()
	return ("Read tale" if printed & (1<<n) else "Preview tale")+"    /    No. %d"%(n+1)

func ending(s, n: int) -> String:
	var pick: int = s.seats.choices[TALES[n][2]]
	return "" if pick<0 else TALES[n][3+pick]

# A first printing gives Edith a source for this writer’s other two scores.
func related(n: int) -> int:
	if n<0 or n>=TALES.size() or not (printed & (1<<n)): return -1
	for i in issues(TALES[n][2]):
		if not (printed & (1<<i)): return i
	return -1

func build(ui, n: int):
	var s = ui.s
	var tale: Array = TALES[n]
	var ready := bool(printed & (1<<n))
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Lantern tales    /    No. %d"%[n+1])
	var masthead := "VALLEY GAZETTE    •    EVENING EDITION    /    %d of 27 printed"%count()
	if ready:
		var copies := 0
		for issue in issues(tale[2]):
			if printed & (1<<issue): copies += 1
		masthead = "VALLEY GAZETTE    •    %s    /    %d of 3 stories for a letter"%[s.letters.WRITERS[tale[2]],copies]
	ui.label(ui.sheet,masthead,15,ui.RED,true)
	var page := VBoxContainer.new()
	ui.panel(ui.sheet,"ffedc5",17).add_child(page)
	page.add_theme_constant_override("separation",9)
	ui.label(page,tale[0],24,ui.INK,true)
	var names := PackedStringArray()
	for i in guests(n): names.append("%d   %s"%[i+1,s.letters.WRITERS[i]])
	ui.label(page,"    •    ".join(names),17,ui.GREEN,true)
	var text: String = tale[1] if ready else "Take these three passengers on the night train. Finish the circuit to print their story."
	var body: Label = ui.label(page,text,18,ui.INK)
	body.custom_minimum_size.x = 575
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ready:
		var last := ending(s,n)
		if last.is_empty():
			ui.button(ui.sheet,"Finish the story    /    A seat beside "+s.letters.WRITERS[tale[2]],ui.visit_seat.bind(tale[2]),ui.RED)
		else:
			var line: Label = ui.label(page,last,18,ui.GREEN)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var other := related(n)
		if other>=0:
			ui.button(ui.sheet,"Match the music    /    "+TALES[other][0],ui.open.bind("gazette_score"),ui.GREEN)
		elif last:
			ui.button(ui.sheet,"Read the letter from "+s.letters.WRITERS[tale[2]],ui.show_postscripts,ui.RED)
	ui.button(ui.sheet,"Choose these stamps",ui.choose_trio.bind(n),ui.GREEN if ready else ui.RED)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	for step in [-1,1]:
		ui.button(links,"Previous tale" if step<0 else "Next tale",ui.read_tale.bind(posmod(n+step,27))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var printed_next := next(n,true)
	var missing_next := next(n,false)
	if printed_next not in [-1,n] or missing_next not in [-1,n]:
		var browse := HBoxContainer.new()
		ui.sheet.add_child(browse)
		if printed_next not in [-1,n]:
			ui.button(browse,"Next printed tale",ui.read_tale.bind(printed_next)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if missing_next not in [-1,n]:
			ui.button(browse,"Next unprinted tale",ui.read_tale.bind(missing_next)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	ui.button(footer,"Tale index    /    I",ui.open.bind("tale_index")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Postscripts    /    P",ui.show_postscripts).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Back to the ticket    /    Esc",ui.open.bind("finale"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func fits(picks: Array, n: int) -> bool:
	var trio := guests(n)
	for town in 3:
		if picks[town]>=0 and picks[town]!=trio[town]: return false
	return true

# Start at the last page visited. Favor an issue the player can read
# through to the end, then the first compatible unfinished story.
func suggest(s, picks: Array, current: int) -> int:
	var fallback := -1
	for step in 27:
		var n := (current+step)%27
		if printed & (1<<n) or not fits(picks,n): continue
		if s.seats.choices[TALES[n][2]]>=0: return n
		if fallback<0: fallback = n
	return fallback

# Match any stamps already on the ticket. Keep the last page when it fits.
func match_ticket(picks: Array, current: int) -> int:
	for step in 27:
		var n := (current+step)%27
		if fits(picks,n): return n
	return current

func inscription(s) -> String:
	if count()!=27 or -1 in s.seats.choices: return ""
	if s.seats.choices[2]==0:
		return "Edith’s apprentice binds the tales in blue cloth. Your old ticket is the bookplate. That first perfect E is still there."
	return "Edith’s apprentice binds the tales in blue cloth. The endpapers are eastbound timetables. Every E is set in gold."

# Each passenger closes three issues. The letter is reconstructed from
# the printed mask and their window-seat answer, including on older saves.
const POSTSCRIPTS := [
	["I took your tracing up to the pass. A man with a bass drum had beaten me there. He’d cut a little notch in his map just where your pencil slipped.",
	"I sent the folded map to the school. They sent it back with a paper moon tucked behind the ridge and a note asking me to leave it there."],
	["My boy counted twelve guests on the blue tile. The band swears there were only eleven. We found the twelfth asleep under the table, nose in a spoon.",
	"The steam cleared off the blue tile this morning. Someone had drawn a little white cloud in the flour below it. I left it for the next class."],
	["My apprentice has earned a drawer of her own. She keeps your ticket in the place for capital E. We have to ask her permission to spell Evening.",
	"The eastbound arrived a minute early. My apprentice used the spare minute to read the timetable aloud to the mule, right down to the fine print."],
	["I woke up with an empty hat and a new bill from the band. It seems Ben hired the mare for the season. She takes her wages in oats.",
	"Ben whispered a question to the mare. She answered in three beats. I’m told they’ve agreed to give dancing lessons on the porch."],
	["The class sent the clinic a second clock. The mouse drives this one in the opposite direction. Our youngest says it gives the doctor back an hour.",
	"Edith heard pencils tapping outside her door this morning. By the time she found her last letter, the children had timed the whole edition."],
	["Marta sent back the seeds from her night watch. I planted them along the ditch in the shape of a star. In a few years you’ll see it from the ridge.",
	"Ramón returned my ribbon of peel, dried stiff in the shape of his hat. Mr. Bell has been trying to play it all morning."],
	["At the last note we turned round. The little cornet player had gone halfway home. She came back for her apple and played the whole thing again.",
	"Our soloist has written a duet. Your part is one note long. She says you know which one, and this time she wants it exactly as you played it."],
	["I walked the green line past the springs this morning. Someone had hung an empty cup on each cottonwood. I filled them on the way back.",
	"The mule has worn a second trail to the orchard. I marked it on the map. My brother says it’s the express line, for days when the apples are ripe."],
	["I asked the night nurse where all the peppermints went. She pointed to nine small pillows. There were two left in the tin, one for each of us.",
	"The children added one more name to the nurse’s list. It’s yours. They’ve put a chair by the window so you can see the evening train go by."]
]

# The depot checks all nine letters on refresh. Share the issue masks
# across games and avoid rebuilding each writer’s list during that check.
static var required := PackedInt32Array()

func _init():
	if required.is_empty():
		required.resize(9)
		for n in TALES.size(): required[TALES[n][2]] |= 1<<n

func issues(writer: int) -> Array[int]:
	var result: Array[int] = []
	for n in TALES.size():
		if TALES[n][2]==writer: result.append(n)
	return result

func postscript(s, writer: int) -> String:
	var pick: int = s.seats.choices[writer]
	if pick<0: return ""
	if (printed & required[writer])!=required[writer]: return ""
	return POSTSCRIPTS[writer][pick]

func build_postscripts(ui, n: int):
	var s = ui.s
	var writer: int = TALES[n][2]
	var pages := issues(writer)
	var letter := postscript(s,writer)
	var total := 0
	for i in 9:
		if not postscript(s,i).is_empty(): total += 1
	ui.heading("Postscripts    /    %d of 9 letters"%total)
	ui.label(ui.sheet,"VALLEY GAZETTE    •    "+s.TOWNS[writer/3].to_upper(),15,ui.RED,true)
	var page := VBoxContainer.new()
	ui.panel(ui.sheet,"ffedc5",16).add_child(page)
	page.add_theme_constant_override("separation",8)
	ui.label(page,"From "+s.letters.WRITERS[writer],23,ui.GREEN,true)
	var text := letter
	if text.is_empty():
		text = "Print all three tales to receive a letter."
		if s.seats.choices[writer]<0:
			text += " Open a printed issue and choose “Finish the story” to answer the passenger’s question."
	var body: Label = ui.label(page,text,18,ui.INK)
	body.custom_minimum_size.x = 575
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if s.charter.can_mend(s,writer):
		var action := "Resume the tile" if s.charter.shards[writer] else "Mend the tile"
		ui.button(ui.sheet,action+"    /    The potter’s parcel",ui.open.bind("mending"),ui.RED)
	elif letter and s.celebrated:
		ui.button(ui.sheet,"See the tile    /    Ticket window",ui.view.bind(ui.game.tile_view.bind(writer)),ui.RED)
	for issue in pages:
		var ready := bool(printed & (1<<issue))
		var state := "Finished" if ready else "Choose stamps"
		if ready and letter.is_empty() and s.seats.choices[writer]<0: state = "Finish the story"
		ui.button(ui.sheet,"%02d   %s    /    %s"%[issue+1,TALES[issue][0],state],ui.read_tale.bind(issue),ui.GREEN if state=="Finished" else ui.RED)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	for step in [-1,1]:
		var other := posmod(writer+step,9)
		var title := "Previous" if step<0 else "Next"
		ui.button(links,title+"    /    "+s.letters.WRITERS[other],ui.show_postscripts.bind(issues(other)[0])).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the index    /    Esc",ui.open.bind("tale_index"),ui.INK)

func build_index(ui) -> Array:
	var s = ui.s
	var names: Array = s.letters.WRITERS
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Lantern tales    /    %d of 27 printed"%count())
	ui.label(ui.sheet,"VALLEY GAZETTE     •     EVENING EDITIONS         /         Open any title to read it or choose its stamps.",15,ui.RED,true)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",4)
	ui.sheet.add_child(grid)
	for heading in ["Red Bluff","Cottonwood",names[6],names[7],names[8]]:
		ui.label(grid,heading,16,ui.GREEN,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cells := []
	for n in 27:
		var trio := guests(n)
		if n%3==0:
			for town in 2:
				var header: Label = ui.label(grid,names[trio[town]] if town or n%9==0 else "",16,ui.INK,town==0)
				header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var ready := bool(printed & (1<<n))
		var unfinished := ready and ending(s,n).is_empty()
		var mark := "?" if unfinished else ("•" if ready else "")
		var title := "%02d%s   %s"%[n+1,mark,TALES[n][0]]
		var cell: Button = ui.button(grid,title,ui.read_tale.bind(n),ui.RED if unfinished else ui.GREEN)
		cell.custom_minimum_size = Vector2(246,37)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_font_size_override("font_size",15)
		for state in ["normal","hover","pressed","focus"]:
			var style := cell.get_theme_stylebox(state)
			style.content_margin_top = 4
			style.content_margin_bottom = 4
			if state=="focus": style.border_color = Color("ff9e26")
		if not ready:
			cell.get_theme_stylebox("normal").bg_color = Color("ffefcb")
			cell.add_theme_color_override("font_color",Color(ui.INK))
			cell.add_theme_color_override("font_focus_color",Color(ui.INK))
			cell.add_theme_color_override("font_hover_color",Color(ui.CREAM))
		cell.tooltip_text = "%s    /    %s    /    %s"%[names[trio[0]],names[trio[1]],names[trio[2]]]
		cell.focus_entered.connect(func(): ui.tale_index = n)
		cells.append(cell)
	var note := inscription(s)
	ui.label(ui.sheet,note if note else "Plain paper    Unprinted                •    Printed                ?    Finish the window-seat conversation",15,ui.GREEN,true)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if printed and s.celebrated:
		var label := "See the bound book" if note else "See the papers"
		ui.button(footer,label+"    /    Ticket window",ui.view.bind(ui.game.evening_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Postscripts    /    P",ui.show_postscripts).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Back to the ticket    /    Esc",ui.open.bind("finale"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return cells

func focus_index(cells: Array, footer: Array, n: int):
	var back: Button = footer[-1]
	var first: Button = footer[0]
	for i in 27:
		var key: Button = cells[i]
		key.focus_next = key.get_path_to(cells[i+1] if i<26 else first)
		key.focus_previous = key.get_path_to(cells[i-1] if i else back)
		key.focus_neighbor_left = key.get_path_to(cells[i-1] if i%3 else key)
		key.focus_neighbor_right = key.get_path_to(cells[i+1] if i%3<2 else key)
		key.focus_neighbor_top = key.get_path_to(cells[i-3] if i>=3 else back)
		key.focus_neighbor_bottom = key.get_path_to(cells[i+3] if i<24 else first)
	back.focus_next = back.get_path_to(cells[0])
	back.focus_neighbor_bottom = back.focus_next
	first.focus_previous = first.get_path_to(cells[26])
	first.focus_neighbor_top = first.focus_previous
	cells[n].grab_focus()
