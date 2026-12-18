"""Assemble a portable, offline index beside the Linux captures."""
import re
from pathlib import Path

build = Path("build")
template = Path(__file__).with_suffix(".html").read_text()
stats = []
for i, name in enumerate(("Eco", "Balanced", "Ultra")):
    log = (build / (name.lower()+".log")).read_text()
    sample = re.findall(rf"BENCH preset={i} .*peak_calls=(\d+) peak_primitives=(\d+)", log)
    (calls, primitives), = sample
    stats.append(f"<div>{name}<span>{calls} calls · {int(primitives):,} primitives</span></div>")

sections = {
    "Around the railway": "diorama sandstone sandstone-arch east-tunnel trestle engine express ticket-window lamplight",
    "The stationmaster’s charter": "cover guide station freight boarding town letters dedication night main-street",
    "On the platform": "band-boarding pipes saplings medical-supplies",
    "The valley fair": "guests fair-board festival fair concert fair-visits recipes cider",
    "North Row and the Gazette": "commission north-row outings gazette shipment edition first-issue newsstand",
    "Railway mail": "mail-town postage mail mail-desk",
    "The Copper Hotel": "hotel-town rooms glass-plates stays guests-balcony guestbook photograph hotel",
    "Controls and settings": "views menu resume",
}
gallery = []
for heading, names in sections.items():
    gallery.append(f'<h2>{heading}</h2><div class="gallery">')
    for name in names.split():
        path = build / (name+".png")
        if not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Missing capture {path}")
        title = name.replace("-", " ").capitalize()
        gallery.append(f'<a href="{path.name}"><img loading="lazy" src="{path.name}" alt="">{title}</a>')
    gallery.append("</div>")
page = template.replace("<!-- counters -->", "".join(stats)).replace("<!-- captures -->", "\n".join(gallery))
(build / "index.html").write_text(page)
