extends RefCounted

# Six columns, four rows. The long rails, T-shaped fruit racks and
# L-shaped benches all occupy four squares. Each layout admits both
# colors on the brass star. The two routes use different decks.
const BOARDS := {
	1:[[0xfebfeb,1],[0xfaffaf,1],[0xbfebfe,3],[0xaffaff,7],[0x7fd7fd,7],[0xfbebfe,14],[0x7dff5f,15],[0xfaffbe,22],[0xf5ff7d,8],[0xbfebef,7],[0xbeffaf,2],[0x7fd7df,10],[0xfafbfe,19],[0xf7d7fd,15]],
	2:[[0x7df7df,0],[0xfefaef,2],[0xfe3ffd,3],[0xfffe79,5],[0xfff3fc,13],[0xf0ffff,7],[0xfe5fef,9],[0xff7cfb,7],[0xe6fffd,7],[0xfb9dff,19],[0x9fdfef,6],[0xfbff67,16],[0xf3dffb,8],[0xffeeaf,18]],
	3:[[0x79ffdf,0],[0x7beffe,2],[0xfbffbc,4],[0xfbff8f,3],[0xf3effe,6],[0xfbfbde,7],[0xffdfe5,0],[0x7fff5e,11],[0xf1fffd,8],[0xfffef1,4],[0x97ff7f,12],[0xf3efef,9],[0x3fefef,18],[0xbfff8f,13]],
	5:[[0xffff78,3],[0x73ffef,1],[0xe7fffa,4],[0xffbe7b,9],[0xffeefa,11],[0xffffaa,15],[0xe7ffee,14],[0x77beff,22],[0xfff6dd,4],[0xf6ffe7,8],[0xfffd5e,4],[0x7fdfd7,7],[0x47ffff,15],[0xbbcfff,8]],
	6:[[0x7dffcf,0],[0xeeffcf,2],[0xbffb6f,12],[0xffcfbe,4],[0x9fddff,4],[0xff5def,18],[0xbfff3e,17],[0xf79fdf,20],[0xf7fff4,20],[0xbf3ffb,19],[0xbfee7f,13],[0x7ddffb,8],[0xbfffce,13],[0xffaf9f,19]],
	7:[[0x1ffbff,0],[0xf3ffcf,1],[0x7df7f7,2],[0xebffdd,7],[0xe7fb7f,12],[0xff9ff9,15],[0xffbfc7,12],[0x7bffaf,5],[0xfafefb,19],[0x7bfbef,7],[0xfebd7f,6],[0xffcbfe,9],[0xffdf97,14],[0xffef1f,15]],
}
const SHAPES := [
	[Vector2i.ZERO,Vector2i.RIGHT,Vector2i(2,0),Vector2i(3,0)],
	[Vector2i.ZERO,Vector2i.RIGHT,Vector2i(2,0),Vector2i(1,1)],
	[Vector2i.ZERO,Vector2i.RIGHT,Vector2i(2,0),Vector2i(2,1)]
]
const NAMES := ["Rails","Fruit racks","Benches"]
const PAINT := ["a44328","246447","31588b"]
static var pieces := []
var towns := []
var floor_mask := 0
var star := 0
var moves := []

static func shapes(points: Array) -> Array:
	var patterns := {}
	for turn in 4:
		for mirror in [-1,1]:
			var cells := []
			var low := Vector2i.ZERO
			var high := Vector2i.ZERO
			for point in points:
				var p := Vector2i(point.x*mirror,point.y)
				for j in turn: p = Vector2i(-p.y,p.x)
				low = low.min(p)
				high = high.max(p)
				cells.append(p)
			for y in 4-high.y+low.y:
				for x in 6-high.x+low.x:
					var mask := 0
					for cell in cells: mask |= 1<<((cell.y-low.y+y)*6+cell.x-low.x+x)
					patterns[mask] = true
	return patterns.keys()

func setup(c):
	if not pieces:
		for points in SHAPES: pieces.append(shapes(points))
	var i: int = c.shift.ticket
	towns = [c.built[i],c.home if c.built[0]==c.built[1] else c.built[1-i]]
	var layout: Array = BOARDS[3*towns[0]+towns[1]][(c.built.size()-2)*2+i]
	floor_mask = layout[0]
	star = 1<<layout[1]

func owner(mask: int) -> int:
	for t in towns:
		if mask in pieces[t]: return t
	return -1

func room() -> int:
	var free := floor_mask
	for m in moves: free ^= m
	return free

func left(t: int) -> int:
	var n := 3 if t==towns[0] else 2
	for m in moves:
		if m in pieces[t]: n -= 1
	return n

func star_town() -> int:
	for m in moves:
		if m&star: return owner(m)
	return -1

func reward() -> int:
	return star_town() if moves.size()==5 else -1

func place(mask: int) -> bool:
	if mask&room()!=mask: return false
	var t := owner(mask)
	if t<0 or not left(t): return false
	moves.append(mask)
	return true

func restore(c,data):
	if c.shift.step!=1 or not data is Array or data.size()>5: return
	setup(c)
	moves.clear()
	for m in data:
		if not m is int or not place(m):
			moves.clear()
			return

# Cover the first empty square. Looking for a particular reward must
# also constrain the piece that will eventually occupy the star.
func solve(t: int) -> Array:
	if star_town() not in [-1,t]: return []
	if not room(): return [0]
	var first := room()&-room()
	var empty := room()
	for town in towns:
		if not left(town): continue
		for m in pieces[town]:
			if not m&first or m&empty!=m or (m&star and town!=t): continue
			moves.append(m)
			var tail := solve(t)
			moves.pop_back()
			if tail: return [m]+tail
	return []

func page(ui):
	setup(ui.s.council)
	var view := preload("res://wagon_board.gd").new()
	view.build(ui,self)
