extends Control

const INK := Color("202e31")
const PAPER := Color("ffefce")
const GOLD := Color("efb758")
var font: Font
var market
var before: Array
var after := []
var service := ""
var line := -1
var names: Array
var end: Array
var ticket := -1
var desk
var removed := []
var orders := {}
var dragging := -1
var pickups := {}
var active := false
var loading := -1

func setup(ui,c,at: Array):
	name = "MarketWagon"
	font = ui.title_font
	market = c.markets
	names = c.NAMES
	end = at
	before = at
	custom_minimum_size = Vector2(726,146)
	desk = ui
	active = market.editing and end[0]!=7 and market.plan.size()<market.LIMIT
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	ui.sheet.add_child(self)
	if active: mouse_entered.connect(resume_plan)

func resume_plan():
	# Ticket inspection shows historical cargo. Only the end of the draft
	# can supply a new order.
	if ticket<0: return
	ticket = -1
	line = -1
	before = end
	after = []
	removed = []
	queue_redraw()

func inspect(index: int):
	if loading>=0 or dragging>=0: return
	ticket = index
	before = market.forecast(market.plan.slice(0,index))
	show_load(market.plan[index])

func preview(index: int):
	if loading>=0 and loading!=index: return
	if dragging>=0 and dragging not in orders.get(index,[]): return
	ticket = -1
	before = end
	show_load(index)

func show_load(index: int):
	line = index
	removed = []
	after = market.step(market.job,market.supplier,before,line,removed)
	service = names[line]
	queue_redraw()

func connect_train(button: Button,index: int):
	if index<3:
		pickups[index] = button
		button.set_drag_forwarding(pickup.bind(index),Callable(),Callable())
	else:
		var bays := []
		market.step(market.job,market.supplier,end,index,bays)
		orders[index] = bays
		button.set_drag_forwarding(Callable(),accept_order.bind(index),deliver.bind(index))

func chip(town: int,caption: String):
	var card = desk.box(market.PAINT[town],5,9)
	card.set_border_width_all(2)
	card.border_color = GOLD
	var label := Label.new()
	label.add_theme_stylebox_override("normal",card)
	label.add_theme_color_override("font_color",PAPER)
	label.add_theme_font_size_override("font_size",17)
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Leave the destination and its FIFO warning visible below the pointer.
	var cursor := Control.new()
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.add_child(label)
	label.position = Vector2(-32,-72)
	return cursor

func pickup(_pos: Vector2,index: int):
	if not active: return null
	loading = index
	preview(index)
	pickups[index].set_drag_preview(chip(index,"%d × "%market.sizes[index]+market.GOODS[index]))
	return self

func _can_drop_data(_pos: Vector2,data) -> bool:
	if data!=self or loading<0: return false
	if line!=loading: preview(loading)
	return true

func _drop_data(pos: Vector2,data):
	if _can_drop_data(pos,data): append_train(loading)

func bay(pos: Vector2) -> int:
	if pos.y<4 or pos.y>48 or ticket>=0: return -1
	var i := floori((pos.x-177.)/((size.x-184.)/5.))
	if i<0 or i>=end.size()-1: return -1
	for index in orders:
		if i in orders[index]: return i
	return -1

func _gui_input(event):
	if active and event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_DRAG if bay(event.position)>=0 else CURSOR_ARROW

func _get_drag_data(pos: Vector2):
	dragging = bay(pos)
	if dragging<0: return null
	var town: int = end[dragging+1]
	set_drag_preview(chip(town,market.GOODS[town]))
	for index in orders:
		if dragging in orders[index]:
			preview(index)
			break
	return self

func accept_order(_pos: Vector2,data,index: int) -> bool:
	if data!=self or dragging not in orders[index]: return false
	if line!=index: preview(index)
	return true

func deliver(pos: Vector2,data,index: int):
	if accept_order(pos,data,index): append_train(index)

func append_train(index: int):
	if not active or desk.page!="market_days" or not market.editing or end!=market.forecast(market.plan): return
	active = false
	desk.game.play_effect(preload("res://audio/clack.wav"))
	market.key(desk,KEY_1+index)

func _notification(what):
	if what==NOTIFICATION_DRAG_END:
		dragging = -1
		loading = -1
		queue_redraw()

func text(p: Vector2,title: String,width: float,ink: Color,points: int):
	draw_string(font,p,title,HORIZONTAL_ALIGNMENT_CENTER,width,points,ink)

func _draw():
	for row in 2:
		var y := 4+row*73
		var loadout := before if row==0 else after
		var title := "After plan" if market.plan else "On board"
		if ticket>=0: title = "Before #%d"%(ticket+1)
		text(Vector2(0,y+20),title if not row else "After train",170,INK,18)
		text(Vector2(0,y+42),"Oldest at left" if not row else (service if after else "Point to a train"),170,Color("8e3923"),15)
		var span := (size.x-184)/5.
		var start := Vector2(177,y)
		for i in 5:
			var p := start+Vector2(i*span,0)
			var rect := Rect2(p,Vector2(span-4,44))
			if loadout.size()<=i+1:
				draw_rect(rect,Color("e1c99e"))
				draw_rect(rect.grow(-3),Color("bf9a66"),false,1.)
				continue
			var town: int = loadout[i+1]
			draw_rect(rect,INK)
			draw_rect(rect.grow(-2),Color(market.PAINT[town]))
			for x in [7.,span-13.]:
				draw_rect(Rect2(p+Vector2(x,2),Vector2(3,40)),Color("27151265"))
				for h in [7,37]: draw_circle(p+Vector2(x+1.5,h),1.6,GOLD)
			if not row and after and i in removed:
				var loss := line<3
				draw_rect(rect.grow(-2),Color("ff9570") if loss else GOLD,false,3.)
				text(p+Vector2(0,18),market.GOODS[town],span-4,PAPER,16)
				text(p+Vector2(0,36),"LOSE" if loss else "SHIP",span-4,Color("ffcfb7") if loss else GOLD,13)
			else:
				text(p+Vector2(0,28),market.GOODS[town],span-4,PAPER,17)
			if not row and active and bay(p+Vector2(20,20))>=0:
				for dot in 3: draw_circle(p+Vector2(10,16+dot*6),1.7,GOLD,true,-1.,true)
			if row and line>=3 and i>=loadout.size()-(3 if market.job>=6 else 2):
				draw_rect(rect.grow(-2),GOLD,false,3.)
		draw_rect(Rect2(start+Vector2(-4,44),Vector2(span*5+4,7)),INK)
		draw_rect(Rect2(start+Vector2(-4,45),Vector2(span*5+4,2)),Color("934923"))
		for x in [25.,50.,5*span-54.,5*span-29.]:
			var hub := start+Vector2(x,56)
			draw_circle(hub,10.,INK,true,-1.,true)
			draw_circle(hub,4.,GOLD,true,-1.,true)
		draw_rect(Rect2(start+Vector2(-8,66),Vector2(span*5+12,2)),Color("815332"))
	if after and after[0]==7:
		draw_rect(Rect2(177,77,size.x-188,44),INK)
		var title := "All three orders delivered"
		var town: int = market.requests[market.job] if market.job<6 else -1
		if town>=0 and market.donated(after,town): title += "    •    School "+market.GOODS[town].to_lower()+" aboard"
		text(Vector2(177,105),title,size.x-188,GOLD,18)
