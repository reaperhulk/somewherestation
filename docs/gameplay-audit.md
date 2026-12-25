# What does the stationmaster actually do?

## Verdict

The best moment is bringing something the town needs and finding it there later. The weakest is watching a train go around the loop after the game has already credited the journey. I would keep the lack of deadlines and make operating the railway the center of play. New collections can wait.

This is a design review backed by simulated play and rendered screens. A human playtest is still needed to judge enjoyment, how readily people notice the controls and whether they want another trip.

## Pre-lamp baseline

I ran a fresh station through nine local departures, rotating Red Bluff, Cottonwood and Silver Bend. I followed the booking and building controls, skipped the conversations and inspected the dedication and fair screens. I also compared six ticket strategies using the service simulation. Reproduce the fare comparison with `godot --headless -s tests/charter_audit.gd`. The classic local runs below build at the first opportunity and exclude driving bonuses.

| Habit | Trips | Buildings after trips | Cash left | Stamps from split deliveries |
|---|---:|---|---:|---:|
| Rotate matching towns, starting west | 9 | 1, 3, 6, 9 | $2 | 0 |
| Best paying match among towns with fewest stamps | 9 | 1, 3, 6, 9 | $56 | 0 |
| Split west and east, reverse, then match Silver Bend | 9 | 1, 3, 6, 9 | $20 | 6 |
| Take Town’s suggestion | 9 | 1, 3, 6, 9 | $59 | 2 |
| Always take the highest fare | 9 | 1, 3, 6, 9 | $101 | 9 |
| Red Bluff only, stopped at 24 trips | 24 | 1 | $548 | 0 |

The two market premiums move one town each day. Chasing them puts Cottonwood passengers with Silver Bend freight, then Silver Bend with Red Bluff, then Red Bluff with Cottonwood. Repeat three times. This maximizes the basic fare and finishes every request in the minimum nine trains. The $99 difference between the first and fifth rows buys more than a $70 fair venue, but changes none of the charter construction dates. The last row demonstrates why money alone is a poor progress signal.

## Where the player loses the thread

- **Opening.** The initial hint gives one concrete action. The ticket office shows who rides, what the shipment buys and how the map will change. The first return points to the freight office. Keep these cues. The original requirement to fill the tender every time offered no tradeoff.
- **First expansion.** On day four I could build the General store. The confirmation emphasized the extra $4. The better news was that I could now take a cart of roofing tin to a real dock. The branch has a First rides button and a Departures map. The faster local still pays the same fare and stamps. My pass at the dedication contained only the local punch.
- **People.** All nine seats offered conversations. My run reached the finale with nine unanswered letters and no seat choices. Elena's question about where to put a blue tile is more memorable than a count of nine. Show that choice at the house and bring the family back into the next trip. Keep missed conversations recoverable.
- **At the lamps.** The first finale offered a 16-second night train, 0 of 27 tales, an index and the fair. Lead with a night ride that revisits places I served. Introduce the index on replay. A row of zeroes immediately after a victory makes the celebration feel like the start of a backlog.
- **After the dedication.** The fair hint is specific and good. Two loads supply a venue, $70 builds it, and guests follow. The Gazette stand and cider stall raise fares. The bandstand automates water. Meanwhile Along the line offered five story leads in my save. Both Silver Bend and Ride the pass pointed to the same train. Combine those reasons into one invitation. Surface the existing pin and resume action right there.
- **Later play.** The freight sorting puzzles, ferry crossings, cask balancing and recipes involve different kinds of thinking. Their routes through menus are long. The switching yard waits for all nine freight labels. A small siding problem should appear while the player is still learning why a freight car's position matters.

## First change to test

The main booking flow now offers Drive with water included. The controller brings a booked train to an available stop and gives the player power, coasting and braking. On the west line the train approaches the physical switch and waits for a route. The sign names a shop when this shipment can open one. The player can still ask the crew to drive. A smooth stop is worth $4. The crew protects the base fare, and the bonus is recorded only once.

## Taking the branches

New railways earn the first three Main Street lamps by serving the three towns. The fourth lights at the dedication. A through ticket gives the driver another choice at the turnout. Carry on to a second platform, and both towns send their lamps. Crew runs count too. An existing railway keeps its previous charter.

I repeated the audit with the new charter. Nine highest-fare locals reached the hotel and banked $185 with every stamp, but left all three lamps waiting. Taking routes that picked up the most missing lamps on those same tickets still finished in nine days with $101 after construction. Following Town’s suggestions and collecting lamps finished in nine days with $52. A player who discovers the stops late can still recover. The integration test takes the nine-local save through Red Bluff to Cottonwood and then Red Bluff to Silver Bend, checks the four platform bonuses, reloads after each trip and reaches the dedication.

The highest fare rotation remains predictable. A through service is usually the obvious choice once its second town needs a lamp. There’s little reason to take the shorter trip beyond time saved. Stopping on a mark could itself become repetitive. The next design test is whether choosing which cars to take, where to put them and which town to visit first makes a second run interesting.

## Ready track

The first freight office now has six cars in three sidings. Choosing a car exposes the one behind it. Moving a car first gives up $4 of today’s bonus. One path through the first decision is to sacrifice $4 to reach Red Bluff’s $6 market, completing a request for a coach already going west. The board previews the stamp before booking. The reward for emptying the sidings is a brass locomotive on the freight office roof.

Before adding store orders I compared six consecutive pulls starting on day two. Counting just market and siding bonuses, the highest total was $104. Move the end car from track 2 to 3 and pull from 2, 1, 1, 1, 3, 3. The best total with no opening move was $96. This adds a decision about positioning, but the winning sequence still follows all six markets. A fixed layout can be solved once. The next economic test should measure whether the cargo a player chooses today can change demand tomorrow.

## When the towns set the fares

The general store now posts a request for each unfinished project. A requested pair pays $14 extra on the same train. Other customers offer $6 for their priority car and another $9 if the second comes later. The next price follows from the town’s open waybill, so waiting costs nothing. The store closes its order book once the charter has all nine stamps.

I reran the charter simulation, taking the most missing lamps available on each train, building immediately, and excluding driving and siding bonuses. Run `godot --headless -s tests/charter_audit.gd` and look for the collect lamps rows. The planned order sequence uses foreknowledge. The Town suggestion uses only the current position.

| Strategy | Trips to dedication | Cash left |
|---|---:|---:|
| Follow store orders after the original three opening trips | 9 | $123 |
| Take Town’s suggestion each time | 9 | $111 |
| Repeat the original three highest fares | 9 | $81 |
| Rotate matching towns | 9 | $54 |
| Take the highest fare currently posted | 11 | $167 |

