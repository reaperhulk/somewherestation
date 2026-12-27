extends "res://model.gd"

const PAINT := ["993829","205947","254e77"]
const CREAM := "ffe2ac"
const TALES := [
	["Marta cast a bell from the last scraps of bridge iron.","She left a thumbprint inside so we’d know who made it."],
	["Inés sent three apple seedlings wrapped in wet sacking.","She marked the tallest one ‘For the shade you’ll need in ten years.’"],
	["The players sent a roll of blue canvas with a painted moon.","Mr. Bell says it belongs wherever people wait for the train."]
]
const ENDINGS := [
	"The bell rang first. All afternoon, children took turns calling the mail.",
	"We planted the trees first. The whole town stayed for pie on the steps.",
	"The curtain went up first. Three letters became a play in three acts."
]
var town := -1
var letters := []
var box_ui: CanvasLayer
var prior := []
var caption: Label
var choices := []
var send: Button
var selected := -1
var fill: OmniLight3D
var envelopes := {}
var elapsed := 0.
var ui
var line

func build(m,c):
	line = m
	town = c.cable.post_office(c.built)
	letters = c.cable.letters.duplicate()
	var index: int = m.stops.find(town)
	var x: float = (index+1)*m.STEP-2.49 if index>=0 else 1.53
	position = Vector3(x,.19,-1.02)
	var paint: String = PAINT[town]
	if index<0:
		part(Vector3(1.155,-.09,-.58),Vector3(.78,.18,2.17),"a96638",Vector3.ZERO,0,DECKING,6)
	# A covered post counter on the outer end of the boardwalk.
	part(Vector3(0,-.09,-.58),Vector3(1.53,.18,2.17),"ae663a",Vector3.ZERO,0,DECKING,12)
	for side in [-1,1]:
		for z in [.33,-1.41]:
			part(Vector3(.62*side,-1.93,z),Vector3(.134,3.54,.134),WOOD)
		part(Vector3(.63*side,.626,-.15),Vector3(.102,1.25,.126),paint)
		for y in [.11,1.08]:
			part(Vector3(.63*side,y,-.15),Vector3(.128,.157,.152),CREAM)
		part(Vector3(.632*side,.414,-.733),Vector3(.115,.82,1.11),paint,Vector3.ZERO,0,DECKING,9)
	part(Vector3(0,.624,-1.24),Vector3(1.36,1.25,.104),paint,Vector3.ZERO,0,DECKING,11)
	part(Vector3(0,1.36,-.659),Vector3(1.66,.098,1.81),ROOF,Vector3(.091,0,0))
	part(Vector3(0,1.172,.035),Vector3(1.48,.235,.126),paint)
	for y in [1.063,1.28]: part(Vector3(0,y,.107),Vector3(1.53,.027,.031),CREAM)
	var label := Label3D.new()
	label.text = "U.S.  MAIL"
	label.font_size = 60
	label.pixel_size = .0029
	label.position = Vector3(0,1.17,.108)
	label.outline_size = 0
	label.modulate = Color(CREAM)
	add_child(label)
	var feet := Vector3(0,.04,-.554)
	figure(feet,"354864","d2a564","a96338",.96,false,"37232b",null,true)
	tailor(feet,.96,"37232b",1)
	part(Vector3(0,.29,-.158),Vector3(1.21,.58,.236),paint,Vector3.ZERO,0,DECKING,10)
	part(Vector3(0,.593,-.134),Vector3(1.35,.041,.397),"be7440")
	for i in 3:
		var p := Vector3(.378*(i-1),.354,-.024)
		part(p,Vector3(.352,.287,.047),BRASS)
		part(p+Vector3.BACK*.023,Vector3(.321,.256,.019),"392520")
		if i in letters:
			var first: int = groups[0].size()
			part(p+Vector3.BACK*.049,Vector3(.291,.194,.056),CREAM)
			for side in [-1,1]:
				part(p+Vector3(side*.07,.044,.08),Vector3(.17,.011,.007),"9d673d",Vector3(0,0,.536*side))
			part(p+Vector3.BACK*.09,Vector3(.051,.051,.021),PAINT[i],Vector3(0,0,PI/4))
			envelopes[i] = [first,groups[0].slice(first)]
		town_badge(p+Vector3(0,-.22,.024),i,4.)
	if letters.size()==3:
		celebrate(letters[0])
	finish(true)
	for node in get_children(): node.visibility_range_end = 12.

