extends RefCounted

# One parcel fits under the guard’s bench. Each row follows a weigh slip.
# The two offers come from the other towns in timetable order.
const STOCK := [
	"Marta has a bundle of short stakes left over from the summit survey.",
	"Elena has two strips of roofing tin and the felt that kept them quiet.",
	"Edith saved the oak crate that brought the press over the pass.",
	"Tomás cut nine cedar rounds from the tops of his corner posts.",
	"Mrs. Reed kept the narrow pine boards that held the desks apart.",
	"Inés washed the sacking that kept her saplings damp.",
	"Mr. Bell has half a ream of paper with music printed on one side.",
	"Ramón saved three lengths of copper pipe from the water line.",
	"Dr. Chen has a lapful of blue velvet from the instrument cases."
]
const OFFERS := [
	["Mark the seed beds","Mark the ford"],
	["Build a rain gauge","Patch the bandstand"],
	["Make a puppet stage","Make a bookcase"],
	["Carve a set of checkers","Cut a printer’s stamp"],
	["Put up a shelf","Build a sled"],
	["Shade the clinic","Carry the morning papers"],
	["Print a supper menu","Bind a songbook"],
	["Hang a door chime","Fit a drinking fountain"],
	["Line a type drawer","Dress the puppet king"]
]
const LETTERS := [
	["Inés writes the name of each bean on a stake. The children add little portraits in case the beans can’t read.",
	"Ramón drives the stakes along the shallow crossing. At dusk the last rider ties a red ribbon to the far one."],
	["Mrs. Reed marks the first shower with a hairline in the tin. The second shower comes before the class can put away the ruler.",
	"Mr. Bell slips the felt under the patch. For the first time in a storm, the softest instrument on the stand is the drum."],
	["A horse made of two socks takes the stage. Tomás knows the walk at once. Someone has been watching his mare.",
	"Dr. Chen fills the bottom shelf first. The children can reach every book there without asking a grownup."],
	["The band plays checkers between sets. A knot in one round looks just like the conductor. Nobody will jump him.",
	"Edith cuts a galloping pony into the end grain. It leaves four tiny hoofprints at the foot of every bill of sale."],
	["The shelf goes up beside the pump. Each family leaves a cup there. Someone has set out a thimble for the mice.",
	"Marta loads her maps onto the little sled. The first run down the sandy bank is so good she climbs right back up."],
	["The nurses stretch the cloth over the west window. A square of cool shade reaches the last bed just before noon.",
	"Edith sews a shoulder strap to each sack. The carriers come back with two letters and a warm loaf tucked inside."],
	["Edith prints the supper bill on the blank side. Halfway through the pie, everyone turns the menu over and sings.",
	"Mrs. Reed stitches the sheets together. The children draw the birds they hear each morning on the facing pages."],
	["Elena hangs the pipes by the store door. Her son learns to tell which neighbor is coming in by the tune.",
	"Tomás sets the spout low enough for Ben. Now every rider stops to ask him for a demonstration."],
	["Edith lines the smallest drawer. Even the narrow little letter I lands without a sound.",
	"The king gets a blue cape. When the curtain falls he lends it to the smallest pupil for the walk home."]
]
var parcel := -1
var choices := [-1,-1,-1,-1,-1,-1,-1,-1,-1]
var dates := [0,0,0,0,0,0,0,0,0]

func route(i: int, pick: int) -> int:
	return (i%3)*3+(i/3+1+pick)%3

func pack(s, i: int, pick: int) -> bool:
	if not s.celebrated or i not in range(9) or not s.scales.balanced(i) or dates[i]: return false
	if pick==-1 and parcel==i:
		parcel = -1
	elif pick in [0,1] and parcel<0:
		parcel = i
	else:
		return false
	choices[i] = pick
	return true

func task() -> String:
	return OFFERS[parcel][choices[parcel]]

func rides(s, p: int, f: int) -> bool:
	return parcel>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and route(parcel,choices[parcel])==3*p+f