More trips bring more income, so cash at completion alone is a poor performance measure. The old rotation now loses $42 to a planned run of equal length. Following today's largest number delays construction of the hotel by three trips. The solution is still learnable. The requests belong to fixed projects and the calendar resumes after the ninth stamp. Test whether players notice the value of the second leg without being told to reverse the train.

## A reason to look out of the coach

The driving and freight changes still leave a player who cares about the miniature more than the fares with little to do on board. The passengers now bring one packet of flower seeds per drive. The player can release the seeds as the moving arc crosses a patch, or take steady aim and plant without a timer. Every new planting changes the near bank of the railway, visible on subsequent runs.

A six-patch bank needs only four trips to attract three butterflies. Red, yellow, blue, red works. Alternating two colors across all six patches brings just one species. Replacing one of the middle patches can cost two visitors, so previewing the change matters. Cash, lamps and town access are unaffected.

Test whether a new player spots the connection to passenger tickets and chooses a destination for its seeds. Watch for a player revisiting the bank on their own. Once all three butterflies arrive, this is a keepsake. It leaves the longer question of what makes a repeat trip to an already finished town interesting.

## The first drive can change a town

The original day-one Red Bluff coach and Cottonwood freight earned no stamp. Now that same manifest has three outcomes in Drive. Brake at the wagon to finish the canyon road, pass it and stop at the stage to finish the corral, or carry the two half orders as before. All three pay the same booked fare. A transfer brings the new request forward, changing the next store order and sometimes opening a line.

The player can read the next load and its destination in the cab. Passing the first flag commits the train to giving up that pickup. The second flag lowers when the spare compartment is used. The game records the extra delivery only once the train has stopped within the marked distance. A player who takes the crew option can still play the full charter. Base fares and reserved loads are credited when the route locks.

Playtest whether a player can describe what they gave up and why. Check whether they plan a split ticket intentionally once they understand the choice, especially when the alternative is a branch lamp.

## Driving after the last stamp

Flag pickups end when the nine town projects are finished. At that point most single-stop drives rewarded full power followed by one well-timed brake. The ice cream cart gives the player a reason to look ahead and coast. The track's curvature sets the pace. A smooth stop always earns its normal tip. The optional delivery also needs 44 of 80 distance samples inside the speed band.

A test driver that kept full power until braking earned the tip and scored zero green samples. With longer coasting and a pause of at least 0.8 seconds between corrections, the driver earned cream with six changes, ice with four and honey with four before the final brake. Both legs of the Valley Limited can count. These are scripted tests. Check with players whether they can follow the band and still spend time looking out of the cab.

The last supplier chooses the recipe. Changing the order gives a visible reason to plan another round, though the challenge repeats once every flavor has been seen.

## Choosing a drive from the ticket office

The split delivery preview said both towns would still need another ticket. A player comparing it to a matching pair could easily miss the two flag stops. The green ledger still shows what the booked cars guarantee. The separate line beside the driving action now names the projects that braking can finish or the switch that brings home lamps.

On a fresh railway, **1, M, 4** starts the Red Bluff coach and Cottonwood freight. Previously that split needed a visit to each ticket screen. Both screens now allow all nine combinations, and previewing doesn't write to the save. During the charter, see whether players find the map and try an alternate freight town before learning any shortcuts. Check their prediction for the next town project before and after the first drive.

## A decision at the engine after the dedication

Two things disappeared just as the fair opened. The ticket map went away, and Drive sent a train booked for both gardens to a single stop. The automatic timetable was the only way to carry the seed tins through. The ticket office now previews supplies, guests and construction on the same map, and the player can drive both legs.

The first Cottonwood coach with Silver Bend freight gives a useful test. A careful direct stop at the lift gets the bandstand ready to build today. The longer Flyer earns up to two tips, starts the garden correspondence and leaves one load to bring. Both protect the booked fares. Once the venue has its supplies the direct bonus ends. See whether players change their plans when that happens.

The integration test follows all four exchanges, reloads between runs, checks both single routes, then earns a second load at Red Bluff while carrying the last Cottonwood guests. It checks the rules. A human playtest still needs to establish whether the choice is worth thinking about and whether the second stop feels different enough.

## Finding a passenger’s answer in town

The Ortegas’ four letters described a house that looked the same for every answer. Elena’s seat and the roofing shipment now each change the model. The Red Bluff page offers questions the player skipped aboard, then lets them look through the window or down at the step. The family can put down the tile before they have a full roof. The tinsmith needs both the family and the tin.

Try a split delivery. Can a player recognize their house from the passing train, come back to see the second change, and connect it to the letter without reading instructions? The test reloads all four combinations. Visibility from a moving coach and the appeal of revisiting the house still need a player’s judgment.

## Who boarded at the flag?

Stopping at the stage road recorded another group but the cab only offered the paid coach. The camera also kept the waiting group outside the frame until after the braking decision. The approach now shows the flag and engine together. On a successful pickup the new party shares the coach windows with the paid passengers. The pass control becomes the new visit, the companion choice and then the note. These are optional. Power leaves the landing immediately.

The three-run test loads Marta’s stakes, takes the Ortegas aboard Mr. Bell’s train and drives past a third pickup. It checks the camera at the braking point, the two groups in the coach, the original passenger shortcut and the saved decisions. Watch whether players identify the waving passenger and notice the new use of **2** without being told. Ask which stop they would choose on the next split journey.

## A reason to drive the local after the fair

The flag landings retired after the charter. The fair had a waltz that grew with every invitation, but a player could finish all eighteen flags without ever listening to it. The optional whistle run uses the same landings to play for a missing bar of music. Each town has a different pair of phrases. Slowing down stretches the time between notes. Passing a group leaves its design for another day.

The reward arrives in three places. The signal cloth lights up on a correct note, the cab offers the group’s story, and a close-up on Main Street pairs the new pennant with its music. Normal invitations keep their original rules. The integration test starts with a broken phrase, then finishes all remaining flags at three simulation rates, checking fares, dates, the register and the restored collection.

Watch whether players connect the cloth on the post with the one on Main Street, discover coasting on their own and choose a second song. Pay attention to the switch from the rhythm strip back to the depot brake. The train can still hand over to the crew.

## A first decision from the cab

The first player who needs the wagon most is also the least likely to see it. They have to know to book two different towns, find Drive, then spot a braking cue in motion. Matching the tickets at the desk removes the roadside choice entirely.

The first button now puts Marta and the fence posts on board. Stop at the wagon and the survey crew can mark the road. Let it go and there is room for Tomás and his hands at the stage road. The engine waits on gold, including on the way home. Either job leaves the other town with a real open waybill. On arrival the camera goes straight to the work the player made possible. Planning a different first train remains available.

The Linux test takes each route, passes both flags and hands off to the crew. It checks fares and saved progress. A human playtest still needs to establish whether players understand why the other town is waiting and can brake unaided on the next trip.

