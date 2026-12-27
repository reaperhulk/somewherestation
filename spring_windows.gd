extends "res://booking_windows.gd"

# Reuse the carved platform faces and the booking window's shallow sash.
# The three central panes clear the letter booking at the other end.
const NOTES := [
	["We left the forge cold for the first time since March.", "My first set of tongs is under this seat.", "From down here you can see every rivet we drove.", "We packed a lunch for the engine crew too.", "Listen. We fitted that bell last Tuesday.", "For once the tally book is staying shut."],
	["We slipped a pear into every picnic basket.", "That last cake of ice ought to last till supper.", "We brought a sapling for the station garden.", "The whole car smells of peaches.", "There are six kinds of bean in my pocket.", "We ground the corn for the dance supper."],
	["We know the bends by the sound of the wheels.", "The little paper moon has a seat of its own.", "The high note comes just past the bridge.", "Our teacher says the whistle sings flat.", "My good boots are up on the luggage rack.", "The curtain's rolled up under the long seat."]
]
# The town on the reservation supplies the setting. The first guest's
# workplace town determines what the two passengers talk about.
const BENCH := [
	[
		["Did you hear the forge go quiet at noon?", "Only till the smith started tapping along."],
		["I packed the pears in wood shavings.", "Save the shavings. We’ll light the forge with them."],
		["Is that the foundry whistle or our cue?", "Both. The matinee starts when the shift lets out."]
	], [
		["We brought a little iron bell for the orchard.", "Hang it low. Let the children call us in to eat."],
		["Do you remember planting those two trees?", "My initials are still on the shovel."],
		["They want us to play under the apple trees.", "Then I’ll tune up before the bees get there."]
	], [
		["We stamped our names under the last span.", "Lean out at the bend. I’ll point to mine."],
		["The river took my straw hat last spring.", "It’s on a scarecrow by the landing now."],
		["Think they’ll ask us to play an encore?", "They’ve laid a second set of bows on the chairs."]
	]
]
const Pass := preload("res://works_pass.gd")
var partners := []
var pioneer := -1
var special := -1
var painting := false
static var enamel_mesh: ArrayMesh
const Special := preload("res://town_special.gd")
const STORIES := [
	["The sun used to come up before we reached the cut.", "We spent a whole winter fitting that last span.", "Now we cross it in the time it takes to pour coffee."],
	["Inés tied a red thread round one blossom.", "We saved that apple all the way to the fair.", "She cut it three ways. I’ve still got the seeds."],
	["The string broke on our painted moon.", "We opened the back doors of the theatre.", "The real one rose exactly on cue."],
	["They asked us to bring a piece of home.", "Who thought to bring a whole bench?", "Good thing we all did. Look at that crowd."]
]
var request_button: Button
const SCHOOL_ASK := [
	"Could we send tin for the children’s lanterns?",
	"Could we send pears for the school lunch?",
	"Could we send cloth for the school play?"
]
const FIRST_RIDE := [
	["I kept the first survey stake.", "We made it a gatepost at the corral.", "My little girl swings on that gate."],
	["Marta drew the grade on the back of a song.", "We held it to the light to read the notes.", "That steep climb makes a fine chorus."],
	["The band played while we set the fence.", "One hammer blow to every beat.", "That’s why the last few posts stand so close."]
]
var return_base := -1
var relief_base := -1
var breakfast_guest := -1
var breakfast_stop := -1
var bay_seats := []
var reunion := -1
var reunion_pair := false
var thanks := -1
var destinations := []
var exchange := []
# The winter crew and the second stop determine a three-window story.
# The diagonal belongs to the local enabled by a third workplace.
var trade_rank := -1
var trade_stop := -1
var return_goods := []
var depot_loads := []
const DEPOT_TALK := [
	["Marta gave each crew a key.", "Which one opens the new freight house?", "Either. We filed both from the same blank."],
	["We laid two long tables by the orchard.", "Which one is ours?", "We pushed them together. Mind the gap with your cup."],
	["The first train brought half the band.", "And the second?", "The other half, still playing the same tune."]
]
const RETURN_TALK := [
	["Both wagons came back empty.", "Look under the seats.", "Three little iron horses, one for each of us."],
	["Inés counted the crates twice.", "Did she find the missing one?", "It’s full of orchard cuttings for the ride back."],
	["The players sent back both trunks.", "I heard a squeak in the second one.", "Our fiddler’s trying out his new bow."]
]
const TRADE_TALK := [
	[
		["I know those tongs by the crooked handle.", "They were straight when we packed them.", "I bent one teaching my boy to make a link."],
		["We tried the dies on a scrap of tin.", "Did the little star come out?", "Here. It’s on every button on my coat."],
		["This is the last pin from the bridge.", "Then what’s holding up the bridge?", "The other hundred and ninety-nine."],
		["Both station clocks struck noon together.", "How could you hear both clocks?", "I was halfway up the hill with my lunch."],
		["Hear that little knock on the curve?", "We just fitted those driving rods.", "It’s my cane. I like to keep time."],
		["We weighed a gold nugget on those scales.", "Enough to buy your own train?", "Enough for three tickets. Here’s yours."]
	], [
		["What became of our apple crates?", "We made a little desk for the school.", "Look under the lid. We left you some seeds."],
		["Did the ice last all the way?", "Long enough to freeze a bowl of cream.", "You might have saved me a spoonful."],
		["One of the seedlings came back.", "Was the soil too hard?", "It wants to live by the station with us."],
		["We sent twelve baskets of peaches.", "All twelve came back empty.", "Shake that one. There’s a pit in the lining."],
		["Which packet held the sunflowers?", "The one with a smudge of yellow.", "That explains the size of my beans."],
		["I stitched a dress from a flour sack.", "You got the mill stamp out?", "No. It makes a fine blue pocket."]
	], [
		["Are those my stage gloves?", "We used them to hang the lanterns.", "Then keep them till the last dance."],
		["Our painted hills came through the pass.", "Did they look like the real ones?", "For a minute we had two sunsets."],
		["We lit the footlights for rehearsal.", "Could you see the audience?", "Every seat was full of moths."],
		["Someone wrote in all the songbooks.", "Little marks above the chorus?", "Here’s where the train whistles along."],
		["Your costume trunk was singing.", "Did we leave a player inside?", "A cricket. He knows the whole second act."],
		["Those curtains took three of us to lift.", "Who’s going to open them tonight?", "All three of us. That’s why we’re here."]
	]
]
const HOME_TALK := [
	["We left Red Bluff with a box of nails.", "Now the whole porch is riding back.", "Mind the swing. It’s still got wet paint."],
	["They sent us up with the last of the apples.", "Did you save any for the ride home?", "Just the seeds. We’ll plant them by the fence."],
	["That was our last tune for the winter.", "Then why are you carrying a fiddle?", "It’s spring by the time we get home."]
]
const RELIEF_TALK := [
	[
		["We dug the last post hole in frozen ground.", "My shovel still has a dent.", "Look up the grade. The fence held."],
		["The smith made a ladder for the harvest.", "Will it reach the top of our oldest pear tree?", "Only if we keep the smith off the bottom rung."],
		["Mind that box. It’s full of horseshoes.", "For the cavalry scene?", "For the sound of it. We’ve only got one horse."]
	], [
		["Who sent those apples to the forge?", "We did. The basket came back full of nails.", "Good. We can mend the ladder."],
		["The pantry stove drew smoke all winter.", "A little bird had lined the flue with straw.", "Look up there. She’s moved to the water tower."],
		["We brought six pies for the dance.", "I counted five when we crossed the river.", "Best keep an eye on the fiddler."]
	], [
		["We need a bell for the schoolhouse.", "The forge has one with a crack in it.", "Perfect. We teach the children to sing in parts."],
		["The scenery needs a little more green.", "Take these cuttings. They’ll keep till tonight.", "By next season we’ll have a real orchard."],
		["Remember the night we played for the clinic?", "The doctor danced a hole in his shoe.", "And left it by the door to collect the coins."]
	]
]
var bench_town := -1
var pair := []
const STAGE := [
	"Save me the box seat. I want to see how they take the hairpin above the forge.",
	"The driver lets us pick fruit where the branches hang over the road.",
	"The fiddler rides up front. We’ll hear the dance tunes all the way down."
]
const RIBBON := ["d94730","72a43c","4766bc"]
const Tickets := preload("res://garden_tickets.gd")
const Garden := preload("res://garden_visitors.gd")
const Stories := preload("res://tour_stories.gd")
var tour := false
var loader := -1
var feeder_stop := -1
var relay_stop := -1
var favor_button: Button
var pact_button: Button
var speaker := -1
# Speaker and listener are indexed within the conversation. Their seats
# may be separated by an ordinary passenger in the middle window.
var voices := []
var garden := false
var road
var stage_ticket := -1
var writer := -1
var card_id := -1
var card_button: Button
var letter: Control
var stage_groups := []
var road_rows := []
var window := -1
const ROAD_STORIES := [
	["", "Marta cut a notch in the ridge. Now we get the apples home before dark.", "We can still hear the forge from here. Listen for the second hammer."],
	["Tomás packed a basket for the smith. The handle’s still warm from the sun.", "", "We’ll plant the peach pits along the river. Next year we’ll look for leaves."],
	["Our fiddler knows every bend. He stops playing just before the wheels jump.", "The band promised us a waltz in the orchard. We brought the lanterns.", ""]
]
const ROAD_REPLIES := [
	["", "See the stripe of red in the bank? That’s where she put the first stake.", "That’s no hammer. The drummer’s answering from the far bank."],
	["The smith’s sending it back full of nails for the packing shed.", "", "I brought a blue ribbon to mark the first tree."],
	["One more bump and we’ll be in time with the forge.", "If we stretch the lanterns between the trees, we can dance till dawn.", ""]
]
var stage_button: Button
var seats := []
var gestures := []
var lifting := [false,false,false]
const Face = preload("res://face.gd")
static var portrait_mesh: ArrayMesh
static var trim_mesh: ArrayMesh
var carvings := []
var conversation_time := 0.
var angles := [Vector2.ZERO,Vector2.ZERO]
var start_angles := [Vector2.ZERO,Vector2.ZERO]
var start_heights := [0.,0.]
var heights := [0.,0.]

