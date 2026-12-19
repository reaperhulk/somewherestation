extends RefCounted

# Each reply rides with a regular booking. The signed date records how
# the answer travelled. Positive means the coach, negative the freight van.
const WRITERS := ["Marta","Elena Ortega","Edith","Tomás","Mrs. Reed","Inés","Mr. Bell","Ramón Diaz","Dr. Chen"]
const QUESTIONS := [
	"We left one stake at the fork. The east trail climbs to the first light. The west one leads to a spring. Which shall I mark for visitors?",
	"Our porch has a roof at last. There’s room for one more thing beside the door. What would make a traveler feel at home?",
	"I’ve saved a narrow column on the front page for the railway. What news would you like to see in it?",
	"The smallest calf has learned to lift the latch. We found her at the ticket window this morning. Any ideas?",
	"The pupils want to know how a train keeps time. Could you send us something for Friday’s lesson?",
	"I promised the children the first six apples. There’ll be a dozen hands reaching for them. How shall we share the crop?",
	"The march is ready. Our youngest player has eight bars to herself, and no idea how to end them. What does a train sound like to you?",
	"Water came through the pipe at noon. There’s enough for one more tap in the square. Where would you put it?",
	"Our patients spend a good deal of time looking at one blank wall. What might we put there to make the wait a little shorter?"
]
const CHOICES := [
	["Invite a guide for the sunrise walk","Send a painted sign for the spring"],
	["Ask a fiddler to play on the porch","Send a rocking chair"],
	["Invite passengers to tell their stories","Send the freight clerk’s tally"],
	["Ask Ben to teach her a whistle","Send a second latch"],
	["Offer the conductor a seat to school","Send a spare pocket watch"],
	["Invite the cook to bake a pie","Send a little cider press"],
	["Ask the engineer to whistle the tune","Send an old brass bell"],
	["Invite the schoolchildren to choose","Send a stone trough"],
	["Invite Rosa to take a portrait","Send a map of the valley"]
]
const ANSWERS := [
	["Marta’s walkers reach the rim just in time to see the sun catch the brass on No. 7.","A blue arrow points down to the spring. Marta hangs a tin cup on the last stake."],
	["Elena’s fiddler plays until the porch boards shake. Two travelers miss their train on purpose.","Elena has worn two pale arcs in the porch boards rocking her little boy to sleep."],
	["Edith prints a story from the quietest passenger. His daughter recognizes it and writes from Tucson.","A line in Edith’s tally reads “One piano, upright.” Underneath, in smaller type, “Now sideways.”"],
	["Ben whistles twice. The calf trots home from the depot with half the children behind her.","The new latch holds. Tomás tells us the calf now spends her mornings studying the hinges."],
	["Mrs. Reed’s pupils call out the stops. The conductor finally gets to sit by the window.","The class times the train with the watch. Mrs. Reed gives everyone an extra minute at recess."],
	["Inés cuts twelve little slices. The cook has made a thirteenth out of the scraps for the engineer.","Inés pours twelve cups. The children plant the pips in a row beside the schoolhouse."],
	["A small cornet calls across the square. From the far end of the line, No. 7 answers.","Mr. Bell gives the youngest player the last note. She strikes the bell with a teaspoon."],
	["Ramón fits a low tap beneath the cottonwood. A line of muddy boots forms before the cement sets.","Two tired mules drink from Ramón’s trough. A sparrow takes a bath in the overflow."],
	["Rosa’s portrait shows Dr. Chen laughing so hard that even the children forget to be afraid.","Dr. Chen gives each visitor a pin. By evening the whole valley glitters on the clinic wall."]
]

var draft := -1
var dates := [0,0,0,0,0,0,0,0,0]

func count() -> int:
	return 9-dates.count(0)

func available(s, i: int) -> bool:
	return i in range(9) and s.stamps[i/3]>i%3 and not dates[i]

func write(s, i: int, kind: int) -> bool:
	if not available(s,i) or kind not in [0,1] or draft>=0:
		return false
	draft = 2*i+kind
	return true

func rides(s, p: int, f: int) -> bool:
	return draft>=0 and s.district.pledge<0 and (p if draft%2==0 else f)==draft/6

func route(s) -> int:
	var town := draft/6
	var other: int = s.manifest[1-draft%2]
	if other<0:
		other = town
	return town*3+other if draft%2==0 else other*3+town

func outcome(i: int) -> String:
	return ANSWERS[i][int(dates[i]<0)]

func deliver(day: int) -> String:
	var i := draft/2
	dates[i] = day if draft%2==0 else -day
	draft = -1
	return outcome(i)

func latest(town: int) -> int:
	var best := -1
	for i in range(town*3,town*3+3):
		if dates[i] and (best<0 or absi(dates[i])>absi(dates[best])):
			best = i
	return best

func restore(s, data: Variant):
	if not data is Array or data.size()!=10 or not data[9] is int or data[9] not in range(-1,18):
		return
	var used := {}
	for i in 9:
		var d = data[i]
		if not d is int or d<=-s.day or d>=s.day: return
		if d==0: continue
		var day := absi(d)
		if not available(s,i) or day<=maxi(1,absi(s.charter.dates[i])) or used.has(day):
			return
		used[day] = true
	if data[9]>=0 and (not available(s,data[9]/2) or data[data[9]/2]!=0):
		return
	dates = data.slice(0,9)
	draft = data[9]
