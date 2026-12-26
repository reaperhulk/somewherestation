extends "res://flatcar.gd"

var cargo: Node3D
var guest: Node3D
var sleeve := []
var boarded := 0.

func build(town: int):
	deck(LIVERY[town])
	brake_wheel()
	for y in [1.,1.154]:
		part(Vector3(-.32,y,0),Vector3(.04,.099,.89),WOOD)
	for side in [-1,1]:
		part(Vector3(-.32,1.034,side*.416),Vector3(.058,.399,.06),WOOD)
		for bay in 2:
			var p := Vector3(-1.115+1.83*bay,1.06,side*.499)
			part(p,Vector3(.34,.21,.021),BRASS)
			part(p+Vector3(0,0,.014*side),Vector3(.316,.185,.011),"e79124" if not bay else "16777c")
			part(p+Vector3(.084,0,.021*side),Vector3(.047,.184,.007),"fff1bd")
	running_parts()
	finish(true)
	prepare_small()

func weight() -> float:
	return 1.06+(.035 if cargo else 0.)+(.02 if guest else 0.)

func title() -> String:
	return "Spare bay" if not count else "%d of 2 aboard"%count

func board(flags,side: int,metres: float):
	var parcel = flags.posts[side][1]
	parcel.reparent(self,false)
	parcel.show()
	count += 1
	if side==0:
		cargo = parcel
		cargo.position = Vector3(-.92,.87,0)
		cargo.rotation.y = PI/2
	else:
		parcel.position = Vector3(.78,.87,0)
		guest = flags.guest
		guest.reparent(self,false)
		guest.position = Vector3(.075,.87,-.05)
		guest.rotation.y = PI+.19
		sleeve = flags.sleeves[1]
		boarded = metres
		greet(metres)
		if reduced: guest.batches[1].mesh = small_drum

func greet(metres: float):
	var travel := maxf(0.,metres-boarded)
	if travel>10. and not sleeve: return
	guest.wave_hand(sleeve,1.-smoothstep(5.,10.,travel),travel*.52)
	if travel>=10.: sleeve = []

func select_detail(depth: float,pixels: float):
	var previous := reduced
	super(depth,pixels)
	if reduced==previous: return
	batches[1].mesh = small_drum if reduced else part_mesh(1)
	if guest: guest.batches[1].mesh = small_drum if reduced else guest.part_mesh(1)
