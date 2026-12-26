extends Label

var job := -1
var failure := ""
var used := 0.
var limit := 0.
var gate := 0.
var band := 0.
var collected := false
var title := ""

func begin(cab):
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size",18)
	custom_minimum_size.y = 40
	var w = cab.game.service.council.winter
	var final: bool = cab.warrant==2
	job = w.supplied[int(cab.second_leg) if final else cab.warrant]
	title = w.trials.JOBS[job]+"    /    "
	var span: float = cab.target-cab.metres
	used = 0.
	collected = false
	match job:
		0:
			# v² = u² + 2as. Reserve enough power to reach the platform
			# against rolling drag, plus a small margin for braking.
			limit = power_needed(cab)+(.95 if final else 1.65)
		1: limit = 2.9 if final else 3.5
		2:
			gate = cab.metres+span*.5
			var safe := minf(cab.LIMIT,sqrt(span*minf(cab.thrust,cab.resistance)))
			limit = floorf(safe*(.78 if final else .67)*10.)/10.
			band = .4 if final else .65
	display(cab)

func power_needed(cab) -> float:
	return (2.*cab.DRAG*(cab.target-cab.metres)-cab.speed*cab.speed)/(2.*(cab.thrust+cab.DRAG))

func predicted(cab) -> float:
	return sqrt(maxf(0.,cab.speed*cab.speed-2.*cab.DRAG*(gate-cab.metres)))

func pace(cab,delta: float) -> float:
	if failure: return delta
	var step := minf(delta,.06)
	if job==2 and not collected and cab.lever!=cab.Lever.COAST:
		return step*lerpf(.22,1.,smoothstep(.7,2.,absf(predicted(cab)-limit)))
	if cab.lever!=cab.Lever.POWER: return step
	if job==0: return step*lerpf(.17,1.,smoothstep(.6,3.,power_needed(cab)))
	if job==1: return step*lerpf(.25,1.,smoothstep(.5,1.3,limit-cab.speed))
	return step

func sample(cab,before: float,initial: float):
	if failure: return
	match job:
		0:
			if cab.lever==cab.Lever.POWER: used += cab.metres-before
			if used>limit: failure = "Out of coal allowance"
		1:
			if cab.speed>limit: failure = "China chipped"
		2:
			if not collected and cab.metres>=gate:
				var t := clampf((gate-before)/maxf(.0001,cab.metres-before),0.,1.)
				if absf(sqrt(lerpf(initial*initial,cab.speed*cab.speed,t))-limit)<=band:
					collected = true
					cab.game.engine_bell.pull()
				else: failure = "Missed the mail"
	display(cab)

func display(cab):
	var ready := false
	var cue := ""
	match job:
		0:
			ready = power_needed(cab)<=-.32
			cue = "%.2f yd of power left    •    "%maxf(0.,limit-used)+("→ Coast" if ready else "↑ Power")
		1:
			ready = cab.speed>=limit-.75
			cue = "%.2f of %.1f yd/s    •    "%[cab.speed,limit]+("→ Coast" if ready else "↑ Power")
		2:
			var speed := predicted(cab)
			ready = collected or absf(speed-limit)<=band
			var action := "→ Coast" if ready else ("↑ Power" if speed<limit else "Space   Brake")
			cue = "Mail aboard    •    ↑ Power" if collected else "%.1f yd to post    •    Coasting %.1f    /    Aim %.1f    •    "%[gate-cab.metres,speed,limit]+action
	if absf(cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance))<=cab.TOLERANCE:
		cue = "Hold the brake" if cab.lever==cab.Lever.BRAKE else "Space   Brake now"
	elif cab.lever==cab.Lever.BRAKE and (job!=2 or collected): cue = "Brake on gold"
	text = failure+"    /    Finish for the fare" if failure else title+cue
	modulate = Color("ffac8a") if failure else (Color("88f1be") if ready else Color("ffda91"))

func platform(cab):
	if cab.crew_braking: failure = "First stop missed"
	text = retry() if failure else title+"First seal check passed"

func retry() -> String:
	return (failure if failure else "Second stop missed")+"    /    Retry from Winter freight"

func award(cab) -> String:
	if failure: return ""
	var s = cab.game.service
	var trials = s.council.winter.trials
	var bit: int = 1<<cab.warrant
	var result := "Repeat run" if trials.medals&bit else "New seal"
	trials.medals |= bit
	result += "    •    "+(trials.JOBS[3] if cab.warrant==2 else trials.JOBS[job])+"    /    Express +$%d"%trials.premium()
	s.register.entries[0].notes.append(result)
	return result
