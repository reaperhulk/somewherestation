extends RefCounted

const TIP := 2
# One bit for each order at the sending workplace. The buyer and line
# are permanent entries in the waybill ledger.
var signed := [0,0,0]

func eligible(c,buyer: int) -> Array:
	var m = c.mail
	if buyer<0 or (buyer!=m.job and buyer not in m.delivered): return []
	for row in c.orders.Links.routes(c):
		if row.buyer!=buyer or row.next>=0 or row.blocked>=0: continue
		var result := []
		for slot in row.slots:
			var line: int = c.orders.corridor(c,slot.source,buyer)
			if m.networks[buyer]&(1<<(line-3)):
				result.append([slot.source,slot.rank,buyer,line])
		return result
	return []

func offer(c,line: int) -> Array:
	if line<3: return []
	for item in eligible(c,c.mail.job):
		if item[3]==line and not signed[item[0]]&(1<<item[1]): return item
	return []

func bonus(c,line: int) -> int:
	var amount := 0
	if line>=3:
		for source in 3:
			if not signed[source]: continue
			var orders: Array = c.orders.sent[source]
			for rank in orders.size():
				if signed[source]&(1<<rank) and c.orders.corridor(c,source,orders[rank])==line: amount += TIP
	return amount

func restore(c,data):
	if not data is Array or data.size()!=3: return
	for buyer in 3:
		for item in eligible(c,buyer):
			var mask = data[item[0]]
			if mask is int and mask in range(64): signed[item[0]] |= mask&(1<<item[1])
