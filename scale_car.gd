extends Control

var loads: Array
var rear: int
var ends: Vector2i
var face: Font

func _init(ui, i: int):
	custom_minimum_size = Vector2(592,174)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = ui.title_font
	var scales = ui.s.scales
	loads = scales.POUNDS[i]
	rear = scales.rear[i]
	ends = scales.weights(i)

func _draw():
	var mid := size.x*0.5
	var ink := Color("2c2521")
	var brass := Color("dc9a4d")
	var paper := Color("fff0cf")
	var level := ends.x==ends.y
	draw_rect(Rect2(Vector2.ZERO,size),Color("fff0d2"))
	for side in 2:
		var x := mid*side
		var paint := Color("225644") if level or ends[side]<ends[1-side] else Color("973d25")
		var title := ("FRONT" if side==0 else "REAR")+"    /    %d lb"%ends[side]
		draw_string(face,Vector2(x,25),title,HORIZONTAL_ALIGNMENT_CENTER,mid,18,paint)
		draw_rect(Rect2(x+18,38,mid-36,74),Color("552f23"))
		for n in 11:
			draw_rect(Rect2(x+21+n*(mid-42)/11,42,(mid-42)/11-1,67),Color("80462a"))
		for wheel in [-1,1]:
			var hub := Vector2(x+mid/2+wheel*28,137)
			draw_circle(hub,19,ink,true,-1,true)
			draw_circle(hub,13,paint,true,-1,true)
			draw_circle(hub,6,brass,true,-1,true)
		var n := 0
		for j in loads.size():
			if ((rear>>j)&1)==side:
				n += 1
		var step := minf(59,(mid-44)/maxi(1,n))
		var left := x+mid/2-n*step/2
		for j in loads.size():
			if ((rear>>j)&1)!=side:
				continue
			var h: float = 36+28.0*loads[j]/loads.max()
			var box := Rect2(left+1,109-h,step-2,h)
			draw_rect(box,Color("dc9b55"))
			draw_rect(box.grow(-3),Color("844823"),false,2)
			draw_string(face,Vector2(left,115-h/2),str(loads[j])+" lb" if level else str(j+1),HORIZONTAL_ALIGNMENT_CENTER,step,12 if level else 17,ink)
			left += step
		draw_rect(Rect2(x+16,111,mid-32,9),paint)
	draw_rect(Rect2(12,155,size.x-24,5),ink)
	draw_rect(Rect2(mid-15,113,30,5),brass)
	draw_rect(Rect2(mid-10,38,20,74),ink)
	draw_rect(Rect2(mid-4,41,8,68),paper)
	var shift := 29.0*(ends.x-ends.y)/(ends.x+ends.y)
	draw_circle(Vector2(mid,75+shift),7,Color("225644" if level else "bd5228"),true,-1,true)
