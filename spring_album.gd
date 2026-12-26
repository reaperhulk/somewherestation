extends Control

const NOTES := [
	"We got halfway across before the boy beside me asked where the ground had gone. I drew him the part we couldn’t see.",
	"The smith held the gate for us and left this on the white paint. We took a print before the rain got to it.",
	"You said nothing grows beside the cut. I found this one leaning out over the rails, waiting for us.",
	"The last frost took the whole south row. Just as we turned for home we saw this one branch, white as a sleeve.",
	"We ate lunch under this tree. The green ink is from a bottle meant for marking crates. It stains everything.",
	"Two bees rode back in the brim of a straw hat. At the next stop we set the hat out among the clover.",
	"They let the children in for a penny. We sat up in the gods and watched the river through a hole in the curtain.",
	"The moon caught on a nail halfway up. Someone whistled from the pit and it rose again, right on the beat.",
	"We saved you the chair beside the bass. Nobody sat there all night. Bring your fiddle next time."
]
const INK := Color("273f3f")
const PAPER := Color("f8eac7")
const GOLD := Color("d59b41")
const RED := Color("ad4735")
const JADE := Color("387162")
const BLUE := Color("3c596e")
const TINT := [RED,JADE,BLUE]
var id: int
var mailed: bool
var signature: String
var route: String
var town: String
var caption: String
var serif: Font
var accent: Color

func setup(ui,i: int,earned: bool,sender: String,train: String):
	custom_minimum_size = Vector2(780,324)
	id = i
	mailed = earned
	signature = sender
	route = train
	town = ui.s.council.NAMES[i/3]
	caption = ui.s.council.outings.cards.SCENES[i/3][i%3]
	serif = ui.title_font
	accent = TINT[i/3]

func oval(x,y,w,h,col,a := 0.0):
	var pts := PackedVector2Array()
	for k in 32:
		pts.append(Vector2(x,y)+(Vector2.from_angle(k*TAU/32)*Vector2(w,h)).rotated(a))
	draw_colored_polygon(pts,col)

func stroke(x,y,u,v,col := INK,w := 2.0):
	draw_line(Vector2(x,y),Vector2(u,v),col,w,true)

func ring(x,y,r,col := INK,w := 1.0):
	draw_arc(Vector2(x,y),r,0,TAU,96,col,w,true)

func title(x,y,width,value,pt,col):
	draw_string(serif,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,pt,col)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	draw_set_transform(Vector2((size.x-780)/2,0))
	draw_rect(Rect2(12,12,756,300),PAPER)
	for d in [19,23]: draw_rect(Rect2(d,d,780-2*d,324-2*d),accent,false,1)
	stroke(390,39,390,285,accent,1)
	title(33,58,345,town.to_upper(),20,accent)
	draw_rect(Rect2(44,73,324,178),accent,false,2)
	draw_set_transform(Vector2((size.x-780)/2+46,75))
	draw_rect(Rect2(0,0,320,174),accent.lerp(PAPER,0.81))
	if mailed: sketch()
	else:
		for r in [45,51,55]: ring(160,87,r,accent)
		title(100,97,120,"%02d"%(id+1),28,accent)
		stroke(25,87,92,87,accent)
		stroke(228,87,295,87,accent)
	draw_set_transform(Vector2((size.x-780)/2,0))
	title(31,281,350,caption,16,INK)
	title(405,73,222,"POST CARD",25,accent)
	title(405,99,222,"S P R I N G    •    1 8 8 7",13,INK)
	for x in 9:
		for y in 10:
			if x in [0,8] or y in [0,9]: draw_circle(Vector2(670+x*8,40+y*8),4,accent)
	draw_rect(Rect2(670,40,64,72),accent)
	draw_rect(Rect2(675,45,54,62),PAPER,false)
	title(670,84,64,"1¢",23,PAPER)
	if mailed:
		for r in [29,33]: ring(665,79,r,INK)
		for j in 3:
			for x in range(627,733,2):
				var y := 70+j*8
				stroke(x,y+3*sin(x*0.13),x+2,y+3*sin((x+2)*0.13),INK,1)
	var body: String = NOTES[id] if mailed else "Waiting for a card from the "+signature.get_slice("  ·  ",0)+".\n\nRequested train\n"+route
	draw_multiline_string(ThemeDB.fallback_font,Vector2(416,148),body,HORIZONTAL_ALIGNMENT_LEFT,312,17,-1,INK)
	stroke(412,257,733,257,accent,1)
	title(399,281,347,signature,16,accent)

