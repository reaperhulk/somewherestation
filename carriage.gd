extends RefCounted

func build(ui):
	var s = ui.s
	var book = s.introductions
	var i: int = ui.seat_index
	var j: int = book.guest(i)
	var day: int = book.dates[i]
	var route: int = book.route(s,i)
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Shared carriage    /    %d of 9"%(9-book.dates.count(0)))
	var paper = ui.panel(ui.sheet,"fff1d4",12)
	var column := VBoxContainer.new()
	paper.add_child(column)
	column.add_theme_constant_override("separation",8)
	for writer in [i,j]:
		var row := HBoxContainer.new()
		column.add_child(row)
		row.add_theme_constant_override("separation",16)
		var picture := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = preload("res://art/letters.png")
		atlas.region = Rect2(writer%3*256,writer/3*216,256,216)
		picture.texture = atlas
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = Vector2(104,88)
		row.add_child(picture)
		var words := VBoxContainer.new()
		row.add_child(words)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		ui.label(words,s.letters.WRITERS[writer],21,ui.RED,true)
		ui.label(words,s.seats.STORIES[writer][1][s.seats.choices[writer]],17,ui.INK)
		ui.label(words,("Passengers to "+s.TOWNS[route/3] if writer==i else "Freight to "+s.TOWNS[route%3]),16,ui.GREEN,true)
	if day:
		ui.label(ui.sheet,book.SCENES[i][0]+"    /    Day %d"%day,21,ui.RED,true)
		ui.copy(book.scene(s,i))
	elif book.invited>=0 and book.invited!=i:
		ui.copy("Two travelers are already waiting for a train.")
		ui.button(ui.sheet,"Waiting    /    "+book.names(s,book.invited),ui.show_carriage.bind(book.invited),ui.RED)
	else:
		if s.district.pledge>=0:
			ui.copy("Finish the donated trip first. Invitations wait for regular service.")
		elif book.invited==i:
			ui.copy("Both travelers have accepted. Take the train above when you’re ready.")
			ui.button(ui.sheet,"Preview their train",ui.preview_route.bind(route),ui.RED)
		else:
			ui.copy("Your earlier choices set the route. Invite both travelers to share a seat. They’ll wait until you run this train at the regular fare.")
			ui.button(ui.sheet,"Invite both travelers",ui.invite_pair.bind(i),ui.RED)
		if book.invited==i:
			ui.button(ui.sheet,"Withdraw invitation",ui.invite_pair.bind(-1))
	if ui.seat_return=="register":
		ui.button(ui.sheet,"Back to the register    /    Esc",ui.leave_seat,ui.INK)
	elif ui.game.moving or ui.seat_return=="":
		ui.button(ui.sheet,"Back to the train    /    Esc",ui.close,ui.INK)
	else:
		if day:
			var links := HBoxContainer.new()
			ui.sheet.add_child(links)
			var ride: Button = ui.button(links,"Valley specials    /    "+book.RIDES[i%3],ui.open.bind("specials"),ui.RED)
			ride.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.button(links,"View coach emblem",ui.view.bind(ui.game.story_view.bind(i)))
		var other := (i+1)%9
		ui.button(ui.sheet,"Next pair    /    "+book.names(s,other),ui.show_carriage.bind(other))
		if ui.seat_return=="pairs":
			ui.button(ui.sheet,"Back to the passenger book    /    Esc",ui.open.bind("pairs"),ui.INK)
		else:
			ui.button(ui.sheet,"Back to the keepsake    /    Esc",ui.open.bind("seat"),ui.INK)
