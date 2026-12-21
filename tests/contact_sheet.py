"""Compare Linux railway renders already captured by tests/render.sh.

Run with Python 3 and Pillow. Inputs can be a build directory or one
Linux-views, Linux-reading-rooms or Linux-preview artifact ZIP from the Railway job.
"""
import argparse
import base64
import io
import re
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageChops, ImageStat

GROUPS = {
    "porches": [f"reading-{site}-{light}" for site in range(3) for light in range(2)],
    "edition": ["porch-edition"],
    "pepper": ["pepper"],
    "resume": ["resume-shelf"],
    "shelf": ["traveling-shelf", "shelf-excerpt"],
    "bindings": ["bindings"],
    "trio": ["ribbon-coda"],
    "studies": [f"study-{floor}-{town}" for town in range(3) for floor in ("raised", "ground")],
    "homework": ["homework-0", "homework-1", "homework-2", "school-lessons"],
    "survey": ["survey-plan", "survey-open"],
    "growth": ["growth-store", "growth-west"],
    "prints": ["class-print-1", "class-print-2"],
    "album": ["card-signed", "card-pupil"],
    "mailcards": ["picture-clue", "picture-daily"],
    "lessons": ["school-routes", "school-lessons"],
    "keeps": ["keepers", "inscription"],
    "tickets": ["copy-letters", "room-invite", "room-train", "room-open"],
    "office": ["office-day", "office-dusk"],
    "bunker": ["bunker-top", "bunker-trucks"],
    "crew": ["window-engineer", "window-fireman"],
    "engine": ["engine", "cab", "office-day", "office-dusk"],
    "presets": [f"view-{tier}-{frame}" for tier in range(3) for frame in (12, 102)],
}


def load_frame(source, name):
    filename = name + ".png"
    if source.is_dir():
        data = (source / filename).read_bytes()
    else:
        # Only read the named renders, never extract the archive.
        with ZipFile(source) as archive:
            if archive.getinfo(filename).file_size > 16 * 1024 * 1024:
                raise ValueError(f"Oversize render {name}")
            data = archive.read(filename)
    with Image.open(io.BytesIO(data), formats=["PNG"]) as raw:
        if raw.width > 3840 or raw.height > 2160 or raw.width < 320 or raw.height < 180:
            raise ValueError(f"Unexpected size {name} {raw.size}")
        image = raw.convert("RGB")
    stats = ImageStat.Stat(image.convert("L"))
    print(f"{name:16} {image.size}  mean {stats.mean[0]:.1f}  contrast {stats.stddev[0]:.1f}")
    if stats.stddev[0] < 3:
        raise ValueError(f"Blank capture {name}")
    return image


