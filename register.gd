extends RefCounted

# Newest first. A dispatch is already paid when the train leaves, including
# on a quit mid-journey. Archive its fares before any ongoing jobs advance.
const LIMIT := 7
# Eight possible ticket lines plus six overlapping route bonuses.
# Exhibition and telegraph pay on mutually exclusive town pairs.
# A quilt replaces lost property and can only go on a same-town train.
const MAX_CHARGES := 14
# A stall opening follows all quilts and also needs a same-town train.
# Market parcels may add a note alongside a reunion and a photograph.
# A lantern score can travel alongside the other jobs.
# One parcel can ride with the guard.
const MAX_NOTES := 19
var entries := []

func record(s, charges: Dictionary) -> Array:
	var pair: Array = s.manifest.duplicate()
	var loads := [s.request(0,pair[0]),s.request(1,pair[1])]
	var entry := {"day":s.day,"pair":pair,"loads":loads,"charges":charges,"notes":[]}
	entries.push_front(entry)
	if entries.size()>LIMIT:
		entries.pop_back()
	return entry.notes

func photo(day: int, title: String):
	if not entries.is_empty() and entries[0].day==day:
		entries[0].notes.append("Photograph    •    "+title)

func total(index: int) -> int:
	return entries[index].charges.values().reduce(func(a,b): return a+b,0)

func valid_text(value: Variant, limit: int) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit and not "\n" in value

func valid(row: Variant, today: int) -> bool:
	if not row is Dictionary or not row.has_all(["day","pair","loads","charges","notes"]):
		return false
	if not row.day is int or row.day<1 or row.day>=today:
		return false
	if not row.pair is Array or row.pair.size()!=2 or not row.loads is Array or row.loads.size()!=2:
		return false
	for i in 2:
		if not row.pair[i] is int or row.pair[i] not in range(3) or not valid_text(row.loads[i],64):
			return false
	if not row.charges is Dictionary or row.charges.size()>MAX_CHARGES or not row.charges.has_all(["Passengers","Freight"]):
		return false
	for key in row.charges:
		if not valid_text(key,40) or not row.charges[key] is int or row.charges[key] not in range(1000):
			return false
	if not row.notes is Array or row.notes.is_empty() or row.notes.size()>MAX_NOTES:
		return false
	for note in row.notes:
		if not valid_text(note,220):
			return false
	return true

func restore(data: Variant, today: int):
	entries.clear()
	if data is Array:
		for row in data.slice(0,LIMIT):
			if valid(row,today):
				entries.append(row)
				today = row.day