## Following a promise into the mountains

After a first pickup the desk sent players to the freight office. It showed a count of unfinished jobs without explaining whose delivery was missing. The new departure names the person left waiting. Tomás rides with the music, or the band rides with Marta’s stakes. That determines which stop matters next. Brake there independently or call for a crew stop. A missed pickup leaves a return trip on the desk.

Filling both halves opens Silver Bend. The camera moves to the three brass players and the departure button offers the baton. Eight low, middle or high answers make a score that stays above the bandstand. The player can then take the new line to invite Marta’s harmonica or Mrs. Reed’s flute. The return brings a visible musician with a part the player can switch in and out. These are ordinary guest exchange trips, so players can continue through the timetable if they choose a different booking.

Test both first pickups, a missed stop, a built freight office, manual tickets, a muted arrival and a saved score. Check whether a new player can explain why the mountain trip became available and which instrument they brought back. The first four trips still use fixed tracks. The next test is whether players feel free to set their own destination once the invitations end.

## Raising the western trestle

Both guest tours can pay for the western extension. Buying the store previously added a whole branch in one click. Town now lets the player work on the actual route before the first crossing. Three winches each lift a pair of spans. Players can think for as long as they like, undo a lift with the other direction, ask for one useful move or walk away without paying.

The framing, rail gauge and support spacing come from the west curve. The work site goes away when the player leaves. Their choice of painted railing is part of the completed bridge and returns on load. A first freight invitation at the desk leads to the existing working switch. Deciding to stay on the local leaves the invitation available while the west lamp is missing.

For a playtest, give the player the band guest arrival with the office still unbuilt. Can they tell what the combined price buys? Watch whether they understand how a winch changes the track, spot the bridge from the locomotive and know which lamp they brought back.

### Construction rendering check

Godot 4.8 Forward+ on Linux llvmpipe, 1280 × 720, using `tests/trestle.gd -- --integration --pictures`. These are rendering counters for one fixed view. Physical M1 and M5 Max timing is still unmeasured.

| Preset | Total draws | Visible camera draws | Shadow draws | Primitives |
| --- | ---: | ---: | ---: | ---: |
| Eco | 49 | 22 | 7 | 56,204 |
| Balanced | 55 | 22 | 13 | 66,810 |
| Ultra | 56 | 22 | 14 | 73,796 |

The permanent rails use the western model’s existing batches. Both colors in the completed bridge view on Balanced measured 72 total draws and 98,426 primitives. The finished view includes the newly constructed town and a different camera position, so it cannot isolate the price of the rails.

## A morning on Bluff Street

The first crossing could open a shop while the player was looking at the locomotive. The arrival camera now shows the new owner and the desk offers a paper round. Each new shop extends the playable stretch of rail or fills an empty lot on the route. An existing booking, letter, invitation or penciled train keeps priority.

The handcar follows the north rail by distance. Its speed at release carries the bundle along the street during a 0.62 second flight. A gold cross predicts the landing, a white cross and text mark a good throw, and the rider can pause or repeat the run. Porch boxes save after each catch. A five-for-five pass upgrades their brasswork. This gives the street a reason to revisit even when there are no shops left to open.

Watch a first-time player try a single shop and then five. Do they understand the cross before reading the key prompt? Do they choose a faster run or return to explore the proprietors’ letters? The automated test checks the flight, pause, score, save and retry. It cannot establish how satisfying the throw feels.

## The handcar brings freight back

The newspaper used to end at the porch. A player could make a perfect throw at the first shop and still need four more openings and a repeat trip to that same shop before carrying its goods. All ten parcels called for twenty departures after opening the street.

Now a catch lets the shop send goods back with the rider. A player can choose a destination immediately, see who needs the parcel, and drive that train. On return the sorting tray opens on the reply. The choice uses up the shop’s one handcar pickup. Its other town still needs the regular freight connection. Five such trips can replace five repeat western pickups and move five deliveries into the shop-opening chapter.

This leaves a genuine pacing question. After meeting the first two recipients, does the player care which town gets the next parcel? Watch whether they switch sender, retry a missed porch, or simply press 2 every time. The stories differ, but the two choices still earn the same progress toward Juniper Halt.

## A supper worth planning

Five first deliveries now decide both the appearance of the two towns and the remaining freight schedule. Each gift stays in the first town to receive it. The third gift earns the right to collect second parcels directly from the shops that supplied the other town. A player who wants all five pieces on one table trades two possible shortcuts for that display. Both destinations remain reachable by regular freight.

The test exercises all 32 destination splits, rejects a second handcar collection before an invitation, and follows a second newspaper delivery from the porch through a saved train ride. Each town uses one indexed surface within 18 units, rebuilt only when a new gift arrives. The largest tested table has 2,549 triangles. The checked cloth uses 306 triangles across the top and hanging edge, down from 1,836 for individual solid blocks. Linux software renders exposed a crate and fence in the foreground. The revised camera looks down past both.

Watch whether players can explain the invitation before it arrives and find the named shop after it does. Will anyone choose a longer route to complete one display? If they do, ask whether the items, the people or the music brought them back.

## Answer the mountain tour

The outbound and return invitations sent a driver through the same mountain approach twice. Both rides had the same braking task. After the second one, leading a guest concert ended with a replay button and no clear route out of the square.

The first ride now offers a musical exchange. Players who remember their conducting choices hear them come back as short phrases. The guest joins the existing train if the player answers both. The train holds its position, wrong notes give help, and the visual cues work without audio. This saves a day but also gives up a fare and the charter work the other train could have done. The second ride stays open if the player skips the exchange.

After a guest performance the player can invite the other musician or spend the band's earnings on the western line. Opening the construction site costs nothing. Watch whether players notice the invitation while driving, how often they ask for a replay and whether they can explain why both tickets have one date. Check whether anyone deliberately takes two trains for the extra income.

## A look down the line

At the first brake decision you could see the stakes. The other choice was a name on a button. From a coach window you could even miss the wagon. The guided train now returns to the approach view on gold. Press V to find Tomás waving beside his trunks with the train waiting across the valley. The preview leaves the train, money and town stamps alone. A whistle reserves the compartment for Tomás and lets the crew make the stop. Drivers can still choose to brake for him themselves.

The automated drive checks backing out to collect the stakes, signalling the crew, manual braking, passing both stops, handing off from the preview and saving the results. In a playtest, ask which town will change before the player sounds the whistle. Watch whether anyone goes back to the wagon after seeing Tomás. That would help distinguish a considered choice from simply following the last prompt.

## What did the first train leave behind?

The first two freight tags offered a choice of materials or words. After the tag closed, the camera showed the same stakes and the same bare gate either way. The optional work site now previews the actual bell, cloth or paint directly on the model. Return records the ordinary freight tag. Esc leaves the choice open. The next drive stays on 4.