# This relief is fixed to a solid backboard. Keep the ears and the full
# painted face, and share the open-backed carving across all visits.
func part_mesh(shape: int) -> Mesh:
	# The sash, lapels and badges always face the glass. Drop only the
	# back of each block. Subclasses also use boxes in fully visible props.
	if shape==0 and seats:
		if not trim_mesh:
			var box := super.part_mesh(shape)
			var arrays := box.surface_get_arrays(0)
			var faces := PackedInt32Array()
			for index in arrays[Mesh.ARRAY_INDEX]:
				if arrays[Mesh.ARRAY_NORMAL][index].z>-.9: faces.append(index)
			arrays[Mesh.ARRAY_INDEX] = faces
			trim_mesh = ArrayMesh.new()
			trim_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			trim_mesh.surface_set_material(0,box.surface_get_material(0))
		if special>=0:
			# The nine enamel tiles use the fair glaze on the existing sash
			# batch. Leave the shared sign sampler alone on all other trains.
			if not enamel_mesh:
				enamel_mesh = trim_mesh.duplicate()
				var glaze: ShaderMaterial = trim_mesh.surface_get_material(0).duplicate()
				glaze.set_shader_parameter("signs",preload("res://art/spring_enamel.svg"))
				glaze.set_shader_parameter("blends",511)
				enamel_mesh.surface_set_material(0,glaze)
			return enamel_mesh
		return trim_mesh
	if shape!=HEAD: return super.part_mesh(shape)
	if not portrait_mesh:
		portrait_mesh = Face.cast(Face.PROFILE,Face.LONGITUDES.slice(2,-2))
	return portrait_mesh

var styles := []
var driver
var saved := {}
var instruments := []
var controls: HBoxContainer
var seal_button: Button
var compare_button: Button
var forecast
var loan_button: Button
var chosen := -1
var ribbon_button: Button
var reading_pin := false
var pin_conversation := false
var center := 0.

func build(roster: Array):
	seats = roster
	garden = seats[0].size()==4
	if tour and (partners or reunion_pair): voices = [0,1]
	elif pair.size()==2:
		# The pass records founding order. Arms, necks and framing use
		# left-to-right seat order, even when the founder sits on the right.
		voices = pair.duplicate()
		voices.sort()
	elif bay_seats.size()==2: voices = bay_seats
	elif exchange and seats.size()==3:
		voices = [0,1,2]
		angles.append(Vector2.ZERO)
		heights.append(0.)
	for i in seats.size():
		var city: int = seats[i][0]
		var x := -.57+.38*i
		var start := Vector3(x,1.13,0)
		var moving := []
		var sleeves := []
		var first := []
		for group in groups: first.append(group.size())
		var size := .545
		if garden:
			sleeves = Garden.carve(self,start,size,city)
		else:
			# Adjacent carved passengers use distinct faces and hats.
			var style: int = (seats[i][1]+city+int(tour and seats[i][2]==1))%3
			for shift in 2:
				if style not in styles: break
				style = (style+1)%3
			styles.append(style)
			passenger(self,start,size,city,style,sleeves)
		# Use the arm nearest the other passenger for the reply.
		var hand := 0 if voices and i==voices.back() else 1
		# Trim the hidden lower body before applying the relief transform.
		for shape in groups.size():
			var items: Array = groups[shape]
			for j in range(items.size()-1,first[shape]-1,-1):
				var tr: Transform3D = items[j][0]
				if shape!=HEAD and tr.origin.y<1.305:
					items.remove_at(j)
					if shape in [1,2]:
						var slot := 2*(shape-1)
						if j<sleeves[hand][slot]: sleeves[hand][slot] -= 1
					continue
			for j in range(first[shape],items.size()):
				var tr: Transform3D = items[j][0]
				# Keep the uncompressed transforms. Hat, ears, whiskers and
				# flower must turn with the head before the depth squeeze.
				if i in voices and (shape==HEAD or tr.origin.y>start.y+size*.72):
					moving.append([shape,j,tr])
				items[j][0] = relief(tr)
		if moving: carvings.append(moving)
		# Fit each arm to the window once. Preserve the original carving
		# for the shoulder pivot and the handedness of the wave.
		var limb: Array = sleeves[hand]
		var shoulder: Vector3 = limb[1]*Vector3(0,.5,0)
		var direction := signf(limb[3].origin.x-shoulder.x)
		limb.append_array([shoulder,direction])
		gestures.append(limb)
		frame(x)
		part(Vector3(x,1.295,.616),Vector3(.266,.085,.014),"753420")
		part(Vector3(x,1.337,.624),Vector3(.265,.009,.005),BRASS)
		if special>=0:
			var tile: int = city*3+1 if special==Special.FAIR else special*3+i
			part(Vector3(x,1.295,.626),Vector3(.248,.076,.008),BRASS)
			part(Vector3(x,1.295,.632),Vector3(.239,.068,.006),"42261d",Vector3.ZERO,0,43,tile)
		if i==writer: paper(x)
		if i==breakfast_guest: jam(x)
		if i==reunion or (reunion_pair and i==0): spring_ticket(x,city,seats[i][1])
		if return_base>=0:
			if destinations[i]==return_base: pioneer_sill(x,return_base)
			else: relief_sill(x,destinations[i],return_base)
		if pioneer>=0: pioneer_sill(x,destinations[i])
		if relief_base>=0:
			if depot_loads and destinations[i]==relief_base:
				var load_in: Array = depot_loads[destinations.slice(0,i).count(relief_base)]
				preload("res://loading_sill.gd").mount(self,x,load_in[0],load_in[1],load_in[0],true)
			elif return_goods and destinations[i]==relief_base:
				var slot := destinations.slice(0,i).count(relief_base)
				preload("res://loading_sill.gd").mount(self,x,trade_stop,return_goods[slot],trade_stop,true)
			elif trade_rank>=0 and destinations[i]!=relief_base:
				preload("res://loading_sill.gd").mount(self,x,relief_base,trade_rank,relief_base,true)
			else: relief_sill(x,destinations[i])
		if i in pair:
			if loader>=0: preload("res://loading_sill.gd").mount(self,x,seats[1][0],seats[1][1],loader,i==1)
			elif feeder_stop>=0: relief_sill(x,feeder_stop,partners[1])
			elif partners: pass_sill(x)
			else: ruby_sill(x)
		if garden:
			Tickets.keepsake(self,x,seats[i][1],seats[i][3]<0)
			continue
		if tour and seats[i][2]==1:
			# Enamel freight badge with brass rim.
			part(Vector3(x-.043,1.45,.611),Vector3(.06,.043,.008),BRASS)
			part(Vector3(x-.043,1.45,.617),Vector3(.049,.032,.006),RIBBON[city])
			badge(Vector3(x-.043,1.45,.622),city)
			continue
		lapel(pin_position(i),city)
	finish(true)
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not carvings: wave(0.)

