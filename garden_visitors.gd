extends RefCounted

const PEOPLE := ["Nell","Tomás","Ada"]
const PAINT := ["9c382a","20614e","285679"]
const FEET := [Vector3(1.73,0,.28),Vector3(2.27,0,.02),Vector3(2.81,0,-.20)]
const CENTRE := Vector3(2.27,.59,.04)
const STORIES := [
	["I brought the first bricks across in a handcart. The last load came by rail. The children have the cart now.",
	"Marta gave me the first crooked point from the forge. I knocked it straight and made a latch for the school gate.",
	"We set a brick from the kiln into the viaduct. When I ride across I can pick it out by the print of my thumb.",
	"They rang the bell at the terminal for the first freight. I rang it again when my daughter stepped off with her tools."],
	["I brought a peach stone home from the depot. We have no packing shed, so anyone can come and pick the fruit.",
	"The packing shed sent its smallest boxes to the nursery. Each one held a tree and a slip with a child’s name.",
	"The first class planted the rows. The second class ate the peaches. Now they take turns weeding together.",
	"The fruit train leaves at dawn. I save a basket from every load for the crew who watered the trees by lantern light."],
	["We made a stage from three boards by the river. At sunset even the frogs joined in.",
	"The company hired me to paint the scenery. I took the canvas down for the last act and let them see the river.",
	"Mr. Bell held the final rehearsal under the cottonwoods. We left two seats empty in the opera house for the birds.",
	"My first pupil came back on the touring train. This time I sat in the front row and she led the choir."]
]
var arms := {}
var time := 0.
var focus := -1

static func story(c,town: int) -> String:
	var n: int = c.built.count(town)
	var chapter := 0 if not n else 1 if n<3 else 2 if n==3 else 3
	return "“"+STORIES[town][chapter]+"”    — "+PEOPLE[town]

static func carve(m,p: Vector3,size: float,town: int) -> Array:
	var hair: String = ["35201b","33231c","56301a"][town]
	var sleeves := []
	m.figure(p,PAINT[town],["ddaa66","d28b42","f2d187"][town],["a65d38","c37d49","964f2e"][town],size,town!=1,hair,sleeves,true)
	m.tailor(p,size,hair,town)
	return sleeves

func build(m,w):
	for town in 3:
		if not (w.best[town] and w.best[town+3] and w.best[town+6]): continue
		var p: Vector3 = FEET[town]
		var size: float = [.93,1.02,.96][town]
		var sleeves := carve(m,p,size,town)
		arms[town] = sleeves[1]
		# Brass pin for the keeper of the headgate.
		if town==w.hub:
			m.part(p+Vector3(-.082,.57,.098)*size,Vector3(.055,.055,.014),m.BRASS,Vector3(0,-.34,.785),5)

func greet(m,delta: float):
	time = fmod(time+delta,9.)
	for town in arms:
		var t := fposmod(time-3.*town,9.)
		var wave := smoothstep(0.,.55,t)*(1.-smoothstep(1.79,2.45,t))
		if not wave and t>2.45+delta: continue
		lift(m,arms[town],wave)

# Swing forward first, then wave from the shoulder within the width
# of the hat. Keep the painted sleeve and hand on one rigid pivot.
func lift(m,arm: Array,weight: float):
	var shoulder: Vector3 = arm[1]*Vector3(0,.5,0)
	var angle := weight*(.18+.16*sin(8.*time))
	var turn := Basis(Vector3.BACK,-angle)*Basis(Vector3.RIGHT,-1.95*weight)
	var pose := Transform3D(turn,shoulder-turn*shoulder)
	m.batches[1].set_instance_transform(arm[0],pose*arm[1])
	m.batches[2].set_instance_transform(arm[2],pose*arm[3])

func rest(m):
	for arm in arms.values(): lift(m,arm,0.)
	time = 0.


func hit(origin: Vector3,ray: Vector3) -> int:
	var nearest := INF
	var town := -1
	for i in arms:
		var box := AABB(FEET[i]-Vector3(.216,0,.17),Vector3(.432,1.,.34))
		var point = box.intersects_ray(origin,ray)
		if point!=null and origin.distance_squared_to(point)<nearest:
			nearest = origin.distance_squared_to(point)
			town = i
	return town

func portrait(ui,town: int):
	if not arms.has(town): return
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	focus = town
	rest(g.headgate)
	time = 3.*town+.52
	g.focus = g.headgate.position+CENTRE
	g.yaw = .28
	g.pitch = .085
	g.distance = 2.87*clampf(1.68/g.get_viewport().get_visible_rect().size.aspect(),1.,1.9)
	g.update_view()
	ui.chapter.sync()
