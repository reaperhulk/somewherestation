extends "res://flatcar.gd"

const SINGLE := ["iron","food","hand"]
const UNITS := ["iron","food","hands"]
const MASS := [.033,.021,.014]
var trade := -1
var loan := -1
var bay_owner := -1
var stage := -1
var stage_units := 0
var origin := -1
var supplier := -1
var founders := []
var wagon_number := 0
var star_supply := -1
var first_call := -1
var first_units := 0
var called := -1
var called_units := 1
var units := 0
var manifest := [0,0,0]
var slots := []
var source := "Yard"
var places := []
var arms := []
var waving := false
var raised := 0
var small_load := false
var fine_trim := []
var wide_count := 0
var fine_boxes: MultiMesh
var plain_boxes: MultiMesh
var body: MultiMeshInstance3D
var details: MultiMeshInstance3D

func title() -> String:
	var items := []
	for i in 3:
		if manifest[i]: items.append("%d "%manifest[i]+(SINGLE[i] if manifest[i]==1 else UNITS[i]))
	return " · ".join(items)

func weight() -> float:
	var mass := 1.06
	for i in 3: mass += MASS[i]*manifest[i]
	return mass

# Each bay models a share of the manifest. Reserve one for every type,
# then split the busiest bay until every unit is shown or the deck is full.
static func bays(loads: Array) -> Array:
	var used := [0,0,0]
	for i in 3: used[i] = int(loads[i]>0)
	for bay in range(used[0]+used[1]+used[2],6):
		var next := -1
		for i in 3:
			if used[i]>=loads[i]: continue
			if next<0 or loads[i]*used[next]>loads[next]*used[i]: next = i
		if next<0: break
		used[next] += 1
	var result := []
	for i in 3:
		for j in used[i]: result.append(i)
	return result

func build(town: int,amount: int,extra := [],label := "Yard",partner := -1,quantity := 0,partners := [],plan = null):
	founders = partners
	supplier = partner
	units = quantity
	origin = town
	source = label
	if extra: manifest = extra.duplicate()
	manifest[town] += amount
	count = manifest[0]+manifest[1]+manifest[2]
	slots = bays(manifest)
	deck(LIVERY[town])
	brake_wheel()
	var frame: Array = groups[0].duplicate()
	if supplier>=0: supplier_plate()
	if founders: shift_plate()
	if plan and plan.reward()>=0: packing_plate(plan)
	if trade>=0: trade_plate()
	if stage>=0 or loan>=0: stage_plate()
	for i in slots.size():
		var p := Vector3(-.214+(i-(slots.size()-1)*.5)*.418,.87,0)
		places.append(p)
		match slots[i]:
			0: billet(p)
			1: harvest(p,i)
			2: hands(p,i)
	# Keep tiny leaves and buttons at the end of the round batch.
	# Changing the visible prefix keeps all waving hand indices stable.
	wide_count = groups[2].size()
	groups[2].append_array(fine_trim)
	fine_trim.clear()
	running_parts()
	finish(true)
	for child in get_children():
		if child.multimesh==batches[0]: body = child
		if child.multimesh==batches.get(HEAD): details = child
		if child.multimesh==batches.get(2):
			# This batch includes heads and fruit. Keep it at all scales.
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	build_small(frame)