static func pin_position(i: int) -> Vector3:
	return Vector3(-.612+.38*i,1.452,.606)

func lapel(pin: Vector3,city: int):
	for side in [-1,1]:
		part(pin+Vector3(side*.009,-.025,0),Vector3(.014,.053,.005),RIBBON[city],Vector3(0,0,side*.27))
	var turn := Vector3(0,0,PI/4)
	part(pin+Vector3.BACK*.004,Vector3(.043,.043,.005),BRASS,turn)
	part(pin+Vector3.BACK*.008,Vector3(.036,.036,.004),["922d1b","12483a","253861"][city],turn)
	town_badge(pin+Vector3.BACK*.012,city,.92)

# A pinned card just above the sill clears the pass and ruby plates.
func paper(x: float):
	var p := Transform3D(Basis(Vector3.BACK,.15),Vector3(x+.037,1.392,.634))
	part(p.origin,Vector3(.141,.082,.006),"fff0c7",Vector3(0,0,.15))
	part(p*Vector3(.048,.017,.005),Vector3(.026,.032,.004),RIBBON[card_id/3],Vector3(0,0,.15))
	part(p*Vector3(.048,.017,.008),Vector3(.013,.019,.003),"ffda91",Vector3(0,0,.15))
	for j in 3:
		part(p*Vector3(-.024,.004-j*.012,.005),Vector3(.067-j*.008,.003,.003),"4a3530",Vector3(0,0,.15))
	part(p*Vector3(0,.029,.005),Vector3.ONE*.012,BRASS,Vector3.ZERO,2)

func jam(x: float):
	var p := Vector3(x,1.295,.626)
	var fruit: String = ["ed871c","bc3020","792246"][breakfast_stop]
	part(p,Vector3(.234,.073,.008),BRASS)
	part(p+Vector3.BACK*.005,Vector3(.225,.065,.005),"254942")
	for sign in [-1,1]:
		part(p+Vector3(.069*sign,0,.012),Vector3(.055,.006,.004),"f5c972")
		part(p+Vector3(.041*sign,0,.012),Vector3(.014,.014,.005),"f5c972",Vector3(0,0,PI/4))
	part(p+Vector3.BACK*.01,Vector3(.047,.052,.009),fruit)
	part(p+Vector3(0,.025,.016),Vector3(.053,.009,.008),"ffdc89")
	part(p+Vector3(0,-.002,.017),Vector3(.037,.028,.006),"fff2cf")
	part(p+Vector3(0,-.003,.021),Vector3(.014,.014,.004),fruit,Vector3(0,0,.78))

func pioneer_sill(x: float,town: int):
	var p := Vector3(x,1.295,.626)
	part(p,Vector3(.244,.067,.008),BRASS)
	part(p+Vector3.BACK*.006,Vector3(.234,.056,.005),RIBBON[town])
	badge(p+Vector3.BACK*.012,town)
	for side in [-1,1]:
		part(p+Vector3(side*.068,0,.011),Vector3(.065,.005,.004),BRASS)
		part(p+Vector3(side*.034,0,.011),Vector3(.014,.014,.004),BRASS,Vector3(0,0,PI/4))

# A diamond on the left identifies the lending crew. The arrow
# points to the stop on this passenger's ticket, regardless of origin.
func relief_sill(x: float,town: int,source := -1):
	var p := Vector3(x,1.295,.626)
	part(p,Vector3(.255,.066,.007),BRASS)
	part(p+Vector3.BACK*.005,Vector3(.247,.058,.005),"192c32")
	for side in [-1,1]:
		var seal := p+Vector3(.074*side,0,.011)
		var city: int = (source if source>=0 else relief_base) if side<0 else town
		part(seal,Vector3(.044,.044,.005),BRASS,Vector3(0,0,PI/4))
		part(seal+Vector3.BACK*.004,Vector3(.038,.038,.004),RIBBON[city],Vector3(0,0,PI/4))
		badge(seal+Vector3.BACK*.009,city)
		part(p+Vector3(.019,.008*side,.011),Vector3(.024,.006,.005),"ffe396",Vector3(0,0,-.72*side))
	part(p+Vector3(0,0,.011),Vector3(.054,.006,.005),"ffe396")

# Both window plates carry the founding towns in construction order.
func pass_sill(x: float):
	var p := Vector3(x,1.295,.624)
	part(p,Vector3(.255,.062,.007),"143335")
	for side in [-1,1]:
		part(p+Vector3(0,.028*side,.004),Vector3(.25,.003,.003),BRASS)
		var city: int = partners[0 if side<0 else 1]
		var seal := p+Vector3(.072*side,0,.007)
		part(seal,Vector3(.047,.047,.006),BRASS,Vector3(0,0,PI/4))
		part(seal+Vector3.BACK*.004,Vector3(.04,.04,.004),RIBBON[city],Vector3(0,0,PI/4))
		badge(seal+Vector3.BACK*.01,city)
		part(p+Vector3(.015*side,0,.008),Vector3(.041,.022,.006),BRASS,Vector3(0,0,side*.28))
		part(p+Vector3(.015*side,0,.013),Vector3(.03,.012,.005),"143335",Vector3(0,0,side*.28))
	part(p+Vector3.BACK*.016,Vector3(.018,.006,.006),BRASS)

