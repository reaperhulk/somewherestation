extends Control

# The cover uses the live depot, including the player's current train and town.
var desk
var game
var column := VBoxContainer.new()
var drive_button: Button
var music_button: Button
var ranch_button: Button
var start_button: Button
var notes_button: Button
var story_button: Button
var quit_button: Button
var elapsed := 0.0
var fresh := false
var message: Label
var railway_detail := ""

func build(ui):
	desk = ui
	game = ui.game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var wash := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0,0.22,0.39,0.63,1.0])
	gradient.gradient.colors = PackedColorArray([Color("091f22ff"),Color("0c2326fa"),Color("102729cc"),Color("14202216"),Color("25191d00")])
	wash.texture = gradient
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(column)
	column.add_theme_constant_override("separation",12)
	column.anchor_top = 0.5
	column.anchor_bottom = 0.5
	column.offset_left = 70
	column.offset_right = 470
	column.grow_vertical = GROW_DIRECTION_BOTH
	column.grow_horizontal = GROW_DIRECTION_END

func rule():
	var bar := ColorRect.new()
	bar.color = Color("d39053")
	bar.custom_minimum_size = Vector2(0,2)
	column.add_child(bar)

func show_cover():
	column.show()
	for item in column.get_children():
		column.remove_child(item)
		item.queue_free()
	var s = game.service
	fresh = s.day==1 and s.done==0 and s.level==0
	desk.controls.hide()
	desk.shade.hide()
	desk.set_desk_focus(false)
	desk.page = "cover"
	show()
	desk.label(column,"A R I Z O N A    T E R R I T O R Y      /      1 8 8 7",14,desk.HONEY)
	rule()
	var title: Label = desk.label(column,"Somewhere\nStation",60,desk.CREAM,true)
	title.add_theme_constant_override("line_spacing",-9)
	var detail := "Choose two towns. At the first stop, take the goods or save room for a passenger."
	if not fresh:
		var chapter := "Main Street    •    %d of 4 built"%s.level
		if s.makers.number:
			chapter = "Makers’ market    •    %d of 18 pieces"%s.makers.count()
		elif s.quilt.given==3:
			chapter = "Stained glass    •    %d of 3 installed"%s.glassworks.windows.size()
		elif s.lost.returned==6:
			chapter = "Valley quilts    •    %d of 3 given"%s.quilt.given
		elif s.line.count()==3:
			chapter = "Lost and found    •    %d of 6 returned"%s.lost.returned
		elif s.line.site>=0 or s.line.count():
			chapter = "Signal line    •    %d of 3 in service"%s.line.count()
		elif s.stars.chart>=0:
			chapter = "Star club    •    %d of 3 charts"%s.stars.count()
		elif s.garden.funded:
			chapter = "Platform garden    •    %d of 6 letters"%s.garden.history.size()
		elif s.almanac.funded:
			chapter = "Almanac    •    %d of 9 pages"%s.almanac.pages.size()
		elif s.library.funded:
			chapter = "Library    •    %d of 9 readings"%s.library.count()
		elif s.wire.built():
			chapter = "Telegraph    •    %d of 3 lines"%s.wire.active()
		elif s.show.funded:
			chapter = "Exhibition    •    %d of 6 routes"%s.show.different()
		elif s.album.count()>0 or s.album.selected>=0:
			chapter = "Hotel album    •    %d of 3 prints"%s.album.count()
		elif s.hotel.rooms!=[0,0,0]:
			chapter = "Copper Hotel    •    %d of 3 signatures"%s.hotel.signatures()
		elif s.mail_open:
			chapter = "Railway mail    •    %d of 3 replies"%s.replies_count()
		elif s.district.publishing():
			chapter = "Gazette    •    %d of 9 stories"%s.district.stories()
		elif s.fair.opened:
			chapter = "North Row    •    %d of 3 open"%s.district.stage.count(3)
		elif s.celebrated:
			chapter = "Valley fair    •    %d of 6 arrivals"%(s.fair.guests[0]+s.fair.guests[1]+s.fair.guests[2])
		elif s.level==4:
			chapter = "The first night train"
		elif s.needs_stops() and s.stamps.min()>=3:
			chapter = "First rides    •    %d of 3 lamps"%[3-s.lamps_left().size()]
		elif s.charter.waiting():
			var n: int = s.charter.waiting()
			chapter = "Main Street    •    %d open waybill%s"%[n,"" if n==1 else "s"]
		var invitation: int = desk.BandTrain.offer(s)
		if invitation==desk.BandTrain.CORRAL: chapter = "Tomás is waiting for a ride home"
		if invitation==desk.BandTrain.ROAD: chapter = "Marta is waiting for survey stakes"
		if invitation==desk.BandTrain.RETURN: chapter = "Mr. Bell needs one more delivery"
		if invitation==desk.BandTrain.CONDUCT: chapter = "Mr. Bell is ready for rehearsal"
		if invitation==desk.BandTrain.TOUR: chapter = "Take the band on tour"
		if invitation==desk.BandTrain.HARMONICA: chapter = "Bring Marta’s harmonica to the band"
		if invitation==desk.BandTrain.FLUTE: chapter = "Bring Mrs. Reed’s flute to the band"
		if invitation==desk.BandTrain.GUEST: chapter = "Lead the band with your new guest"
		if s.celebrated and s.council.home>=0:
			chapter = s.council.HOMES[s.council.home]+"    •    %d of 9 works"%s.council.built.size()
			if s.council.finished():
				chapter = s.council.season_title()
		detail = "Day %d    •    $%d\n%s"%[s.day,s.funds,chapter]
	if game.recovered:
		detail = "Recovered the previous autosave.\nDay %d    •    $%d"%[s.day,s.funds]
	elif game.unreadable:
		detail = "Couldn’t load either save. Quit to keep the files or start a new railway."
	railway_detail = detail
	message = desk.label(column,detail,19)
	message.custom_minimum_size = Vector2(400,62)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule()
	var action := "Begin your first day" if fresh else "Continue railway"
	if game.unreadable: action = "Start a new railway"
	drive_button = null
	column.add_theme_constant_override("separation",8 if desk.fresh_departure() else 12)
	if desk.fresh_departure():
		drive_button = desk.button(column,"Marta & Tomás    /    Fence posts",drive_first,desk.RED)
		music_button = desk.button(column,"Marta & Mr. Bell    /    Sheet music",drive_first.bind(2),desk.GREEN)
		ranch_button = desk.button(column,"Tomás & Mr. Bell    /    Orchard Flyer",drive_first.bind(2,1),"73472f")
		drive_button.text += "\nLink their towns to swap iron and food"
		music_button.text += "\nLink their towns for food on Canyon Mail"
		ranch_button.text += "\nLink their towns for early Flyer service"
		for opening in [drive_button,music_button,ranch_button]:
			opening.custom_minimum_size.y = 52
			for state in ["normal","pressed","hover","disabled","focus"]:
				var style: StyleBox = opening.get_theme_stylebox(state)
				style.content_margin_top = 3
				style.content_margin_bottom = 3
		drive_button.tooltip_text = "Link Red Bluff and Cottonwood. Both locals bring iron and food during construction."
		music_button.tooltip_text = "Link Red Bluff and Silver Bend. Canyon Mail brings extra food during construction."
		ranch_button.tooltip_text = "Link Cottonwood and Silver Bend to run the Orchard Flyer early from any home."
		action = "Plan my own train"
	start_button = desk.button(column,action,enter_station.bind(not fresh),"23534d" if drive_button else desk.RED)
	start_button.custom_minimum_size.y = 52
	start_button.add_theme_font_size_override("font_size",19)
	notes_button = null
	story_button = null
	if not fresh and (s.level!=4 or s.celebrated):
		story_button = desk.button(column,"",resume_story)
		update_story()
		notes_button = desk.button(column,"Station notes",settings.bind("notes"))
	desk.button(column,"How to play",settings.bind("welcome"))
	desk.button(column,"Settings",settings.bind("options"))
	quit_button = desk.button(column,"Quit",quit_game,desk.INK)
	if game.unreadable: quit_button.grab_focus()
	elif drive_button: drive_button.grab_focus()
	else: start_button.grab_focus()
	game.depot_view()
	game.focus = Vector3(-4.67,1.36,4.07)
	game.distance = 12.7
	game.pitch = 0.245
	game.yaw = -0.54
	game.update_view()

