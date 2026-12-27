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

static func line(ticket: Array) -> String:
	return (HOME if ticket[3]<0 else OUT)[ticket[1]][ticket[0]]

# The objects sit on the sill, in front of the carved coat and below
# the waving arm. Reuse the carriage's existing material batches.
static func keepsake(m,x: float,evening: int):
	var p := Vector3(x-.047,1.344,.627)
	match ([0,3,1,3,2,4,5,0,3,1,3,2][evening-12] if evening>=12 else evening%6):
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

static func loop(m,p: Vector3,radius: float,paint: String):
	for i in 10:
		var angle := PI*(i+.5)/10.
		m.part(p+Vector3(cos(angle),sin(angle),0)*radius,Vector3(.005,radius*.34,.006),paint,Vector3(0,0,angle))
