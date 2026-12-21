"""Assemble a portable, offline index beside the Linux captures."""
import re
import sys
from pathlib import Path

build = Path("build")
template = Path(__file__).with_suffix(".html").read_text()
stats = []
for i, name in enumerate(("Eco", "Balanced", "Ultra")):
    log = (build / (name.lower()+".log")).read_text()
    sample = re.findall(rf"BENCH preset={i} .*peak_calls=(\d+) peak_primitives=(\d+)", log)
    if len(sample) != 1:
        raise ValueError(f"Expected one finished {name} camera pass. Run tests/render.sh --presets-only first.")
    (calls, primitives), = sample
    stats.append(f"<div>{name}<span>{calls} calls · {int(primitives):,} primitives</span></div>")


def write_page(name, content):
    page = template.replace("<!-- counters -->", "".join(stats)).replace("<!-- captures -->", "\n".join(content))
    (build / name).write_text(page)


if "--preview" in sys.argv:
    # This page ships before the campaign has rendered. Never infer its
    # contents from stale local screenshots or optional movie recordings.
    assets = [f"view-{tier}-{frame}.png" for tier in range(3) for frame in (12, 57, 102)]
    assets.extend(["engine.png", "cab.png", "window-engineer.png", "window-fireman.png", "bunker-top.png", "bunker-trucks.png", "office-day.png", "office-dusk.png", "cottonwoods.mp3", "listen-door_0.mp3", "listen-door_2.mp3", "flyer.mp3", "sun_wall.mp3", "harvest.mp3"])
    for asset in assets:
        if not (build / asset).is_file() or not (build / asset).stat().st_size:
            raise ValueError(f"Missing preview asset {asset}")
    write_page("preview.html", [
        '<h2>No. 7 up close</h2><div class="gallery">',
        '<a href="engine.png"><img src="engine.png" alt="Steam locomotive">Locomotive ↗</a>',
        '<a href="cab.png"><img src="cab.png" alt="Cab and driving rods">Cab and rods ↗</a></div>',
        '<h2>Through the cab windows</h2><div class="gallery">',
        '<a href="window-engineer.png"><img src="window-engineer.png" alt="Engineer at the brass window sill">Engineer ↗</a>',
        '<a href="window-fireman.png"><img src="window-fireman.png" alt="Fireman in the opposite cab window">Fireman ↗</a></div>',
        '<h2>Behind the cab</h2><div class="gallery">',
        '<a href="bunker-top.png"><img src="bunker-top.png" alt="Coal bunker and water filler">Tender deck ↗</a>',
        '<a href="bunker-trucks.png"><img src="bunker-trucks.png" alt="Springs and axle boxes">Tender trucks ↗</a>',
        '<h2>At the ticket window</h2><div class="gallery">',
        '<a href="office-day.png"><img src="office-day.png" alt="Painted ticket bay">Daylight ↗</a>',
        '<a href="office-dusk.png"><img src="office-dusk.png" alt="Lamp in the ticket window">Dusk ↗</a></div>',
        '<h2>Through the Cottonwoods</h2>',
        '<p>Listen for the passengers’ harmonica at 0:09, the freight bass at 0:18 and the dulcimer at 0:27 as the tender fills.</p>',
        '<audio controls preload="none" aria-label="Through the Cottonwoods" src="cottonwoods.mp3"></audio>',
        '<h2>Five Doors West</h2>',
        '<p>The same train waltz passes two doorways. Listen for Marta’s harmonica and Ramón’s tin whistle after the first bar.</p>',
        '<div class="recording">',
        '<label>Map room<audio controls preload="none" src="listen-door_0.mp3"></audio></label>',
        '<label>Tin shop<audio controls preload="none" src="listen-door_2.mp3"></audio></label></div>',
        '<h2>On the Orchard Flyer</h2>',
        '<p>The cornet leads for Cottonwood. The flute leads for Silver Bend. After the fourth delivery the children join in with a tin of beans.</p>',
        '<div class="recording">',
        '<label>A Pocketful of Seeds<audio controls preload="none" src="flyer.mp3"></audio></label>',
        '<label>Sun on the Wall<audio controls preload="none" src="sun_wall.mp3"></audio></label>',
        '<label>Rattle of the Pods<audio controls preload="none" src="harvest.mp3"></audio></label></div>',
    ])
    sys.exit(0)


