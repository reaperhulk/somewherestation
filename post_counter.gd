extends "res://model.gd"

func build(office):
	position = office.FOCUS-Vector3.UP*.9
	street_details = true
	var blue: bool = office.dates[0]>0
	var trim := "235578" if blue else "9c3826"
	var ivory := "ffdfa0"
	var jobs: Array = office.counts()
	# Painted counter, tongue-and-groove back, and striped canvas hood.
	part(Vector3(0,.072,0),Vector3(1.72,.14,1.13),"754027",Vector3.ZERO,0,DECKING,10)
	part(Vector3(0,1.,-.452),Vector3(1.54,1.72,.072),trim)
	part(Vector3(0,.482,.33),Vector3(1.48,.685,.18),trim)
	part(Vector3(0,.842,.33),Vector3(1.68,.072,.386),"d79a54")
	for side in [-1,1]:
		part(Vector3(0,.485+side*.264,.427),Vector3(1.47,.042,.034),ivory)
		part(Vector3(.746*side,.95,.33),Vector3(.09,1.65,.09),"64321e")
		part(Vector3(.746*side,1.49,.33),Vector3(.124,.067,.124),ivory)
	for j in 13:
		var x := (j-6)*.14
		var color := trim if j%2==0 else ivory
		part(Vector3(x,1.862,0),Vector3(.14,.053,1.29),color,Vector3(.115,0,0))
		part(Vector3(x,1.727,.63),Vector3(.141,.16,.044),color)
	# A folded envelope and a wax button on the front.
	part(Vector3(0,.49,.437),Vector3(.58,.323,.029),ivory)
	for side in [-1,1]:
		part(Vector3(.135*side,.568,.458),Vector3(.304,.019,.009),WOOD,Vector3(0,0,side*.47))
	part(Vector3(0,.492,.469),Vector3(.095,.023,.095),"ae3024",Vector3(PI/2,0,0),1)
	if jobs[0]:
		figure(Vector3(-.237,.14,-.065),"327568","fff0bc","bf7749",1.29,true,"461e18")
		for i in 3:
			part(Vector3(-.51,.895+i*.033,.36),Vector3(.247,.03,.154),ivory,Vector3(0,.13*i,0))
	if jobs[0]==2:
		figure(Vector3(.462,0,.914),"934228","edba6c","d69b71",1.,false,"421f18")
		part(Vector3(.462,.555,1.062),Vector3(.278,.171,.037),ivory,Vector3(.16,0,0))
	if jobs[1]:
		part(Vector3(0,1.204,-.398),Vector3(1.38,.76,.08),"361916")
		for i in 6: part(Vector3((i-2.5)*.28,1.21,-.3),Vector3(.031,.78,.16),"d09250")
		for i in 4: part(Vector3(0,.844+i*.244,-.30),Vector3(1.43,.03,.16),"ce8340")
		for i in [0,2,3,4,6,9,10,12,13]:
			part(Vector3((i%5-2)*.28,.931+.244*(i/5),-.287),Vector3(.196,.114,.092),ivory,Vector3(0,0,.12))
	if jobs[1]==2:
		for spec in [[.905,.287,.048],[1.01,.069,.21],[1.122,.372,.042]]:
			part(Vector3(.413,spec[0],.33),Vector3(spec[1],spec[2],spec[1]),BRASS,Vector3.ZERO,1)
		part(Vector3(.413,1.237,.33),Vector3(.259,.19,.19),"bf7542")
		part(Vector3(.413,1.237,.33),Vector3(.03,.2,.203),ivory)
	finish()
