extends RefCounted

# One conversation per evening. The final leg answers the earlier one.
const OUT := [
	["I’ve brought a book for the school. Mind the gravy.", "We set out thirty plates. I counted forty boots.", "The little ones asked me to read after supper."],
	["We cast the bell in an old sand pit.", "How far do you reckon that bell will carry?", "They want a tune. I’ve only got one note."],
	["I promised to mend the hinge on the moon.", "They’ve borrowed my Sunday coat for the villain.", "My understudy knows every line. I rather wish I did."],
	["I’ll bid on the bruised ones. They make good jam.", "The smallest peaches are the sweetest this year.", "We’re auctioning the first box for the school."],
	["My girl drove the first rivet on the new span.", "I used to take the peaches across in a skiff.", "I’ve painted the bridge on the back of a programme."],
	["I made the lantern frames from odds and ends.", "Each lantern has a peach stone to weight it down.", "Look out for the blue light by the river."],
	["The printer left out my verse.", "I’ve pencilled in the high notes.", "The children voted for a chorus."],
	["I wrapped the clapper in my shawl.", "Our bell’s an old ploughshare.", "Where shall I stand to hear all three?"],
	["Someone borrowed my smallest file.", "I found gold paint on a peach.", "We’re one star short of the Dipper."],
	["I’m saving room for the third pie.", "That’s my mother’s dish under the cloth.", "They’ve picked me to break the tie."],
	["I measured it twice with this string.", "We bent the willow while it was green.", "The arch needs one more light."],
	["I’m going to count the windows.", "We saved the last wick for the depot.", "I’ve brought the children’s lanterns."],
	["Please spell my name with two Ls.", "Do we put the orchard under O or P for peaches?", "I drew a little map for the back."],
	["Can you smell them through the paper?", "I picked these before the sun got hot.", "Save the softest one for the foreman."],
	["I brought three files and my best ear.", "They need a note that carries past the trees.", "My cue is the little brass bell."],
	["Six tables. I hope I counted the legs right.", "We set a place for every picker.", "I lent them the stage for a table."],
	["I made a hook for the moon.", "The front row sits on peach boxes.", "We’ll hang the moon from that low branch."],
	["Wait till you see the rivets shine.", "The old plank washed away in May.", "I’ll take the first basket across."],
	["I put a candle in every jar.", "We’ll sing as soon as the river turns gold.", "Three verses, one for each town."],
	["The press still smells of oil.", "I brought paper to wrap the playbills.", "I hope they kept my name above the fold."],
	["I saved three chairs by the aisle.", "The children said to wear my good hat.", "The sellers have never seen the show."],
	["I kept the whistle from our first boiler.", "The school has a pipe that ought to fit.", "I can teach them the signal for recess."],
	["I drilled the holes in that crate.", "Keep the stones. The best ones sink.", "There’s room for a tree by the ticket window."],
	["I bent the hoop from an old barrel.", "I had to stand on the ladder to sign it.", "No moon tonight unless we bring our own."]
]
const HOME := [
	["One of them wrote my name in the book. In ink!", "Forty boots. Twenty children. Plenty of supper.", "I lost my place and they finished it for me."],
	["We put a penny in the mould. Listen for it.", "I heard it three rows past the last pear tree.", "The engine answered. That makes two notes."],
	["The moon came up without a squeak.", "I’ve got my coat back. There’s a rose in the pocket.", "We took our bows together."],
	["Every jar is spoken for. Even the one I hid.", "Nobody wanted the little ones. More for us.", "Three boxes! That’ll feed them through the winter."],
	["There’s her mark, right above the water.", "I’ll keep the skiff. A man can still go fishing.", "I’ll have to paint it again. I missed the reflection."],
	["See those tiny stars? A nail and a hammer did that.", "The wind came up. Every light held steady.", "That blue one’s mine. Leave it till morning."],
	["Look here. My verse got a whole page.", "That high note’s for the whistle.", "They sang it all the way to the platform."],
	["There’s a hole in my shawl the shape of a bell.", "You can hear the farm in it.", "Right here. They meet halfway across the bridge."],
	["The teeth are full of brass dust.", "The little thief had stars in his pockets.", "There’s the seventh. Pull once for a twinkle."],
	["I’ve saved you a slice of the third.", "I knew that crimp along the edge.", "I gave the blue ribbon to the oven."],
	["The string shrank. Good thing I wrote it down.", "Every branch has taken the bend.", "My dressing room can spare one."],
	["I lost count at the bend.", "See that flicker by the clock?", "They’ve put my name under every one."],
	["Two Ls, just as I asked.", "They printed both. Now we have two orchards.", "Someone drew our train on the map."],
	["The juice ran right down my sleeve.", "The night hands saved me a place.", "He took the pit home to plant."],
	["Only took two strokes of the file.", "I heard it from the far fence.", "The audience rang it for an encore."],
	["Twenty-four legs and a spare.", "Nobody went home hungry.", "They swept the crumbs into my hat."],
	["The hook held through the wind.", "Our youngest fell asleep in a box.", "We forgot to take the moon down."],
	["The rivets held. I knew they would.", "You can wheel a cart right over it.", "I carried a basket back as well."],
	["Every candle stayed alight.", "Even the ferryman sang along.", "We wrote a fourth verse on the train."],
	["I’ll bring quieter gears next time.", "The children folded paper boats.", "My name went clear across the page."],
	["They stood on the chairs to cheer.", "I lost my hat when I stood to clap.", "They knew the whole last song."],
	["It still sings a little flat.", "Even the orchard boys came running.", "Two short blasts and out they poured."],
	["Now the water drains right through.", "Give them three summers. You’ll see.", "Someday we’ll sell tickets in the shade."],
	["The hoop held through all three shows.", "My name was upside down all evening.", "You can see the ink through the canvas."]
]