sections = {
    "Around the railway": "diorama sandstone sandstone-arch east-tunnel-eco east-tunnel east-tunnel-ultra trestle creek trackside rail-joint rail-seat rail-bolts engine pilot pilot-beam headlamp headlamp-ride headlamp-dusk dome-ride valve-ride spark-arrestor boiler-jacket valve-chest leading-wheels engine-bell-0 engine-bell-1 whistle-rest whistle-first whistle-gap whistle-second driving-wheels rods-moving engineer engineer-cap cab-roof valley-railway fireman-cap crew-wave cab cylinder-steam fireman express wick-day wick-dusk clock-parked clock-day clock-dusk keeper-waiting baggage-cart trunk-ends keeper-waving keeper-signal keeper-fold keeper-lowering keeper-blink keeper-dusk ticket-window ticket-window-dusk goods-door goods-door-dusk goods-door-town mail-slots oil-lamp lamp-chimney lamp-orbit lamplight",
    "Ticket counter": "ticket-office counter-empty counter-pair counter-bell",
    "Valley railway map": "survey-map two-lines two-days two-ready two-invitation two-open bells-school bells-brass bells-pupils bells-valley map-header full-map last-connections both-stops both-ticket both-open music-map extended-map extended-music extended-board orchard-board",
    "Town work": "town-work town-work-more work-ticket work-ready",
    "The traveling players": "players-board players-first players-premiere players-letter players-duet players-return players-muted bill-river bill-spur bill-owl",
    "The stationmaster’s charter": "cover guide practice-first practice-second practice-receipt practice-plan practice-compare office-return office-budget store-route growth-store growth-west station freight boarding planner compare-charter tomorrow-stamps tomorrow-fares tomorrow-build charter-lines charter-store route-choice departures departures-full limited-board mail-board log-canyon pass-start pass-sill paper-pass pass-full window-canyon window-chord paper-complete second-start second-board second-half second-home pass-blank-back pass-four pass-four-light pass-nine penciled-arrival penciled-review estimate-office estimate-store estimate-lamps first-receipt log-split log-reunion log-carriage cab-notebook cab-index cab-planner cab-pledge cab-reply cab-inscription cab-complete two-pips pips-grown pip-pots relay-start relay-route relay-finish relay-tender relay-reverse relay-waltz town letters dedication transfer-ticket night",
    "Red Bluff line": "west-invite west-marta west-whistle west-return west-edith west-ticket creek-local points-local points-west creek-west creek-passing creek-cab creek-book creek-fan creek-merge west-layout west-dock west-doors west-sash west-ramp west-second-cart west-freight-stop west-steps west-landing west-coach-stop bluff-book bluff-full bluff-street bluff-dusk bluff-shop-0 bluff-shop-1 bluff-shop-2 bluff-shop-3 bluff-shop-4 bluff-layout parcel-senders parcel-connection parcel-book parcel-replies tray-parcel-4 tray-parcel-0 tray-finished tray-letter ten-letters halt-first halt-plan halt-ride halt-full",
    "Cottonwood": "east-tomas east-desks east-reed east-ines cottonwood-0-1 cottonwood-1-0 cottonwood-1-2 cottonwood-2-0 cottonwood-3-0 cottonwood-dusk east-layout east-views east-booking school-music schoolhouse schoolhouse-rear school-duet school-rest reel-class reel-first reel-ticket reel-program reel-porch reel-flute east-crossing east-steps east-landing east-stop-2 east-ramp east-carts east-stop-3 east-dusk",
    "Orchard Flyer": "flyer-map flyer-note flyer-sun flyer-lift flyer-school flyer-letters harvest-quartet",
    "The seed exchange": "flyer-visits clinic-tins-1 school-tins-1 clinic-tins-2 school-tins-2 clinic-tins-3 school-tins-3 clinic-tins-4 school-tins-4",
    "Main Street flowers": "street-seeds street-lamp-0 street-lamp-1 street-lamp-2",
    "Freight for the gardens": "seed-cargo-0 seed-cargo-1 seed-cargo-2 seed-cargo-3",
    "The garden club": "flyer-visitor garden-rider-0 garden-rider-low garden-rider-1 garden-rider-2 garden-rider-3 garden-rider-high",
    "Cider Flats": "flats-book flats-view flats-water flats-map flats-coach flats-goods packing-request flats-work flats-ticket-1 flats-ticket-2 flats-song packing-1 packing-2 packing-3 packing-stories cups-call cups-answer",
    "The Cider Flats bridge": "bridge-survey flats-crossing-1 bridge-ticket bridge-notes flats-crossing-3 flats-crossing-4 bridge-report flats-crossing-5 flats-crossing-6",
    "Six Trees by the Creek": "basket-request basket-tune keeper-apples orchard-first orchard-through orchard-middle orchard-crates orchard-full harvest-spin harvest-circle harvest-bow orchard-letter orchard-tree orchard-picking orchard-ride",
    "Silver Bend": "bend-bell bend-pipes bend-chen silver-0-1 silver-1-0 silver-ticket steps-call steps-bell steps-reply steps-trio silver-1-2 fountain-pipes clinic-light silver-stop silver-2-0 fountain-water silver-2-1 silver-3-0 silver-layout",
    "The request book": "school-book school-clues school-match school-ride school-letter",
    "The Little Limited": "little-first little-book little-last little-start little-side little-night",
    "The Canyon Mail": "canyon-map-0 canyon-map-1 canyon-ticket-0 canyon-ticket-1 canyon-west-0 canyon-west-1 canyon-lift-0 canyon-lift-1 canyon-top-0 canyon-top-1 mail-work mail-work-0 mail-work-1 hill-ticket hill-counter-0 hill-letters tram-map-0 arroyo-0 tram-map-1 arroyo-1 tram-map-2 arroyo-2 tram-map-3 arroyo-3 hill-counter-3 hill-stamp hill-strike arroyo-requests arroyo-exchange arroyo-reply-3 arroyo-reply-0 arroyo-reply-4 arroyo-replies clinic-gifts clinic-map penny-book penny-choice",
    "A Letter in Three Hands": "bag-first mail-cart mail-runner mail-dock mail-lift bag-change bag-ready bag-replies letter-solo bag-trio letter-stage",
    "The signs of Bluff Street": "order-new order-done trade-sign-0 trade-sign-1 trade-sign-2 trade-street",
    "The Valley Limited": "limited-ticket-1 limited-west-1 limited-cut limited-east-1 limited-ticket-0 limited-west-0 limited-east-0 limited-music",
    "From the platform": "local-bridge local-bend local-tunnel scenic-curve scenic-delivery trip-west trip-west-party trip-cut trip-east trip-east-party trip-lift-party trip-lift-freight trip-home",
    "The dock chimes": "pipes-book pipes-first pipes-letter pipes-full pipes-night brass-song",
    "Guest musicians": "guest-trains guest-letter guest-complete guest-ensemble",
    "Lead the band": "echo-call echo-answer echo-dusk echo-finale",
    "The Silver Bend lift": "lift-party-door lift-party-deck lift-party-climb lift-party-top lift-party-square lift-freight-door lift-freight-deck lift-freight-climb lift-freight-top lift-freight-square",
    "Juniper picnic": "picnic-invitations greeting-2 greeting-0 greeting-3 greeting-1 picnic-arrival picnic-story picnic-guest-0 picnic-guest-1 picnic-guest-2 picnic-guest-3 picnic-portrait picnic-dusk juniper-clock-note juniper-clock-dusk juniper-clock-star print-first print-book print-story print-signed print-platform sign-plan sign-map sign-ticket sign-board sign-frame sign-arrival",
    "The fifth signature": "pup-halt pup-invite pup-choice pup-ticket pup-story-2 pup-story-1 pup-story-3 porter-arrival pup-story-0 pup-day pup-call pup-dusk torn-clue torn-hint torn-checked torn-receipt torn-frame call-square call-score call-part call-finale call-book call-platform",
    "Freight scales": "scale-entry scale-first scale-preview scale-label scale-press scale-complete spare-offer spare-packed spare-train spare-letter town-requests town-compare town-packed town-preview tag-replies crate-news local-letter local-paper paper-folded paper-answer paper-register paper-index paper-middle edition-proof edition-front printed-lead printed-revision rack-home rack-volume rack-card pinned-first pinned-full pinned-guided pinned-all tag-guide tag-first tag-stack freight-brands labels-telegraph freight-late",
    "Switching yard": "yard-first yard-lift yard-hint yard-landing yard-redo yard-done yard-last yard-complete yard-extra yard-receipt lantern-invite lantern-order lantern-detour yard-paused yard-resumed relay-yard relay-done short-full short-hint short-done loads-full loads-hint loads-lift loads-done loads-pipe loads-mast loads-toy opening-invite opening-plan opening-school opening-gift opening-flags opening-end opening-wall wall-reply wall-trio opening-gold sunday-puzzle sunday-solved sunday-trains sunday-plan sunday-finish sunday-second sunday-book school-shade three-walks lending-first lending-plan lending-away lending-tag lending-home loan-pair loan-display loan-story switch-orders switch-plan switch-tests switch-complete relay-paint relay-gold toy-signals-7 toy-signals-23 toy-signals-63 toy-locked toy-choose toy-report lantern-slide-0 lantern-slide-1 lantern-slide-2 lantern-slide-3 lantern-slide-4 lantern-home projected-peach projected-engine projected-trout lantern-plan lantern-score lantern-iris lantern-pause lantern-end yard-toy-0 yard-toy-2 yard-toy-5 yard-toy-8 yard-emblems",
    "Freight tags": "tag-stakes tag-bell tag-waiting tags-open tags-due tags-complete tags-round sketchbook-start sketchbook-packed sketchbook-last sketchbook-bound copy-orchard copy-cloth copy-clinic boxcar-paint boxcar-dusk boxcar-single boxcar-select boxcar-read",
    "Window seats": "seat-invitation seat-0 seat-choice note-marta note-clinic notes-split notes-linked note-connection notes-complete bundle-print bundle-blossom bundle-tin bundle-ribbons bundle-timetable seat-1 seat-2 seat-3 seat-4 seat-5 seat-6 seat-7 seat-8 seat-connection",
    "Valley specials": "specials-waiting specials valley-0-0 valley-0-3 valley-1-1 valley-1-3 valley-2-2 valley-2-3 specials-complete",
    "Crew picnic": "picnic-invite picnic-plan picnic-grid picnic-guest picnic-music mandolin mandolin-complete picnic-duet duet-ending duet-book duet-memory songbook songbook-next picnic-ballot picnic-orchard ticket-mark ticket-route ticket-vote homeward-tickets homeward-0 homeward-1 homeward-2 homeward-3 picnic-ledge picnic-river coach-paint-first coach-paint-day coach-paint-dusk coach-paint-door",
    "Shared carriage": "carriage-offer carriage-waiting carriage-plan carriage-0 carriage-1 carriage-2 carriage-3 carriage-4 carriage-5 carriage-6 carriage-7 carriage-8 carriage-archive coach-emblem-0 coach-emblem-4 coach-emblem-8",
    "Reunions": "reunion-ticket reunion-plan passenger-book passenger-keepsakes passenger-pairs reunion-cornet porter-score porter-address porter-route porter-reply porter-first porter-line porter-dusk porter-notes porter-book porter-ticket porter-stubs porter-home porter-sunday porter-table porter-toast reunion-complete keepsake-0 keepsake-1 keepsake-2 keepsake-3 keepsake-4 keepsake-5 keepsake-6 keepsake-7 keepsake-8",
    "The first night train": "punch-ticket ticket-fill ticket-back ticket-freight ticket-passengers night-connections tale-index tale-index-partial tale-index-bound postscript-open postscript-letter evening-papers evening-first-letter evening-bound evening-envelope evening-gold tale-preview tale-printed tale-unfinished lamp-guests lamp-ticket windows-dedication dedication-departure special-engine special-valley special-tunnel first-light ride-paused ride-resumed special-home first-tile tile-story tile-question tile-invitation tile-guests tile-ticket day-off-counter day-off-crossing day-off-bend day-off-home evening-shift counter-tiles",
    "Main Street": "main-street depot-tin stove-day stove-dusk porch-freight porch-store shelves-day shelves-dusk porch-hotel porch-day porch-telegraph",
    "Letters from the valley": "calf-letter calf-reply reply-plan calf-home pin-gap pin-waybill first-pin pin-question coach-pins freight-pins reply-night",
    "Connecting trains": "split-fares split-departure connection-resume connection-notes connections ranch-hands sheet-music return-split return-fares two-stamps",
    "On the platform": "surveyors stakes water-crane tender tender-trucks water-tower tank-gauge wind-pump wind-wheel band-boarding coach-steps grab-rail coach-paint-roof coach-paint-lamps pipes hand-press saplings nurses medical-supplies",
    "North Row freight": "supply-slates supply-lenses supply-knives supply-hives supply-peaches supply-lantern supply-spring",
    "Building the fair": "supply-car-closed supply-car-open supply-car-far supply-car-roof supply-printshop supply-type supply-mill supply-barrel cooperage ramp-wheels supply-timber supply-band",
    "The valley fair": "guests fair-board festival encore soloist fair concert cornets band-rest valve-grip bass-grip fair-projects fair-visits supply-chiles supply-pears recipes order-clues order-deliveries order-plan supply-cider-0 supply-cider-1 supply-cider-2 cider cider-tags cider-guide cider-story tastings bottle-plans bottle-start pitcher tasting-story blend-pair blend-tiles bottles-pair bottle-gap bottles-full bottles-angle supper-menus supper-table supper-empty supper-first supper-full supper-story supper-gifts supper-keepsakes",
    "North Row and the Gazette": "commission north-row outings gazette pledge-plan compare-pledge shipment clipping clipping-retry clipping-reply edition extra-edition first-issue newsstand",
    "Railway mail": "mail-town mail-projects postage mail mail-desk postmarks postmarks-full postmark-card postmark-guide postmark-seals round-index round-transfer round-plan round-letter round-finish round-gold round-song round-coda",
    "The Copper Hotel": "hotel-town rooms rosa-card rosa-boarding rosa-sill glass-request glass-plates julian-boarding stays julian-card rosa-home nell-card nell-boarding nell-steps guests-balcony guestbook photograph repeat-guest workroom packed-work send-work guestbook-destinations guestbook-plan guestbook-freight guestbook-passengers last-guestbook-page completed-work balcony-guide balcony-letter balcony-fiddle balcony-art-0 balcony-art-1 balcony-art-2 hotel",
    "Rosa’s camera": "hotel-camera camera shutter framing evening-plate album print",
    "Traveling exhibition": "gallery-plan gallery-route first-frame gallery-freight tour-plan exhibition route-book gallery ribbons gallery-night",
    "Railway telegraph": "wire-plan brass-sounder insulators copper-wire sounder wire-pair wire-finale wire-office poles",
    "Evening on the line": "postcard cottonwoods sunset night-coach passenger-windows windows-survey windows-band windows-school windows-clinic",
    "Traveling library": "late-projects library-plan library exchange book-cart readers library-finale lending-desk",
    "Train register": "register swap-towns market-register market-notes errand-week shadow-invite shadow-courier shadow-rain shadow-play theatre-window theatre-lamps",
    "Children’s almanac": "ink almanac binding print-plan printing-day compare-fares compare-work compare-next night-train pear-tree crossing dedication-page bound-copies",
    "Platform garden": "garden-project seed-packets gardeners garden-plan garden garden-letter second-bloom garden-finale",
    "Marta’s star club": "star-projects star-invitation dipper star-plan north-star cassiopeia orion lantern-day lanterns",
    "Stained glass": "glass-projects glass-offer glass-blank glass-design-0 glass-plan glass-order glass-letter-0 glass-door-day-0 glass-door-dusk-0 glass-design-1 glass-letter-1 glass-door-day-1 glass-door-dusk-1 glass-design-2 glass-letter-2 glass-door-day-2 glass-door-dusk-2 glass-redesign glass-remade",
    "Makers’ market": "makers-projects makers-offer makers-first makers-plan makers-ready makers-complete makers-pottery makers-pottery-dusk makers-catalog makers-story makers-recipe",
    "Valley quilts": "quilt-projects quilt-offer quilt-blank quilt-plan quilt-half quilt-turn quilt-ready quilt-letter-0 quilt-ladder quilt-letter-1 quilt-bend quilt-letter-2 cloth-day-0 cloth-dusk-0 cloth-day-1 cloth-dusk-1 cloth-day-2 cloth-dusk-2",
    "Lost and found": "lost-projects property-0 property-1 property-2 property-3 property-4 property-5 parcel-matched parcel-plan return-cart-0 return-cart-1 return-cart-2 return-cart-3 return-cart-4 return-cart-5 return-swivels return-ramp parcel-home shelf-clear",
    "Signal line": "signal-projects signal-offer signal-circuit signal-plan signal-creek signal-north signal-east signal-inspection signal-clear",
    "Controls and settings": "projects views town-tunes-first town-tunes-duet town-tunes-full last-light-solo last-light-trio last-light-quintet favorites-empty favorites menu settings resume station-notes notes-second errand-notes errand-first errand-pick errand-add errand-pair errand-missed errand-middle",
}
gallery = []
# Keep paths relative so the extracted gallery works offline.
music = [
    ("Rain on Tin", "bill-river", "Peas patter on a tin cup."),
    ("The Orchard Owl", "bill-owl", "An owl answers the players from the orchard."),
    ("Six Half Gourds", "bill-spur", "The pupils beat out a gallop on hollow gourds."),
    ("Brass at Sundown", "pipes-night", "The flute answers the pipes in the order they reached Red Bluff."),
    ("Five Doors West", "bluff-dusk", "Each shopkeeper plays a different part against the same full street waltz."),
    ("The Schoolhouse Run", "school-duet", "Ben plays bass on a cider jug. The class answers on mandolin between beats."),
]
editions = [("Red Bluff · Hammered strings", "Cottonwood · Flute", "Both towns · Duet")] * 3
orders = ("012", "021", "102", "120", "201", "210")
editions.append(tuple(" → ".join(("Low D", "A", "High D")[int(k)] for k in order) for order in orders))
editions.append(("Marta · Harmonica", "Tomás · Plucked bass", "Ramón · Tin whistle", "Edith · Dulcimer", "Elena · Cornet"))
editions.append(("Coach · Mandolin", "Boxcar · Jug bass", "Both cars · Duet"))
if any(build.glob("listen-*.mp3")):
    gallery.append('<section id="listen"><h2>Music from the valley</h2><div class="recording">'
                   '<a id="print"><img alt="" id="scene"></a><div>'
                   '<label>Score<select id="score">')
    for i, (title, view, hint) in enumerate(music):
        gallery.append(f'<option value="{i}" data-image="{view}" data-hint="{hint}">{title}</option>')
    gallery.append('</select></label><label>Arrangement<select id="edition">')
    for i, choices in enumerate(editions):
        for j, label in enumerate(choices):
            if i < 3: stem = f"play_{i}_{j}"
            elif i == 3: stem = f"brass_{orders[j]}"
            elif i == 4: stem = f"door_{j}"
            else: stem = ("school_coach", "school_freight", "schoolhouse")[j]
            track = build / ("schoolhouse-run.mp3" if stem == "schoolhouse" else f"listen-{stem}.mp3")
            if not track.is_file() or not track.stat().st_size:
                raise ValueError(f"Missing recording {track}")
            gallery.append(f'<option value="{track.name}" data-song="{i}">{label}</option>')
    gallery.append('</select></label><p id="hint"></p><audio controls preload="metadata" id="player" '
                   'aria-label="Selected score"></audio><button id="cue">Hear the last verse</button>'
                   '</div></div><p>Change the arrangement to keep your place in the music.</p></section>')
