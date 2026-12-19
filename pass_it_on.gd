extends RefCounted

# Each traveler sends one copy of the keepsake to another town.
# The first address is one town clockwise, the second two.
const ADDRESSES := [
	[["Schoolhouse","Mrs. Reed pins the pass above the blackboard. The children take turns walking a piece of chalk over the summit."],
	 ["Clinic","Dr. Chen sews the map into the flap of her bag. On her first call over the pass she gets there before the kettle boils."]],
	[["Schoolhouse","The tile goes beside the schoolhouse door. Every morning somebody wipes the dust off the little patch of blue."],
	 ["Bandstand","A mason sets the tile into the bandstand. The cornet player stands on it for luck before every solo."]],
	[["Orchard","Inés prints the first E on every crate of early apples. The last crate goes to the apprentice who set the type."],
	 ["Bandstand","Mr. Bell cuts the little E from the paper and slips it under the shortest leg of his music stand. At last the page holds still."]],
	[["Clinic","A child waiting for a splint gives Ben’s pony a name. By suppertime the whole ward knows how to call her."],
	 ["Gazette","Edith prints the pony on the back page. Ben orders two copies and holds one flat against the stable door."]],
	[["Bandstand","Mr. Bell turns the class train into a march. Half the children play the engine. The other half get to be the whistle."],
	 ["Survey office","Marta lays the schoolbook beside her plans. The children have drawn a siding just where she needs one."]],
	[["Clinic","The night nurse keeps the last apple slice in her pocket until the morning train. She shares it with the porter."],
	 ["Gazette","Edith wraps the parcel in a proof of tomorrow’s paper. All morning the printing room smells of apples."]],
	[["Gazette","The apprentice sets the solo in type, one tiny note at a time. A boy outside the printshop whistles the proof."],
	 ["Schoolhouse","Mrs. Reed puts the score on the sill. By the last bar even the children in the yard are singing along."]],
	[["Survey office","Marta copies the springs onto her survey. A week later a stage driver brings her a cup of cold water from the farthest one."],
	 ["Orchard","Inés follows the map past the last row of trees. Under a flat stone she finds the old head of the irrigation ditch."]],
	[["Gazette","The apprentice keeps her spare letters in the empty tin. Every E in the evening edition smells faintly of peppermint."],
	 ["Schoolhouse","Mrs. Reed fills the tin with chalk ends. Whenever she opens it the children take a deep breath in unison."]]
]

# Positive and negative days distinguish the two addresses. Zero is unsent.
var dates := [0,0,0,0,0,0,0,0,0]
var waiting := -1

# The porter rides to the chosen address. The freight goes back
# to the sender, even if the reunion changed the first train.
const VISITS := [
	["The children hand me the chalk. I draw the turn where I always lose my footing. They name it Porter’s Bend.",
	 "Dr. Chen lets me carry the bag on a call. At the crest I find my own stitch holding the map in place."],
	["A girl lends me her damp cloth. We polish the tile until we can count the clouds in it.",
	 "Mr. Bell waves me onto the blue tile. For eight bars I keep time with the heels of my boots."],
	["Inés hands me a stamp and a crate. My first E goes on backwards. She keeps that one for her kitchen.",
	 "The cornet player asks me to fetch the little E. I spend the last dance holding up the stand."],
	["I call the pony’s name from the gate. Three children answer before she does.",
	 "Ben walks me out to the stable. A print of his pony hangs beside a smaller one drawn by his boy."],
	["They give me the whistle part. At the first long note two men on the platform reach for their bags.",
	 "Marta puts a pencil in my hand. We add a bench at the end of the siding, in the shade."],
	["I bring the nurse a whole apple. She cuts it into twelve slices and walks me down the ward.",
	 "Edith presses an apple leaf into the paper. I carry the first green print home between my tickets."],
	["I find the boy outside the Gazette. He whistles the high part and I take the low one all the way to the station.",
	 "Mrs. Reed leaves the window open for me. From the yard I can hear the youngest voices come in a beat early."],
	["The driver takes me to the spring. He fills his cup twice and pours the first one over the horses’ noses.",
	 "Inés lifts the stone with a shovel. I follow the first trickle down the row, keeping one boot on either bank."],
	["The apprentice sets my name with letters from the tin. I fold the slip into my hatband.",
	 "I shake the tin to call the class in. One small hand opens under mine, expecting a sweet."]
]
var visits := [0,0,0,0,0,0,0,0,0]
var ticket := -1