# The underframe, rails and drawbar occupy identical slots on both bodies.
# Preserve the visible tops of the load and omit hidden slats and rail webs.
func build_small(frame: Array):
	fine_boxes = batches[0]

	groups[0] = frame
	for i in places.size():
		var p: Vector3 = places[i]
		if slots[i]==0:
			part(p+Vector3.UP*.233,Vector3(.362,.352,.776),"50525b",Vector3.ZERO,0,2)
			for x in [-.092,.092]:
				part(p+Vector3(x,.41,0),Vector3(.107,.036,.776),"898583",Vector3.ZERO,0,2)
			for z in [-.23,.23]:
				part(p+Vector3(0,.434,z),Vector3(.386,.014,.045),"ad6c32",Vector3.ZERO,0,2)
		elif slots[i]==1:
			part(p+Vector3.UP*.16,Vector3(.38,.32,.796),"b1743f")
			for side in [-1,1]:
				part(p+Vector3(.179*side,.357,0),Vector3(.027,.086,.754),"c88a4d")
	plain_boxes = MultiMesh.new()
	plain_boxes.transform_format = MultiMesh.TRANSFORM_3D
	plain_boxes.use_colors = true
	plain_boxes.use_custom_data = true
	plain_boxes.mesh = fine_boxes.mesh
	plain_boxes.instance_count = groups[0].size()
	for i in groups[0].size():
		var item: Array = groups[0][i]
		plain_boxes.set_instance_transform(i,item[0])
		plain_boxes.set_instance_color(i,item[1])
		plain_boxes.set_instance_custom_data(i,item[2])
	groups[0].clear()
	prepare_small()

# A .136 apple spans less than four internal pixels at the transition.
# Restore the full batch before the truck detail switches back on.
func select_detail(depth: float,pixels: float):
	var small := depth*(34. if small_load else 28.)>pixels
	if small and small_load: return
	if small!=small_load:
		small_load = small
		var next := plain_boxes if small else fine_boxes
		next.set_instance_transform(drawbar,link_pose)
		body.multimesh = next
		batches[0] = next
		batches[1].mesh = small_drum if small else part_mesh(1)
		if batches.has(2):
			batches[2].mesh = small_round if small else part_mesh(2)
			batches[2].visible_instance_count = wide_count if small else -1
		if details: details.visible = not small
	# Apply truck culling to the detailed body even when entering both
	# ranges in a single frame. Its count is restored on a direct zoom.
	if small:
		fine_boxes.visible_instance_count = simple.x
		batches[1].visible_instance_count = simple.y
		reduced = true
	else:
		super.select_detail(depth,pixels)

# The board bridges the two side rails between the middle stakes.
# Batch with the load so the lettering-scale detail drops at a distance.
# Left bay, clear of the supplier and founders’ boards. Two enamel
# fields carry a brass arrow from the outgoing town to the return load.
func trade_plate():
	for side in [-1,1]:
		var p := Vector3(-1.112,1.054,.503*side)
		var out: Vector3 = Vector3.BACK*side
		# Peddlers can share a through train with a guild delivery.
		if star_supply>=0:
			p.y = 1.454
			for x in [-.224,.224]:
				part(Vector3(p.x+x,1.307,p.z),Vector3(.036,.076,.024),WOOD)
		part(p,Vector3(.62,.277,.028),BRASS)
		for j in 2:
			var town := trade/3 if j==0 else trade%3
			part(p+out*.018+Vector3(.145*(2*j-1)*side,0,0),Vector3(.289,.244,.012),LIVERY[town])
		part(p+out*.031,Vector3(.36,.041,.014),"ffe49c")
		for sign_y in [-1,1]:
			part(p+out*.04+Vector3(.124*side,.042*sign_y,0),Vector3(.152,.038,.01),"ffe49c",Vector3(0,0,-side*sign_y*.65))