The sign stays with the corral, and the survey marker moves onto the switch lamp when the line opens. The first-drive test continues to rehearsal from a newly loaded station for both towns. The trestle test chooses the same details through the ordinary tag page and checks that each survives construction. Watch whether a player recognizes the marker when choosing a route across the creek.

## One wire, two towns

The first western turnout advertised a new shop on one button and “Home” on the other. Home could finish a town request at a flag stop, but the switch gave no indication. Split bookings now show the flag pickup and offer a third strategy. A player who routes a telegram to the wagon or stage can attempt a pickup on the same run as the shop opening. The price is an accurate stop at Red Bluff and the spare compartment. The original local and western routes remain available.

In the test itinerary the same train opens Tomás’s feed store on all four runs. Sending for desks and braking on gold opens Cottonwood’s school. Calling the Ortega family earns Red Bluff’s second stamp instead. Overshooting and delegating both leave the waybills open. The test reloads all four outcomes and checks the shared travel date for two passenger groups. It also traces each of four boards to both outlets.

Ask a player to open the school on the way to the feed store. Watch whether they can explain why the stage would help a different town, and whether they still choose the local when they want a more relaxed trip.

## Where did the desks go?

The camera followed the shop opening, so the player saw the same feed store after sending for desks or bringing the Ortegas home. Keep that view for the handcar route. Shift V follows the latest successful wire to the second location before another booking. The visit combines the questions on the original ticket and the freight tag. Completed answers stay in place. Both choices feed the existing passenger note.

The route test visits six destinations, checks that incomplete previews can be discarded, reloads both opening outcomes and checks that a previous answer survives the visit. Missed pickups and crew handoffs do not offer the shortcut. On the next playtest, watch whether players who see the feed store can find the school, explain which trip opened it and read Mrs. Reed’s reply without leaving the scene.

## Who gets the second train?

Both opening pickups led straight to rehearsal. The person you stopped for changed which load you brought along, but the decision about where to invest had already been made for you.

Now the second departure can spread service to all three towns and open the bandstand, or give one town its second stamp. The latter can open the eastern passenger line early or extend the landscape west to the Ortega house. The house appears before the rails and keeps the family’s choices when the trestle opens. Either choice finishes the other town’s first request. A missed stop changes the next load, so you can recover the delivery while taking the band to rehearsal.

The new route tests cover both opening pickups, a manual stop, a crew stop, handoffs, reloading the next departure and keeping the tile through construction. Check in playtesting whether people understand the cost of delaying the bandstand and whether the school’s early train access makes it disproportionately attractive.

## A reason to stay on the porch

The school gives access to Cottonwood trains. At the same point on the western route the family had two decoration questions and then the player was back at the station. Elena now asks for help dividing rainwater at the house. You can set the pails aside and come back with the same amounts, even after the depot arrives.

The peach tree and two possible flower beds stay in the scene. The remainder in the small pail decides the flowers. The final pour is reversible until planting, so the player can discover both outcomes without repeating the trip. Every reachable water level has a tested hint path. Check with a player whether the first click feels like lifting a pail and whether the two flower choices are clear before they press Return.

## What does the garden send back?

A finished garden used to leave the next train with both Silver Bend bookings and no pickup. Elena now sends three peaches for the band. To pack them, the player opens the moving boxcar and tilts the entire tray. The fruit can block other fruit, and a good move sometimes rolls a peach off a ring. Both layouts have a solution from every reachable arrangement.

This is optional. The ordinary stop and rehearsal still work if the player skips the tray. The train waits before the braking zone and unfinished packing carries into a later Silver Bend booking. The ice cream challenge suspends distance scoring while the tray is open. Watch for players trying to drag a single peach, assuming rings lock, or missing the crate after delivery.

## How many times must we visit the clinic?

Four Little Birds originally asked the player to run the same 17-second train four times before the first balance puzzle, then a fifth time to install the mobile. The four letters gave each arrival a voice, but the player had no way to use the empty space in the other car.

The traveling case offers a different plan. Turn four overlapping felt liners into a single padded bed and send Marta with the key in the coach and the case in the boxcar. One fare pays for one train. The player trades three fares for an earlier visit to the clinic window. On return the balance puzzle opens with all four letters available in Delivery notes. Installation still earns the song and Pia’s railway.

A player who has already sent one or two birds can pack the rest. Earlier arrival dates stay intact. Players who prefer the single fares can still use them in any order. Watch whether a new player can read the colored seams, explain what a cross means and find the four letters without prompting.

## Can I run the railway Pia says she made?

Pia’s four clues give the player different passenger and freight assignments. Each solution used to require the same Silver Bend train. Her first letter already described a second railway at the clinic window. The player can now run it.

The miniature has four track layouts. The player turns rail sections and runs a working engine to pick up the two birds in order. It stops at a break, and a helper can fit one piece. Any route that serves both stops in order and reaches the clinic earns the letter. Taking the big train instead earns money and advances the day. Both paths reach the lift scene, and all four boards are playable again from the last letter.

## Where do I go after the concert?

The first guest encore offered another musician and the western trestle. The pipes for Silver Bend could already be on the platform, yet the fountain and clinic still depended on discovering Shift B and reading two more notes.

A clear day after the guest arrives now offers the fountain train alongside those choices. The ride leads into a small sailing game on the actual fountain. Ramón’s folded timetable stays where the player last docked it. The third landing offers Dr. Chen’s train, and its arrival opens the letter about the clinic window. The timetable still lets a player visit the fountain later, continue a split booking or skip sailing entirely.

## Who should play on the night train?

The ticket gave me nine dates. I could only see a name by hovering or punching a stamp. I had to commit to a ride to hear the arrangement. Choosing by keyboard was especially opaque.

All nine stamps now show a passenger and instrument alongside the date. Choosing a passenger plays their part immediately. Try Elena and Mrs. Reed, then switch between Mr. Bell and Ramón. The closing town can answer on cornet or reed, and the headline changes with it. The first playbill names any towns still missing and explains what the Gazette prints. A player can still ride with an empty ticket to hear the waltz.

## Does anyone see the story we just printed?

The train came home and the ticket looked almost the same. The reward was behind a button whose label changed from Preview to Read. Finding the other two stories for a letter took another trip through the index and two more rides around the same track.

A newly printed issue now opens on arrival. The masthead names the passenger whose answer supplies the ending and counts the three stories that earn their letter. With the first story in hand, a player can listen for the passengers on Edith’s two unsigned scores. Comparing the printed notes also works with the sound off. Each solved score publishes a real issue in the same collection, leaving the night ticket and the lamp invitations alone.

The campaign check starts this sequence at each of the 27 possible issues. A human playtest should check whether players connect the notes with the names and whether hearing a familiar tune helps them remember who played it.

