extends "res://planters.gd"

# Local origin on the upper medicine chest. Each reply can arrive first.
var shown := [-1,-1,-1]

func settle(choices: Array):
	if shown==choices: return
	shown = choices.duplicate()
	if choices.max()<0:
		mesh = null
		return
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if choices[0]>=0: print_block(choices[0]==0)
	if choices[1]>=0: quilt(choices[1]==0)
	if choices[2]>=0: breakfast(choices[2]==0)
	mount(finish(),Vector3(4.84,3.017,-13.56),14.)
	name = "Clinic gifts"

# Cut paper silhouettes in the plane facing the square.
func oval(p: Vector3, w: float, h: float, ink: String, n := 16):
	for i in n:
		var a := Vector2.RIGHT.rotated(i*TAU/n)
		var b := Vector2.RIGHT.rotated((i+1)*TAU/n)
		face(p,p+Vector3(w*b.x,h*b.y,0),p+Vector3(w*a.x,h*a.y,0),Color(ink))

func print_block(moon: bool):
	var p := Vector3(.227,.5,-.218)
	plank(p,Vector3(.52,.574,.037),"60351e")
	plank(p+Vector3(0,0,.021),Vector3(.493,.548,.011),"daa953")
	plank(p+Vector3(0,0,.03),Vector3(.467,.522,.01),"ffe4ae")
	p.z += .038
	plank(p,Vector3(.391,.444,.004),"234577" if moon else "cd6b34")
	p.z += .006
	if moon:
		oval(p,.14,.14,"a0d8ef",32)
		oval(p+Vector3(.047,.035,.002),.116,.116,"234577",32)
		for v in [Vector2(.085,.042),Vector2(-.126,.145),Vector2(.129,-.134),Vector2(.015,.166),Vector2(-.146,-.102)]:
			oval(p+Vector3(v.x,v.y,.004),.014,.024,"fff2c6",4)
	else:
		oval(p+Vector3(-.06,.086,0),.087,.087,"ffd777")
		for x in [-.044,.023]:
			plank(p+Vector3(x,-.122,.003),Vector3(.012,.09,.005),"372733")
		oval(p+Vector3(0,-.05,.007),.124,.094,"213549")
		oval(p+Vector3(-.035,-.034,.009),.08,.047,"7796a1")
		oval(p+Vector3(.085,.04,.011),.058,.07,"ffe4ae")
		oval(p+Vector3(.097,.046,.013),.044,.053,"202434")
		oval(p+Vector3(.109,.062,.016),.01,.01,"fff4bb",8)
		oval(p+Vector3(.144,.041,.017),.039,.018,"ffbd36",4)
		oval(p+Vector3(.09,.125,.012),.009,.043,"212439")
		oval(p+Vector3(.116,.153,.013),.034,.02,"212439")

func quilt(blue: bool):
	var dye := "213768" if blue else "b12021"
	for i in 3:
		var p := Vector3(.005*sin(i*4.),.032+.058*i,.042)
		plank(p,Vector3(.421,.059,.353),dye)
		plank(p,Vector3(.425,.032,.358),"ffe0a3")
		for j in 9:
			oval(p+Vector3(.045*(j-4),0,.181),.022,.016,dye,4)
	for x in 5:
		for z in 4:
			var p := Vector3(.076*(x-2),.179,.042+.077*(z-1.5))
			var a := Vector3.RIGHT*.038
			var b := Vector3.BACK*.038
			var color := Color("ffe8b6" if (x+z)%2 else ("709abe" if blue else "ee893e"))
			face(p-a,p+b,p+a,color)
			face(p-a,p+a,p-b,color)

func breakfast(mint: bool):
	var p := Vector3(.388,-.39,.052)
	lathe(p,[[0,.076],[.014,.087],[.161,.087],[.18,.063],[.202,.065],[.21,.082],[.23,.082],[.23,0]],
		["642709","b4500c","ffa31b","f1b044","703610","955625","dc9242"],16)
	lathe(p,[[.051,.089],[.123,.089]],["ffe0a1"],16)
	oval(p+Vector3(0,.088,.091),.031,.032,"813816",6)
	p.x += .202
	if mint:
		lathe(p,[[0,.06],[.023,.078],[.134,.092],[.15,.093],[.15,.081],[.127,.08],[.127,0]],
			["21486c","e6dac0","225683","fff6d6","f3dec5","652713"],16)
		for i in 6:
			var tip := p+Vector3(.103,.205+.042*sin(i*8.),0).rotated(Vector3.UP,i*2.4)
			stalk(p+Vector3.UP*.127,tip,i*2.4,.32)
	else:
		lathe(p,[[0,.101],[.153,.033],[.179,.034],[.24,.046],[.253,.023],[.269,.047],[.312,.05],[.333,.028],[.34,0]],
			["e1ab4e","b23822","ffde8c","b44820","e8ac55","ffe7a5","d1a455","a56f30"],10)
		plank(p+Vector3.UP*.222,Vector3(.24,.039,.041),"e8b55d")
		for side in [-1,1]:
			oval(p+Vector3(.018*side,.295,.051),.006,.009,"503428",6)
