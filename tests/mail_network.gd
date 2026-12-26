extends SceneTree

# Only the paired winter towns, depot departures, first autumn office
# and signature order affect the search. Reuse identical searches across
# building orders while checking all three jobs on every railway.
var lengths := {}
var totals := []
var c := preload("res://valley_council.gd").new()

func length(town: int,office: int,legacy := false) -> int:
	var signatures := []
	for i in 3: signatures.append(c.built[3*i+(town+i)%3])
	signatures.append(town)
	var outbound: int = (1<<c.water.served[0]) | (1<<c.outings.sponsor)
	var key := [signatures,office,c.winter.supplied[2],outbound,legacy]
	if not lengths.has(key):
		var m = c.mail
		m.delivered = [office] if office>=0 else []
		m.networks[town] = 0
		m.prepare(c,town,legacy)
		assert(m.signatures==signatures and m.office==office)
		assert(m.target>0 and m.target<=m.LIMIT)
		lengths[key] = m.target
	return lengths[key]

func _init():
	var improved := 0
	var saved := 0
	var faster := 0
	var slower := 0
	var matched := 0
	for home in 3:
		c.home = home
		for pattern in 64:
			c.built = []
			for bit in 6:
				c.built.append((home+1+((pattern>>bit)&1))%3)
				if bit%2: c.built.append(home)
			for last in 3:
				c.winter.supplied = [(last+1)%3,(last+2)%3,last]
				for spring in 3:
					c.outings.sponsor = spring
					var costs := [[],[],[]]
					for summer in 3:
						c.water.served = [summer,(summer+1)%3,(summer+2)%3]
						for first in 3:
							var total := length(first,-1)
							for offset in [1,2]: total += length((first+offset)%3,first)
							totals.append(total)
							costs[first].append(total)
							if summer==spring:
								var old := length(first,-1,true)
								for offset in [1,2]: old += length((first+offset)%3,first,true)
								assert(old>=total)
								if total<old: improved += 1
								saved = maxi(saved,old-total)
					for row in costs:
						var shared: int = row.pop_at(spring)
						if shared<row.min(): faster += 1
						elif shared>row.min(): slower += 1
						else: matched += 1
	var jobs := []
	for key in lengths:
		if not key.back(): jobs.append(lengths[key])
	print("Clerk improved ",improved," max savings ",saved," vs best split ",faster," faster, ",matched," tied, ",slower," slower")
	assert(improved>0 and faster>0 and slower>0)
	print("Mail network ",totals.size()," combinations, ",jobs.min()," to ",jobs.max()," per job, ",totals.min()," to ",totals.max()," trains total")
	assert(totals.size()==15552 and totals.min()==17 and totals.max()==33)
	assert(jobs.min()==5 and jobs.max()==12)
	print("Mail network tests passed")
	quit()
