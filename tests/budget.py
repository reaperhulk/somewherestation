"""Report work regressions independently of VM speed. Run after render.sh."""
import re
from pathlib import Path

# Godot 4.7.2, Mesa software Vulkan, 960 x 540, e44addb.
BASELINES = {"eco": (46, 117430), "balanced": (46, 131780), "ultra": (58, 179320)}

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