const REUNION := -2
const REPLIES := [
	["The school boiler cracked. My girl brazed it shut before the bell.", "We can tell the time out in the rows by the sound of recess.", "I gave the children a verse to sing between the blasts."],
	["That broken crate is a bench now. I saved the old nails.", "First fruit this morning. I cut it three ways.", "The shade reaches the ticket window at half past two."],
	["I put a little hinge in the hoop. Now it fits in the baggage rack.", "I signed it again on the other side, the right way up.", "We played to a full house. They kept the moon up for the dance."]
]

static func line(ticket: Array) -> String:
	if ticket[3]==REUNION: return REPLIES[ticket[2]][ticket[0]]
	return (HOME if ticket[3]<0 else OUT)[ticket[1]][ticket[0]]

# The objects sit on the sill, in front of the carved coat and below
# the waving arm. Reuse the carriage's existing material batches.
const MODELS := [0,3,1,3,2,4,5,0,3,6,7,8]
const NAMES := ["Schoolbooks","Foundry bell","Stage moon","Peach crate","Iron bridge","Window lantern","Steam whistle","Peach stones","Canvas moon"]

static func model(evening: int) -> int:
	return MODELS[evening-12] if evening>=12 else evening%6

static func keepsake(m,x: float,evening: int,home := false):
	var p := Vector3(x-.047,1.344,.627)
	match model(evening):
		0:
			for i in 2:
				var book := p+Vector3(.013*i,.029*i,0)
				for side in [0,1]:
					m.part(book+Vector3.UP*.022*side,Vector3(.117,.005,.052),["244b43","862f22"][i])
				m.part(book+Vector3.UP*.011,Vector3(.111,.018,.049),"f3d598")
				m.part(book+Vector3(.024,.006,.028),Vector3(.012,.027,.004),"bd4c28")
		1:
			# Turn the bell in stepped rings, with a bead at the shoulder.
			var rims := [.110,.112,.094,.082,.073,.069,.067,.065,.060,.046]
			for i in rims.size():
				var d: float = rims[i]
				m.part(p+Vector3.UP*(.004+i*.008),Vector3(d,.008,d),"be7330" if i in [1,7] else m.BRASS,Vector3.ZERO,1)
			loop(m,p+Vector3.UP*.079,.014,m.BRASS)
		2:
			# A crescent with a real cutout, like the hinged stage prop.
			for i in 18:
				var angle := lerpf(.39*PI,1.61*PI,(i+.5)/18.)
				var thick := .004+.027*sin(PI*(i+.5)/18.)
				var point := Vector3(cos(angle),sin(angle),0)*(.054-thick*.5)
				m.part(p+Vector3(.014,.057,0)+point,Vector3(thick,.013,.015),"f6c04b",Vector3(0,0,angle))
			m.part(p+Vector3(.026,.06,0),Vector3(.022,.022,.012),"fbe7af",Vector3(0,0,.785))
			m.part(p+Vector3.UP*.006,Vector3(.085,.011,.025),m.BRASS)
		3:
			for i in 5:
				var fruit := p+Vector3((i%3-1)*.04+.02*(i/3),.027+.032*(i/3),0)
				m.part(fruit,Vector3.ONE*.043,["ea8632","edb048","cf5024"][i%3],Vector3.ZERO,2)
			for i in 2: m.part(p+Vector3(0,.008+.016*i,.018),Vector3(.138,.014,.023),"ac6c39")
		4:
			m.part(p+Vector3.UP*.034,Vector3(.151,.011,.03),"44424a")
			m.part(p+Vector3.UP*.079,Vector3(.092,.007,.015),"c77b3f")
			for i in 6:
				m.part(p+Vector3((i-2.5)*.022,.056,0),Vector3(.05,.008,.012),"b76635",Vector3(0,0,1.11 if i%2==0 else -1.11))
			for side in [-1,1]:
				m.part(p+Vector3(.058*side,.014,0),Vector3(.021,.028,.025),"ba6339")
				m.part(p+Vector3(.044*side,.078,.009),Vector3.ONE*.012,m.BRASS,Vector3.ZERO,2)
		5:
			m.part(p+Vector3.UP*.051,Vector3(.052,.067,.045),"ffcf6d")
			for side in [-1,1]:
				m.part(p+Vector3(.024*side,.05,.022),Vector3(.006,.078,.006),"44342b")
				m.part(p+Vector3.UP*(.05+side*.039),Vector3(.075,.017,.064),"37536a")
				m.part(p+Vector3(0,.05,.027),Vector3(.072,.004,.004),m.BRASS,Vector3(0,0,.88*side))
			loop(m,p+Vector3.UP*.097,.026,"395479")
			m.part(p+Vector3.UP*.099,Vector3(.03,.014,.025),m.BRASS)

		6: whistle(m,p,home)
		7: nursery(m,p,home)
		8: moon(m,p,home)