if (build / "dock-chimes.mp3").is_file():
    gallery.append('<h2>The dock chimes · Cottonwood, Silver Bend, Red Bluff</h2>'
                   '<audio controls preload="none" aria-label="The dock chimes" src="dock-chimes.mp3"></audio>')
if (build / "little-limited.mp3").is_file():
    gallery.append('<h2>The Little Limited · Cottonwood music box</h2>'
                   '<audio controls preload="none" aria-label="The Little Limited" src="little-limited.mp3"></audio>')
if (build / "school-players.mp3").is_file():
    gallery.append('<h2>The Request Book · Guitar, flute and mandolin</h2>'
                   '<audio controls preload="none" aria-label="The Request Book" src="school-players.mp3"></audio>')
if (build / "three-hands.mp3").is_file():
    gallery.append('<h2>A Letter in Three Hands · Cornet, guitar and harmonica</h2>'
                   '<audio controls preload="none" aria-label="A Letter in Three Hands" src="three-hands.mp3"></audio>')
for file, title, booking in (("flats", "Creek and Spout", "Coach"),
                             ("flats-goods", "Barrel Stave", "Boxcar"),
                             ("flats-pair", "Two Over the Creek", "Both cars")):
    if (build / f"{file}.mp3").is_file():
        gallery.append(f'<h2>{title} · Cider Flats · {booking}</h2>'
                       f'<audio controls preload="none" aria-label="{title}" src="{file}.mp3"></audio>')
