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

func setup(ui,c,at: Array):
	name = "MarketWagon"
	font = ui.title_font
	market = c.markets
	names = c.NAMES
	end = at
	before = at
	custom_minimum_size = Vector2(726,146)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.sheet.add_child(self)

func inspect(index: int):
	ticket = index
	before = market.forecast(market.plan.slice(0,index))
	show_load(market.plan[index])

func preview(index: int):
	ticket = -1
	before = end
	show_load(index)

func show_load(index: int):
	line = index
	after = market.step(market.job,market.supplier,before,line)
	service = names[line]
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
			text(p+Vector2(0,28),market.GOODS[town],span-4,PAPER,17)
			if row and line>=3 and i==loadout.size()-2:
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
		text(Vector2(177,105),"All three orders delivered",size.x-188,GOLD,18)
