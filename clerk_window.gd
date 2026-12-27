extends "res://spring_windows.gd"

const CLERKS := ["Leonor","Silas","Emil"]
const HINTS := [
	["The smith left a thumbprint in coal dust.", "The address says ‘last door before the foundry’.", "Send this to the hands who forged our rails."],
	["There’s an apple blossom tucked into the fold.", "The nursery wants another sack of seed.", "The orchard pickers have reserved the front row."],
	["The ferryman wants a place on the night crew.", "These seeds are for the riverbank.", "Take this to the theatre by the bend."]
]
const LETTERS := [
	["The night crew signed in soot. I let it dry before I folded the page.", "Half the orchard turned out with lanterns to read the new list.", "The ferryman rows the night crew over for the price of a story."],
	["Marta makes plant labels from the little scraps the forge leaves over.", "Inés sent the first seeds in a matchbox. Listen when you shake it.", "The river rose to the garden gate. The beans climbed right over it."],
	["The smith made a triangle for the orchestra. They let him play it.", "Inés sold apples at the interval. The last one went to the fiddler.", "Mr. Bell saved me the aisle seat so I could slip out for the mail."]
]
var origin := -1
var stop := -1
var relay := -1
var stroke := -1.
var imprint := []
var sleeve := -1
var handle := []
var sealed := false

func open_counter(cab):
	begin_visit(cab)
	origin = cab.clerk_trip[0]
	stop = cab.clerk_trip[1]
	relay = cab.clerk_trip[2]
	center = -.19
	draw_counter()
	show_counter(cab)

func show_counter(cab):
	var g = cab.game
	for i in 3:
		var b = g.desk.button(controls,"%d    "%(i+1)+g.service.TOWNS[i],postmark.bind(i),g.desk.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	var back = g.desk.button(controls,"K    Back to driving",leave,g.desk.RED)
	back.focus_mode = Control.FOCUS_NONE
	cab.label.text = CLERKS[origin]+"    /    "+HINTS[stop][relay]
	cab.report.text = "Choose a town seal"
	frame_counter(g)

func frame_counter(g):
	g.coach_view(1)
	g.distance = .99*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	g.camera.near = g.distance-.18
	g.update_view()

func draw_counter():
	var x := center
	var skin: String = ["bc7340","c88850","de9c66"][origin]
	var hair: String = ["45211b","594134","b3a498"][origin]
	var feet := Vector3(x-.012,1.124,0)
	figure(feet,"254263","223351",skin,.558,false,hair,null,true)
	tailor(feet,.558,hair,origin)
	for shape in groups.size():
		for j in range(groups[shape].size()-1,-1,-1):
			var tr: Transform3D = groups[shape][j][0]
			if shape!=HEAD and tr.origin.y<1.32: groups[shape].remove_at(j)
			else: groups[shape][j][0] = relief(tr)
	frame(x)
	# Brass badge on the crown and a blue-black walnut sorting shelf.
	part(Vector3(x-.012,1.646,.605),Vector3(.039,.025,.009),BRASS)
	badge(Vector3(x-.012,1.646,.612),origin)
	part(Vector3(x,1.301,.605),Vector3(.271,.091,.045),"713822")
	part(Vector3(x,1.351,.623),Vector3(.269,.014,.096),"482720")
	part(Vector3(x,1.34,.632),Vector3(.268,.006,.005),BRASS)
	for i in 3:
		part(Vector3(x-.081+i*.081,1.303,.629),Vector3(.072,.044,.006),"ac5c2c")
		part(Vector3(x-.081+i*.081,1.304,.635),Vector3(.033,.009,.009),BRASS)
	# The face of the envelope leans toward the window.
	part(Vector3(x-.007,1.397,.627),Vector3(.178,.092,.011),"ffe7ad")
	for s in [-1,1]:
		part(Vector3(x-.007+s*.043,1.419,.634),Vector3(.098,.004,.002),"ae7040",Vector3(0,0,s*.49))
	part(Vector3(x-.096,1.391,.621),Vector3(.036,.045,.044),"254263",Vector3(0,0,-.48),1)
	part(Vector3(x-.098,1.4,.634),Vector3(.024,.032,.026),"fff1d6",Vector3.ZERO,1)
	part(Vector3(x-.083,1.398,.64),Vector3(.034,.035,.031),skin,Vector3.ZERO,2)
	draw_tiles()
	var start := []
	for pieces in groups: start.append(pieces.size())
	draw_seal()
	for shape in groups.size():
		for i in range(start[shape],groups[shape].size()):
			imprint.append([shape,i,groups[shape][i][0]])
	sleeve = groups[1].size()
	part(Vector3.ZERO,Vector3.ONE,"254263",Vector3.ZERO,1)
	# Store the rest poses so the stamp and hand travel together.
	var p := Vector3(x+.067,1.465,.657)
	for item in [[0,Vector3.ZERO,Vector3(.047,.014,.025),BRASS],[1,Vector3.UP*.024,Vector3(.017,.046,.017),"aa5926"],[2,Vector3.UP*.042,Vector3(.036,.036,.036),skin]]:
		var shape: int = item[0]
		part(p+item[1],item[2],item[3],Vector3.ZERO,shape)
		handle.append([shape,groups[shape].size()-1,groups[shape].back()[0]])
	finish(true)
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for item in imprint: batches[item[0]].set_instance_transform(item[1],item[2].translated(Vector3(0,0,-.106)))
	pose_stamp(0.)

func draw_tiles():
	pass

func draw_seal():
	part(Vector3(center-.007,1.396,.638),Vector3(.043,.007,.043),RIBBON[stop],Vector3(PI/2,0,0),1)
	badge(Vector3(center-.007,1.396,.644),stop)

func pose_stamp(t: float):
	var travel := Vector3(-.074,-.065,-.006)*t
	for piece in handle:
		batches[piece[0]].set_instance_transform(piece[1],piece[2].translated(travel))
	var elbow := Vector3(center+.096,1.405,.612)
	var wrist := Vector3(center+.067,1.507,.657)+travel
	var axis := wrist-elbow
	var rot := Basis(Quaternion(Vector3.UP,axis.normalized()))
	var size := Vector3(.032,axis.length(),.032)
	batches[1].set_instance_transform(sleeve,Transform3D(rot.scaled_local(size),(elbow+wrist)*.5))

func postmark(town: int):
	if sealed or stroke>=0.: return
	if town!=stop:
		driver.report.text = "Try another seal"
		return
	stroke = 0.
	for i in 3: controls.get_child(i).disabled = true

func wave(delta: float):
	if stroke<0.: return
	stroke = minf(.6,stroke+delta)
	var t := smoothstep(0.,.26,stroke)-smoothstep(.34,.6,stroke)
	pose_stamp(t)
	if stroke>=.26 and not sealed:
		sealed = true
		var g = driver.game
		g.play_effect(preload("res://audio/punch.wav"))
		for item in imprint: batches[item[0]].set_instance_transform(item[1],item[2])
		record_seal(g)
	if stroke>=.6: stroke = -1.

func record_seal(g):
	var mail = g.service.council.mail
	if mail.covers[relay]<0:
		mail.covers[relay] = stop
		g.store_progress()
	driver.label.text = LETTERS[relay][stop]
	driver.report.text = "%d of 3 envelopes"%(3-mail.covers.count(-1))

func key(code: int):
	if code in [KEY_ESCAPE,KEY_K]: leave()
	elif code in range(KEY_1,KEY_4): postmark(code-KEY_1)