if (build / "harvest.mp3").is_file():
    gallery.append('<h2>Rattle of the Pods · Harvest quartet</h2>'
                   '<audio controls preload="none" aria-label="Rattle of the Pods" src="harvest.mp3"></audio>')
if (build / "sun_wall.mp3").is_file():
    gallery.append('<h2>Sun on the Wall · Orchard Flyer</h2>'
                   '<audio controls preload="none" aria-label="Sun on the Wall" src="sun_wall.mp3"></audio>')
if (build / "flyer.mp3").is_file():
    gallery.append('<h2>A Pocketful of Seeds · Orchard Flyer</h2>'
                   '<audio controls preload="none" aria-label="A Pocketful of Seeds" src="flyer.mp3"></audio>')
if (build / "cup-dance.mp3").is_file():
    gallery.append('<h2>Three Tin Cups · Packing house dance</h2>'
                   '<audio controls preload="none" aria-label="Three Tin Cups" src="cup-dance.mp3"></audio>')
if (build / "postmarks.mp3").is_file():
    gallery.append('<h2>Two Postmarks · The Canyon Mail</h2>'
                   '<audio controls preload="none" aria-label="Two Postmarks" src="postmarks.mp3"></audio>')
if (build / "valley-limited.mp3").is_file():
    gallery.append('<h2>The Valley Limited · Through train</h2>'
                   '<audio controls preload="none" aria-label="The Valley Limited" src="valley-limited.mp3"></audio>')
