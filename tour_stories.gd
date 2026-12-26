extends RefCounted

# Each workplace sends a guest and a custodian of its consignment.
# They only meet in the coach if the player pairs their departures.
const GUEST := [
	["I forged the point we just crossed. I still lift my feet.", "My first horseshoe hangs on the school door. It’s crooked.", "I walked that span before it had a floor. Today I sat down.", "Last night I carried forty bags. Today someone took mine.", "I know my engine by the little catch in her bell.", "We used to settle accounts in eggs. I miss the eggs."],
	["We wrote our names under the lid of the very first box.", "In July I take my lunch inside the ice house. Coat and all.", "We planted peas along the fence so the little ones could reach.", "Those peaches were on the tree when I set out for market.", "My mother’s beans came west sewn into the hem of her skirt.", "They let me turn the wheel when the first flour came through."],
	["We laid the siding by day and played the dances at night.", "I work the moon with my left hand. My right is the wolf.", "Up in the gallery you can hear us all draw breath together.", "Mrs. Reed gave me one note. The song starts when I sing it.", "I’ve kept a room all winter. Even my trunk has a key.", "My father saw the play at last. He sat right by the aisle."]
]
const LOAD := [
	["The long tongs are for the new smith. He’s shy of sparks.", "See the little star on the die? Every pupil strikes one.", "We packed a spare pin. The river took the first one we dropped.", "I wound the clocks together. Listen when we reach the hour.", "I wrapped the rods in my old apron to keep the grit off.", "The scales balance to a grain. Try that on a moving train."],
	["The apple boxes have holes for air. That’s why you can smell them.", "Sawdust all round the ice. We’ll lose a finger’s breadth at most.", "I’ve been giving the seedlings sips out of my canteen.", "We lined the baskets with grass. Even a thumb can bruise a peach.", "There’s a map of each family’s garden inside the seed packets.", "The small sack goes to the baker who lent us his stone."],
	["Count the gloves by thumbs. We nearly shipped a dozen lefts.", "The painted canyon comes in halves. Mind the river at the join.", "I took the oil out of every lamp before we left the stage.", "Turn to the last page. The children wrote that verse on the train.", "The queen’s crown travels in a hatbox inside the smallest trunk.", "We rolled the velvet round a pine pole to save it a crease."]
]

# Guest speaks first. Reverse journeys have different histories.
const PACT := [
	[[],
		["Did that gate latch fit the orchard?", "Too well. Now the goats wait for me to open it."],
		["Did you find a use for those old brake shoes?", "Listen for thunder in the second act."]],
	[["We kept the first sweet apples for your apprentices.", "They sent the cores back. Look what’s growing by the forge."],
		[],
		["We packed your paper moon in our best peach crate.", "It came up over the river smelling of summer."]],
	[["Who made the little iron shoes for our stage horse?", "My daughter. She wants to know if it can dance."],
		["We’ve two seats saved for you in the front row.", "Make it three. The baby claps now."],
		[]]
]

# The guest recognizes the freight agent's route by its handoff at the
# receiving platform. The guest may be riding through from a third town.
const FEEDER := [
	[[],
		["Why do they ring twice at Cottonwood?", "Once for the iron. Once to tell my boy I’m aboard."],
		["Was that your anvil I heard at Silver Bend?", "Just the little one. The big one travels by mule."]],
	[["Who planted a pear tree beside the Red Bluff forge?", "A smith who ate his lunch on the first fruit train."],
		[],
		["The players at Silver Bend keep asking for empty boxes.", "Last week our apple crates played a castle."]],
	[["I saw a fiddle case on the tool cart at Red Bluff.", "When the last shift ends, the smith calls the dance."],
		["Do the track hands still sing on the Cottonwood run?", "Only on the way in. On the way out we’re eating."],
		[]]
]

# The first workplace made the loan possible. Its partner keeps the key.
const RELAY := [
	[[],
		["Marta made a key for the orchard gate.", "Tell her the little engine fits. We tried it at dawn."],
		["Who took the spare key from the forge?", "The stage manager. He can move the scenery by rail now."]],
	[["We saved the little engine a place beside the pears.", "Good. The forge can borrow her before breakfast."],
		[],
		["Do the players still need our engine in winter?", "For the snow scene. There’s a whole mountain to move."]],
	[["The night crew left a lantern at the bluff.", "I saw it. We put the little engine under cover."],
		["Did our crew get the engine to the orchard?", "Just in time. The first frost came down behind them."],
		[]]
]

