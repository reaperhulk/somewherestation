extends Control

# Two inks and the unprinted paper. Coordinates are in a 510 by 144 block.
const INK := Color("254442")
const RED := Color("a1452c")
const PAPER := Color("f8e6bf")
var plate := 0

func _init(index: int):
	plate = index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(510,144)

func line(x,y,u,v,w := 2.0,ink := INK):
	draw_line(Vector2(x,y),Vector2(u,v),ink,w,true)

func rect(x,y,w,h,ink := INK):
	draw_rect(Rect2(x,y,w,h),ink)

func dot(x,y,r,ink := INK):
	draw_circle(Vector2(x,y),r,ink,true,-1,true)

func _draw():
	draw_set_transform(Vector2((size.x-510)/2,0))
	draw_rect(Rect2(1,1,508,142),INK,false,2)
	draw_rect(Rect2(5,5,500,134),INK,false,1)
	dot(393,41,25,RED)
	for j in 9:
		var y := 17+j*6
		line(14,y,113+(j*37)%150,y,1)
		line(340-j*12,y,498,y,1)
	# Striated sandstone and the distant ridge.
	for ridge in [[10,77,66],[53,53,88],[119,72,62],[334,70,82],[410,50,56],[454,75,47]]:
		var x: int = ridge[0]
		var y: int = ridge[1]
		var w: int = ridge[2]
		for j in range(y,104,3):
			var retreat := int((104-j)*0.28)+(j%5)
			line(x+retreat,j,x+w-retreat*0.65,j,2.1)
	for i in 6:
		line(10,109+5*i,500,109+5*i,1.3)
	match plate:
		0:
			# A lamp, two driving wheels and a plume of carved smoke.
			rect(152,64,163,27)
			rect(250,46,60,47)
			rect(244,43,74,5)
			for x in [260,284]:
				rect(x,53,16,16,PAPER)
			rect(164,43,12,25)
			rect(158,40,24,7)
			dot(209,64,10)
			dot(155,71,8,RED)
			for i in 6:
				dot(174+i*14,31-i*2,5+i)
				line(172+i*14,30-i*2,179+i*14,30-i*2,1.5,PAPER)
			for x in [207,247,286]:
				dot(x,94,17)
				dot(x,94,13,PAPER)
				dot(x,94,9)
			line(206,96,287,96,3,RED)
			for x in [157,178]:
				dot(x,102,8)
			line(151,87,129,108,5)
			line(91,111,357,111,4)
		1:
			line(248,109,242,48,14)
			for i in 9:
				var x := 176+18*i
				var y := 32+int(pow(i-4,2)*1.65)
				line(246,84,x,y,6)
				dot(x,y,17)
				dot(x,y+13,14)
				for j in 3:
					line(x-6+j*5,y-9,x-10+j*5,y-2,1.4,PAPER)
				if i%2==0:
					dot(x+4,y+12,6,RED)
					dot(x+4,y+8,3,RED)
			line(215,108,268,108,5)
			for x in [196,294,319]:
				dot(x,113,6,RED)
		2:
			rect(87,57,330,9)
			for x in range(99,419,52):
				line(x,65,x-6,116,5)
				line(x,65,x+6,116,5)
				if x<409:
					line(x,68,x+52,111,3)
					line(x,111,x+52,68,3)
				line(x,50,x,58,3)
			line(88,49,416,49)
			for i in 6:
				line(124+i*40,123-i%2*6,157+i*40,123-i%2*6,3,RED)
		3:
			# The waiting room on the night of the extra edition.
			rect(121,62,251,53)
			for i in 8:
				line(122,66+6*i,370,66+6*i,1,PAPER)
			for i in 10:
				line(138-i*3,35+3*i,353+i*3,35+3*i,3)
			rect(307,22,15,16)
			rect(304,20,21,4)
			for x in [142,184,284,326]:
				rect(x,72,22,30,PAPER)
				line(x+11,72,x+11,102)
				line(x,84,x+22,84)
			rect(218,58,56,57)
			rect(222,63,48,17,PAPER)
			rect(226,66,40,11,RED)
			rect(231,85,30,30,PAPER)
			line(246,85,246,115,3)
			line(116,116,377,116,5)
			for x in [84,416]:
				line(x,35,x,120,5)
				line(x-14,43,x+14,43,4)
				for dx in [-10,10]:
					dot(x+dx,39,3,RED)
			for i in 3:
				rect(153+i*53,121,40,13,RED)
				line(153+i*53,121,173+i*53,130,1,PAPER)
				line(173+i*53,130,193+i*53,121,1,PAPER)
