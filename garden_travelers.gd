extends RefCounted

const RIDERS := ["Silas","Luis","Silas","Luis"]
const KITS := ["watering can","sun ledger","sunflower","bean basket"]
const COPPER := "be6833"
const GOLD := "ffb817"
const LEAF := "54752e"
const BLUE := "28506a"

# A sunflower pin travels with the hat, while everything added by carry()
# goes into the same wrist joint as the usual luggage.
static func badge(m, start: Vector3, size: float):
	var pin := start+Vector3(-.047,.923,.107)*size
	m.part(pin,Vector3(.067,.016,.067)*size,GOLD,Vector3(PI*.5,0,0),1)
	m.part(pin+Vector3.BACK*.012*size,Vector3(.033,.015,.033)*size,"753225",Vector3(PI*.5,0,0),1)

static func carry(m, hand: Vector3, s: float, job: int):
	var p := hand+Vector3(.048,-.14,0)*s
	match job:
		0:
			m.part(p,Vector3(.223,.185,.223)*s,COPPER,Vector3.ZERO,1)
			for y in [-.084,.083]:
				m.part(p+Vector3.UP*y*s,Vector3(.231,.014,.231)*s,m.BRASS,Vector3.ZERO,1)
			m.part(p+Vector3.UP*.094*s,Vector3(.179,.009,.179)*s,"593020",Vector3.ZERO,1)
			for side in [-1,1]:
				m.part(p+Vector3(0,.117,side*.087)*s,Vector3(.015,.074,.018)*s,m.IRON)
			m.part(hand+Vector3.RIGHT*.032*s,Vector3(.029,.025,.2)*s,m.IRON)
			m.part(p+Vector3(.032,.027,.164)*s,Vector3(.042,.227,.042)*s,COPPER,Vector3(.86,0,-.18),1)
			m.part(p+Vector3(.054,.109,.259)*s,Vector3(.094,.049,.094)*s,m.BRASS,Vector3(.86,0,-.18),1)
		1:
			# Turn the cover out toward the track.
			var book := Basis(Vector3.UP,-.73)
			p += Vector3(.027,0,.029)*s
			m.part(p,Vector3(.065,.243,.286)*s,BLUE,book.get_euler())
			m.part(p+book.z*.012*s,Vector3(.048,.219,.281)*s,"ffe6ad",book.get_euler())
			m.part(hand+Vector3(.038,-.029,.017)*s,Vector3(.119,.065,.054)*s,"a85c36",book.get_euler())
			for side in [-1,1]:
				m.part(p+book.x*.036*s*side,Vector3(.098,.01,.098)*s,GOLD,(book*Basis(Vector3.BACK,PI*.5)).get_euler(),1)
				m.part(p+book.z*.127*s*side,Vector3(.069,.246,.018)*s,COPPER,book.get_euler())
		2:
			var tip := hand+Vector3(.122,.312,.084)*s
			m.part(hand+Vector3(.028,.071,.02)*s,Vector3(.018,.54,.018)*s,LEAF,Vector3(.26,0,-.36),1)
			for side in [-1,1]:
				m.part(hand+Vector3(.079,.18,.045+side*.062)*s,Vector3(.052,.027,.149)*s,LEAF,Vector3(-side*.55,0,0),2)
			for j in 12:
				var angle := TAU*j/12
				var ray := Vector3.UP.rotated(Vector3.BACK,angle)
				m.part(tip+ray*.079*s,Vector3(.043,.10,.032)*s,GOLD if j%2 else "ffdb28",Vector3(0,0,angle),2)
			m.part(tip,Vector3(.118,.041,.118)*s,"6c361b",Vector3(PI*.5,0,0),1)
		3:
			m.part(p,Vector3(.213,.145,.282)*s,"b57636",Vector3.ZERO,1)
			for i in 4:
				m.part(p+Vector3.UP*(.041*i-.057)*s,Vector3(.219,.016,.29)*s,"edb057",Vector3.ZERO,1)
			for side in [-1,1]:
				m.part(p+Vector3(0,.11,side*.108)*s,Vector3(.02,.094,.025)*s,m.WOOD)
			m.part(hand+Vector3.RIGHT*.036*s,Vector3(.025,.027,.245)*s,m.WOOD)
			for i in 7:
				var offset := Vector3(.066*cos(i*2.4),.079+.009*i,.082*sin(i*2.4))
				m.part(p+offset*s,Vector3(.048,.044,.154)*s,"779334" if i%2 else "9eac41",Vector3(.32,i*1.9,0),2)