# The register may have turned over since the reservation. Reconstruct the
# next errand from the ticket and replies, skipping travelers still away.
func next_errand(s) -> int:
	if ticket>=0: return ticket
	if waiting>=0: return waiting/2
	if 0 not in dates: return visits.find(0)
	for i in 9:
		if s.seats.reunited[i] and not dates[i]: return i
	return -1

func destination(i: int) -> int:
	return (i/3+1+int(dates[i]<0))%3

func visit_key(i: int) -> int:
	return 3*destination(i)+i/3

func reserve(i: int) -> bool:
	if i not in range(9) or 0 in dates or visits[i] or ticket>=0: return false
	ticket = i
	return true

func restore_visits(s, data: Variant):
	if 0 in dates or not data is Array or data.size()!=10: return
	var last := 0
	for d in dates: last = maxi(last,absi(d))
	for i in 9:
		var day = data[i]
		if day is int and day>last and day<s.day and day not in visits: visits[i] = day
	if data[9] is int: reserve(data[9])

func route(s, slip: int) -> int:
	var i := slip/2
	var shift := 0
	if s.charter.dates[i]<0 and s.seats.days[i]:
		shift = 2 if s.seats.days[i]==-s.charter.dates[i] else 1
	return ((i/3+shift)%3)*3+(i/3+1+slip%2)%3

func request(s, slip: int) -> bool:
	if slip not in range(18) or waiting>=0 or not s.seats.reunited[slip/2] or dates[slip/2]:
		return false
	waiting = slip
	return true

func rides(s, p: int, f: int) -> bool:
	if s.district.pledge>=0 or p not in range(3) or f not in range(3): return false
	if ticket>=0: return visit_key(ticket)==3*p+f
	return waiting>=0 and route(s,waiting)==3*p+f

func deliver(s) -> String:
	if ticket>=0:
		var guest := ticket
		ticket = -1
		visits[guest] = s.day
		var side := int(dates[guest]<0)
		return "Porter’s visit    •    "+ADDRESSES[guest][side][0]+"    •    "+VISITS[guest][side]
	var i := waiting/2
	var address := waiting%2
	dates[i] = s.day if address==0 else -s.day
	waiting = -1
	return "Pass it on    •    "+s.seats.REUNIONS[i][0]+" to "+ADDRESSES[i][address][0]+"    •    "+ADDRESSES[i][address][1]

func restore(s, data: Variant):
	if not data is Array or data.size()!=10: return
	for i in 9:
		var day = data[i]
		if not day is int or not s.seats.reunited[i]: continue
		if day<=-s.day or day>=s.day or absi(day)<=s.seats.reunited[i]: continue
		if day not in dates and -day not in dates: dates[i] = day
	if data[9] is int: request(s,data[9])

