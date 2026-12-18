"""Report work regressions independently of VM speed. Run after render.sh."""
import re
from pathlib import Path

# Godot 4.7.2, Mesa software Vulkan, 960 x 540, 1227b7f.
BASELINES = {"eco": (58, 92740), "balanced": (58, 98108), "ultra": (72, 130986)}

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
        "station": (61, 114788),
        "pilot": (45, 99994),
        "ticket-window": (32, 99366),
        "night": (71, 126964),
        "fair": (28, 116390),
        "concert": (28, 134648),
        "cider": (31, 148094),
        "pipes": (69, 96554),
        "hotel": (25, 130630),
        "gallery": (26, 131990),
        "wire-office": (22, 128532),
        "postcard": (54, 155274),
        "night-coach": (63, 177648),
        "boarding": (63, 115492),
        "east-tunnel": (38, 104738),
        "trestle": (34, 122502),
        "newsstand": (25, 128626),
        "north-row": (54, 154940),
    }
    for scene, baseline in views.items():
        match = re.search(rf"TOWN {scene} calls=(\d+) primitives=(\d+)", town)
        if not match:
            raise ValueError(f"No {scene} costs in the campaign run")
        counters = f"peak_calls={match[1]} peak_primitives={match[2]}"
        for warning in inspect(counters, baseline):
            print(f"::warning title=Review {scene} graphics cost::{warning}")