# A gilt coach wheel between the central stakes. If a contract already
# occupies the rail, hang the stage sign just above it on two brackets.
func stage_plate():
	for side in [-1,1]:
		var p := Vector3(-.185,1.037,.505*side)
		var out := Vector3(0,0,side)
		if supplier>=0:
			p.y += .311
			for x in [-.32,.32]:
				part(p+Vector3(x,-.167,0),Vector3(.03,.1,.018),BRASS)
		part(p,Vector3(.82,.278,.028),BRASS)
		if loan>=0:
			# Two interlocking brass links over the lender and sender's enamel.
			for sign_x in [-1,1]:
				var tint: String = LIVERY[bay_owner if sign_x<0 else loan]
				part(p+Vector3(.197*sign_x*side,0,0)+out*.017,Vector3(.394,.247,.011),tint)
				var center: Vector3 = p+Vector3(.095*sign_x,0,0)+out*(.034+.006*sign_x)
				for k in [-1,1]:
					part(center+Vector3(0,.063*k,0),Vector3(.23,.025,.01),"ffe4a5")
					part(center+Vector3(.126*k,0,0),Vector3(.024,.117,.01),"ffe4a5")
				part(p+Vector3(.311*sign_x,0,0)+out*.029,Vector3(.065,.065,.011),"ffe4a5",Vector3(0,0,PI/4))
			continue
		part(p+out*.017,Vector3(.788,.247,.011),LIVERY[stage])
		for i in 16:
			var a := TAU*i/16.
			var rim := Vector3.RIGHT.rotated(Vector3.BACK,a)*.102
			part(p+rim+out*.029,Vector3(.018,.042,.012),"ffdf88",Vector3(0,0,a))
			if i<4:
				part(p+out*(.027+i*.003),Vector3(.197,.012,.006),"ffe9ab",Vector3(0,0,2*a))
		part(p+out*.041,Vector3(.048,.048,.008),BRASS,Vector3(0,0,PI/4))
		for i in stage_units:
			var x := (.18+.083*(i/2))*(1 if i%2 else -1)
			part(p+Vector3(x,0,0)+out*.029,Vector3(.056,.056,.011),"ffe4a5",Vector3(0,0,PI/4))

func supplier_plate():
	for side in [-1,1]:
		var p := Vector3(-.185,1.037,side*.503)
		part(p,Vector3(.82,.274,.028),BRASS)
		part(p+Vector3(0,0,side*.018),Vector3(.79,.244,.012),LIVERY[supplier])
		for i in units:
			var mark := p+Vector3(.206*(i-(units-1)*.5),0,.030*side)
			part(mark,Vector3(.129,.129,.014),"ffe3a1",Vector3(0,0,PI/4))
			part(mark+Vector3(0,0,.009*side),Vector3(.057,.057,.008),LIVERY[supplier],Vector3(0,0,PI/4))
		for x in [-.357,.357]:
			part(p+Vector3(x,0,.03*side),Vector3(.028,.028,.014),BRASS)

func shift_name() -> String:
	return "Guild" if founders[0]==founders[1] else "Co-op"

# Leave the supplier board between the middle stakes. This smaller
# enamel sign hangs in the bay beside the handbrake. All its parts
# disappear together with the fine load when the train is far away.
func shift_plate():
	for side in [-1,1]:
		if wagon_number:
			var plate := Vector3(.71,.735,.588*side)
			part(plate,Vector3(.291,.165,.014),BRASS)
			part(plate+Vector3(0,0,.01*side),Vector3(.267,.141,.009),"102932")
			for x in [-.106,.106]:
				part(plate+Vector3(x,0,.017*side),Vector3(.013,.013,.006),BRASS)
			# Mirror the stroke positions on the far side.
			for k in 7:
				if not preload("res://winter_loads.gd").DIGITS[wagon_number-1]&(1<<k): continue
				var bar := k%3==0
				var x: float = 0. if bar or wagon_number==1 else (-.032 if k%3==1 else .032)*side
				var y := .05-k*.05/3. if bar else (.025 if k<3 else -.025)
				part(plate+Vector3(x,y,.017*side),Vector3(.083,.018,.006) if bar else Vector3(.019,.051,.006),"fff3cd")
		var p := Vector3(.71,1.037,.503*side)
		var out: Vector3 = Vector3.BACK*side
		part(p,Vector3(.62,.284,.028),BRASS)
		part(p+out*.018,Vector3(.59,.254,.012),"271e1c")
		for half in 2:
			var sign_x := 2*half-1
			part(p+Vector3(.143*sign_x,0,.026*side),Vector3(.284,.233,.008),LIVERY[founders[half]])
			for y in [-.078,.078]:
				part(p+Vector3(.255*sign_x,y,.032*side),Vector3(.016,.016,.006),BRASS)
			if founders[0]==founders[1]:
				# Crossed smiths’ hammers.
				var angle := .88*sign_x
				var pivot := p+out*(.036+.009*half)
				part(pivot,Vector3(.029,.263,.008),"ffdb89",Vector3(0,0,angle))
				part(pivot+Vector3(0,.114,0).rotated(Vector3.BACK,angle),Vector3(.129,.049,.009),"fff0c4",Vector3(0,0,angle))
			else:
				# Two chain links, with the upper and lower crossings reversed.
				for k in 12:
					var angle := k*TAU/12.
					var center := p+Vector3(.068*sign_x,0,(.037+(.005 if k<6 else -.005)*sign_x)*side)
					var offset := Vector3(.086,0,0).rotated(Vector3.BACK,angle)
					part(center+offset,Vector3(.024,.05,.007),"ffe6a0" if half==0 else "fffcda",Vector3(0,0,angle))