for track, title in (("brass-wire","Brass Wire"), ("two-tickets","Two Tickets")):
    if (build / f"{track}.mp3").is_file():
        gallery.append(f'<h2>{title} · The Valley Limited</h2>'
                       f'<audio controls preload="none" aria-label="{title}" src="{track}.mp3"></audio>')
if (build / "echoes.mp3").is_file():
    gallery.append('<h2>Echoes at Silver Bend · Lead the band</h2>'
                   '<audio controls preload="none" aria-label="Echoes at Silver Bend" src="echoes.mp3"></audio>')
if (build / "guest-players.mp3").is_file():
    gallery.append('<h2>Echoes at Silver Bend · With Marta and Mrs. Reed</h2>'
                   '<audio controls preload="none" aria-label="Guest musicians" src="guest-players.mp3"></audio>')
for version, lead in [("coach", "Flute"), ("tins", "Harmonica")]:
    if (build / f"reel-{version}.mp3").is_file():
        gallery.append(f'<h2>The Seed Tin Reel · {lead} first</h2>'
                       f'<audio controls preload="none" aria-label="{lead} first" src="reel-{version}.mp3"></audio>')
if (build / "first-bells.mp3").is_file():
    gallery.append('<h2>Two First Bells · Cottonwood and Silver Bend</h2>'
                   '<audio controls preload="none" aria-label="Two First Bells" src="first-bells.mp3"></audio>')