## What does a letter change at the depot?

Finishing a passenger’s stories added an envelope to the book. Their space on the ticket counter could still be empty, even after they had supplied the ending of three stories. Filling that space meant another night train with that passenger as the lamp guest.

Each completed postscript now offers a parcel from the potter if the writer’s tile is missing. The player can fit the pieces of the same design that a lamp invitation earns. The tile goes straight onto the 3D counter. A passenger who already lit the lamp can show the player that spot from their letter after the dedication. The original route stays open even if the player leaves a tile half finished.

## Can I see what I am choosing on the first drive?

The train stopped for a decision while the wagon was still a small box on the far side of the board. The lookout showed Tomás up close, so the two choices were hard to compare. Every freight offer showed the same crate.

The first pause now frames Marta’s survey stakes on a hand truck at the landing. The lookout and the second braking point both show Tomás beside his bags. Click the person or the stakes to choose, or keep using the brake key. The same nine loads appear at the wagon and on the depot ramp. Later drives keep the moving approach so players can judge their own braking distance.

## A reason to linger at Cottonwood

The coach offered a question about Ben’s first ride and the freight tag offered a name for his gate. Players could finish both from menus without ever meeting Ben. Even Tomás changed appearance between the wagon and the fence.

On the corral opening, Ben now stands on a plank to reach over the rail. The player can help him practice with a calf. Holding a button brings her closer, but continuing to press when she shies away stalls the encounter. Waiting for her to look back lets Ben [offer oats](ben-oats.jpg) or [whisper](ben-whisper.jpg). Tomás writes one of four notes based on the gate sign and the approach. The coach and corral share a single saved answer. Skipping the visit costs no money or travel day.

The calf’s head and ears use the corral’s existing mesh batches and animate only during the visit. Linux integration tests exercise both controls, interruption, the pause, the letter and save restoration. Watch whether new players notice the changed site button and release it on the animal’s cue. The pause always happens once, so making this a repeated chore would wear thin.

## Marta’s first road

A stake on a switch lamp was a souvenir. Picking a bell or a strip of muslin gave the player no reason to think about the next time they would be driving west. The survey party was also easy to miss against the edge of the board.

The new angle shows the crew between the flags and the curve. Moving five survey stakes on the field sheet gives two solutions. The [ridge](survey-ridge.jpg) signals before the braking window. The [wash](survey-wash.jpg) signals on entry. Both use the stopping distance for the current speed and freight. The brass bell also sounds once. The cloth gives a silent cue. A written cue and a symbol on the brake gauge work with the sound off.

This uses Marta’s existing coach and tag answers. Skipping the field sheet or already having an answer leaves the second train available. The choice changes how the player judges a stop on the existing branch. Building the general store still opens that branch. The puzzle is optional and has no timer or fare penalty.

The Linux test enumerates all 243 layouts and drives both solutions through a save and a later smooth stop. In a human playtest, check if players discover the two different routes and recognize the cue after several days away from camp. Watch for players who want to revise their first answer after hearing the signal.

## Survey rendering budget

On Linux software Vulkan at 960 × 540, the stationary field sheet used 155 draws and 16,244 primitives above the same shot with the sheet hidden. Rendering the ink to a texture when the stakes, cursor or viewport change brings that difference to one draw and two primitives between edits. The texture only lives while the visit is open. Its resolution follows the window up to three times the paper dimensions. Edits still incur a redraw.

| Preset | Original scene draws | Cached scene draws | Sheet hidden |
| --- | ---: | ---: | ---: |
| Eco | 220 | 66 | 65 |
| Balanced | 227 | 73 | 72 |
| Ultra | 262 | 108 | 107 |

Recheck with `godot --audio-driver Dummy --disable-vsync --resolution 960x540 -s tests/survey.gd -- --integration --pictures --profile-sheet`. The test compares each preset against its own hidden sheet. These counts describe work submitted by Godot. They do not predict Metal frame rates, especially on high-resolution displays.

## A job between the creek and Red Bluff

The Canyon Mail could earn both lamps without carrying a single letter. To help Mr. Bell repair the cornet, a player had to find the mailbag, seal his packet and book the right pair before dispatch. Choosing the two-stop train from the cab gave no hint of the correspondence.

A compatible unsealed train now carries a movable hook. Up to three pouches hang at different heights on the crane. The rider can take one as the coach passes. The register replaces the empty mail entry with the packet and its address. This keeps the trip date, fares and musical milestones shared with the original mailbag. The new shortcut at the depot opens the letter just carried, including after a reload. Sealing a letter in advance keeps its guaranteed seat.

Linux tests cover both initial choices, a miss, a crew handoff and a sealed packet. The save test alternates the two bookings for all twelve packets and checks each musical part. A human playtest should check whether a player understands that releasing the control locks the hook, recognizes the next letter on the way back and can still judge the first platform stop.

## What comes home with the mail?

Catching a pouch gave the player something to do on the way out. Back home, most of the reward still lay four trips away. The first page named a new object but left the player to translate its address into two fares. The last page announced a musician and offered a shop sign. A player could finish the story and never hear the tune.

The first delivery now opens four playable bells at the depot. A player can leave a four-note signature that they hear each time their train comes home from the mail run. Musicians pick it up three times in the platform piece. The fourth letter opens that performance directly. The latest letter also offers a drive for the next packet when tickets are free. The player still has to identify the right pouch among the others. Sealing it in advance remains the relaxed option.

Linux tests exercise editing, cancellation, save recovery, the reply train and the actual notes in the final arrangement. In a playtest, see whether the player recognizes their own call on arrival, remembers which object to catch and chooses to hear the ensemble again. Repetition could wear thin, so the original arrival sound remains available.

## A second chance on the same ticket

A late release at the mail crane once meant finishing both stops and booking the same fares again. The freight car still had to pass that very post. It now gives the player a second try with a different action. The coach uses a hand lift and the boxcar uses a moving arm that the player can latch. The camera follows the freight car only when the coach misses. Both hooks write to the same empty line on the ticket, so the train can carry one letter.

The test runs both boxcar catches through both platform stops, including choosing a different pouch after latching the first. It also covers ignoring the hook and handing over to the crew. In play, watch whether someone who held C too long on the coach recognizes that the boxcar wants a fresh tap.

## Something the children can keep

After the second roadside pickup, Elena offered a garden and a harvest. Mrs. Reed ended her visit at a desk. Her class now has an afternoon problem. The low sun shines on the slates. Eight cream and eight dyed scraps will shade both windows if every line lets in the same amount of light.

The school window itself is the work surface. Players swap fabric and choose a dye. All 90 balanced arrangements work. A hint searches for a nearby finish, preserving as much of the current design as possible. The class can keep its old shades while a player experiments with a new pair. The East line retains a way back after the original visit leaves the desk.