func build(ui, i: int):
	var s = ui.s
	var title: String = s.seats.REUNIONS[i][0]
	ui.heading(title+"    /    Pass it on")
	ui.label(ui.sheet,"From "+s.letters.WRITERS[i]+"    •    "+s.TOWNS[i/3],18,ui.RED,true)
	ui.copy(s.charter.margin(s,i))
	if dates[i]:
		var side := int(dates[i]<0)
		var town: String = s.TOWNS[route(s,2*i+side)%3]
		ui.label(ui.sheet,"%s, %s    /    Day %d"%[ADDRESSES[i][side][0],town,absi(dates[i])],18,ui.GREEN,true)
		ui.copy(ADDRESSES[i][side][1])
		if 0 not in dates:
			build_visit(ui,i,side)
	elif waiting>=0:
		var key := route(s,waiting)
		ui.copy("The porter has room for one keepsake. He’s carrying "+s.seats.REUNIONS[waiting/2][0]+" to the "+ADDRESSES[waiting/2][waiting%2][0].to_lower()+" in "+s.TOWNS[key%3]+".")
		if s.district.pledge>=0:
			ui.copy("The porter will wait for a regular trip after your donation.")
		else:
			ui.button(ui.sheet,"Preview train    /    %s passengers    •    %s freight"%[s.TOWNS[key/3],s.TOWNS[key%3]],ui.preview_route.bind(key),ui.RED)
		ui.button(ui.sheet,"Take back the keepsake",address_slip.bind(ui,-1))
	else:
		var p := route(s,i*2)/3
		ui.copy("Send a keepsake with the porter on a %s passenger train. Choose a freight address. You can change it until departure."%s.TOWNS[p])
		for side in 2:
			var slip := i*2+side
			ui.button(ui.sheet,ADDRESSES[i][side][0]+"    /    "+s.TOWNS[route(s,slip)%3]+" freight",address_slip.bind(ui,slip))
	if 0 in dates: ui.label(ui.sheet,"%d of 9 replies"%(9-dates.count(0)),16,ui.GREEN,true)
	if ui.guide.reading:
		ui.button(ui.sheet,"Back to the line    /    Esc",ui.close,ui.INK)
	else:
		if dates[i]: ui.button(ui.sheet,"View the porter’s line",ui.view.bind(ui.game.porter_view.bind(i)))
		ui.button(ui.sheet,"Back to the reunion    /    Esc",ui.open.bind("seat"),ui.INK)

func build_visit(ui, i: int, side: int):
	var s = ui.s
	ui.sheet.add_theme_constant_override("separation",7)
	ui.label(ui.sheet,"The porter’s visits    /    %d of 9"%(9-visits.count(0)),18,ui.GREEN,true)
	if visits[i]:
		ui.copy("Day %d    •    “%s”"%[visits[i],VISITS[i][side]])
		if 0 not in visits:
			ui.copy("On the ninth ticket, the porter writes, “Next Sunday I’ll stay here. They’re coming to see me.”")
			ui.button(ui.sheet,"The porter’s Sunday",turn_page.bind(ui,0),ui.RED)
	elif ticket<0:
		ui.copy("All nine have written back. The porter has a day off. Send him to visit the "+ADDRESSES[i][side][0].to_lower()+" and carry freight home to "+s.TOWNS[i/3]+".")
		ui.button(ui.sheet,"Reserve a seat    /    "+s.TOWNS[destination(i)]+" passengers",change_ticket.bind(ui,i),ui.RED)
	else:
		var key := visit_key(ticket)
		ui.copy("The porter has a ticket to the "+ADDRESSES[ticket][int(dates[ticket]<0)][0].to_lower()+" in "+s.TOWNS[key/3]+".")
		if s.district.pledge>=0: ui.copy("His ticket will keep until after your donation.")
		else: ui.button(ui.sheet,"Preview train    /    %s passengers    •    %s freight"%[s.TOWNS[key/3],s.TOWNS[key%3]],ui.preview_route.bind(key),ui.RED)
		ui.button(ui.sheet,"Return his ticket",change_ticket.bind(ui,-1))

func change_ticket(ui, i: int):
	if ui.page!="keepsake" or ui.game.moving: return
	if i<0: ticket = -1
	elif not reserve(i): return
	ui.game.store_progress()
	ui.open("keepsake")

func address_slip(ui, slip: int):
	if ui.page!="keepsake" or ui.game.moving: return
	if slip<0: waiting = -1
	elif not request(ui.s,slip): return
	ui.game.store_progress()
	ui.open("keepsake")