if (build / "penny.mp3").is_file():
    gallery.append('<h2>A Penny a Page · Freight first, alternating</h2>'
                   '<audio controls preload="none" aria-label="A Penny a Page" src="penny.mp3"></audio>')
if (build / "good-nights.mp3").is_file():
    gallery.append('<h2>Three Good Nights · Moon, red calico and mint</h2>'
                   '<audio controls preload="none" aria-label="Three Good Nights" src="good-nights.mp3"></audio>')
if (build / "window-light.mp3").is_file():
    gallery.append('<h2>Window Light · Silver Bend clinic</h2>'
                   '<audio controls preload="none" aria-label="Window Light" src="window-light.mp3"></audio>')
if (build / "fountain-steps.mp3").is_file():
    gallery.append('<h2>The Fountain Steps · Silver Bend</h2>'
                   '<audio controls preload="none" aria-label="The Fountain Steps" src="fountain-steps.mp3"></audio>')
if (build / "basket.mp3").is_file():
    gallery.append('<h2>Keeper’s Basket · Windfall</h2>'
                   '<audio controls preload="none" aria-label="Keeper’s Basket" src="basket.mp3"></audio>')
if (build / "six-trees.mp3").is_file():
    gallery.append('<h2>Six Trees by the Creek · Orchard songbook</h2>'
                   '<audio controls preload="none" aria-label="Six Trees by the Creek" src="six-trees.mp3"></audio>')