# Read left to right on either side of the train. The dark gaps outline
# each separate piece, even when neighboring loads share a livery.
func packing_plate(plan):
	star_supply = plan.reward()
	for side in [-1,1]:
		var p := Vector3(-1.11,1.074,.508*side)
		var out := Vector3(0,0,side)
		part(p,Vector3(.616,.424,.035),BRASS)
		part(p+out*.021,Vector3(.59,.398,.011),"251c18")
		for m in plan.moves:
			var paint: String = plan.PAINT[plan.owner(m)]
			for i in 24:
				if not m&(1<<i): continue
				var cell := p+Vector3((i%6-2.5)*side,1.5-i/6,0)*.095+out*.032
				var right := .016 if i%6<5 and m&(2<<i) else 0.
				var down := .016 if m&(64<<i) else 0.
				part(cell+Vector3(right*side,-down,0)*.5,Vector3(.079+right,.079+down,.012),paint)
				if plan.star&(1<<i):
					for k in 4:
						part(cell+out*(.009+k*.004),Vector3(.022,.089,.005),"fff0a4",Vector3(0,0,k*PI/4))
		for i in 24:
			if plan.floor_mask&(1<<i): continue
			var blank := p+Vector3((i%6-2.5)*side,1.5-i/6,0)*.095+out*.032
			for angle in [-.785,.785]:
				part(blank,Vector3(.015,.09,.01),BRASS,Vector3(0,0,angle))

func gold_supply() -> int:
	return origin if called<0 else called

# A handoff banks the first crew's offer. All contributions remain
# conditional on the same precise stop, including a packing star.
func gold_goods(supply := -1,amount := 1) -> Array:
	var goods := [0,0,0]
	if supply<0:
		supply = gold_supply()
		amount = called_units
	goods[supply] += amount
	if first_call>=0: goods[first_call] += first_units
	if star_supply>=0: goods[star_supply] += 1
	return goods

func gold_load(supply := -1,amount := 1) -> String:
	var goods := gold_goods(supply,amount)
	var parts := []
	for i in [first_call,gold_supply() if supply<0 else supply,star_supply]:
		if i<0 or not goods[i]: continue
		parts.append("+%d "%goods[i]+(SINGLE[i] if goods[i]==1 else UNITS[i]))
		goods[i] = 0
	return " ".join(parts)