func sketch():
	match id:
		0:
			oval(233,51,32,32,GOLD)
			for j in 2:
				for x in 320:
					var y := 87+31*sin(x*0.029+j)+8*sin(x*0.07)+j*43
					stroke(x,minf(y,173),x,174,RED.lightened(0.28) if not j else RED,1)
			for i in 6:
				var x := 16+i*48
				for end in [x,x+48]:
					stroke(x+24,53,end,174,INK,4)
				for y in [86,119,152]:
					stroke(x,y,x+48,y,INK)
					stroke(x,y,x+48,min(y+33,174),INK)
					stroke(x+48,y,x,min(y+33,174),INK)
			for x in range(2,320,7): stroke(x,46,x,53)
			stroke(0,46,320,46)
			stroke(0,54,320,54,INK,6)
		1:
			oval(157,105,49,45,INK,-0.22)
			oval(165,143,34,25,INK)
			for i in 5:
				var d := Vector2.from_angle([-2.55,-1.97,-1.68,-1.37,-1.06][i])
				var p := Vector2(153,108)+d*60
				oval(p.x,p.y,30 if i in [0,4] else 39,11,INK,d.angle())
			var rng := RandomNumberGenerator.new()
			rng.seed = 1887
			for i in 430:
				draw_circle(Vector2(rng.randfn(156,42),rng.randfn(91,27)).clamp(Vector2(3,3),Vector2(317,171)),rng.randf_range(0.4,2.1),PAPER if i%3 else INK)
		2,3:
			stroke(61,166,244,27,JADE,5)
			for p in [Vector2(114,126),Vector2(158,92),Vector2(210,53)]:
				oval(p.x+30,p.y+7,34,10,JADE,0.18)
				oval(p.x-8,p.y-28,28,10,JADE,-1.88)
			for p in ([Vector2(204,64)] if id==2 else [Vector2(125,109),Vector2(177,72),Vector2(243,33)]):
				var n := 16 if id==2 else 5
				for j in n:
					var angle := TAU*j/n
					var v: Vector2 = p+Vector2.from_angle(angle)*(30 if id==2 else 14)
					oval(v.x,v.y,26 if id==2 else 16,9 if id==2 else 12,GOLD if id==2 else Color.WHITE,angle)
				oval(p.x,p.y,12,12,RED)
				oval(p.x,p.y,7,7,GOLD)
		4:
			oval(160,154,98,6,JADE)
			stroke(160,154,160,49,INK,9)
			for i in 7:
				var p := Vector2(160,69)+Vector2.from_angle(i*TAU/7)*Vector2(64,27)
				stroke(160,116,p.x,p.y,INK,4)
				oval(p.x,p.y,40,35,JADE if i%2 else INK)
				oval(p.x,p.y,5,10,GOLD)
				oval(p.x,p.y+6,9,8,GOLD)
		5:
			for i in 48:
				var x := 16+i*6
				oval(x,95+33*sin(x*0.05),1.3,1.3,INK)
			for x in [91,221]:
				var y := 95+33*sin(x*0.05)
				for a in [-0.7,0.7]: oval(x+20*a,y-26,28,12,PAPER,a+PI/2)
				oval(x,y,32,18,INK)
				for j in [-1,0,1]: oval(x+13*j,y,4,17-2*abs(j),GOLD)
		6:
			draw_rect(Rect2(32,31,256,112),RED)
			draw_rect(Rect2(40,39,240,96),PAPER,false,2)
			for x in [32,288]:
				for j in 9: oval(x,35+13*j,5,5,accent.lerp(PAPER,0.81))
			title(40,70,240,"SILVER BEND",17,PAPER)
			title(40,105,240,"MATINEE",27,PAPER)
			title(40,125,240,"•   ADMIT ONE   •",12,PAPER)
		7:
			draw_rect(Rect2(0,0,320,174),BLUE)
			for i in 25:
				var x := 12+(i*47)%296
				var y := 12+(i*91)%150
				stroke(x-4,y,x+4,y,GOLD)
				stroke(x,y-4,x,y+4,GOLD)
			stroke(158,0,158,40,PAPER,1)
			oval(158,88,65,65,PAPER)
			oval(184,74,56,56,BLUE)
		8:
			for row in 3:
				var n := 5+row*3
				var radius := 59+row*41
				draw_arc(Vector2(160,163),radius,-2.85,-0.29,64,BLUE,1,true)
				for i in n:
					var p := Vector2(160,163)+Vector2.from_angle(-2.8+2.46*i/(n-1))*radius
					oval(p.x,p.y,12,12,BLUE if row!=1 or i!=5 else RED)
					ring(p.x,p.y,8,PAPER)
			title(110,156,100,"PIT",16,INK)
