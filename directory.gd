extends GridContainer

# A single atlas of campaign views keeps the directory independent of the live camera.
const PHOTOS = preload("res://art/directory.png")

func card(ui, index: int, title: String, detail: String, target: String, active := false):
	var photo := AtlasTexture.new()
	photo.atlas = PHOTOS
	photo.region = Rect2(index%2*200,index/2*120,200,120)
	photo.filter_clip = true
	var item: Button = ui.button(self,title+"\n"+detail,ui.open.bind(target),ui.RED if active else ui.GREEN)
	item.name = target
	item.custom_minimum_size = Vector2(324,82)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.icon = photo
	item.expand_icon = true
	item.add_theme_constant_override("icon_max_width",100)
	item.add_theme_constant_override("h_separation",14)

func build(ui):
	columns = 2
	add_theme_constant_override("h_separation",8)
	add_theme_constant_override("v_separation",8)
	var s = ui.s
	var d = s.district
	if s.glassworks.windows.size()==3:
		var m = s.makers
		var status := "Rent stalls  ·  $%d"%m.FEE if not m.number else "%d stalls  ·  %d of 18"%[m.opened(),m.count()]
		card(ui,8,"Makers’ market",status,"makers",m.count()<18)
	if s.quilt.given==3:
		var n: int = s.glassworks.windows.size()
		var detail := "Redesign in progress" if s.glassworks.replacement>=0 else "%d of 3 installed"%n
		card(ui,15,"Stained glass",detail,"glassworks",n<3 or s.glassworks.replacement>=0)
	if s.lost.returned==6:
		columns = 3
		var detail := "%d of 3 given"%s.quilt.given if s.quilt.turns.is_empty() else "%d of 9 squares"%s.quilt.count()
		card(ui,14,"Valley quilts",detail,"quilts",s.quilt.given<3)
	if s.line.count()==3:
		var detail := "%d of 6 returned"%s.lost.returned
		if s.lost.witness>=0: detail = s.lost.ITEMS[s.lost.returned]
		card(ui,13,"Lost and found",detail,"lost",s.lost.returned<6)
	if s.stars.count()==3:
		card(ui,12,"Signal line","%d of 3 in service"%s.line.count(),"signals",s.line.count()<3)
	if s.garden.history.size()==6:
		card(ui,11,"Marta’s star club","%d of 3 charts"%s.stars.count(),"stars",s.stars.count()<3)
		card(ui,0,"Traveling library","Children’s almanac","library")
	if s.almanac.pages.size()==9:
		var detail := "%d of 6 letters"%s.garden.history.size() if s.garden.funded else "Three pots  ·  $%d"%s.garden.COST
		card(ui,10,"Platform garden",detail,"garden",s.garden.history.size()<6)
	elif s.wire.active()==3:
		var books = s.library
		var detail := "Lending desk  ·  $%d"%books.COST
		if books.funded:
			detail = "%d of 9 readings"%books.count()
			if books.packed>=0:
				detail = "Packed  ·  "+books.TITLES[books.packed]
		if books.count()==9:
			detail = "Almanac  ·  %d of 9"%s.almanac.pages.size() if s.almanac.funded else "Children’s almanac"
		card(ui,0,"Traveling library",detail,"library",s.almanac.pages.size()<9)
	if s.show.finished==63:
		var wire = s.wire
		var detail := "%d of 3 lines"%wire.active()
		if not wire.built():
			detail = "First line  ·  $%d"%wire.COST
		elif wire.KEY in wire.stage:
			detail = "Test  ·  "+s.TOWNS[wire.stage.find(wire.KEY)]
		card(ui,1,"Telegraph",detail,"wire",wire.active()<3)
	if s.album.count()==3:
		var detail := "Gallery  ·  $%d"%s.show.COST
		if s.show.funded:
			detail = "%d of 6 routes"%s.show.different()
			if s.show.leg:
				detail = "On tour  ·  "+s.TOWNS[s.show.next_town(0)]
		card(ui,2,"Traveling exhibition",detail,"exhibition",s.show.finished!=63)
	if s.hotel.signatures()==3:
		card(ui,3,"Rosa’s camera","%d of 3 prints"%s.album.count(),"album",s.album.count()<3)
	if s.replies==7:
		card(ui,4,"Copper Hotel","%d of 3 signatures"%s.hotel.signatures(),"hotel",s.hotel.signatures()<3)
	if d.stories()==9:
		var detail := "%d of 3 replies"%s.replies_count() if s.mail_open else "Mail desk  ·  $%d"%s.MAIL_COST
		card(ui,5,"Railway mail",detail,"mail",s.replies!=7)
	if d.publishing():
		var detail := "%d of 9 stories"%d.stories() if d.stories()<9 else "%d of 9 replies"%d.clippings.count()
		card(ui,6,"Gazette",detail,"gazette",d.clippings.count()<9)
	var sites: int = d.stage.count(3)
	card(ui,7,"North Row","%d of 3 built"%sites,"town",sites<3)
	var recipes := 0
	for i in 3:
		recipes += int(not s.fair.wants_recipe(i))
	card(ui,8,"Inés’s cider","%d of 3 recipes"%recipes,"cider",recipes<3)
	card(ui,9,"Valley fair and letters","Watch the band","fair")

	if get_child_count()>=13:
		add_theme_constant_override("v_separation",4)
	if get_child_count()>=12:
		for item in get_children():
			item.custom_minimum_size.y = 58 if get_child_count()>=13 else 68
			item.add_theme_constant_override("icon_max_width",74)
	# When there is room beside the fair, leave a note about the next opening.
	if get_child_count()%columns and get_child_count()<16:
		var next := ""
		if s.stars.count()==3:
			next = "All three signals unlock daily inspection trains." if s.line.count()<3 else "Visit the signal line for today’s inspection."
		elif not d.publishing():
			next = "Finish all three buildings on North Row to print the Gazette."
		elif s.replies!=7:
			next = "Collect a mail reply from each town to welcome guests at the Copper Hotel."
		elif s.album.count()<3:
			next = "Take all three photographs to put Rosa’s exhibition on the road."
		else:
			next = "Connect all three telegraph lines to start a traveling library."
		var note := VBoxContainer.new()
		add_child(note)
		note.alignment = BoxContainer.ALIGNMENT_CENTER
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.label(note,"Next opening",16,ui.RED,true)
		var hint: Label = ui.label(note,next,15,ui.INK)
		hint.custom_minimum_size.x = 300
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func link_focus(back: Button, previous: String):
	var cards := get_children().filter(func(child): return child is Button)
	for i in cards.size():
		var item: Button = cards[i]
		item.focus_previous = item.get_path_to(cards[i-1] if i else back)
		item.focus_next = item.get_path_to(cards[i+1] if i+1<cards.size() else back)
		item.focus_neighbor_top = item.get_path_to(cards[i-columns] if i>=columns else back)
		item.focus_neighbor_bottom = item.get_path_to(cards[i+columns] if i+columns<cards.size() else back)
		item.focus_neighbor_left = item.get_path_to(cards[i-1] if i%columns else item)
		item.focus_neighbor_right = item.get_path_to(cards[i+1] if i%columns<columns-1 and i+1<cards.size() else item)
	back.focus_next = back.get_path_to(cards[0])
	back.focus_previous = back.get_path_to(cards[-1])
	back.focus_neighbor_top = back.focus_previous
	back.focus_neighbor_bottom = back.focus_next
	for item in cards:
		if item.name==previous:
			item.grab_focus()
			return
	cards[0].grab_focus()