func billet(p: Vector3):
	# Paired iron sections strapped to oak sleepers.
	for z in [-.264,.264]:
		part(p+Vector3(0,.046,z),Vector3(.384,.092,.098),WOOD)
	for i in 2:
		var axis := p+Vector3((i-.5)*.184,.092,0)
		for j in 2:
			var start := axis+Vector3.UP*.168*j
			part(start+Vector3.UP*.015,Vector3(.172,.03,.776),"373e48",Vector3.ZERO,0,2)
			part(start+Vector3.UP*.086,Vector3(.041,.116,.776),"535867",Vector3.ZERO,0,2)
			part(start+Vector3.UP*.15,Vector3(.107,.036,.776),"898583",Vector3.ZERO,0,2)
	for z in [-.23,.23]:
		part(p+Vector3(0,.434,z),Vector3(.386,.014,.045),"ad6c32",Vector3.ZERO,0,2)
		for side in [-1,1]:
			part(p+Vector3(.191*side,.255,z),Vector3(.015,.359,.045),"ad6c32",Vector3.ZERO,0,2)

func harvest(p: Vector3,i: int):
	part(p+Vector3.UP*.159,Vector3(.36,.318,.738),"754323")
	for side in [-1,1]:
		for row in 4:
			part(p+Vector3(side*.179,.054+.101*row,0),Vector3(.027,.086,.754),"c88a4d",Vector3.ZERO,0,DECKING,2)
			part(p+Vector3(0,.054+.101*row,side*.388),Vector3(.387,.086,.025),"b1743f")
		for end in [-1,1]:
			part(p+Vector3(side*.144,.206,end*.343),Vector3(.045,.412,.052),WOOD)
	for j in 10:
		var at := p+Vector3((j%2-.5)*.151,.379+.015*sin(4*i+j),(j/2-2)*.138)
		part(at,Vector3(.136,.137,.134),["ac271a","d64613","ebb341","98963d"][(j+i)%4],Vector3.ZERO,2)
		if (j+i)%3==0:
			part(at+Vector3(.027,.068,0),Vector3(.084,.019,.044),"567533",Vector3(0,.7*j,.38),2)
			fine_trim.append(groups[2].pop_back())

func hands(p: Vector3,i: int):
	var coat: String = ["284b71","a83d28","36735b","564049","aa762e","284754"][i]
	var hat: String = ["d7ac67","653823","ddbe8c"][i%3]
	var skin: String = ["b87550","81462f","dc9768"][i%3]
	var size := .80+.043*(i%3)
	var seat := p+Vector3(0,0,-.10)
	var marks := []
	figure(seat,coat,hat,skin,size,false,"38221d",marks)
	var shoulder := seat+Vector3(-.145,.673,-.014)*size
	arms.append([shoulder,marks[0]])
	for side in [-1,1]:
		part(seat+Vector3(side*.046,.652,.111)*size,Vector3(.087,.065,.023)*size,"f2d49d",Vector3(0,0,side*.47),0)
	for j in 3:
		part(seat+Vector3(0,.427+.071*j,.115)*size,Vector3(.023,.023,.014),BRASS,Vector3.ZERO,2)
		fine_trim.append(groups[2].pop_back())

# Stagger the painted arms by distance from the platform. Returning the
# arms to rest once avoids updating the batches for the rest of the trip.
func greet(metres: float,eye: Vector3) -> int:
	var active := metres>0. and metres<14. and eye.distance_squared_to(position)<225.
	if not active and not waving: return 0
	waving = active
	var updates := 0
	for i in arms.size():
		var pivot: Vector3 = arms[i][0]
		var parts: Array = arms[i][1]
		var t := metres-i*.54
		var amount := smoothstep(0.,2.8,t)*(1.-smoothstep(8.,11.,t)) if active else 0.
		# Each arm waits its turn and settles independently. Restore the
		# original transforms only on the first frame back at rest.
		if amount>0.: raised |= 1<<i
		elif raised&(1<<i): raised &= ~(1<<i)
		else: continue
		updates += 2
		var tilt := Basis(Vector3.RIGHT,(-2.08+.31*cos(t*1.7))*amount)
		var move := Transform3D(tilt,pivot-tilt*pivot)
		batches[1].set_instance_transform(parts[0],move*parts[1])
		batches[2].set_instance_transform(parts[2],move*parts[3])
	return updates