func update_story():
	if not story_button: return
	var row: Array = desk.notes.stories.pinned(desk)
	message.text = railway_detail
	story_button.visible = not row.is_empty()
	if story_button.visible:
		story_button.text = "Resume "+row[0]+"    /    "+desk.notes.stories.progress(row)
		story_button.tooltip_text = row[4]
		# Keep the next action visible to keyboard and controller users.
		# A recovery notice always takes precedence over the story.
		if not game.recovered and not game.unreadable:
			message.text = railway_detail.get_slice("\n",0)+"\n"+row[4]

func resume_story():
	if visible and desk.page=="cover": desk.notes.stories.resume(desk)

func settings(which: String):
	column.hide()
	desk.open(which)

func return_to_cover():
	update_story()
	var notes: bool = desk.page=="notes" and notes_button!=null
	desk.page = "cover"
	desk.shade.hide()
	column.show()
	if game.unreadable: quit_button.grab_focus()
	elif notes: notes_button.grab_focus()
	elif drive_button: drive_button.grab_focus()
	else: start_button.grab_focus()

func drive_first(freight := 1, passenger := 0):
	if desk.page!="cover" or not desk.fresh_departure(): return
	desk.chapter.enabled = true
	enter_station()
	preload("res://planner.gd").reserve_plan(desk,3*passenger+freight,-1,false)
	if game.service.manifest==[passenger,freight]: game.drive(false,false,game.Driving.Lesson.FIRST)

func enter_station(continue_campaign := false):
	if continue_campaign: desk.chapter.enabled = true
	hide()
	desk.controls.show()
	game.reset_view()
	desk.close()
	if game.service.level==4 and not game.service.celebrated:
		game.evening = 1
		game.sunset = true
		game.lighting()
		desk.open("finale")
	game.update_view()

func quit_game():
	# Explicit story pins and preferences have already been saved.
	game.get_tree().quit()

func animate(delta: float):
	elapsed += delta
	game.scenery.pump.advance(delta)
	game.yaw = -0.54+0.053*sin(elapsed*0.18)
	game.update_view()
