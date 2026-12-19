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

func build(ui, n: int):
	var s = ui.s
	var tale: Array = TALES[n]
	var ready := bool(printed & (1<<n))
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Lantern tales    /    No. %d"%[n+1])
	ui.label(ui.sheet,"VALLEY GAZETTE    •    EVENING EDITION    /    %d of 27 printed"%count(),15,ui.RED,true)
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
	ui.button(ui.sheet,"Back to the ticket    /    Esc",ui.open.bind("finale"),ui.INK)
