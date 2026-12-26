extends "res://model.gd"

# A shallow carved display fits between the glass and the roof overhang.
# The fixed windows at the end of the coach clear both sliding doors.
const COATS := ["377078","af5036","253b48","426e84","34483a","b16b30","734559","378285","293a58"]
const HATS := ["bf7b3e","e6ad52","50413b","ffebc6","885532","403535","dfa157","f5c878","392623"]

# Carve the same traveler when a train party changes to the stage.
static func passenger(model,start: Vector3,size: float,city: int,style: int,sleeves: Array):
	var hair: String = ["37211b","5b3021","9c6231"][style]
	model.figure(start,COATS[3*city+style],HATS[3*city+style],["a56538","e5a36d","ce8860"][style],size,false,hair,sleeves,true)
	model.tailor(start,size,hair,style)

var arm := []
var phase := 0.
var glow: OmniLight3D

func illuminate():
	if not glow:
		glow = OmniLight3D.new()
		add_child(glow)
		glow.position = Vector3(.76,1.63,.99)
		glow.omni_range = .94
		glow.light_color = Color("ffe1c2")
		glow.light_energy = .32
	glow.show()

func mount(index: int,kind: int):
	if kind!=1:
		portrait(index)
		frame(.57)
		part(Vector3(.57,1.296,.612),Vector3(.268,.087,.012),"752b21")
		part(Vector3(.57,1.336,.618),Vector3(.266,.007,.004),BRASS)
		for k in 3: part(Vector3(.55,1.369+.032*k,.601),Vector3.ONE*.013,BRASS,Vector3.ZERO,2)
	if kind!=0:
		frame(.95)
		cargo(index)
	finish(true)
	wave(0.)
	for node in get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 14.

func frame(x: float):
	part(Vector3(x,1.48,.549),Vector3(.273,.454,.008),"30222a")
	for side in [-1,1]:
		part(Vector3(x+.144*side,1.48,.582),Vector3(.022,.464,.071),"652e1b")
		part(Vector3(x+.142*side,1.48,.62),Vector3(.009,.456,.006),BRASS)
		part(Vector3(x,1.48+.226*side,.582),Vector3(.304,.022,.079),"84391c")
		part(Vector3(x,1.48+.222*side,.622),Vector3(.293,.007,.004),BRASS)
		part(Vector3(x+.113*side,1.631,.564),Vector3(.031,.15,.012),"96322b",Vector3(0,0,-.19*side))

func portrait(i: int):
	var skin: String = ["d99158","b77046","ecae77"][i%3]
	var hair: String = ["392320","5b3225","d3baa0"][i%3]
	var feet := Vector3(.548,1.126,0)
	# Keep the head, hat and tailored shoulders. The seat hides the legs.
	var sleeves := []
	figure(feet,COATS[i],HATS[i],skin,.555,false,hair,sleeves,true)
	tailor(feet,.555,hair,[0,1,1,2,1,1,0,2,1][i])
	for shape in groups.size():
		var pieces: Array = groups[shape]
		for j in range(pieces.size()-1,-1,-1):
			var tr: Transform3D = pieces[j][0]
			if shape!=HEAD and tr.origin.y<1.305:
				pieces.remove_at(j)
				continue
		for j in pieces.size():
			var tr: Transform3D = pieces[j][0]
			if shape==1 and tr==sleeves[1][1]: arm = [j,tr]
			if shape==2 and tr==sleeves[1][3]: arm.append_array([j,tr])
	# Keep the carved features within the depth of the sash.
	for shape in groups.size():
		for piece in groups[shape]: piece[0] = relief(piece[0])

func relief(tr: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(1,1,.24)),Vector3(0,0,.583))*tr

func wave(delta: float):
	if not arm: return
	phase += delta
	pose_arm(arm,2.99+.096*sin(phase*7.))

func pose_arm(limb: Array,angle: float):
	var shoulder: Vector3 = limb[1]*Vector3(0,.5,0)
	var turn := Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,-.36)
	var pose := Transform3D(turn,shoulder-turn*shoulder)
	batches[1].set_instance_transform(limb[0],relief(pose*limb[1].scaled_local(Vector3(1,.73,1)).translated(Vector3.UP*.024)))
	batches[2].set_instance_transform(limb[2],relief(pose*limb[3].translated(Vector3.UP*.048)))