func celebrate(first: int):
	for side in [-1,1]:
		var p := Vector3(.422*side,.62,-.057)
		match first:
			0:
				part(p+Vector3.UP*.25,Vector3(.025,.364,.025),WOOD)
				part(p+Vector3.UP*.08,Vector3.ONE*.061,"6d3921",Vector3.ZERO,2)
				for j in 5:
					var diameter := [.215,.176,.153,.135,.083][j] as float
					part(p+Vector3.UP*(.114+.032*j),Vector3(diameter,.037,diameter),BRASS,Vector3.ZERO,1)
			1:
				part(p+Vector3.UP*.067,Vector3(.176,.13,.176),"b74728",Vector3.ZERO,1)
				part(p+Vector3.UP*.122,Vector3(.205,.04,.205),"ec9357",Vector3.ZERO,1)
				part(p+Vector3.UP*.207,Vector3(.025,.19,.026),WOOD)
				for j in 5:
					part(p+Vector3(.056*(-1 if j%2 else 1),.214+j*.031,.016),Vector3(.145,.067,.082),"618635" if j%2 else "97ac37",Vector3(0,0,-.47 if j%2 else .47),2)
			2:
				for j in 5:
					part(p+Vector3((j-2)*.057,.221,.024*(j%2)),Vector3(.065,.427,.035),"224374" if j%2 else "305694")
				part(p+Vector3(0,.265,.054),Vector3(.148,.015,.148),CREAM,Vector3(PI/2,0,0),1)
				part(p+Vector3(side*.033,.288,.062),Vector3(.119,.015,.119),"224374",Vector3(PI/2,0,0),1)
				town_badge(p+Vector3(0,.123,.053),2,3.)
		for j in 3:
			part(Vector3(side*(.2+.152*j),1.012+.008*j,.11),Vector3(.066,.066,.02),CREAM if j%2 else BRASS,Vector3(0,0,PI/4))

func visit(desk):
	if box_ui or line.trip>=0 or line.yard or desk.page!="mesa_line": return
	ui = desk
	var g = ui.game
	prior = [g.focus,g.distance,g.yaw,g.pitch,g.follow]
	ui.close()
	ui.hide()
	g.leave_porch()
	g.reset_view()
	fill = OmniLight3D.new()
	add_child(fill)
	fill.position = Vector3(.09,.891,.18)
	fill.light_color = Color("ffe8c5")
	fill.light_energy = .78
	fill.omni_range = 1.44
	g.focus = global_position+Vector3(0,.665,-.12)
	g.distance = 4.06
	g.yaw = -.14
	g.pitch = .18
	box_ui = CanvasLayer.new()
	g.update_view()
	g.add_child(box_ui)
	var top := CenterContainer.new()
	box_ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 14
	var c = ui.s.council
	ui.label(ui.panel(top,ui.INK),c.NAMES[town]+"    /    Post office    •    %d of 3"%letters.size(),18,ui.CREAM,true)
	var bottom := CenterContainer.new()
	box_ui.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_top = -14
	bottom.offset_bottom = -14
	var col := VBoxContainer.new()
	ui.panel(bottom,ui.INK,10).add_child(col)
	caption = ui.label(col,"",17,ui.CREAM,true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	col.add_child(row)
	for i in 3:
		var b = ui.button(row,str(i+1)+"    "+c.NAMES[i]+("    ✓" if i in letters else ""),pick.bind(i),PAINT[i])
		choices.append(b)
	send = ui.button(row,"",key.bind(KEY_D),ui.GREEN)
	ui.button(row,"Esc    Back",key.bind(KEY_ESCAPE),ui.INK)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick(letters.back() if letters else 0)

# Slide only the chosen envelope. Retain its rest transforms so repeated
# visits and switching halfway through never accumulate offsets.
func slide_letter(t: float):
	if not envelopes.has(selected): return
	var envelope: Array = envelopes[selected]
	var offset := Vector3(0,.038,.142)*smoothstep(0.,1.,t)
	for j in envelope[1].size():
		var pose: Transform3D = envelope[1][j][0]
		pose.origin += offset
		batches[0].set_instance_transform(envelope[0]+j,pose)

func advance(delta: float):
	if elapsed>=.31 or not envelopes.has(selected): return
	elapsed = minf(.31,elapsed+delta)
	slide_letter(elapsed/.31)

func pick(i: int):
	slide_letter(0.)
	selected = i
	elapsed = 0.
	if i in letters:
		if letters.size()==3 and i==letters[0] and i==0: ui.game.desk_sound(preload("res://audio/atlas_bell.wav"))
		else: ui.game.desk_sound(preload("res://audio/leaf.wav"))
	var c = ui.s.council
	for j in 3: choices[j].modulate = Color.WHITE if j==i else Color(.78,.78,.78)
	var ready: bool = not (ui.s.done&3) and ui.s.district.pledge<0 and ui.s.album.selected<0
	send.disabled = not ready or i in letters
	send.text = "D    Drive" if i not in letters else "Delivered"
	if i in letters:
		caption.text = "\n".join(TALES[i])
		if letters.size()==3: caption.text += "\n"+ENDINGS[letters[0]]
	else:
		caption.text = c.NAMES[i]+" passengers    •    "+c.NAMES[town]+" freight"
		caption.text += "\n"+("Finish your current booking first." if not ready else "The first letter decides how the post office opens." if not letters else "Bring all three letters to open the post office.")

func key(code: int):
	if code-KEY_1 in range(3):
		pick(code-KEY_1)
		return
	if code!=KEY_ESCAPE and (code!=KEY_D or send.disabled): return
	var g = ui.game
	slide_letter(0.)
	fill.hide()
	fill.queue_free()
	box_ui.hide()
	box_ui.queue_free()
	box_ui = null
	choices.clear()
	g.focus = prior[0]
	g.distance = prior[1]
	g.yaw = prior[2]
	g.pitch = prior[3]
	g.follow = prior[4]
	g.desk.show()
	g.update_view()
	if code==KEY_ESCAPE: ui.open("mesa_line")
	else: ui.chapter.depart(selected*3+town)
