extends RefCounted

# A pierced tin train on a brass spindle. All moving parts form a
# contiguous tail of the works' shadowless, distance-limited trim batch.
const GOLD := "eab354"
const LIGHT := "ffe4a3"
const DARK := "332323"
const DURATION := 3.6
var pivot: Vector3
var first := 0
var rest := []
var time := 0.
var cars := 1

func build(site,town: int):
	var n: int = site.level
	cars = 2 if n>=3 else 1
	var base: Vector3
	match town:
		0: base = Vector3(0,2.609 if n>=2 else 1.988,-.32)
		1: base = Vector3(0,2.739 if n>=5 else 2.23,0)
		2: base = Vector3.UP*(4.18 if n==6 else 2.88)
	pivot = base+Vector3.UP*.495
	# Both ends must clear the tallest stack even before the loft opens.
	if town==0: pivot.y = 3.32
	var h := pivot.y-base.y
	site.part(base+Vector3.UP*.034,Vector3(.211,.078,.211),DARK,Vector3.ZERO,1)
	site.part(base+Vector3.UP*.082,Vector3(.163,.035,.163),GOLD,Vector3.ZERO,1)
	site.part(base+Vector3.UP*h*.5,Vector3(.04,h,.04),DARK,Vector3.ZERO,1)
	if h>1.:
		site.part(base+Vector3.UP*.6,Vector3(.078,.132,.078),GOLD,Vector3.ZERO,1)
	for y in [.134,h-.077]:
		site.part(base+Vector3.UP*y,Vector3(.083,.049,.083),GOLD,Vector3.ZERO,1)
	first = site.groups[5].size()
	var coat: String = site.TRIM[site.bay_owner]
	var x := -.135 if cars==1 else -.032
	box(site,0,0,1.59,.032,GOLD)
	for side in [-1,1]:
		box(site,.723,side*.055,.197,.033,GOLD,side*-.55)
		box(site,-.716,side*.057,.156,.046,GOLD,side*-.52)
	box(site,x+.32,.112,.671,.055,DARK)
	box(site,x+.32,.135,.672,.017,LIGHT)
	# Open cab, boiler bands, steam dome, flared stack and cowcatcher.
	box(site,x+.123,.196,.231,.105,coat)
	for dx in [.02,.225]: box(site,x+dx,.303,.032,.174,coat)
	box(site,x+.122,.397,.29,.036,DARK)
	box(site,x+.122,.418,.277,.014,GOLD)
	box(site,x+.12,.253,.22,.015,LIGHT)
	box(site,x+.427,.228,.369,.144,coat)
	box(site,x+.426,.297,.378,.014,GOLD)
	for dx in [.266,.431,.565]: box(site,x+dx,.226,.017,.14,GOLD)
	box(site,x+.611,.226,.051,.153,DARK)
	box(site,x+.339,.324,.072,.065,GOLD)
	box(site,x+.339,.359,.055,.017,LIGHT)
	box(site,x+.535,.359,.051,.113,DARK)
	box(site,x+.535,.416,.115,.055,coat)
	box(site,x+.535,.451,.13,.024,GOLD)
	box(site,x+.649,.129,.14,.036,coat,-.61)
	box(site,x+.642,.279,.05,.053,LIGHT)
	box(site,x+.183,.069,.175,.016,LIGHT)
	for dx in [.099,.267,.536]:
		wheel(site,x+dx,.068 if dx<.4 else .046)
	for i in cars:
		var cx := x-.182-i*.313
		box(site,cx+.16,.118,.07,.024,DARK)
		box(site,cx,.166,.281,.116,site.TRIM[town])
		box(site,cx,.224,.297,.022,GOLD)
		box(site,cx,.108,.289,.019,DARK)
		for side in [-1,1]:
			box(site,cx+.124*side,.166,.014,.095,GOLD)
			wheel(site,cx+.084*side,.041)
		box(site,cx,.164,.06,.06,LIGHT,PI/4)
	for i in range(first,site.groups[5].size()):
		rest.append(site.groups[5][i][0])

func box(site,x: float,y: float,w: float,h: float,paint: String,angle := 0.):
	var depth := .048 if paint==LIGHT else .039 if paint==GOLD else .032 if paint==DARK else .024
	site.part(pivot+Vector3(x,y,0),Vector3(w,h,depth),paint,Vector3(0,0,angle),5,2)

func wheel(site,x: float,r: float):
	for i in 8:
		var a := i*PI/4
		box(site,x+cos(a)*r,.027+r+sin(a)*r,.016,.86*r,GOLD,a)
	box(site,x,.027+r,r*1.65,.012,DARK)
	box(site,x,.027+r,.012,r*1.65,DARK)
	box(site,x,.027+r,.03,.03,LIGHT,PI/4)

func gust(site):
	time = DURATION
	site.set_process(true)

func advance(site,delta: float):
	time = maxf(0.,time-delta)
	var t := DURATION-time
	var angle := 1.53*sin(t*4.8)*exp(-t*.88)*smoothstep(0.,.45,time)
	var spin := Basis(Vector3.UP,angle)
	var motion := Transform3D(spin,pivot-spin*pivot)
	for i in rest.size():
		site.batches[5].set_instance_transform(first+i,motion*rest[i])