if (build / "schoolhouse-run.mp3").is_file() and not any(build.glob("listen-*.mp3")):
    gallery.append('<h2>The Schoolhouse Run · Cottonwood</h2>'
                   '<audio controls preload="none" aria-label="The Schoolhouse Run" src="schoolhouse-run.mp3"></audio>')
if (build / "nine-miles-home.mp3").is_file():
    gallery.append('<h2>Nine Miles Home · The ninth stamp</h2>'
                   '<audio controls preload="none" aria-label="Nine Miles Home" src="nine-miles-home.mp3"></audio>')
if (build / "cottonwoods.mp3").is_file():
    gallery.append('<h2>Through the Cottonwoods · Passengers at 0:09, freight at 0:18, water at 0:27</h2>'
                   '<audio controls preload="none" aria-label="Through the Cottonwoods" src="cottonwoods.mp3"></audio>')
if (build / "last-light.mp3").is_file():
    gallery.append('<h2>Last Light · Guitar, harmonica, mandolin, upright bass and fiddle</h2>'
                   '<audio controls preload="none" aria-label="Last Light" src="last-light.mp3"></audio>')
if (build / "around-the-bend.mp3").is_file():
    gallery.append('<h2>Around the Bend · Juniper Halt</h2>'
                   '<audio controls preload="none" aria-label="Around the Bend" src="around-the-bend.mp3"></audio>')
