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
		ui.button(ui.sheet,"View delivery tag",ui.view.bind(ui.game.crate_view.bind(i)),ui.RED)
	elif parcel<0:
		ui.copy("Choose a town for the spare material. You can unpack it until the train leaves.")
		for pick in 2:
			var town := route(i,pick)%3
			ui.button(ui.sheet,s.TOWNS[town]+"    /    "+OFFERS[i][pick],ui.pack_spare.bind(pick))
	elif parcel==i:
		var key := route(i,choices[i])
		ui.label(ui.sheet,task(),20,ui.RED,true)
		ui.copy("Send %s passengers and %s freight. The parcel travels at no extra charge."%[s.TOWNS[key/3],s.TOWNS[key%3]])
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
