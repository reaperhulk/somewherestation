extends RefCounted

# Local X runs from tail to muzzle. The neck peg and the handler's
# shoulder turn together. Only the moving pieces need their poses kept.
const FEET := [Vector3(-1.,0,.76),Vector3(-2.4,.42,2.39),Vector3(-.38,0,2.74)]
const NAMES := ["Copper","Pear","Banjo"]
const TALES := [
	["Copper heard the pantry latch from across the canyon.","Marta says the fence is for snow. Copper thinks it’s a scratching post."],
	["Pear will pull two wagons for an apple.","Inés has counted the fruit twice. Pear is keeping quiet."],
	["Banjo waits for the applause before taking a bow.","Mr. Bell has offered Banjo a part. The fee is two apples a night."]
]
const LEATHER := "49261b"
const MANE := "301f1b"
const SAND := "eed4a6"
const PEG := Vector3(.257,.626,0)
const DURATION := 2.45
var neck := []
var sleeve := []
var pivot: Vector3
var apple: int
var fruit: Transform3D
var time := 0.
var bites := 0

func build(m,p: Vector3,town: int):
	var hide: String = ["a6542b","867064","714132"][town]
	var cloth: String = ["18514a","8f2d22","233d67"][town]
	# Carved hindquarters, shoulders and belly.
	m.part(p+Vector3(0,.568,0),Vector3(.87,.382,.341),hide,Vector3.ZERO,2)
	for end in [-1,1]:
		var x: float = .273*end
		m.part(p+Vector3(x,.568,0),Vector3(.359,.403,.354),hide,Vector3.ZERO,2)
		for side in [-1,1]:
			var leg := p+Vector3(x+.034*side,0,.092*side)
			var knee := leg+Vector3(-.044 if end<0 else .018,.255,0)
			m.strut(leg+Vector3(0,.525,0),knee,.09,hide,0)
			m.strut(knee,leg+Vector3.UP*.072,.064,LEATHER,0)
			m.part(leg+Vector3.UP*.115,Vector3(.079,.08,.079),SAND,Vector3.ZERO,1)
			m.part(leg+Vector3(.014,.044,0),Vector3(.121,.086,.098),MANE,Vector3(0,0,-.07),1)
	m.strut(p+Vector3(-.371,.645,0),p+Vector3(-.506,.336,0),.05,MANE,0)
	m.part(p+Vector3(-.527,.293,0),Vector3(.076,.227,.081),MANE,Vector3(0,0,.26),2)
	# The rounded paint batch receives light only. A recessed wooden core
	# keeps the body shadow with the legs, even in the distance.
	m.part(p+Vector3(0,.571,0),Vector3(.601,.215,.183),hide)
	# Striped wool pad, cinch, two leather pockets and brass buckles.
	m.part(p+Vector3(0,.736,0),Vector3(.38,.069,.357),cloth)
	for side in [-1,1]:
		var pad := p+Vector3(0,.626,.178*side)
		m.part(pad,Vector3(.378,.27,.032),cloth)
		for y in [-.091,.082]: m.part(pad+Vector3(0,y,.018*side),Vector3(.379,.018,.008),SAND,Vector3.ZERO,5)
		m.part(pad+Vector3(.116,-.06,.026*side),Vector3(.044,.325,.023),LEATHER,Vector3.ZERO,5)
		m.part(pad+Vector3(.116,-.095,.042*side),Vector3(.063,.055,.012),m.BRASS,Vector3.ZERO,5)
		m.part(pad+Vector3(-.055,-.047,.043*side),Vector3(.21,.195,.088),"904421")
		m.part(pad+Vector3(-.055,.006,.092*side),Vector3(.222,.104,.023),"c06e38",Vector3.ZERO,5)
		m.part(pad+Vector3(-.055,-.029,.11*side),Vector3(.043,.04,.018),m.BRASS,Vector3.ZERO,5)
	pivot = p+PEG
	var starts := []
	for group in m.groups: starts.append(group.size())
	m.part(p+Vector3(.343,.764,0),Vector3(.248,.51,.252),hide,Vector3(0,0,-.49),2)
	m.part(p+Vector3(.244,.862,0),Vector3(.084,.351,.092),MANE,Vector3(0,0,-.51),2)
	m.part(p+Vector3(.485,.941,0),Vector3(.325,.301,.264),hide,Vector3(0,0,-.42),2)
	m.part(p+Vector3(.598,.862,0),Vector3(.327,.191,.186),hide,Vector3(0,0,-.61),2)
	m.part(p+Vector3(.698,.784,0),Vector3(.19,.164,.191),SAND,Vector3(0,0,-.49),2)
	m.part(p+Vector3(.647,.831,0),Vector3(.206,.043,.203),LEATHER,Vector3(0,0,.96),1)
	for side in [-1,1]:
		var ear := p+Vector3(.402,1.135,.083*side)
		var tilt := Vector3(.27*side,0,.26+.31*side)
		m.part(ear,Vector3(.09,.298,.084),MANE,tilt,2)
		m.part(ear+Vector3(.023,.004,.022*side),Vector3(.057,.225,.046),"d29169",tilt,2)
		m.part(p+Vector3(.535,.966,.124*side),Vector3(.055,.059,.027),MANE,Vector3.ZERO,2)
		m.part(p+Vector3(.544,.978,.138*side),Vector3.ONE*.013,"ffedcc",Vector3.ZERO,2)
		m.part(p+Vector3(.748,.787,.072*side),Vector3(.042,.024,.021),LEATHER,Vector3.ZERO,2)
		m.part(p+Vector3(.547,.873,.114*side),Vector3(.244,.027,.024),LEATHER,Vector3(0,0,-.382),5)
		m.part(p+Vector3(.446,.953,.129*side),Vector3(.034,.189,.022),LEATHER,Vector3(0,0,-.163),5)
		m.part(p+Vector3(.456,.902,.148*side),Vector3(.057,.02,.057),m.BRASS,Vector3(PI/2,0,0),1)
	for shape in starts.size():
		for i in range(starts[shape],m.groups[shape].size()):
			neck.append([shape,i,m.groups[shape][i][0]])
	var arms := []
	m.rancher(p+Vector3(1.176,0,-.078),arms)
	sleeve = arms[0]
	apple = m.groups[2].size()
	m.part(sleeve[3].origin+Vector3(-.018,.053,.025),Vector3.ONE*.099,"d72f16",Vector3.ZERO,2)
	fruit = m.groups[2].back()[0]