# Sunday follows the punch dates, even when the replies arrived in another
# order. The person who made the last introduction gets the last word.
const SUNDAY := [
	["The children chalk Porter’s Bend across the platform. Every new arrival leans into the turn.",
	 "Dr. Chen opens her bag. Inside the flap, beside the pass, someone has stitched a tiny depot."],
	["A girl has polished the porter’s buttons. In the biggest one he can see the whole crowd upside down.",
	 "The cornet player lays down a square of blue cloth. The porter knows just where to put his feet."],
	["Inés brings a crate with a backward E. Under the lid are nine little pies and one enormous one.",
	 "A player hands the porter a wooden wedge. “We can hold up our own music today.”"],
	["The children come through the gate calling the pony’s name. This time she answers from behind the water tank.",
	 "Edith brings a fresh print of the pony. Somebody has drawn a baggage cart behind her."],
	["Two bandsmen carry empty bags. They’re waiting for the porter to whistle so they can drop them and run.",
	 "Marta brings a bench in the back of a wagon. She sets it just where the roof throws its shade."],
	["The night nurse cuts an apple into twelve. This time she takes the first slice and sits down beside him.",
	 "Edith has printed a green leaf on every napkin. The porter takes one out of his pocket to match."],
	["A boy whistles the high part from behind the ticket window. The porter answers without looking up.",
	 "The youngest singers start a beat early. Mrs. Reed closes her book and comes in a beat early too."],
	["The stage driver brings spring water in a stone jug. The horses get the first dipper.",
	 "Inés has grown a melon beside the old ditch. She brings it in a sling between two shovel handles."],
	["The apprentice hands out paper hatbands. Now everybody has a name in peppermint type.",
	 "Mrs. Reed shakes the tin. Nine small hands open. This time there’s a sweet in every one."]
]

const TOAST := [
	["Marta traces the skyline in the air. “To the man who knows every dip in the road.”",
	 "Marta folds the menu into a mountain. “To the man who carried us over.”"],
	["Elena’s boy makes room for the dog on the step. “To the porter. He always lets us sit together.”",
	 "Elena uncovers the warm tortillas. “To the man who brought us a little sky for our kitchen.”"],
	["Edith holds up a ticket stamped E. “For our Excellent porter.”",
	 "Edith crosses out the last eastbound train on her timetable. “To a long evening together.”"],
	["Ben holds out a palmful of oats. “To my friend.” The pony gets the oats.",
	 "Ben whispers his toast into the porter’s ear. The porter whispers it all the way back."],
	["Mrs. Reed draws eight wheels beneath the baggage cart. “To the strongest engine on the line.”",
	 "Mrs. Reed taps a glass with her pencil. The children answer with nine taps for the porter."],
	["Inés holds an apple star to the light. “Five rooms, and he knows who stays in every one.”",
	 "Inés loops a ribbon of peel through his buttonhole. “To the man who always has time for us.”"],
	["Mr. Bell turns everyone toward the windows. The little cornet player gives the porter a solo.",
	 "Mr. Bell hums your wrong note. The porter finds the harmony. They finish the toast together."],
	["Ramón lifts his cup toward the cottonwoods. “To the man who knows where to stop for water.”",
	 "Ramón points out the mule tracks by the gate. “Even she came to see you.”"],
	["The nurse puts three mints in the porter’s hand. “For getting through your first day off with us.”",
	 "Dr. Chen passes the tin. Every guest says the porter’s name before taking a mint."]
]

func sunday_order() -> Array:
	if 0 in visits: return []
	var order := range(9)
	order.sort_custom(func(a,b): return visits[a]<visits[b])
	return order

func turn_page(ui, page: int):
	ui.sunday_page = page
	ui.open("sunday")

func sunday(ui):
	var order := sunday_order()
	var page: int = ui.sunday_page
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("The porter’s Sunday    /    %d of 3"%(page+1))
	ui.copy(["The porter reaches for a suitcase. A dozen hands take it from him. “You’re our guest today.”",
		"The baggage cart rolls out under the awning, dressed in a tablecloth borrowed from the hotel.",
		"The last train empties. The porter has forgotten to look at his watch."][page])
	for offset in 3:
		var i: int = order[page*3+offset]
		var side := int(dates[i]<0)
		ui.label(ui.sheet,ADDRESSES[i][side][0]+"    •    "+ui.s.TOWNS[destination(i)],17,ui.GREEN,true)
		ui.copy(SUNDAY[i][side])
	if page==2:
		var last: int = order.back()
		ui.label(ui.sheet,"A toast from "+ui.s.letters.WRITERS[last],17,ui.RED,true)
		ui.copy(TOAST[last][ui.s.seats.choices[last]])
	else:
		ui.button(ui.sheet,["Set the table","Meet the last train"][page],turn_page.bind(ui,page+1),ui.RED)
	if page: ui.button(ui.sheet,"Previous page",turn_page.bind(ui,page-1))
	ui.button(ui.sheet,"Back to the reply    /    Esc",ui.open.bind("keepsake"),ui.INK)
