extends RefCounted

# A relief above the freight bills. All cuts share the existing trim batch.
const SPACE := 32
const CREAM := "ffe6ac"
const SHADOW := "48211b"
const RED := "c13421"
const HONEY := "ffb632"
const NAMES := ["Open book","Ripe peach","Foundry bell","Supper table","Orchard moon","Steel bridge","River lantern","Printing press","Velvet seat"]
const AFTER := [
	"Each new apprentice signs the last page of the directory. Nell has already sewn in a second page.",
	"The foreman planted his peach pit by the water barrel. The night shift takes turns watering it.",
	"The company rings the little bell twice before a show. Across town, the foundry answers once.",
	"On Sundays the packers put the long tables out by the tracks. There’s always a place for the train crew.",
	"The painted moon stayed in the pear tree. Now it marks the turn for the orchard road.",
	"They named the bridge after the first woman across. Ada’s name is stamped on both ends.",
	"Every Friday the children float a new light. The ferryman catches the jars at the bend.",
	"The press sits in the box office now. The youngest players print a penny paper between shows.",
	"The fruit sellers have a standing invitation. Their seats cost one basket for the whole company."
]
var site
var point: Vector3

func cut(x: float,y: float,width: float,height: float,color: String,layer := 0,angle := 0.):
	site.part(point+Vector3(x,y,.025+layer*.019),Vector3(width,height,.052 if layer==0 else .021),color,Vector3(0,0,angle))

func build(model,job: int,gold: bool):
	site = model
	point = site.pair_sign.get_center()+Vector3(0,.23,0)
	site.crest = AABB(point+Vector3(-.43,.001,-.035),Vector3(.86,.406,.17))
	var edge: String = site.BRASS if gold else "a9663e"
	cut(0,.025,.87,.066,edge)
	cut(0,.07,.67,.035,SHADOW)
	for side in [-1,1]:
		cut(side*.29,.106,.19,.039,edge,0,.54*side)
		cut(side*.367,.159,.065,.065,CREAM if gold else RED,1,PI/4)
		if gold: cut(side*.253,.058,.046,.046,HONEY,2,PI/4)
	match job-12:
		0:
			for side in [-1,1]:
				cut(.12*side,.19,.244,.243,RED,0,.16*side)
				cut(.11*side,.202,.204,.211,CREAM,1,.16*side)
				for h in [.17,.228,.27]: cut(.111*side,h,.138,.013,SHADOW,2,.16*side)
			cut(.024,.115,.026,.105,RED,3)
		1:
			cut(0,.186,.184,.25,"ac391a")
			for side in [-1,1]:
				var flesh := "ff9f30" if side<0 else "ed5621"
				cut(side*.062,.19,.121,.228,flesh,1)
				cut(side*.134,.208,.029,.144,flesh,1)
				cut(side*.089,.213,.114,.159,flesh,2,.53*side)
				cut(side*.067,.292,.074,.057,flesh,2)
			cut(-.09,.256,.055,.023,CREAM,3,.69)
			cut(.019,.322,.028,.105,SHADOW,1,-.39)
			cut(.092,.355,.146,.053,"59952e",2,.31)
			cut(.088,.363,.099,.016,"c0cf46",3,.31)
		2:
			cut(0,.279,.073,.221,edge)
			cut(0,.215,.24,.192,HONEY,1)
			for side in [-1,1]: cut(side*.116,.197,.058,.167,HONEY,1,.25*side)
			cut(0,.122,.384,.05,edge,2)
			cut(0,.084,.062,.064,HONEY,1,PI/4)
			cut(-.075,.224,.028,.128,CREAM,2,-.15)
		3:
			for side in [-1,1]:
				cut(side*.164,.139,.04,.187,SHADOW,0,side*.13)
				cut(side*.166,.286,.068,.085,RED,1)
				cut(side*.166,.346,.033,.048,HONEY,1,PI/4)
			cut(0,.222,.475,.061,CREAM,1)
			cut(0,.175,.214,.15,RED,2)
			cut(0,.137,.196,.021,CREAM,3)
			cut(0,.274,.164,.038,HONEY,2)
		4:
			cut(-.022,.214,.262,.255,HONEY,0,PI/4)
			cut(-.026,.214,.302,.293,HONEY,1)
			cut(.034,.241,.204,.211,site.PINE,2,PI/4)
			cut(.03,.246,.226,.247,site.PINE,3)
			cut(.047,.251,.074,.074,CREAM,4,PI/4)
		5:
			for side in [-1,1]:
				cut(side*.192,.159,.053,.216,SHADOW)
				cut(side*.118,.252,.302,.046,CREAM,1,-.563*side)
				cut(side*.059,.25,.205,.028,HONEY,1,.93*side)
			cut(0,.166,.543,.054,RED,2)
			cut(0,.251,.032,.191,CREAM,2)
		6:
			cut(0,.21,.175,.269,HONEY)
			cut(0,.219,.066,.122,CREAM,1,PI/4)
			for side in [-1,1]:
				cut(side*.105,.211,.034,.234,RED,1)
				cut(0,.21+side*.117,.298,.04,SHADOW,2)
			cut(0,.361,.123,.041,RED,1)
		7:
			for side in [-1,1]: cut(side*.163,.206,.051,.312,SHADOW)
			cut(0,.338,.423,.055,RED,1)
			cut(0,.26,.038,.191,HONEY,2)
			cut(0,.186,.231,.047,SHADOW,3)
			cut(0,.118,.431,.047,RED,2)
			cut(-.063,.119,.236,.034,CREAM,3,-.14)
			cut(.026,.29,.217,.026,CREAM,3,.24)
		8:
			cut(0,.243,.269,.234,RED)
			cut(0,.346,.189,.084,RED)
			cut(0,.27,.068,.068,HONEY,1,PI/4)
			for side in [-1,1]:
				cut(side*.151,.139,.042,.201,edge,1)
				cut(side*.165,.221,.088,.051,SHADOW,2)
			cut(0,.146,.281,.059,"ff6036",2)

static func page(ui):
	var site = ui.game.landmarks[ui.game.visiting]
	var w = ui.s.council.coach
	var job: int = site.evening
	var i: int = job-w.works.FIRST
	var tickets = preload("res://garden_tickets.gd")
	ui.heading(w.STOPS[site.route_buyer]+"    /    "+w.TITLES[job])
	ui.label(ui.sheet,NAMES[i]+"    •    "+("Gold" if site.gilt else "Bronze")+"    /    %d trips"%w.works.best[i],19,ui.GREEN,true)
	ui.copy(AFTER[i]).custom_minimum_size.x = 740
	for person in 3:
		ui.label(ui.sheet,w.GUESTS[person],19,ui.RED,true)
		ui.copy("“"+tickets.OUT[job][person]+"”    →    “"+tickets.HOME[job][person]+"”")
	ui.label(ui.sheet,"Season tickets    /    +$%d "%w.works.premium(i)+("on the partner line" if job%3 else "on each partner line"),18,ui.GREEN,true)
	ui.button(ui.sheet,"Esc    Back to town",ui.close,ui.INK)
