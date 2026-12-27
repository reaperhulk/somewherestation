#!/usr/bin/env bash
set -euo pipefail
if (( $# > 1 )) || [[ $# == 1 && $1 != --linux-only ]]; then
  echo "Usage: bash tests/build.sh [--linux-only]" >&2
  exit 2
fi
mkdir -p build
touch build/.gdignore
godot --headless --import 2>&1 | tee build/import.log
if grep -q 'ERROR:' build/import.log; then exit 1; fi
linux_release() {
  godot --headless --export-release Linux build/Station.x86_64
  chmod +x build/Station.x86_64
  timeout 90 build/Station.x86_64 --headless -- --smoke 2>&1 | tee build/smoke.log
  grep -q 'Station ready' build/smoke.log
  if grep -q 'ERROR:' build/smoke.log; then exit 1; fi
}
if [[ ${1:-} == --linux-only ]]; then
  linux_release
  exit 0
fi
# Store completed checks separately from graphics counters. These elapsed
# times help identify slow tests, not the player's GPU performance.
: > build/suites.tsv
# Godot can log a failed assertion in a nested function and still return 0.
run_suite() {
  local suite="$1" result="$2"
  shift 2
  # Keep separate results for the base winter, shared and yard runs.
  local variant=""
  if [[ $# -gt 2 ]]; then variant="-${3#--}"; fi
  local log="build/$suite$variant-test.log"
  local start=$SECONDS
  timeout 90 godot --headless -s "tests/$suite.gd" "$@" 2>&1 | tee "$log"
  grep -q "$result tests passed" "$log"
  if grep -q 'ERROR:' "$log"; then exit 1; fi
  printf '%d\t%s\n' "$((SECONDS-start))" "$suite$variant" >> build/suites.tsv
}
run_suite service Service
run_suite campaign Campaign
run_suite valley Valley
run_suite railway Railway -- --integration
run_suite driving Driving -- --integration
run_suite first_drive "First drive" -- --integration
run_suite cab_teacher "Cab teacher" -- --integration
run_suite first_load "First load" -- --integration
run_suite cab_school "Cab school" -- --integration
run_suite feeders "Feeder" -- --integration
run_suite builders_train "Builders train" -- --integration
run_suite builder_roster "Builder roster" -- --integration
run_suite spare_bay "Spare bay" -- --integration
run_suite spare_routes "Spare routes" -- --integration
run_suite partner_bay "Partner bay" -- --integration
run_suite last_road "Last road" -- --integration
run_suite road_survey "Road survey" -- --integration
run_suite opening_roads "Opening roads" -- --integration
run_suite freight_school "Freight school" -- --integration
run_suite spring_survey "Spring survey" -- --integration
run_suite music_opening "Music opening" -- --integration
run_suite ranch_opening "Ranch opening" -- --integration
run_suite stage_stop "Stage stop" -- --integration
run_suite overland "Overland" -- --integration
run_suite stage_drive "Stage drive" -- --integration
run_suite stage_freight "Stage freight" -- --integration
run_suite spare_car "Spare car" -- --integration
run_suite back_up "Back up" -- --integration
run_suite chapters Chapter -- --integration
run_suite express_stage "Express stage" -- --integration
run_suite relief_run "Relief run" -- --integration
run_suite town_plans "Town plans" -- --integration
run_suite freight_offer "Freight offer" -- --integration
run_suite return_car "Return car" -- --integration
run_suite clock_delivery "Clock delivery" -- --integration
run_suite exchange Exchange -- --integration
run_suite clock_reload "Clock reload" -- --integration
run_suite freight_choices "Freight choices" -- --integration
run_suite council Council -- --integration
run_suite works_bids "Works bids" -- --integration
run_suite works_choice "Works choice" -- --integration
run_suite spring_sites "Spring sites" -- --integration
run_suite bid_pin "Pinned bill" -- --integration
run_suite barter "Barter" -- --integration
run_suite founders_shift "Founders shift" -- --integration
run_suite company_store "Company store" -- --integration
run_suite store_counter "Store counter" -- --integration
run_suite shift_car "Shift car" -- --integration
run_suite wagon_visit "Wagon visit" -- --integration
run_suite wagon_deck "Wagon deck" -- --integration
run_suite peddler "Peddler" -- --integration
run_suite trade_circuit "Trade circuit" -- --integration
run_suite circuit_tour "Circuit tour" -- --integration
run_suite feeder_tour "Feeder tour" -- --integration
run_suite feeder_returns "Feeder returns" -- --integration
run_suite spring_signers "Spring signers" -- --integration
run_suite mesa_line "Mesa line" -- --integration
run_suite mesa_local "Mesa local" -- --integration
run_suite mesa_freight "Mesa freight" -- --integration
run_suite mesa_post "Mesa post" -- --integration
run_suite mesa_survey "Mesa survey" -- --integration
run_suite landmarks Landmarks -- --integration
run_suite route_plates "Route plates" -- --integration
run_suite railway_vane "Railway vane" -- --integration
run_suite spring_bay "Spring bay" -- --integration
run_suite breakfast_car "Breakfast car" -- --integration
run_suite bay_survey "Bay survey" -- --integration
# Capture resource names if the intermittent shutdown leak recurs on CI.
run_suite winter_visits "Winter visits" --verbose -- --integration
run_suite school_breakfast "School breakfast" -- --integration
run_suite reunion_box "Reunion box" -- --integration
run_suite mule_team "Mule team" --verbose -- --integration
run_suite home_guide "Home guide" -- --integration
run_suite sister_towns "Sister towns" -- --integration
run_suite sister_quote "Sister quote" -- --integration
run_suite sister_schedule "Sister schedule" -- --integration
run_suite sister_plan "Sister plan" -- --integration
run_suite sister_flags "Sister flags" -- --integration
run_suite sister_board "Sister board" -- --integration
run_suite opening_pair "Opening pair" -- --integration
run_suite first_wagon "First wagon" -- --integration
run_suite six_starts "Six starts" -- --integration
run_suite four_trains "Four trains" -- --integration
run_suite first_work "First work" -- --integration
run_suite apprentices Apprentices -- --integration
run_suite double_training "Double training" -- --integration
run_suite pilot_run "Pilot run" -- --integration
run_suite crew_call "Crew call" -- --integration
run_suite wagon_school "Wagon school" -- --integration
run_suite early_services "Early services" -- --integration
run_suite home_contract "Home contract" -- --integration
run_suite supply_contract "Supply contract" -- --integration
run_suite supplier_car "Supplier car" -- --integration
run_suite supply_plan "Supply plan" -- --integration
run_suite works_plan "Works plan" -- --integration
run_suite delivery_plan "Delivery plan" -- --integration
run_suite future_works "Future works" -- --integration
run_suite express_forecast "Express forecast" -- --integration
run_suite brigade_forecast "Brigade forecast" -- --integration
run_suite express_trials "Express trials" -- --integration
run_suite service_plans "Service plans" -- --integration
run_suite curtain Curtain -- --integration
run_suite market_rows "Market rows" -- --integration
run_suite iron_works "Engine works" -- --integration
run_suite road_show "Road show" -- --integration
run_suite closing_tour "Closing tour" -- --integration
run_suite charter_tour "Charter tour" -- --integration
run_suite tour_pilots "Tour pilots" -- --integration
run_suite relay_engine "Relay engine" -- --integration
run_suite tour_favor "Tour favor" -- --integration
run_suite tour_crew "Tour crew" -- --integration
run_suite tour_guests "Tour guests" -- --integration
run_suite pact_coach "Pact coach" -- --integration
run_suite tour_post "Tour post" -- --integration
run_suite tour_routes "Tour routes" -- --integration
run_suite tour_loans "Tour loans" -- --integration
run_suite crew_loans "Crew loans" -- --integration
run_suite yard_profile "Yard profile" -- --integration
run_suite reunion_train "Reunion train" -- --integration
run_suite reunion_crew "Reunion crew" -- --integration
run_suite winter_relay "Winter relay" -- --integration
run_suite yard_practice "Yard practice" -- --integration
run_suite reunion_forecast "Reunion forecast" -- --integration
run_suite charter_flags "Charter flags" -- --integration
run_suite railway_year "Railway year" -- --integration
run_suite transfer_yard "Transfer yard" -- --integration
run_suite transfer_car "Transfer car" -- --integration
run_suite stage_car "Stage car" -- --integration
run_suite partner_car "Partner car" -- --integration
run_suite workshop_car "Workshop car" -- --integration
run_suite winter Winter -- --integration
run_suite snow_train "Snow train" -- --integration
run_suite yard_drag "Yard drag" -- --integration
run_suite wagon_tags "Wagon tag" -- --integration
run_suite switch_engine "Switch engine" -- --integration
run_suite late_trade "Late trade" -- --integration
run_suite winter_workshop "Winter workshop" -- --integration
run_suite teamsters "Teamsters" -- --integration
run_suite winter_bay "Winter bay" -- --integration
run_suite engine_route "Engine route" -- --integration
run_suite yard_timetable "Yard timetable" -- --integration
run_suite pact_yard "Pact yard" -- --integration
run_suite store_yard "Store yard" -- --integration
run_suite stage_yard "Stage yard" -- --integration
run_suite clock_pull "Clock pull" -- --integration
run_suite clock_study "Clock study" -- --integration
run_suite winter Winter -- --integration --shared
run_suite winter Winter -- --integration --yard
run_suite winter Winter -- --integration --roadside
run_suite partner_crew "Partner crew" -- --integration
run_suite shared_trains "Shared trains" -- --integration
run_suite winter_post "Winter post" -- --integration
run_suite joint_service "Joint service" -- --integration
run_suite special_freight "Special freight" -- --integration
run_suite credit_trains "Credit trains" -- --integration
run_suite yard_run "Yard run" -- --integration
run_suite excursions Excursion -- --integration
run_suite town_special "Town special" -- --integration
run_suite tender_sign "Tender sign" -- --integration
run_suite spring_plan "Spring plan" -- --integration
run_suite spring_cards "Spring card" -- --integration
run_suite spring_album "Spring album" -- --integration
run_suite post_window "Post window" -- --integration
run_suite ruby_benches "Ruby bench" -- --integration
run_suite works_pass "Works pass" -- --integration
run_suite works_pass "Works pass" -- --integration --guild --quick
run_suite return_tickets "Return ticket" -- --integration
run_suite coach_brakes "Coach brakes" -- --integration
run_suite charters Charter -- --integration
run_suite stagecoach Stagecoach -- --integration
run_suite road_relay "Road relay" -- --integration
run_suite road_relay "Road relay" -- --integration --double
run_suite spring_express "Spring express" -- --integration
run_suite relief_coach "Relief coach" -- --integration
run_suite two_home "Two home" -- --integration
run_suite apple_fence "Apple fence" -- --integration
run_suite swing Swing -- --integration
run_suite fiddle Fiddle --verbose -- --integration
run_suite stories Stories -- --integration
run_suite trade_coach "Trade coach" -- --integration
run_suite return_coach "Return coach" -- --integration
run_suite shared_depot "Shared depot" -- --integration
run_suite spring_thanks "Spring thanks" -- --integration
run_suite store_stage "Store stage" -- --integration
run_suite overland_coach "Overland coach" -- --integration
run_suite pioneer "Pioneer" -- --integration
run_suite pioneer_supplies "Pioneer supplies" -- --integration
run_suite window_visits "Window visits" -- --integration
run_suite spring_enamel "Spring enamel" -- --integration
run_suite night_office "Night office" -- --integration
run_suite post_plates "Post plates" -- --integration
run_suite post_keys "Post keys" -- --integration
run_suite post_replies "Post replies" -- --integration
run_suite mail_network "Mail network"
run_suite autumn_mail "Autumn mail" -- --integration
run_suite special_mail "Special mail" -- --integration
run_suite freight_mail "Freight mail" -- --integration
run_suite freight_receipts "Freight receipts" -- --integration
run_suite mail_wagons "Mail wagons" -- --integration
run_suite parcel_counter "Parcel counter" -- --integration
run_suite parcel_routes "Parcel routes" -- --integration
run_suite delivery_doors "Delivery door" -- --integration
run_suite supper_relay "Supper relay" -- --integration
run_suite juniper_pairs "Juniper pairs" -- --integration
run_suite rosa "Rosa" --verbose -- --integration
run_suite traveling_clerk "Traveling clerk" -- --integration
run_suite post_riders "Post rider" -- --integration
run_suite crew_roster "Crew roster" -- --integration
run_suite midnight_wire "Midnight wire" -- --integration
run_suite wire_letters "Wire letters" -- --integration
run_suite watch_lamps "Watch lamps" -- --integration
run_suite wire_practice "Wire practice" -- --integration
run_suite acequia Acequia -- --integration
run_suite night_gates "Night garden" -- --integration
run_suite headgate Headgate -- --integration
run_suite last_coach "Last coach" -- --integration
run_suite works_evenings "Works evenings" -- --integration
run_suite first_evening "First evening" -- --integration
run_suite window_souvenirs "Window souvenirs" -- --integration
run_suite market_days "Market days" -- --integration
run_suite founders_week "Founders week" -- --integration
run_suite packing_passes "Packing passes" -- --integration
run_suite valley_hospital "Hospital routes" -- --integration --routes
run_suite valley_hospital "Hospital" -- --integration
run_suite valley_hospital "Hospital" -- --integration --store
run_suite hospital_house "Hospital house" -- --integration
run_suite night_register "Night register" -- --integration
run_suite mixed_shift "Mixed shift" -- --integration
run_suite town_sidings "Town sidings" -- --integration
run_suite night_stage "Night stage" -- --integration
run_suite visiting_hours "Visiting hours" -- --integration
run_suite hospital_lights "Hospital lights" -- --integration
run_suite night_ride "Night ride" -- --integration
run_suite field_trips "Field trip" -- --integration
run_suite mesa_connections "Mesa connections" -- --integration
run_suite mesa_porches "Mesa porch" -- --integration
run_suite market_drag "Market drag" -- --integration
run_suite school_parcels "School parcel" -- --integration
run_suite school_stage "School stage" -- --integration
run_suite school_invites "School invites" -- --integration
run_suite school_forecast "School forecast" -- --integration
run_suite school_pairs "Pen pal" -- --integration
run_suite school_replies "School reply" -- --integration
run_suite school_gifts "School gifts" -- --integration
run_suite school_routes "School routes" -- --integration
run_suite market_mornings "Market mornings" -- --integration
run_suite market_car "Market car" -- --integration
run_suite market_brakes "Market brake" -- --integration
run_suite relief "Relief coach" -- --integration
run_suite coach_paint "Coach paint" -- --integration
run_suite coach_plan "Coach plan" -- --integration
run_suite garden_shuttle "Garden shuttle" -- --integration
run_suite brigade_coach "Brigade coach" -- --integration
run_suite lantern_fair "Lantern Fair" -- --integration
run_suite fair_lamps "Fair lamps" -- --integration
run_suite garden_case "Garden case" -- --integration
run_suite garden_reunion "Garden reunion" -- --integration
run_suite water_trains "Water trains" -- --integration
run_suite road_cisterns "Road cistern" -- --integration
run_suite wells "Town wells" -- --integration
run_suite fire_drills "Fire drills" -- --integration
run_suite noon_bells "Noon bells" -- --integration
run_suite keeper "Keeper" -- --integration
run_suite work_orders "Work orders" -- --integration
run_suite buyer_run "Buyer run" -- --integration
run_suite platform_letters "Platform letters" -- --integration
run_suite shared_coach "Shared coach" -- --integration
run_suite wagon Wagon -- --integration
run_suite ranch Ranch -- --integration
run_suite survey Survey -- --integration
run_suite mail_crane "Mail crane" -- --integration
run_suite return_call "Return call" -- --integration
run_suite neighbors Neighbors -- --integration
run_suite shades Shades -- --integration
run_suite rain Rain -- --integration
run_suite peaches Peaches -- --integration
run_suite bird_case "Bird case" -- --integration
run_suite pia "Pia" -- --integration
run_suite fountain_trip "Fountain trip" -- --integration
run_suite trestle Trestle -- --integration
run_suite creek_wire "Creek wire" -- --integration
run_suite paper_round "Paper round" -- --integration
run_suite flags "Flag stop" -- --integration
run_suite cream Cream -- --integration
run_suite fair_drive "Fair driving" -- --integration
run_suite meadow Meadow -- --integration
run_suite lamplight Lamplight -- --integration
run_suite lamps "Lamp score" -- --integration
run_suite night_visits "Night visits" -- --integration
run_suite valley_fork "Valley fork" -- --integration
run_suite look_ahead "Look ahead" -- --integration
run_suite wooden_people "Wooden people" -- --integration
run_suite night_preview "Night preview" -- --integration
run_suite potter Potter -- --integration
run_suite ready_track "Ready track" -- --integration
run_suite store_orders "Store orders" -- --integration
run_suite booking Booking -- --integration
run_suite ferry Ferry -- --integration
run_suite desk Desk -- --integration
XDG_DATA_HOME="$(mktemp -d "$PWD/build/launch-XXXXXX")" run_suite launch Launch
linux_release
godot --headless --export-release Mac build/Station.zip
# A universal binary also matches a text search for arm64. Require a
# single little-endian Mach-O executable with CPU_TYPE_ARM64.
python3 - <<'CHECK'
from struct import unpack
from zipfile import ZipFile

with ZipFile("build/Station.zip") as archive:
    binaries = [name for name in archive.namelist() if "/Contents/MacOS/" in name and not name.endswith("/")]
    assert len(binaries) == 1, binaries
    with archive.open(binaries[0]) as app:
        magic, cpu, _, kind = unpack("<4I", app.read(16))
    assert (magic, cpu, kind) == (0xFEEDFACF, 0x0100000C, 2), (hex(magic), hex(cpu), kind)
    print(f"{binaries[0]} is an arm64-only Mach-O executable")
CHECK
