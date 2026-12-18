extends RefCounted

# The audience travels to the current stop and the plates go ahead by freight.
# Any two distinct towns determine a circuit through all three.
const COST = 450
const ROUTES = [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const NOTES = [
	"Edith puts a lamp behind the depot print. The youngest children line up to buy tickets at the tiny window.",
	"Tomás points to the creek crossing. The carpenters in the back row can pick out the timbers they cut.",
	"Mr. Bell lowers the lights at the tunnel picture. Someone in the last row whistles. The whole hall answers."
]
var funded := false
var route := -1
var leg := 0
var finished := 0
var circuits := 0

func mounted() -> int:
	if circuits>0:
		return 7
	var mask := 0
	for i in leg:
		mask |= 1<<ROUTES[route][i]
	return mask

func different() -> int:
	var count := 0
	for i in ROUTES.size():
		count += (finished>>i)&1
	return count

func next_town(kind: int) -> int:
	return ROUTES[route][(leg+kind)%3] if leg else -1

func bonus(passenger: int, freight: int) -> int:
	if not funded or passenger not in range(3) or freight not in range(3) or passenger==freight:
		return 0
	if leg==0:
		return 20
	if passenger!=next_town(0) or freight!=next_town(1):
		return 0
	if leg==1:
		return 20
	return 45 if finished & (1<<route) else 75

func circuit_for(passenger: int, freight: int) -> int:
	return ROUTES.find([passenger,freight,3-passenger-freight])

func advance(passenger: int, freight: int):
	if bonus(passenger,freight)==0:
		return
	if leg==0:
		route = circuit_for(passenger,freight)
	leg += 1
	if leg==3:
		finished |= 1<<route
		circuits += 1
		route = -1
		leg = 0

func restore(data: Variant):
	if not data is Array or data.size()!=4:
		return
	for value in data:
		if not value is int:
			return
	if data[1] not in range(3) or data[2] not in range(64) or data[3]<0:
		return
	if (data[1]==0 and data[0]!=-1) or (data[1]>0 and data[0] not in range(6)):
		return
	if (data[3]==0)!=(data[2]==0):
		return
	finished = data[2]
	if different()>data[3]:
		finished = 0
		return
	funded = true
	route = data[0]
	leg = data[1]
	circuits = data[3]