func feed() -> bool:
	if time>0.: return false
	time = DURATION
	bites += 1
	return true

func advance(m,delta: float):
	time = maxf(0.,time-delta)
	var t := DURATION-time
	var lean := smoothstep(.14,.96,t)*(1.-smoothstep(1.53,2.37,t))
	var turn := Basis(Vector3.BACK,-.442*lean+.028*lean*sin(17.*t))
	var pose := Transform3D(turn,pivot-turn*pivot)
	for part in neck: m.batches[part[0]].set_instance_transform(part[1],pose*part[2])
	var lift := smoothstep(0.,.81,t)*(1.-smoothstep(1.4,2.19,t))
	var shoulder: Vector3 = sleeve[1]*Vector3(0,.5,0)
	turn = Basis(Vector3.BACK,-.735*lift)
	pose = Transform3D(turn,shoulder-turn*shoulder)
	m.batches[1].set_instance_transform(sleeve[0],pose*sleeve[1])
	m.batches[2].set_instance_transform(sleeve[2],pose*sleeve[3])
	var snack: Transform3D = pose*fruit
	snack.basis = snack.basis.scaled(Vector3.ONE*(1.-smoothstep(1.,1.38,t)+smoothstep(2.2,DURATION,t)))
	m.batches[2].set_instance_transform(apple,snack)
