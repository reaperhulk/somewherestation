extends RefCounted

# Weight slips in charter order. Each load has one partition, up to
# reversing the car. The first two packages begin in the rear.
const POUNDS := [
	[20,40,50,30], [140,50,30,80,20], [180,300,120,60,40,220],
	[90,20,60,130], [60,30,40,50,20], [45,15,10,25,40,65],
	[5,11,7,13], [40,140,60,200,240], [20,50,60,70,130,170]
]
const NOTES := [
	"Marta tied a red ribbon around the stakes meant for the summit.",
	"Elena packed felt between the sheets so the baby could sleep.",
	"Edith took the press apart and numbered every bolt in chalk.",
	"Tomás cut the corner posts a foot longer for the sandy ground.",
	"Mrs. Reed tucked a pencil inside each desk for the first lesson.",
	"Inés wrapped the roots in wet sacking before the morning heat.",
	"Mr. Bell saved a copy of the march for the conductor.",
	"The brothers slipped the narrow pipes inside the wider ones.",
	"Dr. Chen lined the instrument cases with scraps of blue velvet."
]
var rear := [3,3,3,3,3,3,3,3,3]

func available(s, i: int) -> bool:
	if s.level<1 or i not in range(9):
		return false
	var count: int = s.stamps[i/3]
	return i%3<count or (i%3==count and s.charter.held[i/3]==s.charter.GOODS)

func weights(i: int) -> Vector2i:
	var result := Vector2i.ZERO
	for j in POUNDS[i].size():
		result[(rear[i]>>j)&1] += POUNDS[i][j]
	return result

func preview(i: int, j: int) -> Vector2i:
	var change: int = POUNDS[i][j] if rear[i]&(1<<j) else -POUNDS[i][j]
	return weights(i)+Vector2i(change,-change)

func balanced(i: int) -> bool:
	var ends := weights(i)
	return ends.x==ends.y

func move(s, i: int, j: int) -> bool:
	if not available(s,i) or j not in range(POUNDS[i].size()) or balanced(i):
		return false
	rear[i] ^= 1<<j
	return true

func count() -> int:
	var n := 0
	for i in 9:
		n += int(balanced(i))
	return n

func next(s, current := -1, unfinished := false) -> int:
	for offset in range(1,10):
		var i := (current+offset)%9
		if available(s,i) and (not unfinished or not balanced(i)):
			return i
	return -1

func restore(s, data: Variant):
	if not data is Array or data.size()!=9:
		return
	for i in 9:
		if available(s,i) and data[i] is int and data[i] in range(1<<POUNDS[i].size()):
			rear[i] = data[i]
