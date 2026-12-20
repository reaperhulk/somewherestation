"""Report work regressions independently of VM speed. Run after render.sh."""
import re
from pathlib import Path

# Godot 4.7.2, Mesa software Vulkan, 960 x 540, with the animated engine crew.
BASELINES = {"eco": (61, 81962), "balanced": (61, 85830), "ultra": (75, 115164)}

def inspect(log, baseline):
    matches = re.findall(r"peak_calls=(\d+) peak_primitives=(\d+)", log)
    if len(matches) != 1:
        raise ValueError("Expected exactly one rendering sample")
    warnings = []
    for metric, measured, reference in zip(("calls", "primitives"), map(int, matches[0]), baseline):
        if measured <= 0:
            raise ValueError(f"Missing renderer counter for {metric}")
        if measured > reference * 1.1:
            warnings.append(f"{metric} increased from {reference} to {measured} (+{measured/reference-1:.0%})")
    return warnings


if __name__ == "__main__":
    for tier, reference in BASELINES.items():
        for warning in inspect(Path(f"build/{tier}.log").read_text(), reference):
            print(f"::warning title=Review {tier} graphics cost::{warning}")

    # The route pass excludes the platform crowd and later construction.
    # Check stationary views separately at the campaign capture resolution.
    town = Path("build/town.log").read_text()
    views = {
        "station": (67, 91308),
        "pilot": (51, 87792),
        "driving-wheels": (49, 90076),
        "engineer": (46, 77024),
        "cab-roof": (58, 91796),
        "rods-moving": (37, 80680),
        "crew-wave": (37, 70648),
        "fireman": (33, 73156),
        "trackside": (38, 97530),
        "rail-joint": (18, 67720),
        "signal-creek": (37, 145122),
        "signal-north": (32, 138854),
        "signal-east": (31, 140882),
        "signal-clear": (44, 150378),
        "ticket-office": (59, 109058),
        "goods-door": (50, 93274),
        "goods-door-dusk": (57, 100048),
        "goods-door-town": (82, 101600),
        "pinned-first": (76, 89387),
        "pinned-full": (76, 89421),
        "pinned-guided": (77, 89455),
        "pinned-all": (50, 87814),
        "oil-lamp": (36, 92586),
        "water-crane": (48, 100910),
        "water-tower": (44, 95408),
        "wind-pump": (29, 90902),
        "wind-wheel": (19, 88820),
        "ticket-window": (33, 83948),
        "clock-parked": (27, 85164),
        "clock-day": (30, 83884),
        "clock-dusk": (41, 91648),
        "keeper-waiting": (28, 88308),
        "keeper-waving": (29, 87920),
        "keeper-dusk": (43, 96772),
        "night": (73, 110928),
        "main-street": (22, 67958),
        "freight-brands": (21, 67608),
        "porch-freight": (22, 65406),
        "glass-door-day-0": (24, 94880),
        "glass-door-dusk-0": (24, 94880),
        "glass-door-day-1": (22, 94638),
        "glass-door-dusk-1": (22, 94638),
        "glass-door-day-2": (26, 104886),
        "glass-door-dusk-2": (26, 104886),
        "porch-store": (23, 68872),
        "makers-pottery": (20, 79018),
        "makers-pottery-dusk": (20, 79018),
        "cloth-day-0": (36, 129048),
        "cloth-dusk-0": (37, 129048),
        "cloth-day-1": (27, 108344),
        "cloth-dusk-1": (28, 108344),
        "cloth-day-2": (33, 128480),
        "cloth-dusk-2": (34, 128480),
        "porch-hotel": (25, 72554),
        "porch-day": (23, 68872),
        "porch-telegraph": (24, 92468),
        "fair": (24, 77296),
        "concert": (29, 112620),
        "cider": (28, 117528),
        "blend-pair": (53, 97217),
        "blend-tiles": (53, 97217),
        "stakes": (48, 71290),
        "hand-press": (52, 71328),
        "supply-car-closed": (40, 48362),
        "supply-car-open": (40, 48434),
        "supply-car-far": (67, 85388),
        "supply-car-roof": (50, 84624),
        "supply-printshop": (55, 83624),
        "supply-type": (54, 81982),
        "supply-mill": (55, 81950),
        "supply-barrel": (53, 80944),
        "supply-timber": (55, 87174),
        "supply-band": (55, 88366),
        "supply-slates": (58, 80042),
        "supply-lenses": (56, 76996),
        "supply-knives": (56, 78540),
        "supply-hives": (56, 77200),
        "supply-chiles": (54, 64428),
        "supply-cider-0": (51, 52188),
        "supply-cider-1": (51, 51980),
        "supply-cider-2": (51, 52738),
        "supply-pears": (54, 64050),
        "supply-peaches": (54, 64498),
        "supply-lantern": (56, 78308),
        "supply-spring": (56, 77292),
        "pipes": (71, 89868),
        # Balcony portraits and a single surface for the three flower boxes.
        "hotel": (28, 102788),
        "balcony-art-0": (23, 82094),
        "balcony-art-1": (22, 82002),
        "balcony-art-2": (23, 82572),
        "gallery": (26, 125326),
        "wire-office": (22, 123776),
        "lending-desk": (22, 126320),
        "bound-copies": (22, 123176),
        "postcard": (54, 148148),
        "coach-paint-roof": (48, 54734),
        "coach-paint-lamps": (71, 84714),
        "night-coach": (63, 170200),
        "windows-dedication": (59, 99898),
        "boarding": (70, 74114),
        "rosa-boarding": (41, 104524),
        "lanterns": (41, 112390),
        "band-boarding": (57, 82264),
        # Lower camera with wheeled carts in the three freight close-ups.
        "insulators": (60, 108064),
        "copper-wire": (60, 107678),
        "book-cart": (64, 107192),
        "garden": (32, 151914),
        "east-tunnel": (39, 100358),
        "cottonwood-0-1": (63, 90792),
        # The second stamp now adds the east line, platform and trestles.
        "cottonwood-3-0": (75, 111078),
        "flats-view": (90, 86396),
        "flats-water": (101, 93440),
        "packing-3": (83, 83192),
        "cottonwood-dusk": (75, 111078),
        "trestle": (37, 97500),
        "creek": (32, 90672),
        "newsstand": (23, 101934),
        "north-row": (54, 138106),
    }
    for scene, baseline in views.items():
        match = re.search(rf"TOWN {scene} calls=(\d+) primitives=(\d+)", town)
        if not match:
            raise ValueError(f"No {scene} costs in the campaign run")
        counters = f"peak_calls={match[1]} peak_primitives={match[2]}"
        for warning in inspect(counters, baseline):
            print(f"::warning title=Review {scene} graphics cost::{warning}")
