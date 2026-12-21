extends Control

# A single leaf is created only while the album is open. All measures
# are in UI pixels. The paper and the ink share the desk's typefaces.
const ART = preload("res://art/homework.svg")
const STOCK := Color("fff2cf")
const INK := Color("263733")
const RULE := Color("b89162")
const SEAL := Color("924126")
const DYES := [Color("95452c"),Color("296656"),Color("305979")]
var serif: Font
var small: Font
var dye: Color
var subject: int
var date: int
var place: String
var hand: String
var words: String
var coach: bool

func write(ui,post,room,index: int,reverse: bool):
	var key: int = post.route(room,index)
	var town := key/3 if reverse else key%3
	var picture: int = post.picture(room,town)
	subject = post.SUBJECTS.find(picture)
	place = ui.s.TOWNS[town]
	date = post.days[index]
	dye = DYES[town]
	coach = reverse
	hand = post.PUPILS[town] if coach else ui.s.register.proof.press.copy_61.READERS[town]
	words = post.note(room,index,coach)
	serif = ui.title_font
	small = ui.sheet.get_theme_default_font()
	custom_minimum_size = Vector2(574,310)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func letter(font: Font,at: Vector2,caption: String,points: int,tint: Color):
	draw_string(font,at,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tint)

func _draw():
	var w := size.x
	draw_rect(Rect2(2,4,w-2,304),Color("be925c"))
	draw_rect(Rect2(0,0,w-3,303),STOCK)
	for i in 360:
		var speck := Vector2(fmod(i*157.17,w-16.)+6,fmod(i*79.6,288.)+6)
		draw_line(speck,speck+Vector2(2+i%4,0),Color(.54,.33,.17,.075))
	draw_rect(Rect2(8,8,w-19,287),RULE,false,1.)
	draw_rect(Rect2(11,11,w-25,281),RULE,false,1.)
	letter(serif,Vector2(26,45),place,24,dye)
	letter(small,Vector2(26,68),"PUPIL’S LETTER" if coach else "PARCEL RECEIVED",13,INK)
	var crop := Rect2((subject%3)*480+3,(subject/3)*360+3,474,354)
	draw_texture_rect_region(ART,Rect2(25,88,204,152),crop)
	draw_rect(Rect2(25,88,204,152),RULE,false)
	letter(serif,Vector2(25,272),"COACH" if coach else "FREIGHT",16,dye)
	draw_line(Vector2(245,25),Vector2(245,276),RULE)
	letter(serif,Vector2(264,53),"Valley Railway",18,INK)
	letter(small,Vector2(265,75),"SOMEWHERE   •   1887",13,SEAL)
	# A perforated one-cent stamp with a hand-cancelled postmark.
	var left := w-84.
	draw_rect(Rect2(left,23,55,64),dye)
	for side in 2:
		for i in 9:
			draw_circle(Vector2(left+3+i*6,23+64*side),1.6,STOCK)
		for j in 10:
			draw_circle(Vector2(left+55*side,28+6*j),1.6,STOCK)
	draw_rect(Rect2(left+5,28,45,54),STOCK,false)
	draw_arc(Vector2(left+27,50),16.,0.,TAU,36,STOCK,1.,true)
	letter(serif,Vector2(left+20,57),"1",20,STOCK)
	letter(small,Vector2(left+13,77),"CENT",10,STOCK)
	draw_set_transform(Vector2(left-13,67),-.18)
	var ink := Color(.15,.12,.09,.76)
	for radius in [28.,24.]:
		draw_arc(Vector2.ZERO,radius,0.,TAU,44,ink,1.4,true)
	letter(small,Vector2(-12,-4),"DAY",11,ink)
	var number := str(date)
	letter(serif,Vector2(-serif.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x*.5,13),number,13,ink)
	for i in 3:
		draw_line(Vector2(18,5+i*4),Vector2(60,5+i*4),ink,1.,true)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(265,103),Vector2(w-30,103),RULE)
	draw_multiline_string(small,Vector2(265,133),words,HORIZONTAL_ALIGNMENT_LEFT,w-297,17,-1,INK)
	letter(serif,Vector2(265,268),"— "+hand,17,dye)