# Brass pocket clock at noon, flanked by the town seal and cut ruby.
# All parts use the existing window batches and disappear on leaving.
func ruby_sill(x: float):
	var p := Vector3(x,1.295,.624)
	part(p,Vector3(.255,.062,.007),"7e1329")
	for side in [-1,1]:
		part(p+Vector3(0,.028*side,.004),Vector3(.25,.003,.003),BRASS)
		for k in 2:
			part(p+Vector3(.118*side,.017*(2*k-1),.005),Vector3.ONE*.006,BRASS,Vector3.ZERO,2)
		var seal := p+Vector3(.076*side,0,.006)
		part(seal,Vector3(.045,.045,.006),BRASS,Vector3(0,0,PI/4))
		part(seal+Vector3(0,0,.004),Vector3(.038,.038,.004),"183b37",Vector3(0,0,PI/4))
		badge(seal+Vector3(0,0,.01),bench_town)
	var face := p+Vector3(0,0,.011)
	part(face,Vector3(.072,.009,.072),BRASS,Vector3(PI/2,0,0),1)
	part(face+Vector3(0,0,.006),Vector3(.057,.005,.057),"fff0bf",Vector3(PI/2,0,0),1)
	for hour in 12:
		var angle := hour*TAU/12.
		part(face+Vector3(0,.023,.01).rotated(Vector3.BACK,angle),Vector3(.002,.005,.002),"38201b",Vector3(0,0,angle))
	part(face+Vector3(0,.01,.011),Vector3(.003,.022,.002),"38201b")
	part(face+Vector3(0,0,.013),Vector3(.013,.013,.006),"d41337",Vector3(0,0,PI/4))
	part(face+Vector3(-.003,.002,.017),Vector3.ONE*.004,"ffb591",Vector3.ZERO,2)

# A brass clip holds the same punched ticket on both journeys.
func spring_ticket(x: float,city: int,rank: int):
	var p := Vector3(x,1.296,.625)
	part(p,Vector3(.224,.066,.008),"67361e")
	part(p+Vector3.BACK*.006,Vector3(.215,.059,.005),"ffdf9c")
	var seal := p+Vector3(-.077,0,.012)
	part(seal,Vector3(.049,.049,.005),RIBBON[city],Vector3.ZERO,2)
	badge(seal+Vector3.BACK*.005,city)
	for side in [-1,1]:
		part(p+Vector3(.017,.019*side,.01),Vector3(.127,.003,.003),"ac553b")
	for i in range(rank+1):
		part(p+Vector3(-.037+i*.021,0,.011),Vector3(.013,.013,.004),"442817",Vector3.ZERO,2)
	part(p+Vector3(.091,.008,.012),Vector3(.015,.053,.009),BRASS)

func badge(p: Vector3,city: int):
	town_badge(p,city)

func wave(delta: float):
	if road:
		if road.elapsed>=8.: return
		road.advance(delta)
		frame_road()
		return
	if chosen==-2: return
	phase += delta
	if speaker>=0:
		converse(delta)
		return
	# Each window gets a turn. A selected guest or the lending crew
	# keeps the greeting. Idle sleeves stay in the instance buffer.
	var solo := chosen
	if relief_base>=0 and solo<0: solo = destinations.find(relief_base)
	for i in gestures.size():
		var height := float(i==solo)
		if solo<0:
			var t := fposmod(phase+.53-2.35*i,2.35*gestures.size())
			height = smoothstep(0.,.48,t)*(1.-smoothstep(1.55,2.13,t))
		if height<=0. and not lifting[i] and delta>0.: continue
		lifting[i] = height>0.
		if i in voices: heights[voices.find(i)] = height
		lift(gestures[i],height,phase*(5.7+.39*i)+i)

# Each reply starts at the previous pose, even when skipped mid-gesture.
# Hold the final pose without rewriting instance buffers between replies.
func converse(delta: float):
	if conversation_time>=1.25: return
	conversation_time += delta
	var t := conversation_time
	var blend := smoothstep(0.,.34,t)
	for i in voices.size():
		var active := speaker==i
		var tilt := (.084 if active else .118)*sin(PI*smoothstep(.16 if active else .52,.59 if active else 1.13,t))
		var yaw := (.31 if active else .49)*(1. if i==0 else -1.)
		if voices.size()==3:
			# The middle passenger answers the left window, then hands the
			# story to the right. Listeners further away nod a beat later.
			if active:
				yaw = lerpf(-.32,.32,smoothstep(.51,1.1,t)) if i==1 else .32*(1-i)
			else:
				var delay := .13*(absi(speaker-i)-1)
				yaw = .49*signi(speaker-i)
				tilt = .118*sin(PI*smoothstep(.47+delay,1.08+delay,t))
		var pose: Vector2 = start_angles[i].lerp(Vector2(yaw,0.),blend)
		pose.y += tilt
		turn_head(i,pose)
		# A seated speaker gestures beside the collar, below the brim.
		var peak := 1. if tour else .58 if pair else .72
		var reach := lerpf(start_heights[i],peak if active else 0.,blend)
		if active: reach *= 1.-smoothstep(.67,1.22,t)
		var seat: int = voices[i]
		if reach==0. and not lifting[seat]: continue
		heights[i] = reach
		lifting[seat] = reach>0.
		lift(gestures[seat],reach,phase*(5.7+.39*i)+i)

func turn_head(i: int,pose: Vector2):
	if angles[i].is_equal_approx(pose): return
	angles[i] = pose
	var neck := Vector3(-.57+.38*voices[i],1.13+.545*.704,0.)
	var turn := Basis(Vector3.UP,pose.x)*Basis(Vector3.RIGHT,pose.y)
	# All the moving pieces share the same rotation and depth scale.
	var pivot := relief(Transform3D(turn,neck-turn*neck))
	for piece in carvings[i]:
		batches[piece[0]].set_instance_transform(piece[1],pivot*piece[2])

# Swing out toward the viewer before raising the hand, keeping the
# fist inside its own sash. Apply the shallow relief after articulation.
func lift(limb: Array,height: float,time: float):
	var shoulder: Vector3 = limb[4]
	var side: float = limb[5]
	var turn := Basis(Vector3.BACK,side*height*(.09+.132*sin(time)))*Basis(Vector3.RIGHT,-2.35*height)
	var pose := relief(Transform3D(turn,shoulder-turn*shoulder))
	var sleeve: Transform3D = limb[1].scaled_local(Vector3(1.,1.-.27*height,1.)).translated(Vector3.UP*.024*height)
	batches[1].set_instance_transform(limb[0],pose*sleeve)
	batches[2].set_instance_transform(limb[2],pose*limb[3].translated(Vector3.UP*.048*height))

func begin_visit(owner_cab):
	driver = owner_cab
	var g = driver.game
	for prop in ["coach_shot","distance","yaw","pitch","follow","focus"]:
		saved[prop] = g.get(prop)
	saved.near = g.camera.near
	saved.caption = driver.label.text
	saved.detail = driver.report.text
	saved.top = driver.offset_top
	for node in driver.buttons.get_parent().get_children():
		if node!=driver.label.get_parent() and node.visible:
			instruments.append(node)
			node.hide()
	driver.offset_top = -144
	g.cars[2].add_child(self)
	controls = HBoxContainer.new()
	driver.buttons.get_parent().add_child(controls)