func deliver(s) -> String:
	var i := parcel
	var report: String = "Second use    •    "+task()+"    /    "+s.TOWNS[s.manifest[1]]
	var count := delivered(s.manifest[1])
	if count: report += "    •    "+news_count(count)
	dates[i] = s.day
	parcel = -1
	return report

func restore(s, data: Variant):
	if not s.celebrated or not data is Array or data.size()!=19: return
	for i in 9:
		if not s.scales.balanced(i) or not data[i] is int or data[i] not in [0,1]: continue
		var day = data[9+i]
		if not day is int: continue
		if day==0 and data[18] is int and data[18]==i:
			parcel = i
		elif day>0 and day<s.day and day not in dates:
			dates[i] = day
		else:
			continue
		choices[i] = data[i]

func delivered(town: int) -> int:
	var total := 0
	for i in 9:
		if dates[i] and route(i,choices[i])%3==town:
			total += 1
	return total

func news_count(count: int) -> String:
	return "1 new story" if count==1 else "%d new stories"%count

func outlook(town: int) -> String:
	var count := delivered(town)
	if not count: return "First gift"
	return ("1 gift" if count==1 else "%d gifts"%count)+" here    •    "+news_count(count)

func requests(s, town: int) -> Array:
	var labels := []
	if parcel>=0: return labels
	for i in 9:
		if i/3!=town and not dates[i] and s.scales.available(s,i):
			labels.append(i)
	return labels

func request_board(ui):
	var s = ui.s
	var i: int = ui.scale_index
	var town := route(i,choices[i])%3
	ui.heading(s.TOWNS[town]+"    /    Requests")
	ui.copy("Each delivery here will bring "+news_count(delivered(town))+". Choose a request to compare towns or balance its shipment.")
	for j in requests(s,town):
		var pick := int(route(j,0)%3!=town)
		var ready: bool = s.scales.balanced(j)
		var title: String = OFFERS[j][pick]+"    /    "+s.CARGO[j/3][j%3]
		if ready:
			ui.button(ui.sheet,title,ui.compare_request.bind(j,pick))
		else:
			ui.button(ui.sheet,"Weigh    /    "+title,ui.next_slip.bind(j),ui.RED)
	ui.button(ui.sheet,"Back to the letter    /    Esc",ui.spare_slip.bind(i),ui.INK)

