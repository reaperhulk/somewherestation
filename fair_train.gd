extends Control

# Only the number of unsewn designs goes on the fare grid. The guest
# sheet identifies their makers without changing the active invitation.
var count := 0

class Ribbon extends Control:
	var town: int
	var freight: int
	var sewn: int

	func _init():
		custom_minimum_size = Vector2(630,104)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw():
		var gold := Color("f5bd63")
		var cream := Color("ffedbf")
		var font := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO,size),Color("163637"))
		draw_line(Vector2(0,16),Vector2(175,16),gold,2.)
		for k in 2:
			var x := 18.+k*77.
			var edge := PackedVector2Array([Vector2(x,17),Vector2(x+62,17),Vector2(x+62,77)])
			if freight!=2: edge.append(Vector2(x+31,93 if freight==0 else 66))
			edge.append(Vector2(x,77))
			edge.append(edge[0])
			draw_colored_polygon(edge,Color(preload("res://bunting.gd").CLOTH[freight]))
			draw_polyline(edge,gold,1.6,true)
			draw_line(Vector2(x+2,23),Vector2(x+60,23),gold,2.)
			draw_texture_rect_region(preload("res://art/fair_badges.svg"),Rect2(x+8,24,46,46),Rect2(128*(town*2+k),0,128,128),cream)
		draw_string(font,Vector2(190,31),"UNTIL THE STARS COME OUT",HORIZONTAL_ALIGNMENT_LEFT,-1,15,gold)
		var voice: String = preload("res://pennant_waltz.gd").VOICES[freight]
		draw_string(font,Vector2(190,59),voice+"    /    "+["Red","Green","Blue"][freight]+" cloth",HORIZONTAL_ALIGNMENT_LEFT,-1,19,cream)
		draw_string(font,Vector2(190,84),"%d of 18 sewn    •    Each pennant adds one bar."%sewn,HORIZONTAL_ALIGNMENT_LEFT,-1,16,cream)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw():
	var x := size.x-28.
	var gold := Color("ffcf79")
	draw_colored_polygon(PackedVector2Array([Vector2(x,4),Vector2(x+21,4),Vector2(x+21,27),Vector2(x+10.5,22),Vector2(x,27)]),gold)
	draw_string(get_theme_default_font(),Vector2(x,19),str(count),HORIZONTAL_ALIGNMENT_CENTER,21,15,Color("183534"))

static func build(ui):
	var s = ui.s
	var flags = s.fair.flags
	var key: int = ui.preview_cell
	var p := key/3
	var f := key%3
	var available: Array = flags.openings(s,p,f)
	ui.heading("Fair guests    /    Day %d"%s.day)
	ui.label(ui.sheet,"%s coach    •    %s freight    /    +$%d"%[s.TOWNS[p],s.TOWNS[f],s.pair_quote(p,f)],19,ui.GREEN,true)
	var ribbon := Ribbon.new()
	ribbon.freight = f
	ribbon.town = p
	ribbon.sewn = flags.count()
	ui.sheet.add_child(ribbon)
	if available.is_empty():
		ui.copy("Both groups have made this design. Look for a gold flag in the planner to find a new one.")
	elif flags.commission>=0:
		ui.copy("Reserved for “%s”. Choosing another guest replaces that invitation and books both tickets."%flags.STORIES[flags.commission][0])
	else:
		ui.copy("Invite one group to make a pennant on this train. The invitation books both tickets. The fare stays the same.")
	for row in 2:
		var i := p*6+row*3+f
		var name_text: String = s.fair.GUESTS[p][row]
		var title: String = flags.STORIES[i][0]
		if flags.dates[i]:
			ui.label(ui.sheet,"%s    •    %s    /    Day %d"%[name_text,title,flags.dates[i]],18,ui.GREEN,true)
			ui.copy(flags.STORIES[i][1])
		elif i in available:
			var verb := "Rebook" if flags.commission==i else "Invite"
			ui.button(ui.sheet,"%s    /    %s    •    %s"%[verb,name_text,title],reserve.bind(ui,key,i),preload("res://bunting.gd").CLOTH[f])
	ui.button(ui.sheet,"Back to these fares    /    Esc",ui.open.bind("planner"),ui.INK)

static func reserve(ui, key: int, index: int):
	if ui.page!="fair_train" or ui.game.moving or key!=ui.preview_cell: return
	var flags = ui.s.fair.flags
	if not ui.s.fair.opened or index not in flags.openings(ui.s,key/3,key%3): return
	flags.commission = index
	preload("res://planner.gd").reserve_plan(ui,key,-1,false,ui.invite_cart)