def compare(source, group, width):
    names = GROUPS[group]
    if len(names) == 1:
        # Keep fine lettering at native resolution in the single-frame review.
        return load_frame(source, names[0])
    # Preserve small type and the brass detailing on each cab window.
    columns = 1 if group in ("shelf", "survey", "growth", "office", "bunker", "crew", "keeps", "lessons", "mailcards", "album", "prints") else 2
    if columns == 1:
        width = 1280
    height = width * 9 // 16
    sheet = Image.new("RGB", (columns * width, height * (len(names) // columns)), "#221c19")
    for index, name in enumerate(names):
        image = load_frame(source, name)
        if group == "porches":
            if index % 2 == 0:
                # thumbnail() resizes its receiver in place below.
                day = image.copy()
            else:
                if image.size != day.size:
                    raise ValueError(f"Day and dusk dimensions differ for {name}")
                delta = ImageChops.difference(day, image)
                mean_change = sum(ImageStat.Stat(delta).mean) / 3
                print(f"Day to dusk mean absolute change {mean_change:.1f}")
                if mean_change < 1:
                    raise ValueError(f"Lighting appears unchanged for {name}")
        image.thumbnail((width, height), Image.Resampling.LANCZOS)
        x = (index % columns) * width + (width - image.width) // 2
        y = (index // columns) * height + (height - image.height) // 2
        sheet.paste(image, (x, y))
    return sheet


def compare_baseline(source, previous, group, output_dir, preview=False):
    """Compare decoded pixels, independent of PNG encoders or metadata."""
    for name in GROUPS[group]:
        current = load_frame(source, name)
        last = load_frame(previous, name)
        if current.size != last.size:
            print(f"{name} dimensions changed from {last.size} to {current.size}")
            continue
        difference = ImageChops.difference(current, last)
        stats = ImageStat.Stat(difference)
        peak = max(high for low, high in difference.getextrema())
        print(f"{name:18} change vs previous capture  mean {sum(stats.mean)/3:.6f}  peak {peak}")
        if group == "crew":
            # Compare native pixels before JPEG encoding. Ignore tiny rounding changes.
            region = difference.point(lambda value: 255 if value > 8 else 0).getbbox()
            print(f"{name} RGB change above 8 bounds {region}")
            if region:
                left, top, right, bottom = region
                box = (max(0, left-16), max(0, top-16),
                       min(current.width, right+16), min(current.height, bottom+16))
                w, h = box[2]-box[0], box[3]-box[1]
                pair = Image.new("RGB", (2*w+2, h), "#221c19")
                pair.paste(last.crop(box), (0, 0))
                pair.paste(current.crop(box), (w+2, 0))
                scale = min(6, 1280 // pair.width, 720 // h)
                if scale > 1:
                    pair = pair.resize((pair.width*scale, h*scale), Image.Resampling.NEAREST)
                pair.save(output_dir / f"{name}-changes.png")
                if preview and pair.width <= 1280 and pair.height <= 720:
                    log_preview(pair)


def inspect_walls(source):
    if source.is_dir():
        metrics = source / "wall.txt"
        if not metrics.exists():
            return
        report = metrics.read_text()
    else:
        with ZipFile(source) as archive:
            if "wall.txt" not in archive.namelist():
                return
            if archive.getinfo("wall.txt").file_size > 8192:
                raise ValueError("Unexpected wall report size")
            report = archive.read("wall.txt").decode()
    for line in report.splitlines():
        if line.startswith(("WALL ", "STUDY ")):
            print(line[:240])
    for site in range(3):
        original = load_frame(source, f"complete-{site}")
        isolated = load_frame(source, f"isolated-{site}")
        if original.size != isolated.size:
            raise ValueError("Comparison dimensions differ")
        delta = ImageChops.difference(original, isolated)
        peak = max(high for low, high in delta.getextrema())
        error = sum(ImageStat.Stat(delta).mean) / 3
        print(f"Room {site} mean RGB error {error:.6f}  peak {peak}  bounds {delta.getbbox()}")


def report_costs(source, label):
    """Read only the counters from the offline Linux preview, including older builds."""
    limit = 2 * 1024 * 1024
    if source.is_dir():
        path = source / "preview.html"
        if not path.is_file() or path.stat().st_size > limit:
            return
        page = path.read_bytes()
    else:
        with ZipFile(source) as archive:
            try:
                info = archive.getinfo("preview.html")
            except KeyError:
                return
            if info.file_size > limit:
                return
            page = archive.read(info)
    pattern = r"(Eco|Balanced|Ultra)<span>([0-9]{1,10}) calls · ([0-9,]{1,15}) primitives</span>"
    for preset, calls, primitives in re.findall(pattern, page.decode("utf-8", errors="replace")):
        print(f"COST {label} {preset} peak calls {calls}  peak primitives {primitives}")


def log_preview(sheet):
    preview = io.BytesIO()
    sheet.save(preview, format="JPEG", quality=85, optimize=True)
    encoded = base64.b64encode(preview.getvalue()).decode("ascii")
    print("::group::JPEG preview (base64)")
    for i in range(0, len(encoded), 3072):
        print("JPEG " + encoded[i:i + 3072])
    print("::endgroup::")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("group", choices=GROUPS)
    parser.add_argument("source", nargs="?", type=Path, default=Path("build"))
    parser.add_argument("--output", type=Path, default=Path("comparison.jpg"))
    parser.add_argument("--log-preview", action="store_true",
                        help="Include a compact JPEG for text-only job log readers")
    parser.add_argument("--baseline", type=Path, help="Compare RGB pixels to a second ZIP or build directory")
    args = parser.parse_args()
    if args.group == "presets":
        report_costs(args.source, "current")
        if args.baseline:
            report_costs(args.baseline, "baseline")
    if args.group == "porches":
        inspect_walls(args.source)
    if args.baseline:
        compare_baseline(args.source, args.baseline, args.group, args.output.parent, args.log_preview)
    sheet = compare(args.source, args.group, 960)
    sheet.save(args.output, quality=92, optimize=True)
    if args.log_preview:
        sheet.thumbnail((1280, 1440 if args.group in ("shelf", "survey", "growth", "office", "bunker", "crew", "keeps", "lessons", "mailcards", "album", "prints") else 1080), Image.Resampling.LANCZOS)
        log_preview(sheet)


if __name__ == "__main__":
    main()