func cargo(i: int):
	var p := Vector3(.95,1.272,.581)
	for y in 3:
		part(p+Vector3(0,.022+.046*y,0),Vector3(.248,.043,.05),"b46c32")
	for side in [-1,1]:
		part(p+Vector3(.097*side,.069,.027),Vector3(.024,.14,.009),"e4aa5e")
		for y in [.017,.119]:
			part(p+Vector3(.097*side,y,.033),Vector3.ONE*.008,IRON,Vector3.ZERO,2)
	p.y += .136
	match i:
		0:
			for row in 3:
				for col in 5:
					part(p+Vector3(.038*(col-2),.021+.043*row,0),Vector3(.033,.038,.042),"aea99d" if (col+row)%2 else "615354")
		1:
			part(p+Vector3(0,.091,0),Vector3(.214,.182,.021),"bb6736")
			for k in 7:
				part(p+Vector3(0,.026+.022*k,.014),Vector3(.176,.006,.004),BRASS,Vector3(0,0,.09*sin(k)))
		2:
			for side in [-1,1]: part(p+Vector3(.087*side,.089,0),Vector3(.021,.18,.042),"70747a")
			for y in [.035,.091,.18]: part(p+Vector3(0,y,0),Vector3(.21,.022,.046),"60676e")
			part(p+Vector3(0,.059,0),Vector3(.16,.028,.042),"ecd09b")
			part(p+Vector3(0,.15,0),Vector3(.022,.131,.022),BRASS,Vector3.ZERO,1)
			part(p+Vector3(0,.214,0),Vector3(.14,.011,.015),BRASS)
		3,4,8:
			for k in 3:
				var at := p+Vector3((k-1)*.078,0,0)
				if i==3:
					# Open, flared lamp glasses nest in a rack of straw.
					part(at+Vector3(0,.104,0),Vector3(.047,.194,.04),"92b9bb",Vector3.ZERO,1)
					part(at+Vector3(0,.053,0),Vector3(.074,.089,.058),"b4d9d6",Vector3.ZERO,2)
					for h in [.011,.198]: part(at+Vector3(0,h,0),Vector3(.057,.008,.044),"fbefd1",Vector3.ZERO,1)
					part(at+Vector3(.012,.139,.018),Vector3(.006,.086,.003),"f6fff9")
					continue
				var tint := "498e83" if i==4 else "9e4b22"
				part(at+Vector3(0,.067,0),Vector3(.066,.134,.052),tint,Vector3.ZERO,1)
				part(at+Vector3(0,.13,0),Vector3(.066,.054,.052),tint,Vector3.ZERO,2)
				part(at+Vector3(0,.163,0),Vector3(.033,.052,.032),tint,Vector3.ZERO,1)
				part(at+Vector3(0,.189,0),Vector3(.041,.013,.039),BRASS,Vector3.ZERO,1)
				if i==8:
					part(at+Vector3(.021,.149,0),Vector3(.025,.031,.012),tint,Vector3.ZERO,2)
					part(at+Vector3(.021,.149,.006),Vector3(.011,.017,.004),"412b2a",Vector3.ZERO,2)
				part(at+Vector3(0,.064,.026),Vector3(.041,.041,.004),"ffe6ae")
		5:
			part(p+Vector3(0,.111,0),Vector3(.219,.219,.041),BRASS,Vector3.ZERO,2)
			part(p+Vector3(0,.111,.022),Vector3(.173,.173,.022),"ffe5a9",Vector3.ZERO,2)
		6,7:
			for row in 3:
				for col in 4-row:
					var at := p+Vector3((col-1.5+row*.5)*.057,.026+.051*row,0)
					part(at,Vector3(.057,.056,.051),"c7c53e" if i==6 else "fb803b",Vector3.ZERO,2)
					part(at+Vector3(.008,.027,0),Vector3(.029,.015,.023),"487235",Vector3(0,0,.5),2)