static func whistle(m,p: Vector3,home: bool):
	# Steam escapes across the gap between the bowl and the brass bell.
	m.part(p+Vector3.UP*.008,Vector3(.102,.016,.055),"62311e")
	for ring in [[.022,.064,.012],[.035,.029,.019],[.049,.052,.011],[.06,.012,.012],[.095,.048,.058],[.125,.052,.006],[.133,.012,.01]]:
		m.part(p+Vector3.UP*ring[0],Vector3(ring[1],ring[2],ring[1]),m.BRASS if ring[0]!=.035 else m.IRON,Vector3.ZERO,1)
	m.part(p+Vector3(.031,.039,.005),Vector3(.077,.006,.009),m.IRON,Vector3(0,0,-.25))
	m.part(p+Vector3(.066,.027,.005),Vector3(.026,.01,.012),"b73221",Vector3(0,0,-.25))
	if home:
		m.part(p+Vector3(.005,.007,.029),Vector3(.063,.009,.004),m.BRASS)

static func nursery(m,p: Vector3,home: bool):
	for i in 3:
		var pit := p+Vector3((i-1)*.044,.041,0)
		m.part(pit,Vector3(.036,.049,.026),"c1783d",Vector3(0,0,(1-i)*.32),2)
		m.part(pit+Vector3.BACK*.013,Vector3(.003,.034,.003),"6f341a",Vector3(0,0,(1-i)*.32))
	m.part(p+Vector3.UP*.019,Vector3(.143,.035,.046),"48291c")
	for i in 2:
		m.part(p+Vector3(0,.009+.019*i,.027),Vector3(.149,.016,.008),["ad632e","cd8646"][i])
	for side in [-1,1]:
		m.part(p+Vector3(.06*side,.02,.033),Vector3(.014,.04,.006),"e2af64")
		for y in [.01,.03]: m.part(p+Vector3(.06*side,y,.037),Vector3(.005,.005,.003),m.IRON)
	if home:
		m.part(p+Vector3(.049,.077,-.008),Vector3(.006,.086,.005),"5b742b",Vector3(0,0,-.12))
		for side in [-1,1]:
			m.part(p+Vector3(.052+side*.017,.101+side*.009,-.005),Vector3(.047,.019,.009),"86ac41" if side>0 else "4e8e36",Vector3(0,0,side*.55),2)

static func moon(m,p: Vector3,home: bool):
	# A painted theatre flat on a foot with a gilt hoop and a hanging star.
	m.part(p+Vector3.UP*.006,Vector3(.112,.012,.043),"853523")
	var axis := Vector3(PI*.5,0,0)
	var disc := p+Vector3.UP*.073
	for layer in [[.13,0.,m.BRASS],[.12,.005,"25335b"],[.088,.01,"ffd579"],[.08,.015,"25335b"]]:
		var offset := .015 if layer[0]==.08 else 0.
		m.part(disc+Vector3(offset,offset*.65,layer[1]),Vector3(layer[0],.006,layer[0]),layer[2],axis,1)
	for i in 5:
		var a := i*TAU/5.
		m.part(disc+Vector3(.02+.008*sin(a),.009+.008*cos(a),.021),Vector3(.009,.02,.004),"ffe6a4",Vector3(0,0,-a))
	if home:
		for i in 3:
			m.part(p+Vector3(.022*(i-1),.007,.024),Vector3(.009,.009,.004),m.BRASS,Vector3(0,0,.785))

static func loop(m,p: Vector3,radius: float,paint: String):
	for i in 10:
		var angle := PI*(i+.5)/10.
		m.part(p+Vector3(cos(angle),sin(angle),0)*radius,Vector3(.005,radius*.34,.006),paint,Vector3(0,0,angle))
