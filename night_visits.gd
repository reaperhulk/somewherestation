extends RefCounted

# Keep these in charter order. A record can predate the freight tags or
# come from a railway that never stopped to write one.
const AFTER := [
	["Marta hears the little bell at the switch. One more hat comes off in the dark.",
	 "Marta knots fresh muslin beside the last few threads of the old strip."],
	["Elena sets a second jug under the tin gutter. The first is full of stars.",
	 "The tin rooster catches the sunset. The hens are still up."],
	["Edith turns the hand toward the queue for the last train.",
	 "Edith prints another moon for the boy who missed the eclipse."],
	["Tomás says Ben’s gate has carried more passengers than the stage.",
	 "Visitors welcome. The calf has her chin on the rail, waiting for the next one."],
	["Mrs. Reed finds a sum on the slate. Nine lamps and a moon make ten.",
	 "A paper bird waits on every desk. Tomorrow they’ll try the long flight to the corral."],
	["Inés counts the sunflower heads. One for each tree, and one to leave the finches.",
	 "Inés brings sweet peas aboard in a tin cup. The whole car smells of her gate."],
	["The smallest girl raises the spare stick. Mr. Bell waits for her count.",
	 "One cane whistle sounds behind the stand. The cornet answers, a little out of breath."],
	["Ramón’s blue fish is still swimming upstream. Someone has painted a smaller one beside it.",
	 "Every arrow leads to the spring. Ramón adds one pointing back to the train."],
	["The nurse tucks a flannel blanket round the wooden train. Its driver is already asleep.",
	 "Dr. Chen shows the last card. “One more station,” the children beg."]
]
# The cornet line from tests/lamps_music.py, in thirds of a second.
const TICKS := [0,1,2,3,5,6,9,10,12]
const PITCHES := [62,66,69,71,74,71,69,64]
var solo := false
var glow: OmniLight3D
var stops := []
var enabled := false
var manual := false
var button: Button
var center: Vector3
var angle := 0.
var span := 0.

func begin(ride, row):
	var ui = ride.game.desk
	var s = ui.s
	for town in s.charter.night_order():
		var i: int = ui.night_picks[town]
		if i<0: i = s.letters.latest(town)
		if i<0: i = s.seats.latest(town)
		if i<0: i = town*3+2
		stops.append(i)
	button = ui.button(row,"V    Visit towns",ride.toggle_towns)
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func caption(s, scene: int, original: Array) -> Array:
	var i: int = stops[scene]
	var label: String = s.TOWNS[i/3]+"    /    "+s.letters.WRITERS[i]
	if i==4 and s.shades.hung:
		var dye: String = s.shades.COLORS[s.shades.hung>>16].to_lower()
		return [label+"    /    Window shades","Behind the "+dye+" shades, the children count the lamps in pairs."]
	if i==1 and s.rain.planted:
		var flowers := "sunflowers" if s.rain.planted==1 else "poppies"
		return [label+"    /    Four quarts","Elena leaves a pail by the "+flowers+". Peach leaves tap the roof."]
	var choice: int = s.tags.choices[i]
	if choice<0: return original
	return [label+"    /    "+s.tags.TAGS[i][1+choice],AFTER[i][choice]]

func clear(g):
	if glow: glow.hide()
	if solo:
		g.bend_stop.town.conduct(1,0.)
		solo = false

func play(g, seconds: float):
	var note := -1
	var lift := 0.
	for i in PITCHES.size():
		var start: float = TICKS[i]/3.+.032
		var end: float = minf(start+.56,TICKS[i+1]/3.+.032-(.165 if i==7 else .083))
		end = minf(end,3.74)
		if seconds>=start and seconds<end: note = PITCHES[i]
		lift = maxf(lift,smoothstep(start-.13,start,seconds)*(1.-smoothstep(end,end+.14,seconds)))
	g.bend_stop.town.conduct(1,lerpf(.19,-.12,lift),note)

func frame(g, scene: int):
	g.reset_view()
	match stops[scene]:
		0:
			var stand = g.bluff.stand
			g.focus = stand.transform*(stand.BASE+Vector3.UP*1.2)
			g.distance = 3.1
			g.pitch = .19
			g.yaw = stand.rotation.y-.29
		1:
			g.focus = g.Bluff.Ortega.CENTER
			g.distance = 7.35
			g.pitch = .34
			g.yaw = -.33
		2: g.bluff.press_view(g)
		3:
			g.focus = g.SiteWork.GATE+Vector3(-.42,-.22,-.38)
			g.distance = 4.48
			g.pitch = .29
			g.yaw = -.27
		4:
			g.focus = Vector3(23.72,1.15,.55)
			g.distance = 6.65
			g.pitch = .12
			g.yaw = -.21
		5:
			g.focus = Vector3(26.88,.73,.45)
			g.distance = 7.65
			g.pitch = .51
			g.yaw = .75
		6:
			g.bend_stop.watch(g,false)
			solo = g.special!=null and g.special.score!=null
		7: g.bend_stop.fountain_view(g)
		8:
			g.focus = g.view_book.CLINIC_FOCUS
			g.distance = 7.18
			g.pitch = .375
			g.yaw = -.235
	center = g.focus
	angle = g.yaw
	span = g.distance
	if stops[scene] in [1,2,3,4,5]:
		if not glow:
			glow = OmniLight3D.new()
			glow.light_color = Color("ffc078")
			glow.omni_range = 3.8
			g.add_child(glow)
		glow.light_energy = .32 if stops[scene]==5 else .85
		glow.position = center+Vector3(-.7,.69,1.35).rotated(Vector3.UP,angle)
		glow.show()

func pan(g, t: float):
	g.focus = center
	g.distance = span*lerpf(1.08,.94,t)
	g.yaw = angle+lerpf(-.095,.095,t)