selected = {clip for clip in ("boarding", "special", "homeward", "day-off", "mirror") if "--"+clip in sys.argv}
if "--films" in sys.argv or selected:
    gallery.append('<h2>On the line</h2><div class="films">')
    for clip, poster, caption in [
        ("boarding", "band-boarding", "All aboard for Silver Bend"),
        ("water", "water-crane", "Water for No. 7"),
        ("mirror", "relay-waltz", "Mirror Waltz · Ride beside the tender"),
        ("special", "first-light", "The first night train · Marta lights the lamps"),
        ("homeward", "homeward-0", "Home from the orchard · Singing round"),
        ("day-off", "day-off-bend", "The stationmaster’s day off"),
        ("departure", "driving-wheels", "No. 7 leaves the station"),
        ("crossing", "creek", "Wheels over the creek"),
        ("sundown", "postcard", "Last train at sundown"),
        ("passage", "east-tunnel", "Through the east tunnel"),
        ("concert", "concert", "The valley fair waltz"),
        ("tour", "diorama", "Around the valley · silent"),
    ]:
        if "--films" not in sys.argv and clip not in selected:
            continue
        if not (build / (clip+".mp4")).stat().st_size:
            raise ValueError(f"Empty film {clip}")
        gallery.append(f'<div><video controls playsinline preload="none" poster="{poster}.png" '
                       f'src="{clip}.mp4" aria-label="{caption}"></video>'
                       f'<a href="{clip}.mp4">{caption} ↗</a></div>')
    gallery.append("</div>")

for heading, names in sections.items():
    gallery.append(f'<h2>{heading}</h2><div class="gallery">')
    for name in names.split():
        path = build / (name+".png")
        if not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Missing capture {path}")
        title = name.replace("-", " ").capitalize()
        gallery.append(f'<a href="{path.name}"><img loading="lazy" src="{path.name}" alt="">{title}</a>')
    gallery.append("</div>")
write_page("index.html", gallery)
