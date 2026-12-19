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
	return waiting>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and route(s,waiting)==3*p+f

func deliver(s) -> String:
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
			ui.copy("All nine have written back. The porter strings the replies above the baggage cart. He leaves the last inch of twine for his own ticket.")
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
	ui.label(ui.sheet,"%d of 9 replies"%(9-dates.count(0)),16,ui.GREEN,true)
	if ui.guide.reading:
		ui.button(ui.sheet,"Back to the line    /    Esc",ui.close,ui.INK)
	else:
		if dates[i]: ui.button(ui.sheet,"View the porter’s line",ui.view.bind(ui.game.porter_view.bind(i)))
		ui.button(ui.sheet,"Back to the reunion    /    Esc",ui.open.bind("seat"),ui.INK)

func address_slip(ui, slip: int):
	if ui.page!="keepsake" or ui.game.moving: return
	if slip<0: waiting = -1
	elif not request(ui.s,slip): return
	ui.game.store_progress()
	ui.open("keepsake")