func build(ui):
	var s = ui.s
	var i: int = ui.scale_index
	ui.heading("Second uses    /    %d of 9 delivered"%(9-dates.count(0)))
	ui.label(ui.sheet,s.TOWNS[i/3]+"    •    "+s.CARGO[i/3][i%3],18,ui.GREEN,true)
	ui.copy(STOCK[i])
	if dates[i]:
		var town := route(i,choices[i])%3
		ui.label(ui.sheet,s.TOWNS[town]+"    /    Day %d"%dates[i],20,ui.RED,true)
		ui.copy(LETTERS[i][choices[i]])
		var count := neighbors(i).size()
		if count:
			var news := HBoxContainer.new()
			ui.sheet.add_child(news)
			ui.button(news,"Local news    /    %d"%count,ui.read_local.bind(0)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var pending := unanswered(i)
			if not pending.is_empty():
				ui.button(news,"Unanswered    /    %d"%pending.size(),ui.read_local.bind(pending[0]),ui.RED)
		else:
			ui.copy("Send another parcel here to see the two gifts meet in the local paper.")
		if not requests(s,town).is_empty():
			ui.button(ui.sheet,"More requests    /    "+s.TOWNS[town],ui.open.bind("requests"))
		ui.button(ui.sheet,"View delivery tag",ui.view.bind(ui.game.crate_view.bind(i)),ui.RED)
	elif parcel<0:
		ui.copy("Choose a freight destination. You can unpack the parcel until the train leaves.")
		for pick in 2:
			var key := route(i,pick)
			var town := key%3
			ui.button(ui.sheet,s.TOWNS[town]+"    /    "+OFFERS[i][pick],ui.pack_spare.bind(pick))
			ui.label(ui.sheet,s.TOWNS[key/3]+" passengers    •    "+outlook(town),16,ui.INK)
	elif parcel==i:
		var key := route(i,choices[i])
		ui.label(ui.sheet,task(),20,ui.RED,true)
		ui.copy("Send %s passengers and %s freight. The parcel travels at no extra charge."%[s.TOWNS[key/3],s.TOWNS[key%3]])
		ui.label(ui.sheet,outlook(key%3),17,ui.GREEN,true)
		if s.district.pledge>=0:
			ui.copy("Finish your donation first. The parcel will wait.")
		else:
			ui.button(ui.sheet,"Preview delivery",ui.preview_route.bind(key),ui.RED)
		ui.button(ui.sheet,"Unpack the parcel",ui.pack_spare.bind(-1))
	else:
		ui.copy("There’s room for one parcel under the guard’s bench.")
	if parcel>=0 and parcel!=i:
		ui.button(ui.sheet,"Packed    /    "+task(),ui.spare_slip.bind(parcel),ui.RED)
	for step in range(1,9):
		var other := (i+step)%9
		if s.scales.balanced(other):
			ui.button(ui.sheet,"Next label    /    "+s.CARGO[other/3][other%3],ui.spare_slip.bind(other))
			break
	ui.button(ui.sheet,"Back to the scales    /    Esc",ui.open.bind("scales"),ui.INK)

# Each town can receive six labels. Key the fifteen possible pairs by
# their original crate numbers, independent of delivery order.
const NEWS := [
	{
		34:["A pony takes the hill","Edith stamps a pony on the nose of Marta’s sled. From the bottom of the bank you can see it gallop, provided you blink at just the right time."],
		35:["On the carrier’s time","A pony mark goes on each paper bag at the end of a week’s rounds. The oldest bag in Red Bluff now carries a herd of eleven."],
		36:["Four hooves for a nickel","A pony beside a dish on the supper bill means the kitchen can send it out to the hitching rail. The riders order pie. Their horses get the apple cores."],
		37:["The express comes early","Edith’s boy taps the store chimes in a gallop as he delivers the bills. Elena can hear the little horse on the paper all the way back in the pantry."],
		38:["A bed for the mare","Edith cuts a pony-shaped hollow in the blue velvet beside the capital letters. She puts the stamp to bed there every night, facing the window."],
		45:["Downhill edition","Marta lends her sled to the carriers on Sunday. They lash six full sacks aboard. At the foot of the bank the whole town gets its paper at once."],
		46:["A moving supper","Marta hauls the cook’s great pot down the bank on her sled. The menus promise stew at six. It comes sliding into the square at ten minutes to."],
		47:["A bell at the bend","The store lends Marta one copper pipe for the front of her sled. A single knock clears the sandy bend of chickens. Two bring them running back."],
		48:["A soft landing","Edith finds a trail of blue velvet scraps from her type drawer to the hill. The sled has acquired a cushion exactly the size of a small passenger."],
		56:["The supper round","The carriers tuck a singing menu into each paper bag. By the time the beans are ready, three streets have worked out the harmony."],
		57:["No need to knock","The first carrier slips a paper through the store door and sets one pipe ringing. Elena hears the second note a block away. It’s the whistle of the boy on his way back."],
		58:["Correction in blue","A speck of velvet catches under a letter in the press. The carriers empty their bags and help Edith put the missing dot on every i in Friday’s edition."],
		67:["A tune at the door","Someone writes the three notes of the store chime on the supper menu. Now anyone who arrives late gets the whole room singing again."],
		68:["A quiet kitchen","Edith sets the supper bill from the velvet drawer before dawn. She’s nearly done when the cook wakes everybody trying to find the pot lids."],
		78:["The last customer","Across the street Edith can hear the store pipes ring even when she’s putting away type. At the last chime she beds the last letter in velvet and goes home."]
	},
	{
		1:["An extra inch","The class moves the rain gauge into the bean beds. The row marked with a smiling face gets twice the rain of its neighbors. A small watering can is under investigation."],
		2:["A garden on the boards","The painted stakes play a forest on the puppet stage. The sock mare stops mid-scene to eat a leaf. Three children in the front row cry out the name of the bean."],
		6:["The bean song","Inés finds a new verse in the school songbook. Each line ends with a different bean. The singers walk along the stakes for the high notes."],
		7:["Ben’s first customer","Ben fills a cup at the low spout and carries it to the bean with the saddest face. Inés paints a smile over the frown before he comes back."],
		8:["A royal appointment","The pupil in the blue cape walks the rows at dusk. Every bean marked with a portrait is knighted with a long piece of grass."],
		12:["Thunder by request","Mrs. Reed empties the rain gauge into a pan behind the puppet stage. The mare refuses to cross until the audience builds her a bridge of boots."],
		16:["The rainy page","Each shower earns a mark in the gauge and a bar in the school songbook. Yesterday’s storm took two pages and all the breath the class could muster."],
		17:["A dry spell ends","Ben can fill the tin measure at the fountain in eight seconds. Mrs. Reed draws a second scale down the side and calls it the speed of a drink."],
		18:["The king keeps watch","The king’s blue cape comes back with a dark wet hem. His Majesty leaned a little too far over the gauge to see if the rain had reached an inch."],
		26:["A mare in the chorus","The class sings from its stitched book while the puppet mare beats time. The last verse goes rather fast. One of her socks is coming loose."],
		27:["The long ride","The sock mare makes a tour of the schoolyard after the show. Ben works the fountain while she drinks. She comes home a shade darker and twice as heavy."],
		28:["Second curtain","The blue king walks onto the little oak stage and gives his crown to the mare. It slips over one ear. Tomás says she always did favor that side."],
		67:["Music by the pump","Ben turns the spout on and off in time to a song from the schoolbook. Every child in line goes home with a full cup and wet shoes."],
		68:["A borrowed tail","For the last song in the book, the king turns his blue cape into a jay’s tail. Mrs. Reed draws the bird opposite the music, crown and all."],
		78:["A drink for the king","Ben offers the puppet king a drink from the low fountain. The king takes off his cape first. His Majesty has learned what velvet weighs when wet."]
	},
	{
		1:["Music across the water","A rider ties the red ribbon high on the last stake. From the patched bandstand Mr. Bell sees the signal and plays the riders over the ford."],
		2:["The crossing shelf","A map on the lowest shelf shows every stake across the ford. A small reader has added a dotted line for the way back and a good place to skip stones."],
		3:["A difficult crossing","The band sets up a ford across the checkerboard with a strip of red ribbon. By sundown only the conductor has found a dry way over."],
		4:["A wet measure","A tin cup hangs from the first stake at the ford. If the handle goes under, the riders wait at the pump and tell stories until it comes up again."],
		5:["A signal at noon","From the last bed beneath the new shade a patient can see the red ribbon at the ford. Every afternoon her father stops there and waves his hat."],
		12:["Under cover","The children carry books to the bandstand during a shower. With the tin roof quiet at last, even the little ones can hear the story over the rain."],
		13:["Rain delay","The band plays checkers under the mended roof until the storm passes. The audience stays to watch. The winning jump gets a flourish on the cornet."],
		14:["The percussion shelf","The drummer borrows three cups from the pump to show the children how the roof used to sound. He returns them in order of pitch."],
		15:["A softer march","The clinic sends word that the last bed is asleep under the new shade. Mr. Bell brings out a strip of leftover felt and wraps the drumsticks."],
		23:["An overdue king","Dr. Chen finds a cedar checker between two books on the low shelf. Three children claim it. Only one can show her the page it was keeping."],
		24:["A library for mice","A book no bigger than a matchbox disappears from the bottom shelf. It turns up beside the thimble at the pump, open to a picture of cheese."],
		25:["The long chapter","Dr. Chen moves a chair from the bookcase to the square of shade. By noon six children have pulled their stools over to hear how the chapter ends."],
		34:["A new crown","The band has lost one checker. A thimble from the pump takes its place and is promptly made king. The mice get it back in time for supper."],
		35:["The afternoon match","The band brings its cedar checkers to the clinic. The patient by the west window wins three games before the shade has crossed the board."],
		45:["A cool round","Each afternoon the children carry cups from the pump to the shaded beds. The smallest visitor brings a thimbleful for the wooden mouse on the sill."]
	}
]

func neighbors(i: int) -> Array:
	var others := []
	if not dates[i]: return others
	var town := route(i,choices[i])%3
	for j in 9:
		if j!=i and dates[j] and route(j,choices[j])%3==town:
			others.append(j)
	others.sort_custom(func(a,b): return dates[a]>dates[b])
	return others

func article(i: int, j: int) -> Array:
	return NEWS[route(i,choices[i])%3][10*mini(i,j)+maxi(i,j)]

# The tens digit identifies the reader in the coach. A second copy
# goes home with the freight. Both letters lead to the same reply.
var edition := -1
var replies := {}
# Keep the signed reply key, even when the writer has the higher crate
# number. Only stories from this railway count toward the home edition.
var lead := -1

func ready_to_print() -> bool:
	if 0 in dates: return false
	for i in 9:
		if not unanswered(i).is_empty(): return false
	return true

func choose_lead(key: int) -> bool:
	if not replies.has(key) or not ready_to_print(): return false
	lead = key
	return true

const POSTSCRIPTS := [
	["I’ve drawn the beans a little map of the way up their poles.","I’ll put the ford on my next map. What color shall I make the ribbon?"],
	["I’d like a copy of that scale. We’ve been measuring rain by the number of pots on the floor.","I read this to the roofer. He’s taking his fiddle along on the next job."],
	["Send me the mare’s name. Even an actress made of socks ought to get a billing.","I’ll save my shortest stories for the bottom shelf."],
	["There’s a matching knot here on the gate. Ben tips his hat every time we pass.","I held the paper to my mare’s nose. She left you a wet signature."],
	["We’ve voted to send a second thimble. The mice may have company.","The class wants to know how far a sled will go on level ground. Please try it twice."],
	["That cloth used to keep the roots cool. I like knowing it still has a summer job.","I’ll leave a pear in each sack when the carriers come by."],
	["I’d forgotten the middle eight until I turned the supper bill over.","Please leave a page for the meadowlark. I’m still trying to write down the last note."],
	["I tapped the offcuts in my shed. Your door and my workbench are in tune.","I’m enclosing a washer for the spout. Ben will know which way it goes."],
	["I’d like to order a quiet drawer for my spoons. The ward hears me coming.","Please tell His Majesty his cape used to keep my spectacles safe."]
]

func sent(i: int, j: int) -> int:
	if replies.has(10*i+j): return 10*i+j
	if replies.has(10*j+i): return 10*j+i
	return -1

# Return a clipping index in the same order as Next clipping.
func unanswered(i: int) -> Array:
	var others := neighbors(i)
	var indices := []
	for n in others.size():
		if sent(i,others[n])<0: indices.append(n)
	return indices

func valid_pair(key: Variant) -> bool:
	return key is int and key in range(89) and key%10 in neighbors(key/10)

func fold(key: int) -> bool:
	if key==-1 and edition>=0:
		edition = -1
		return true
	if edition>=0 or not valid_pair(key) or sent(key/10,key%10)>=0: return false
	edition = key
	return true

func restore_papers(today: int, data: Variant):
	if not data is Dictionary: return
	var history = data.get("replies")
	if history is Dictionary:
		for key in history:
			if not valid_pair(key) or sent(key/10,key%10)>=0: continue
			var day = history[key]
			if day is int and day>maxi(dates[key/10],dates[key%10]) and day<today and day not in replies.values():
				replies[key] = day
	var pending = data.get("edition")
	if valid_pair(pending): fold(pending)
	var saved = data.get("lead")
	if saved is int: choose_lead(saved)

func paper_route() -> int:
	return (edition/10/3)*3+(edition%10)/3

func carries_paper(s, p: int, f: int) -> bool:
	return edition>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and paper_route()==3*p+f

func headline() -> String:
	return article(edition/10,edition%10)[0]

func send_paper(s) -> String:
	var i := edition/10
	var report: String = headline()+"    •    "+s.letters.WRITERS[i]+"    /    "+POSTSCRIPTS[i][choices[i]]
	replies[edition] = s.day
	edition = -1
	return report

func copies(ui, i: int, j: int):
	var s = ui.s
	var key := sent(i,j)
	if key>=0:
		var writer := key/10
		ui.label(ui.sheet,"%s    /    Day %d"%[s.letters.WRITERS[writer],replies[key]],17,ui.GREEN,true)
		ui.copy(POSTSCRIPTS[writer][choices[writer]])
	elif edition<0:
		ui.copy("Send a copy to each donor. Who will read it in the coach and write back?")
		for reader in [i,j]:
			var other: int = j if reader==i else i
			ui.button(ui.sheet,"Ask %s    /    %s passengers    •    %s freight"%[s.letters.WRITERS[reader],s.TOWNS[reader/3],s.TOWNS[other/3]],ui.fold_paper.bind(10*reader+other))
	elif edition in [10*i+j,10*j+i]:
		ui.copy("%s will read on the way to %s. Send the second copy with freight to %s."%[s.letters.WRITERS[edition/10],s.TOWNS[edition/10/3],s.TOWNS[(edition%10)/3]])
		if s.district.pledge<0:
			ui.button(ui.sheet,"Preview copies",ui.preview_route.bind(paper_route()),ui.RED)
		else:
			ui.copy("Finish your donation first. The copies will wait.")
		ui.button(ui.sheet,"Take back copies",ui.fold_paper.bind(-1))
	else:
		ui.button(ui.sheet,"Folded    /    "+headline(),ui.open_paper)

func paper(ui):
	ui.sheet.add_theme_constant_override("separation",6)
	var i: int = ui.scale_index
	var others := neighbors(i)
	var j: int = others[ui.local_index]
	var story := article(i,j)
	var town: String = ui.s.TOWNS[route(i,choices[i])%3]
	ui.heading(town+"    /    Local news")
	ui.label(ui.sheet,"Day %d    •    Clipping %d of %d"%[maxi(dates[i],dates[j]),ui.local_index+1,others.size()],17,ui.GREEN,true)
	ui.label(ui.sheet,story[0],23,ui.RED,true)
	ui.copy(story[1])
	ui.copy(OFFERS[i][choices[i]]+"    +    "+OFFERS[j][choices[j]])
	copies(ui,i,j)
	if ui.guide.reading:
		var back := "Back to the crates" if ui.guide.at_crates() else "Back to the doors"
		ui.button(ui.sheet,back+"    /    Esc",ui.close,ui.INK)
		return
	if others.size()>1:
		ui.button(ui.sheet,"Next clipping",ui.read_local.bind((ui.local_index+1)%others.size()))
	ui.button(ui.sheet,"Other letter    /    "+ui.s.CARGO[j/3][j%3],ui.spare_slip.bind(j),ui.RED)
	if ui.papers:
		ui.button(ui.sheet,"Back to the papers    /    Esc",ui.open.bind("papers"),ui.INK)
	else:
		ui.button(ui.sheet,"Back to the letter    /    Esc",ui.spare_slip.bind(i),ui.INK)