func visit(owner_cab,roster: Array):
	begin_visit(owner_cab)
	var g = driver.game
	tour = not g.service.council.tour.aboard.is_empty()
	if tour:
		loader = g.service.council.tour.loading_crew()
		feeder_stop = g.service.council.tour.feeder_aboard()
		reunion_pair = g.service.council.tour.reunion_aboard()
	if tour and (loader>=0 or feeder_stop>=0 or g.service.council.tour.pact_aboard()):
		partners = [roster[0][0],roster[1][0]]
		pair = [0,1]
	elif tour:
		relay_stop = g.service.council.tour.relay_aboard()
		if relay_stop>=0:
			partners = [g.service.council.built[0],relay_stop]
			pair = [0,1]
	var outing = g.service.council.outings
	if not tour and not garden and roster[0].size()==2:
		if roster.size()==3 and outing.special_ride>=0:
			special = outing.special_ride
			exchange = STORIES[special]
		reunion = outing.reunion_guest
		bay_seats = outing.bay_seats
		breakfast_guest = outing.breakfast_guest
		breakfast_stop = outing.breakfast_stop
	if not tour and roster[0].size()<=3 and outing.writer>=0:
		writer = outing.writer
		card_id = outing.post_card
	if not tour and roster[0].size()==2 and outing.feeder_base>=0:
		return_base = outing.feeder_base
		destinations = outing.feeder_stops
	if not tour and roster[0].size()==2 and outing.pioneer_stops:
		pioneer = g.service.council.plans.pioneer
		destinations = outing.pioneer_stops
	if not tour and roster[0].size()==2 and outing.relief_base>=0:
		relief_base = outing.relief_base
		destinations = outing.relief_stops
		var other := relief_base
		for dest in destinations:
			if dest!=relief_base: other = dest
		thanks = outing.thanks_ride
		exchange = outing.Thanks.TALK[thanks] if thanks>=0 else HOME_TALK[relief_base] if destinations.count(relief_base)==2 else RELIEF_TALK[relief_base][other]
		if thanks<0 and destinations.count(relief_base)==2:
			var c = g.service.council
			trade_rank = c.orders.sent[relief_base].find(other,c.tour.linked[relief_base])
			if c.orders.shared_depot(c,relief_base):
				for source in [other,3-relief_base-other]:
					depot_loads.append([source,c.orders.sent[source].find(relief_base,c.tour.linked[source])])
				exchange = DEPOT_TALK[relief_base]
				trade_rank = -1
			elif trade_rank>=0:
				trade_stop = other
				exchange = TRADE_TALK[relief_base][trade_rank]
			else:
				var ranks: Array = c.orders.return_orders(c,other,relief_base)
				if ranks.size()==2:
					trade_stop = other
					return_goods = ranks
					exchange = RETURN_TALK[relief_base]
	if not tour and roster[0].size()==2 and outing.bench_town>=0:
		bench_town = outing.bench_town
		pair = outing.bench_seats
	if not tour and roster[0].size()==2 and outing.pass_pair:
		partners = g.service.council.built.slice(0,2)
		pair = outing.pass_pair
	build(roster)
	for i in seats.size():
		var town: int = seats[i][0]
		var title: String = Garden.PEOPLE[town] if garden else g.service.council.tour.GUESTS[town][seats[i][1]]
		var ticket: String = g.service.TOWNS[town]
		if tour:
			ticket = g.service.council.WORKS[town][seats[i][1]]
			if seats[i][2]: title = g.service.council.tour.FREIGHT[town][seats[i][1]]
		elif garden:
			var next: int = seats[i][3]
			ticket = "Reunion" if next==Tickets.REUNION else "Home at "+ticket if next<0 else "Then "+g.service.council.coach.STOPS[next]
		elif i==breakfast_guest:
			ticket = "★    Breakfast car"
		elif i in bay_seats:
			ticket = "★    Return bay"
		elif i==reunion:
			ticket = "★    Reunion car"
		elif return_base>=0:
			ticket = ("Stay at " if destinations[i]==return_base else "Change for ")+g.service.TOWNS[destinations[i]]
		elif relief_base>=0 or pioneer>=0:
			ticket = "To "+g.service.TOWNS[destinations[i]]
		elif i in pair and partners:
			ticket = ("Pass" if i==pair[0] else "Reply")+"    •    "+ticket
		elif i in pair:
			ticket = ("Ruby" if i==pair[0] else "Reply")+"    •    "+g.service.TOWNS[bench_town]
		elif seats[i].size()==3:
			if stage_ticket<0: stage_ticket = i
			stage_groups.append(title)
			road_rows.append(i)
			ticket = "Stage to "+g.service.TOWNS[seats[i][2]]
		var b = g.desk.button(controls,str(i+1)+"    "+title+"\n"+ticket,seat_view.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	if not tour and partners and g.service.council.mail.open_for_stamp(outing.pass_host):
		seal_button = g.desk.button(controls,"",choose_pass_stamp,g.desk.GREEN)
		seal_button.focus_mode = Control.FOCUS_NONE
		compare_button = g.desk.button(controls,"B    Compare",compare_stamps,g.desk.GREEN)
		compare_button.focus_mode = Control.FOCUS_NONE
		seal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not tour and not garden and outing.invitation:
		request_button = g.desk.button(controls,"",request,g.desk.RED)
		request_button.focus_mode = Control.FOCUS_NONE
		request_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if writer>=0:
		card_button = g.desk.button(controls,"M    Read card",read_card,g.desk.GREEN)
		card_button.focus_mode = Control.FOCUS_NONE
		card_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if tour and (partners or reunion_pair):
		pact_button = g.desk.button(controls,talk_title(),talk,g.desk.GREEN)
		pact_button.focus_mode = Control.FOCUS_NONE
		pact_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if (garden or relief_base>=0) and g.cars[2].lender>=0:
		loan_button = g.desk.button(controls,"L    View coach",view_loan,g.desk.GREEN)
		loan_button.focus_mode = Control.FOCUS_NONE
		loan_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stage_ticket>=0:
		stage_button = g.desk.button(controls,"S    Ride stage",toggle_stage,g.desk.GREEN)
		stage_button.focus_mode = Control.FOCUS_NONE
		stage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if controls.get_child_count()<=4:
		ribbon_button = g.desk.button(controls,"R    Badge",inspect_pin,g.desk.GREEN)
		ribbon_button.focus_mode = Control.FOCUS_NONE
		ribbon_button.tooltip_text = "Inspect the model on the windowsill" if garden else "See this passenger’s workplace and cargo"
	if tour:
		var stop: int = driver.Favor.offer(driver)
		if stop>=0:
			favor_button = g.desk.button(controls,"F    Winter shunt\n"+driver.Favor.TITLE[stop],take_favor,g.desk.RED)
			favor_button.tooltip_text = g.service.TOWNS[stop]+"    /    "+driver.Favor.RULE[stop]
			favor_button.focus_mode = Control.FOCUS_NONE
	if special>=0:
		var art = g.desk.button(controls,"F    Enamel",inspect_art,g.desk.GREEN)
		art.focus_mode = Control.FOCUS_NONE
	var back = g.desk.button(controls,"P    Back to driving",leave,g.desk.RED)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.focus_mode = Control.FOCUS_NONE
	if pact_button and relay_stop<0 and not reunion_pair: talk()
	elif card_button: look(writer)
	else: look(0 if tour else -1)

func compare_stamps():
	if not compare_button or letter: return
	if not forecast:
		forecast = preload("res://pass_forecast.gd").new()
		forecast.hide()
		var stack = controls.get_parent()
		stack.add_child(forecast)
		stack.move_child(forecast,0)
		var c = driver.game.service.council
		forecast.prepare(c,c.outings.pass_host)
	if not forecast.visible and chosen not in pair: look(pair[0])
	forecast.toggle(self)
	if ribbon_button: ribbon_button.visible = not forecast.visible

func choose_pass_stamp():
	if not seal_button or letter: return
	var g = driver.game
	var c = g.service.council
	var host: int = c.outings.pass_host
	if not c.mail.open_for_stamp(host): return
	if chosen not in pair:
		look(pair[0])
		return
	var seal := pair.find(chosen)+1
	if c.mail.seals[host]==seal:
		look(pair[2-seal])
		return
	c.mail.seals[host] = seal
	if forecast and forecast.visible: compare_stamps()
	g.store_progress()
	g.desk_sound(preload("res://audio/clack.wav"))
	show_seal(c)
	driver.label.text = c.mail.JOBS[host]+"    /    "+c.NAMES[c.mail.seal_line(c,seal,c.outings.cards.mailed[host])]+" stamped on first departure"

func show_seal(c):
	var m = c.mail
	var host: int = c.outings.pass_host
	var seal := pair.find(chosen)+1
	var current: int = m.seals[host]
	var name: String = c.NAMES[m.seal_line(c,seal if seal else 1,c.outings.cards.mailed[host])]
	seal_button.tooltip_text = m.JOBS[host]+"    •    Choose one free stamp before opening this letter. Switch by selecting the other passenger."
	if not seal:
		seal_button.text = "F    Autumn stamps\n"+m.JOBS[host]
	elif seal==current:
		seal_button.text = "✓    "+name+"\nF    Other offer"
	else:
		seal_button.text = ("F    Switch stamp" if current else "F    Stamp letter")+"\n"+name
	seal_button.show()
	compare_button.show()

func request_label():
	var c = driver.game.service.council
	var o = c.outings
	var ask: Dictionary = o.invitation
	var town: String = c.NAMES[ask.school]
	var goods: String = c.markets.GOODS[ask.source].to_lower()
	request_button.disabled = false
	request_button.tooltip_text = "Bring "+ask.name+" to "+town+" with a group going to "+c.NAMES[ask.source]+". The school will accept "+goods+" at market."
	if chosen!=ask.seat:
		request_button.text = "F    Ask "+ask.name+"\n"+town+" school"
		return
	driver.report.text = town+" school will take "+goods
	if o.tickets.pending>=0 and o.tickets.pending!=ask.line:
		driver.report.text += "    •    Skips brake run"
	if o.plan.steps or c.winter.plan:
		request_button.disabled = true
		var booked: bool = o.plan.steps and o.plan.steps.front()==ask.line and not c.winter.plan
		request_button.text = c.NAMES[ask.line]+"\n"+("Planned" if booked else "Other plan active")
	else:
		request_button.text = "F    Plan "+c.NAMES[ask.line]+"\n"+("+%d train"%ask.extra+("s" if ask.extra>1 else "") if ask.extra else "On pace")

func request():
	if not request_button or letter or request_button.disabled: return
	var c = driver.game.service.council
	var o = c.outings
	var ask: Dictionary = o.invitation
	if chosen!=ask.seat:
		look(ask.seat)
		driver.label.text = SCHOOL_ASK[ask.source]
		return
	if o.plan.steps or c.winter.plan: return
	o.plan.restore(c,[ask.line])
	driver.game.store_progress()
	request_label()
	driver.label.text = "We’ll meet the "+c.NAMES[ask.source]+" party on board."

func read_card():
	if not card_button: return
	if letter:
		look(writer)
		return
	look(writer)
	var g = driver.game
	if seal_button:
		if forecast and forecast.visible: compare_stamps()
		compare_button.hide()
		seal_button.hide()
	if request_button: request_button.hide()
	letter = g.service.council.outings.cards.illustration(g.desk,card_id)
	g.desk.add_child(letter)
	letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letter.size = letter.custom_minimum_size
	if ribbon_button: ribbon_button.hide()
	card_button.text = "M    Windows"
	driver.label.text = letter.caption+"    /    "+letter.route
	driver.report.text = "+$1 per booking    •    "+letter.town
	get_viewport().size_changed.connect(fit_card)
	fit_card()

func fit_card():
	var g = driver.game
	var screen := get_viewport().get_visible_rect().size
	var factor := minf(screen.x*.61/letter.size.x,(screen.y-170.)/letter.size.y)
	letter.scale = Vector2.ONE*factor
	letter.position = Vector2(screen.x*.36,minf(screen.y*.115,screen.y-154.-letter.size.y*factor))
	# Frame the writer to the left of the card at the current aspect.
	center = -.57+.38*writer+.64*(g.distance-.075)*tan(deg_to_rad(g.camera.fov*.5))*screen.aspect()
	g.update_view()

func fold_card():
	if not letter: return
	get_viewport().size_changed.disconnect(fit_card)
	letter.hide()
	letter.queue_free()
	letter = null
	if ribbon_button: ribbon_button.show()
	card_button.text = "M    Read card"

func talk_title() -> String:
	if reunion_pair: return "3    Spring seat"
	if loader>=0: return "3    Loading crew"
	return "3    Engine loan" if relay_stop>=0 else "3    Feeder" if feeder_stop>=0 else "3    Pact"

func talk(next := -1):
	if not pact_button: return
	if next<0: next = 1 if speaker==0 else 0
	start_angles.assign(angles)
	start_heights.assign(heights)
	look(next,true)
	speaker = next
	conversation_time = 0.
	converse(0.)
	var g = driver.game
	if reunion_pair:
		driver.label.text = Stories.REUNION[seats[0][0]][seats[0][1]][speaker]
		driver.report.text = "Spring seat reserved    •    "+g.service.TOWNS[seats[0][0]]
	elif loader>=0:
		var cargo: Array = seats[1]
		var answer := 1 if loader==cargo[0] else 2
		driver.label.text = Stories.MEETING[cargo[0]][cargo[1]][answer if speaker else 0]
		driver.report.text = "Loaded by "+g.service.TOWNS[loader]
	elif relay_stop>=0:
		driver.label.text = Stories.RELAY[partners[0]][relay_stop][speaker]
		driver.report.text = "Winter engine    •    "+g.service.TOWNS[partners[0]]+" / "+g.service.TOWNS[relay_stop]
	elif feeder_stop>=0:
		driver.label.text = Stories.FEEDER[partners[1]][feeder_stop][speaker]
		driver.report.text = g.service.TOWNS[partners[1]]+" → "+g.service.TOWNS[feeder_stop]
	else:
		driver.label.text = Stories.PACT[partners[0]][partners[1]][speaker]
		driver.report.text = g.service.TOWNS[partners[speaker]]+"    •    Circuit pact"
	pact_button.text = "3    Reply" if not speaker else "3    Replay"
	center = -.38
	g.distance = 1.29*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	g.camera.near = g.distance-.17
	g.update_view()

func frame_road():
	var g = driver.game
	var approach := smoothstep(4.9,8.,road.elapsed)
	g.focus = road.position+road.carriage.position+Vector3(.886,.648,0).lerp(Vector3(.08,.91,-.57),approach)
	g.yaw = .42-road.elapsed*.033-.27*approach
	g.pitch = .21+.104*approach
	g.distance = (4.34+3.74*approach)*maxf(1.,1.54/g.get_viewport().get_visible_rect().size.aspect())
	if window>=0:
		g.focus = road.position+road.carriage.position+Vector3((window-1)*.37,.956,.3)
		g.yaw = .095*(window-1)
		g.pitch = .03
		g.distance = 1.08*maxf(1.,1.54/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	if window<0 and road.elapsed>=8.: driver.report.text = "Arrived    •    "+g.service.TOWNS[road.town]

func close_road():
	if not road: return
	window = -1
	for row in road_rows:
		var b = controls.get_child(row)
		b.text = b.text.get_slice("\n",0)+"\nStage to "+driver.game.service.TOWNS[road.town]
	road.hide()
	road.queue_free()
	road = null
	stage_button.text = "S    Ride stage"

func toggle_stage():
	if stage_ticket<0: return
	if road:
		look(stage_ticket)
		return
	look(stage_ticket)
	var g = driver.game
	road = preload("res://stage_road.gd").new()
	g.add_child(road)
	road.dispatch_town = g.service.council.outings.stage_origin
	for row in road_rows:
		road.tickets.append(row)
		road.travelers.append([seats[row][0],styles[row]])
	var wells = g.service.council.water.wells
	var site: int = seats[stage_ticket][2]
	if wells.best[site]: road.cistern = 2 if wells.gold[site] else 1
	road.build(seats[stage_ticket][2])
	g.engine_view()
	g.follow = false
	g.camera.near = saved.near
	if ribbon_button: ribbon_button.hide()
	stage_button.text = "S    Back to coach"
	seat_view(-1)

func inspect_art(index := -1):
	if special<0 or letter: return
	if index<0: index = maxi(0,chosen)
	if painting and chosen==index:
		look(index)
		return
	look(index,true,false,true)

func sill_focus() -> Vector3:
	if painting: return Vector3(center,1.28,.632)
	return Vector3(center,1.383,.62)

func inspect_pin(index := -1):
	if letter or road or chosen==-2 or (forecast and forecast.visible): return
	if index<0: index = maxi(0,chosen)
	if reading_pin and index==chosen:
		if pin_conversation: talk(index)
		else: look(index)
		return
	if not reading_pin: pin_conversation = pact_button!=null and speaker>=0
	look(index,false,true)
	if ribbon_button: ribbon_button.text = "R    Story"
	if garden:
		driver.report.text = Tickets.NAMES[Tickets.model(seats[index][1])]+"    •    "+Garden.PEOPLE[seats[index][0]]
		return
	var c = driver.game.service.council
	var town: int = seats[index][0]
	var rank: int = seats[index][1]
	var cargo: String = c.orders.shipment(town,rank)
	var row: Array = c.orders.sent[town]
	var note: String = cargo+" → "+c.NAMES[row[rank]] if rank<row.size() else cargo+(" ready" if rank==row.size() else " waiting")
	driver.label.text = c.STORY[town][rank]
	driver.report.text = c.WORKS[town][rank]+"    •    "+note

func click_window(event: InputEventMouseButton):
	if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	var camera: Camera3D = driver.game.camera
	if not road:
		if not seats or letter or chosen==-2: return
		var origin := to_local(camera.project_ray_origin(event.position))
		var ray := global_basis.inverse()*camera.project_ray_normal(event.position)
		if ray.z>=0. or origin.z<=.62: return
		var hit := origin+ray*((.62-origin.z)/ray.z)
		if absf(hit.y-1.48)>.222: return
		for i in seats.size():
			if absf(hit.x-(-.57+.38*i))<.14:
				var pin := pin_position(i)
				if special>=0 and hit.y<1.338:
					inspect_art(i)
				elif garden and absf(hit.x-pin.x)<.083 and hit.y>=1.34 and hit.y<1.48:
					inspect_pin(i)
				elif not garden and absf(hit.x-pin.x)<.033 and hit.y>=pin.y-.053 and hit.y<=pin.y+.033:
					inspect_pin(i)
				else: look(-1 if i==chosen and not tour else i)
				return
		return
	var start: Vector3 = road.carriage.to_local(camera.project_ray_origin(event.position))
	var direction: Vector3 = road.carriage.global_basis.inverse()*camera.project_ray_normal(event.position)
	if direction.z>=0.: return
	var point := start+direction*((.389-start.z)/direction.z)
	if point.y<.715 or point.y>1.256: return
	for slot in road_rows.size():
		if absf(point.x-(slot-1)*.377)<.17:
			seat_view(road_rows[slot])
			return

func seat_view(index: int):
	if not road or (index>=0 and index not in road_rows):
		look(index)
		return
	var g = driver.game
	var next := road_rows.find(index)
	window = next if next!=window else -1
	for i in seats.size():
		var b = controls.get_child(i)
		var slot := road_rows.find(i)
		if slot>=0:
			b.text = b.text.get_slice("\n",0)+("\nWhole stage" if slot==window else "\nAt the window")
		b.add_theme_color_override("font_color",Color("ffcb6a") if slot>=0 and slot==window else Color(g.desk.CREAM))
	if window>=0:
		driver.label.text = (ROAD_STORIES if not window else ROAD_REPLIES)[road.dispatch_town][road.town]
		driver.report.text = stage_groups[window]
		frame_road()
		return
	driver.label.text = g.service.TOWNS[g.service.council.outings.stage_origin]+"    →    "+g.service.TOWNS[road.town]+"    /    "+" + ".join(stage_groups)
	var express: int = g.service.council.outings.express_ride
	var store: int = g.service.council.outings.store_ride
	if g.service.council.outings.overland_ride>=0:
		driver.report.text = "Overland    •    From "+g.service.council.NAMES[g.service.council.outings.overland_ride]
	elif store>=0:
		driver.report.text = "Store stage    •    From "+g.service.council.NAMES[store]
	elif express>=0:
		driver.report.text = "Express stage    •    From "+g.service.council.NAMES[express]
	else:
		driver.report.text = "Double stage" if stage_groups.size()==2 else "On the stage road"
	frame_road()

func view_loan():
	if not loan_button: return
	fold_card()
	if chosen==-2:
		look(-1)
		return
	var g = driver.game
	var town: int = g.cars[2].lender
	reading_pin = false
	if ribbon_button: ribbon_button.hide()
	chosen = -2
	center = 0.
	for i in seats.size(): controls.get_child(i).add_theme_color_override("font_color",Color(driver.game.desk.CREAM))
	loan_button.text = "L    Windows"
	wave(0.)
	driver.label.text = g.service.TOWNS[town]+"    /    Relief coach"
	driver.report.text = "Paused    •    "+["Foundry red","Orchard green","River blue"][town]
	g.camera.near = saved.near
	g.coach_view(0)
	g.pitch = .156
	g.yaw = -.26
	g.update_view()

func look(index: int,dialogue := false,inspecting := false,art := false):
	painting = art
	reading_pin = inspecting
	if ribbon_button:
		ribbon_button.text = "R    Keepsake" if garden else "R    Badge"
		ribbon_button.visible = not forecast or not forecast.visible
	fold_card()
	if not tour and voices:
		speaker = voices.find(index)
		dialogue = speaker>=0
		if dialogue:
			start_angles.assign(angles)
			start_heights.assign(heights)
			conversation_time = 0.
			for seat in gestures.size():
				if seat not in voices and lifting[seat]:
					lift(gestures[seat],0.,0.)
					lifting[seat] = false
			converse(0.)
		else:
			for i in voices.size(): turn_head(i,Vector2.ZERO)
	if pact_button:
		pact_button.text = talk_title()
		speaker = -1
		if not dialogue:
			for i in 2:
				turn_head(i,Vector2.ZERO)
				heights[i] = float(i==index)
	if loan_button: loan_button.text = "L    View coach"
	close_road()
	chosen = index
	if not dialogue: wave(0.)
	for i in seats.size():
		var button = controls.get_child(i)
		button.add_theme_color_override("font_color",Color("ffcb6a") if i==index else Color(driver.game.desk.CREAM))
	var g = driver.game
	var whole := index<0
	center = -.57+.38*((seats.size()-1)*.5 if whole else float(index))
	if tour:
		var seat: Array = seats[index]
		driver.label.text = (Stories.LOAD if seat[2] else Stories.GUEST)[seat[0]][seat[1]]
		driver.report.text = ("Freight agent" if seat[2] else "Guest")+"    •    "+g.service.TOWNS[seat[0]]
	elif garden:
		var coach = g.service.council.coach
		driver.label.text = coach.TITLES[seats[0][1]]+"    /    Choose a passenger" if whole else Tickets.line(seats[index])
		driver.report.text = ("Reunion    →    " if seats[0][3]==Tickets.REUNION else "Last coach    →    ")+coach.STOPS[seats[0][2]]
	else:
		driver.label.text = "Spring excursion    /    Click a window to hear a story" if whole else NOTES[seats[index][0]][seats[index][1]]
		driver.report.text = "Paused    •    "+driver.destination
		if special>=0:
			driver.label.text = "Choose 1, 2, 3 to hear the story. Press F to see the paintings." if whole else exchange[index]
			driver.report.text = Special.TITLES[special]+("    •    ←  →    F to return" if painting else "    •    All three groups")
		elif breakfast_guest>=0:
			driver.report.text = "Breakfast car    •    "+g.service.TOWNS[breakfast_stop]
			if whole: driver.label.text = "Find the jam jar in window %d."%(breakfast_guest+1)
			elif index==breakfast_guest: driver.label.text = preload("res://school_breakfast.gd").TALES[breakfast_stop]
		elif bay_seats:
			driver.report.text = "Return bay    •    "+g.service.TOWNS[seats[bay_seats[0]][0]]
			if whole: driver.label.text = "Look for a star on the ticket."
			elif index in bay_seats: driver.label.text = preload("res://spring_bay.gd").STORIES[seats[index][0]][bay_seats.find(index)]
		elif reunion>=0:
			driver.report.text = "Reunion car    •    "+g.service.council.WORKS[seats[reunion][0]][seats[reunion][1]]
			if whole: driver.label.text = "Press %d to hear about the closing tour."%(reunion+1)
			elif index==reunion: driver.label.text = preload("res://reunion_train.gd").STORIES[seats[index][0]][seats[index][1]]
		elif return_base>=0:
			driver.report.text = "Change at "+g.service.TOWNS[return_base]
			if whole: driver.label.text = "Feeder returns    /    Choose a window"
			else:
				driver.label.text = preload("res://feeder_returns.gd").TALK[return_base][destinations[index]]
				if destinations[index]==return_base: driver.report.text = "Staying at "+g.service.TOWNS[return_base]
				else: driver.report.text += " for "+g.service.TOWNS[destinations[index]]
		elif pioneer>=0:
			driver.report.text = "Pioneer coach    •    "+g.service.council.NAMES[pioneer]
			if seats.size()==3:
				driver.label.text = "Our first train    /    Click a window or press 1, 2, 3" if whole else FIRST_RIDE[pioneer-3][index]
		elif relief_base>=0:
			var name: String = g.service.TOWNS[relief_base]+(" thank-you train" if thanks>=0 else " relief coach")
			if trade_rank>=0: name = g.service.council.orders.shipment(relief_base,trade_rank)+" to "+g.service.TOWNS[trade_stop]
			if depot_loads: name = g.service.TOWNS[relief_base]+" shared depot"
			if return_goods: name = "Return coach to "+g.service.TOWNS[relief_base]
			if whole:
				driver.label.text = name+"    /    Choose 1, 2, 3 to hear the story"
				driver.report.text = g.service.council.winter.REWARDS[thanks] if thanks>=0 else "Triple local" if destinations.count(relief_base)==3 else "Two home to "+g.service.TOWNS[relief_base] if destinations.count(relief_base)==2 else "One home, two to "+g.service.TOWNS[destinations[0] if destinations[0]!=relief_base else destinations[1]]
			else:
				driver.label.text = exchange[index]
				driver.report.text = name+("    •    Next %d"%(index+2) if index<2 else "")
		elif whole and partners:
			driver.label.text = Pass.title(g.service.council)+"    /    Choose %d then %d to hear the conversation."%[pair[0]+1,pair[1]+1]
		elif partners and index in pair:
			driver.label.text = Pass.TALK[partners[0]][partners[1]][pair.find(index)]
			driver.report.text = Pass.title(g.service.council)+("    •    Reply on %d"%(pair[1]+1) if index==pair[0] else "    •    "+g.service.TOWNS[partners[1]])
		elif whole and pair:
			driver.label.text = "Ruby bench    /    Choose %d then %d to hear the conversation."%[pair[0]+1,pair[1]+1]
		elif index in pair:
			driver.label.text = BENCH[bench_town][seats[pair[0]][0]][pair.find(index)]
			driver.report.text = g.service.TOWNS[bench_town]+("    •    Reply on %d"%(pair[1]+1) if index==pair[0] else "    •    Ruby bench")
		elif not whole and seats[index].size()==3:
			driver.label.text = STAGE[seats[index][2]]
			driver.report.text = "Change at "+g.service.TOWNS[g.service.council.outings.stage_origin]
	if seal_button: show_seal(g.service.council)
	if request_button:
		request_button.show()
		request_label()
	if card_button and index==writer: driver.report.text = "M    Read my postcard"
	g.coach_view(1)
	g.distance = (1.19+.16*(seats.size()-1) if whole else 1.16)*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	if garden and inspecting:
		center -= .047
		g.pitch = .105
		g.distance = .49*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	if painting:
		g.pitch = .105
		g.distance = .37*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	elif dialogue and exchange and not inspecting:
		# Keep both listeners in frame when changing speakers.
		center = -.19
		g.distance = 1.47*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	if dialogue and not tour and voices.size()==2 and not inspecting:
		center = -.57+.19*(voices[0]+voices[1])
		g.distance = (1.29 if voices[1]-voices[0]==1 else 1.51)*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
		if bay_seats:
			driver.report.text += "    •    "+("Reply on %d"%(voices[1]+1) if not speaker else "Replay on %d"%(voices[0]+1))
	g.camera.near = g.distance-.17
	g.update_view()

func take_favor():
	var stop: int = driver.Favor.offer(driver)
	if stop<0: return
	var cab = driver
	leave()
	cab.favor = cab.Favor.new()
	cab.favor.begin(cab,stop)

func key(code: int):
	if code==KEY_F and favor_button:
		take_favor()
		return
	if special>=0 and not letter:
		if code==KEY_F:
			inspect_art()
			return
		if painting and code in [KEY_LEFT,KEY_RIGHT,KEY_ESCAPE]:
			if code==KEY_ESCAPE: look(chosen)
			else: inspect_art(posmod(chosen+(1 if code==KEY_RIGHT else -1),3))
			return
	if code==KEY_R:
		inspect_pin()
		return
	if reading_pin and not letter and not road and code in [KEY_LEFT,KEY_RIGHT]:
		if seats.size()>1: inspect_pin(posmod(chosen+(1 if code==KEY_RIGHT else -1),seats.size()))
		return
	if code==KEY_B or (code==KEY_ESCAPE and forecast and forecast.visible):
		compare_stamps()
		return
	if forecast and forecast.visible and code in [KEY_W,KEY_O]:
		forecast.change(self,code)
		return
	if code==KEY_M or (code==KEY_ESCAPE and letter):
		read_card()
		return
	if code==KEY_F and seal_button: choose_pass_stamp()
	elif code==KEY_F: request()
	if code==KEY_L: view_loan()
	if code==KEY_S or (code==KEY_ESCAPE and road): toggle_stage()
	elif code in [KEY_P,KEY_ESCAPE]: leave()
	elif code==KEY_3 and pact_button: talk()
	elif code-KEY_1 in range(seats.size()): seat_view(code-KEY_1)
	elif road and code in [KEY_LEFT,KEY_RIGHT]:
		# Include the wide view in both directions around the windows.
		var next := posmod(window+1+(1 if code==KEY_RIGHT else -1),road_rows.size()+1)-1
		seat_view(road_rows[next] if next>=0 else -1)
	elif code==KEY_LEFT: look(posmod(chosen-1,seats.size()) if chosen>=0 else seats.size()-1)
	elif code==KEY_RIGHT: look((chosen+1)%seats.size())

func leave():
	fold_card()
	close_road()
	var g = driver.game
	driver.spring_view = null
	if forecast:
		forecast.hide()
		forecast.queue_free()
	controls.hide()
	controls.queue_free()
	driver.offset_top = saved.top
	for node in instruments: node.show()
	driver.label.text = saved.caption
	driver.report.text = saved.detail
	g.camera.near = saved.near
	if saved.coach_shot>=0: g.coach_view(saved.coach_shot)
	else: g.engine_view()
	for prop in ["distance","yaw","pitch","follow","focus"]:
		g.set(prop,saved[prop])
	g.update_view()
	hide()
	queue_free()
