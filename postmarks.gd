extends RefCounted

const CARDS := [
	["The missing R","Edith prints Ramón’s name in the paper. Her apprentice sets the R a little higher than the other letters so he can find it."],
	["A blue border","The orchard sends Edith a sheet of pressed blossoms. She inks the stems and rolls a blue border around the Sunday page."],
	["Second violin","A folded proof falls out of Mr. Bell’s music. On the blank side Edith has written the part he thought he’d have to play alone."],
	["The price of ink","Inés sends a basket of apples to pay for an advertisement. The printer sends back the basket with the change, two little pies."],
	["Next spring","The seed from the letter has put up two leaves. Her sister ties a twist of yellow yarn around the pot so nobody weeds it."],
	["Orchard time","Mr. Bell sends the picking song in three parts. Inés finds room for a fourth, a low note that belongs to the mule."],
	["A small notice","Mr. Bell asks Edith to print a correction. The solo was played by the girl in the second row. The man in front was turning pages."],
	["Porch seats","A crate of apples comes back with a plan for a porch concert penciled on the lid. The crates themselves will do for seats."],
	["The last bar","Mr. Bell’s mother writes again. This time she encloses the last bar of the tune. He has been finishing it wrong since he was ten."]
]
var mask := 0
var rounds := preload("res://round_letters.gd").new()

func count() -> int:
	var n := 0
	for i in 9: n += (mask>>i)&1
	return n

func fresh(s, p: int, f: int) -> bool:
	return s.replies==7 and s.carries_mail(p) and f in range(3) and not (mask & (1<<(3*p+f)))

# Breadth first over (marks, waiting bag). Repeating an old route can
# bring back the only bag we still need. Return the first leg and length.
func plan(bag: int) -> Vector2i:
	if mask==511 or bag not in range(3): return Vector2i(-1,0)
	var queue := [Vector4i(mask,bag,-1,0)]
	var seen := {mask*3+bag:true}
	var head := 0
	while head<queue.size():
		var state: Vector4i = queue[head]
		head += 1
		for next in 3:
			var key := state.y*3+next
			var marks := state.x | (1<<key)
			var first := key if state.z<0 else state.z
			if marks==511: return Vector2i(first,state.w+1)
			var id := marks*3+next
			if not seen.has(id):
				seen[id] = true
				queue.append(Vector4i(marks,next,first,state.w+1))
	return Vector2i(-1,0)

func restore(value: Variant):
	mask = value if value is int and value in range(512) else 0
