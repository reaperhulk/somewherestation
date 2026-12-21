extends RefCounted

# Each row is a nibble, starting at the upper left. Keep a finished pair
# of shades on the building while the class works on the next one.
const ROWS := [3,5,6,9,10,12]
const START := 0x113f
const COLORS := ["Indigo","Madder","Pine"]
var hung := 0
var draft := 0

static func count(bits: int) -> int:
	var n := 0
	while bits:
		bits &= bits-1
		n += 1
	return n

static func line(bits: int, i: int) -> int:
	return count(bits&((15<<(i*4)) if i<4 else (0x1111<<(i-4))))

static func balanced(bits: int) -> bool:
	for i in 8:
		if line(bits,i)!=2: return false
	return true

func restore(s, data):
	hung = 0
	draft = 0
	if s.stamps[1]<2 or not s.integers(data,2,0): return
	if data[0]<(3<<16) and balanced(data[0]): hung = data[0]
	if data[1]<(3<<16) and count(data[1]&65535)==8: draft = data[1]

# Find the closest of the 90 layouts. The first three rows determine
# which columns still need a light square in the fourth.
static func hint(bits: int) -> Array:
	bits &= 65535
	var fewest := 17
	var goal := bits
	for a in ROWS:
		for b in ROWS:
			for c in ROWS:
				var d: int = a^b^c
				if d not in ROWS: continue
				var test: int = a|(b<<4)|(c<<8)|(d<<12)
				var distance := count(test^bits)
				if distance<fewest and balanced(test):
					goal = test
					fewest = distance
	var pair := [-1,-1]
	for i in 16:
		if (goal^bits)&(1<<i): pair[(goal>>i)&1] = i
	return pair