# The second half of each incident is told on the spring reunion car.
const REUNION := [
	[
		["Why’s the boy got his name on my tongs?", "You said to mark every tool with its future owner."],
		["Could we try the new die on my ticket?", "Leave me the corner. I’ll put a star on it."],
		["Which pin did you use under the east rail?", "The one you turned. You can sit right above it."],
		["I set all six clocks to station time.", "Then we’ve got six minutes till supper. Run."],
		["Who booked two seats for a pair of iron rods?", "I did. There’s room for us on the tool chest."],
		["Is there a charge for taking my lunch aboard?", "Depends. Put that pie on the scales."],
	],[
		["Have you seen a little red apple roll past?", "Try under the cushion. I’ve found three already."],
		["The creek froze before I could pick those violets.", "I cut the whole bend out in one block. Look close."],
		["What if the seedlings outgrow the school yard?", "We’ll pass the peas over the fence."],
		["The engineer hasn’t had a peach all summer.", "Take this one up front. Ask him to save the stone."],
		["How will they know which seeds like the shade?", "Your grandmother drew the shadows in, too."],
		["Why’s the baker meeting us in his Sunday coat?", "My sister said yes. That flour’s for their cake."],
	],[
		["My hands are freezing. Have you got my gloves?", "They’re already in the next town, saving your seat."],
		["We left a gap in the painted canyon.", "Just wide enough for a little blue engine."],
		["How many lamps did you put in that crate?", "All but one. The baggage man reads after dark."],
		["May I borrow your pencil and that songbook?", "Only if you let me sing whatever you write."],
		["The queen’s hat won’t fit through the coach door.", "Tip it sideways. I’ll find it a seat."],
		["What becomes of the velvet when the show closes?", "The tailor’s measuring six little shoulders tonight."],
	]
]

# The passenger asks about the cargo. Choose the custodian's answer by
# whether the originating workshop or its customer loaded the wagon.
const MEETING := [
	[
		["Why wrap the tongs in a Sunday shirt?", "My son made both. He’s better at iron.", "Our smith sent his size. We took it literally."],
		["Is that a moon stamped into the die?", "It was a star till one of the pupils sneezed.", "We asked for a moon. Our shift starts at dusk."],
		["Did you count the bridge pins twice?", "Three times. The dog buried one last year.", "Every hand on our gang carried one aboard."],
		["Why are the clocks five minutes fast?", "Marta likes to see the train come in.", "We need five minutes to get the children across."],
		["How did those rods get so bright?", "Our apprentices took turns with a rag.", "We polished them all the way to the junction."],
		["Did the scales settle the argument?", "Yes. My brother’s nugget was mostly mud.", "We tried them on our pie. Six equal pieces."]
	],[
		["Who gets the apple with the red ribbon?", "The first child to spot the water tower.", "The porter who found room for one more box."],
		["Is that a leaf inside the ice?", "It fell in October. It’s been waiting for June.", "We chose that block so the children could see."],
		["Why is one seedling riding up front?", "It leans toward the light. So does the engineer.", "Our teacher wants it home before the last bell."],
		["Aren’t you afraid the peaches will bruise?", "We tucked them in the way we put babies to bed.", "We brought our own quilts to the junction."],
		["Are those seeds for somebody’s garden?", "For the school. Each envelope has a pupil’s name.", "The station cook wants shade over the back steps."],
		["How far will that sack of flour go?", "To the far end of the table, if we slice thin.", "Two streets. We counted ovens before we left."]
	],[
		["Who stitched the little birds on those gloves?", "Our fiddler. She does the swallows in one stroke.", "Our crew did. Now we know which pairs are ours."],
		["Is that our valley painted on the scenery?", "It is. We moved the river to fit the stage.", "We asked them to put our house in. There it is."],
		["Why is one footlight painted blue?", "It’s moonlight. The rest are for the sunrise.", "We picked it for the scene at the water tower."],
		["Why tie the songbooks up in pairs?", "So nobody has to sing the first verse alone.", "One for each end of our long supper table."],
		["Is there really a bear in that trunk?", "Only the front half. The tail missed the train.", "We borrowed the suit. Our mayor drew the tail."],
		["What’s in the folds of that velvet?", "Last winter’s paper snow. It gets everywhere.", "A little of our dust. We loaded it in a gale."]
	]
]