Watch whether players read the edge numbers as counts of cream squares, try another color and recognize the pattern on a later visit. Check for players who leave believing that the school requires a particular pattern or a second booking.

## The view from the other end of a ticket

The dedication ticket remembered who rode, in which order and with what music. A player who spent time painting Ben’s gate or sewing the shades saw the same bridge and tunnel on every ride. The new town view cuts to the live site for each passenger in the order of the score. Short passages follow the freight decisions, with separate memories for Elena’s garden and Mrs. Reed’s class. Unmarked freight keeps the original story.

The player can change views during a pause, read back earlier scenes and return to the same point in the score. The last scene always comes home to the station. The camera choice leaves the tale and all bookings untouched. See whether players notice the visit button before the first four seconds are up and whether they use it to compare a second trio.

## Before the whistle

Four seconds was a short window to notice a new control, read a story and make a choice. Finding the cornet again meant waiting through another ride. Both sides of the ticket now offer an untimed visit. Players can rehearse each town with the passenger’s own music and pick a mix of town and railway views. Only finishing the ride prints a story. The camera choices belong to individual passengers, so different trios can share a favorite view.

The Linux check tries all nine previews, a muted rehearsal, a mixed ride in reverse town order, a save and reload, and a canceled visit after filling the ticket automatically. Ask a player to find Mrs. Reed without starting the train and to predict which of three passengers will appear at home. Watch for confusion between a filled stamp and its gold corner.

## Two towns and a spare compartment

Opening the school and bandstand took away a useful decision. With one booking for each town, Drive followed the freight ticket. The player lost the chance to pick up the people or supplies needed to finish a project along the local line. Even a player who knew about flag stops had no way to drive that local.

The valley fork gives that choice back until the dedication opens the Orchard Flyer. The ticket office names the possible projects. The engine waits while the player weighs two direct stops against a local pickup. The local requires watching for the right flag and braking there. Calling at a platform can earn a lamp or start a cream or ice run. The booked fare stays the same.

The Linux check takes saplings for Inés, reloads the result and checks that a ticket for the other half of the fountain leaves no extra pickup. It visits both branches and hands one trip to the crew. In a playtest, give someone the split ticket and ask how they would get water running on Main Street today. Watch whether they pass the first flag without help.

## Deciding which flag to pass

The local named the next town on the pass button, leaving the player to remember which project it needed while also judging braking distance. Only the first lesson let the player look down the line. Regular local drives now offer the same close look, with the engine held and the two projects labeled. Whistling lets a player concentrate on choosing who to help. Manual control is available throughout the approach.

The Linux test pauses with both flags ahead, cancels without moving, picks the second flag by clicking Ramón, then takes the reverse booking and intervenes during the crew approach. Inspect the sightline after new trackside construction. The first camera angle hid the saplings behind two timber posts. Ask players to build the fountain and see whether they choose the stage road unaided and notice the new passenger story at the stop.

## Seeing what the local built

A route chosen at the valley fork could build the fountain, but the visit shortcut recognized only one day-two local ticket. A player could miss the brothers, their reply and the paper boat. A positive completion date on the last split local now identifies a roadside pickup. A delivery that finishes an earlier order carries a negative date and cannot claim the pickup.

Ramón copies the chosen pipe mark onto the fountain tiles. The visit previews both designs on the real fountain and offers the boat after the reply. The Linux check cancels a preview, returns to keep the fish, reaches the first landing and reloads the saved choices. The reverse ticket checks that the ordinary delivery and the pickup lead to the correct visitor. Watch whether players find Shift V after returning to the depot, and whether they recognize the mark on a later trip.

## Town projects as the default campaign

A separate design review identified an awkward first reward. The player finished a road and came back to six actions and a zero out of four building count. The count measured a different thing from the work just completed. The review drew on Mini Metro’s visible demand, Dorfromantik’s preview of consequences and Spiritfarer’s links between named people and new abilities.

The [new arrival](town-crossroads.jpg) names completed work, keeps partial deliveries and gives two departures with specific outcomes when possible. A local pickup can complete an extra project. The [freight office](town-office.jpg) lets the player solve a short shunt for that delivery. The manual desk still takes custom bookings. The store requires three projects including the road, the hotel requires six across all towns and the night train brings the three lamps together after all nine projects.

The chapter suite exercises both cards after each of three openings with and without optional transfers. All twelve policies reach the dedication within eighteen trips. A separate driving test finishes the Ortega roof and the corral together. With $38 in the till the train takes the press out next and opens the west line before the first Silver Bend project. The test checks a restored save and solves the trestle in the live scene.

## The valley after the ninth trip

The first night train now leads into a council campaign. Three operating patterns reward very different dispatch decisions. A Cottonwood player can load fruit and distribute it on the Canyon Mail. A Red Bluff player can load steel and take a two-stop service in any direction. A Silver Bend player has an incentive to skip those two-stop services and visit each platform separately. Concentrating the six outside investments in one town allows its fifth and sixth upgrades. A balanced railway gives up those upgrades for earlier benefits across the network.

The automated council runs start with the same nine-trip opening, choose a home at the dedication, build the fair as soon as eligible, follow the first suggested train and solve worksite jobs with hints. They reload every seventh turn. These are trip counts, not playtime estimates.

| Home | Back first neighbour | Mixed investment | Back second neighbour |
|---|---:|---:|---:|
| Red Bluff | 48 | 47 | 50 |
| Cottonwood | 47 | 48 | 47 |
| Silver Bend | 42 | 41 | 43 |

### All 192 investment paths

A second simulation at `1c3e11a` tested each home with all 64 orders of the six outside investments. The first policy takes the highest-ranked service whenever a train is needed. The detour policy takes the second choice on two out of every three decision turns, including construction turns in that cycle. Both follow the required closing itinerary. Each run starts with the same nine-trip opening and includes a save and reload on turn 19.

| Railway | First suggestion, trips | More detours, trips |
|---|---:|---:|
| Red Bluff | 45–51 | 50–55 |
| Cottonwood | 46–50 | 53–59 |
| Silver Bend | 39–44 | 43–49 |

All 384 simulations finished. Silver Bend consistently takes fewer trips with these policies. The rehearsal circuit pays out in all three supplies and requires no two-stop train, so it also tends to involve fewer platform stops. Test whether that feels like a distinct shorter campaign or an incentive to avoid the other two homes.

Separate checks exercise a pre-dedication home, damaged council data, actual switches on all six services and the three job interfaces. The route simulations test progression. They cannot establish whether the pacing feels good. In particular, watch how often someone takes the first suggestion without comparing options, whether the first home choice is clear enough and whether the second round offers enough variety.

### A reason to drive both legs

