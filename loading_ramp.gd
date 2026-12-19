extends RefCounted

# The top faces of the runners connect the platform to the boxcar floor.
const PLATFORM := 0.34
const FLOOR := 0.83
const RISE := FLOOR-PLATFORM
const RUN := 0.87
const LENGTH := sqrt(RUN*RUN+RISE*RISE)
const ANGLE := atan2(RISE,RUN)
const WIDTH := 0.324 # Half the track gauge
const RADIUS := 0.076
const TOE := -RADIUS*RISE/(LENGTH+RUN)
const CREST := RUN-RADIUS*RISE/LENGTH

# Height of the hub over its parked height. At the lower joint the wheel
# touches both surfaces. At the upper joint it pivots around the lip.
static func lift(z: float) -> float:
	if z<=TOE: return 0.
	if z<=CREST: return (z-TOE)*RISE/RUN
	if z>=RUN: return RISE
	return RISE-RADIUS+sqrt(RADIUS*RADIUS-(RUN-z)*(RUN-z))

# Arc length of that same path, measured from the lower joint.
static func travel(z: float) -> float:
	if z<=TOE: return z-TOE
	if z<=CREST: return (z-TOE)*LENGTH/RUN
	var incline := (CREST-TOE)*LENGTH/RUN
	if z>=RUN: return incline+RADIUS*ANGLE+z-RUN
	return incline+RADIUS*(ANGLE-asin((RUN-z)/RADIUS))
