"""Report work regressions independently of VM speed. Run after render.sh."""
import re
from pathlib import Path

# Godot 4.7.2, Mesa software Vulkan, 960 x 540, after removing collapsed triangles.
BASELINES = {"eco": (59, 90042), "balanced": (59, 93700), "ultra": (73, 124706)}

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
        "station": (65, 98896),
        "pilot": (45, 94170),
        "ticket-window": (32, 93598),
        "night": (73, 110640),
        "fair": (27, 96032),
        "concert": (29, 112620),
        "cider": (28, 117528),
        "pipes": (71, 89868),
        "hotel": (25, 123882),
        "gallery": (26, 125326),
        "wire-office": (22, 123776),
        "lending-desk": (22, 126320),
        "postcard": (54, 147956),
        "night-coach": (63, 170008),
        "boarding": (65, 84844),
        "band-boarding": (57, 82264),
        "insulators": (56, 105216),
        "copper-wire": (54, 104574),
        "book-cart": (58, 103228),
        "east-tunnel": (39, 100094),
        "trestle": (37, 98902),
        "newsstand": (23, 101934),
        "north-row": (54, 137914),
    }
    for scene, baseline in views.items():
        match = re.search(rf"TOWN {scene} calls=(\d+) primitives=(\d+)", town)
        if not match:
            raise ValueError(f"No {scene} costs in the campaign run")
        counters = f"peak_calls={match[1]} peak_primitives={match[2]}"
        for warning in inspect(counters, baseline):
            print(f"::warning title=Review {scene} graphics cost::{warning}")