The trip counts above describe the original council simulations using ordinary service. Platform letters introduce a different way to meet a shortage. Choosing the apprentice over the type case on the Valley Limited changes the next letter and shifts future deliveries from iron toward hands. Each decision is local to a particular line. It can change which of the six services best supplies the next work.

The integration test drives all three two-stop trains, skips jobs, misses cues and delivers all nine bookings. It checks that the first platform waits, that a delivery can only pay once, and that letters survive a save and reload. Try the following command on a Linux display with the project imported. It measures one fixed whistle cue in the three graphics presets.

```sh
godot --audio-driver Dummy --disable-vsync --resolution 960x540 -s tests/platform_letters.gd -- --integration --pictures --profile-platform --view=platform-drive-0 --view=platform-drive-1 --view=platform-drive-2
```

On Linux with Godot 4.8 and Vulkan llvmpipe this view used 78, 82 and 89 total draws on Eco, Balanced and Ultra. The visible camera took 44 draws in all three cases. Shadow draws rose from 17 to 21 to 28. The corresponding primitive totals were 99,860, 113,782 and 127,508. This is one frame of a two-stop train on the western approach, with no measurement of native Mac frame time.

## Next playtest

After the first drive, ask a player what will happen if they miss the stop for the band. Watch whether they choose a project for its reward, and whether the next choice feels different after the office opens. The simulations establish reachability. Enjoyment and discoverability still need observation.

Give a new player a fresh railway and no instructions. Watch where they look after the first office opens. Can they predict what a branch will change, use the turnout, and point to the result when they return? After the third run, ask which town they want to visit and why. Repeat with a day-ten save and ask them to resume one story without a shortcut list. Record wrong turns and voluntary detours. If the answer is always “the highest number,” revisit the jobs and their consequences before adding another reward track.

### Two timetables for nine works

The original closing tour asked for the next prescribed train. Now the player chooses whether to move guests or freight first, with a reason to look ahead. A shared departure pays a permanent dollar on subsequent paid trips after completion. Only the best completed tour counts. The dispatcher can find the shortest remaining plan at any point. Neither button is sorted by that answer.

A Linux simulation repeated all 64 investment orders per home with the same opening, save point and policies used above. In the closing tour, the first choice follows the coach whenever possible. Both policies skipped the optional letters and stage shows.

| Home | First choice throughout | More detours |
|---|---:|---:|
| Red Bluff | 54–60 trips | 60–68 trips |
| Cottonwood | 54–59 trips | 61–71 trips |
| Silver Bend | 47–52 trips | 51–59 trips |

All 384 runs finished. These are observed ranges for two policies. They do not measure play time or the shortest campaign. The separate closing tour test finds 192 distinct combinations of home and guest timetable. With optimal sharing the finale itself takes 10–13 trips. Every partner can write four different letters, one for each depth of development from three to six works.

Watch whether players notice the matching stops before reaching the first shared run. A second question is whether the late cash bonus is useful once the player has funded the nine works. Neither question can be answered by automated play.

### Planning the tour at the depot

The closing timetable accepts a pencil plan before the next real train. The player can commit a partial sequence, inspect how many departures it would take to finish and rewind from any gold ticket. Shared tickets carry the same number. A dispatcher hint works from the end of the draft. The first real departure consumes one planned train. An unrelated detour leaves it untouched. Another valid tour departure changes course and clears the draft.

The integration test covers mouse and keyboard edits, driving, detours, changing course, saved plans, malformed plans and saves from both earlier closing tour formats. The low-cost route is a useful target, but a projected score may encourage excessive undo. In playtests watch whether players revise a plan because they spot an alignment or simply wait for the bonus to increase.

Godot 4.8 on Linux software Vulkan at 1280 × 720, with the same Silver Bend railway as the test fixture. Each cell shows total frame draw calls and primitives. The original timetable used a panel and label per stop. The new board draws ticket backgrounds together, followed by the text at each size.

| View | Eco | Balanced | Ultra |
|---|---:|---:|---:|
| Original timetable at d2436b6 | 185 / 175,482 | 185 / 180,560 | 188 / 192,296 |
| New timetable | 155 / 173,868 | 155 / 178,946 | 158 / 190,682 |
| Four planned departures | 155 / 173,876 | 155 / 178,954 | 158 / 190,690 |
| Back at depot | 129 / 171,574 | 129 / 176,652 | 132 / 188,388 |

Run `godot --audio-driver Dummy --disable-vsync --resolution 1280x720 -s tests/tour_budget.gd -- --integration` on a Vulkan display to repeat the three new views. The timetable adds 26 draw calls over the depot, down from 56. These counts measure rendering work. Native Mac frame times remain unmeasured.

### After the last letter

Noon bells gives the closing bonus a use on Main Street. The first balance pass had a hidden problem. Although the towns showed different hours and prices, the three orders always cost $405 in total and took 13 departures at best. The revised rules let two towns with three works each wind both clocks twice as fast. The fourth through sixth works in one town instead earn a larger commission discount.

| Works outside home | Three ornaments | Fewest trips |
|---|---:|---:|
| 3 and 3 | $405 | 10 |
| 4 and 2 | $390 | 13 |
| 5 and 1 | $375 | 13 |
| 6 and 0 | $360 | 13 |

The model check used all 192 investment paths, three sponsors and seven schedules each, for 4,032 starting positions. Each allowed an exact finish with the requested ruby train held back for last. The trip minimum excludes any extra runs to raise money. Once all three ornaments are installed the next six concert schedules repeat for free. The integration suite checks clock progress, a detour, commissioning costs, actual last departures, ruby settings, a Sunday concert and a saved railway.

At 1280 × 720 with Godot 4.8 and Linux software Vulkan, the same wide street view with and without all three decorated clocks used 78 draw calls on Eco, 79 on Balanced and 95 on Ultra. Total primitives went from 119,942 to 122,218 on Eco, 127,956 to 130,232 on Balanced and 161,378 to 164,638 on Ultra. The hands use the existing shop batches. Ordinary winding changes six box transforms when the train returns. The close-up of the lyre used 70, 76 and 91 calls respectively. No Mac timing is inferred from these counts.

### Who gets the goods?

Previously the council mostly asked which supply to collect next. A new workplace now poses a second question. Who should get its first shipment? Sending forge tongs to Cottonwood helps feed future projects on the Valley Limited. Choosing Silver Bend puts extra hands on the Canyon Mail instead. The choice stays in the save and later earns income on the same route. A missed pickup leaves the player free to reconsider.

Run `godot --headless -s tests/council.gd -- --integration --compare-partners` to compare all 64 build sequences per home. Hold the opening nine trips and investment choices fixed. Take the first suggested train each time. On eligible single stops, assume successful driving and always ship to the next town in the cycle Red Bluff, Cottonwood, Silver Bend. Repeat with the reverse cycle.

