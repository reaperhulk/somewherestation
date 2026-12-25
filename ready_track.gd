extends RefCounted

# Strings run from the buffer stop to the open end. A day's move is
# reversible until departure. The booked car stays on the rail until paid.
const TOWNS := "RCS"
const START := ["RSC","RC","S"]
var tracks := START.duplicate()
var move_from := -1
var move_to := -1
var booked := -1

func left() -> int:
	return tracks[0].length()+tracks[1].length()+tracks[2].length()

func open(s) -> bool:
	return s.level>=1 and left()>0 and s.district.pledge<0 and s.album.selected<0

func end(i: int) -> int:
	return TOWNS.find(tracks[i][-1]) if i in range(3) and tracks[i] else -1

func premium() -> int:
	return 12 if move_from<0 else 8

func pay(s, town: int) -> int:
	return premium() if booked>=0 and town>=0 and end(booked)==town and open(s) else 0

func transfer(a: int,b: int):
	tracks[b] += tracks[a][-1]
	tracks[a] = tracks[a].left(-1)

func shunt(a: int,b: int) -> bool:
	if move_from>=0 or a==b or end(a)<0 or b not in range(3) or tracks[b].length()>=3: return false
	booked = -1
	transfer(a,b)
	move_from = a
	move_to = b
	return true

func undo():
	booked = -1
	if move_from>=0:
		transfer(move_to,move_from)
		move_from = -1
		move_to = -1

func depart(paid: bool):
	if paid:
		tracks[booked] = tracks[booked].left(-1)
	booked = -1
	move_from = -1
	move_to = -1

func pack() -> Array:
	return tracks+[move_from,move_to,booked]

func restore(data: Variant, freight: int, day: int):
	if not data is Array or data.size()!=6: return
	for i in 3:
		if not data[i] is String or data[i].length()>3: return
		if not data[i+3] is int or data[i+3] not in range(-1,3): return
	var cars: String = data[0]+data[1]+data[2]
	if 6-cars.length()>day-1: return
	for town in TOWNS:
		if cars.count(town)>2: return
		cars = cars.replace(town,"")
	if cars: return
	var a: int = data[3]
	var b: int = data[4]
	var car: int = data[5]
	if (a<0)!=(b<0): return
	if a>=0 and (a==b or data[a].length()==3 or not data[b]): return
	tracks = data.slice(0,3)
	move_from = a
	move_to = b
	booked = car if freight>=0 and end(car)==freight else -1

func reachable(town: int) -> bool:
	for i in 3:
		if end(i)==town: return true
		if move_from>=0 or tracks[i].length()<2 or TOWNS.find(tracks[i][-2])!=town: continue
		for j in 3:
			if i!=j and tracks[j].length()<3: return true
	return false