| Home | Trips through the closing tour | Pairs with different trip counts | Largest difference |
|---|---:|---:|---:|
| Red Bluff | 51–61 | 55 of 64 | 8 |
| Cottonwood | 52–58 | 43 of 64 | 3 |
| Silver Bend | 45–55 | 46 of 64 | 5 |

Both strategies reached the finale on every path. The figures include both supply bonuses and the effect of using the chosen trade routes on the closing timetable. Routes freeze when the ninth work opens so that later orders never invalidate a plan or a record. They cannot tell us whether players understand the trade or enjoy the drive. In a playtest, ask players which train they expect to use more before they choose a partner. Watch whether they use a second order to strengthen that route or fill a different shortage. Silver Bend deserves particular attention because it already has the shortest campaign.

The separate work order integration test drives through success and failure in each cab, checks stock and fare changes, and reloads the trade network. The additional scripted sweep exercised 18 workplace variants across the three towns.

### Silver Bend on the road

The company used to finish its job when the curtain fell. Each staged play now offers a guest performance. A player can book the easiest freight move, favour a particular passenger market, or pick a host whose visits are awkward to fit into a three-town tour. Changing the main cast later leaves the road booking intact.

The lead determines the two possible hosts. The town with the most works supplies the first pair of crates. The opening-night actor determines which way around the valley the second pair starts. For the first play, Marta with a Red Bluff warehouse needs at least eight moves to open in Cottonwood or six to open in Silver Bend. Cottonwood earns a permanent Valley Limited visit credit and Silver Bend earns a Canyon Mail credit. Each applies only to the chosen host.

| Play | Shortest freight plans across setups | Keepsake |
|---|---:|---|
| The missing timetable | 4–8 | Clock |
| Apples after midnight | 3–9 | Apple tree |
| The bell at dawn | 4–9 | Bell |

The Linux integration test enumerates all 144 layouts and six destination orders. Every layout can recover without a reset. The sample season uses 22 freight moves, including an actual cab departure, a saved plan and unrelated detours. These trains can advance construction and existing journeys at the same time, so the move count is not an estimate of extra campaign length. Watch whether first-time players read the preview as a plan, notice the next load on the departure card and remember which town acquired a visit credit.

### Red Bluff tests No. 7

The works give the driver two different ways to handle a train. Air brakes move the braking point closer to the platform. Wide cylinders reach speed earlier. A test uses the current engine until a successful final stop. The speed gauge predicts the speed at the next post from current speed, distance and coasting drag. The gold platform gauge returns after the posts. Missing a post or delegating the drive leaves the current equipment intact.

Run `godot --headless -s tests/council.gd -- --integration --compare-racks` to compare all 64 Red Bluff building sequences. For each sequence, take the first suggestion throughout, then repeat with a successful one-stop rack trial just after the third work opens. Keep that rack for the rest of the campaign. Each result counts the trial itself and the opening nine trips. These runs skip work orders.

| Equipment | Trip range | Mean trips |
|---|---:|---:|
| No rack | 54–60 | 57.0 |
| Orchard rack | 51–59 | 55.0 |
| Stage rack | 52–57 | 54.4 |

The orchard rack won 20 head-to-head comparisons and the stage rack won 30. Fourteen tied. The largest difference was five trips. In 15 of the 22 cases with four or more Cottonwood works, the stage rack was faster. The reverse held for 15 of the 22 Silver Bend majorities. A rack can fill a shortage on the weaker side of the railway, even when the stronger town offers more iron. The first suggestion is a heuristic. These are neither optimal itineraries nor human play times.

The engine works integration test covers failed and successful speed tests, stock changes, swap and reload, malformed fittings, precision tips and passenger and freight pay. Simulated controls cycle among 12, 30 and 60 updates per second.

In a frozen tender close-up at 1280 × 720 on Godot 4.8 Linux software Vulkan, the original black and the fitted blue tender produced the same draw calls and primitive counts on each preset. Eco measured 41 calls and 78,046 primitives, Balanced 45 and 91,990, Ultra 47 and 103,900. The enamel and small brass plates use the existing tender shader. These counters do not measure shader cost or Mac frame time.

### Cottonwood’s water cars

A row is a permanent commitment to a buyer and a ripening schedule. A quick apple gives more frequent sales. A slower variety pays more per crate. Selling several rows together saves a journey, while splitting buyers lets both through trains earn fruit loading rights. A row at its target stays fresh if the player visits another row without watering it. A late crop still has a jam buyer.

The integration test checks the hint from each water level of each row across all 64 layouts, for 1,248 cases. It checks a cab departure, plan editing, a detour, saving a partially executed plan, fresh and jam receipts, a simultaneous sale, new loading rights, ribbon bonuses and three market letters. The planner shows apple proceeds at current investment levels. Ordinary fares are separate. A detour changes the watering sequence and cancels the remaining plan.

Run `godot --headless -s tests/council.gd -- --integration --compare-markets` to compare all 64 Cottonwood construction paths. Each run plants as soon as possible and follows the first suggested train without seeking fresh sales or taking work orders. The four alternatives put the same buyer and the same speed of variety in every row.

| Buyer | Variety | Trips through the finale |
|---|---|---:|
| Red Bluff | Quick | 53–58 |
| Silver Bend | Quick | 52–58 |
| Red Bluff | Slow | 54–58 |
| Silver Bend | Slow | 53–60 |

Changing the planting altered the trip count on 49 of the 64 paths. The largest difference was three trips. This is a modest effect on campaign length. The next human playtest should check whether players see the opportunity to load fruit and deliver on one route and how often they try to synchronize rows. Time spent planning and the number of departures are different measures.

### Before signing the charter

A permanent choice needs a chance to try the rule. The home comparison now pairs each town with a photograph of its activity. An unfunded town can be tried. Confirming still requires two local projects. The preview makes a separate council, plays its arrivals and shows the costs of either neighbouring project against the simulated inventory. The first button after opening the preview changes the intended project. The last button confirms the town, keeping an accidental second Return away from the permanent choice.

| Home | Example from empty stores | Result |
|---|---|---|
| Red Bluff | Red Bluff, Orchard Flyer, intended neighbour | 2 iron, 4 food and 4 hands before the last local adds two of the missing supply |
| Cottonwood | Cottonwood, Canyon Mail | 5 iron, 2 food and 5 hands |
| Silver Bend | Silver Bend, Red Bluff, Cottonwood | 6 of each supply |

The home guide test covers the six examples, an ineligible town, switching towns without rewards, a six-service preview, a saved route, a detour, malformed plans and the handoff to a funded job without spending. A real Cottonwood run reaches the forge after two departures. In a playtest, watch whether the player can explain which supply was gained from their home advantage and whether they notice the job replacing the first departure.
