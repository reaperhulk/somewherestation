"""Verify the music survived the engine mix and final AAC encode."""
from array import array
from math import sqrt
from subprocess import check_output
import json
import sys


def mono(path):
    return array("h", check_output([
        "ffmpeg", "-v", "error", "-i", path, "-vn",
        "-ar", "8000", "-ac", "1", "-f", "s16le", "-"
    ]))


def similarity(mix, music, starts):
    # Sample a second from each shot. The dedication waltz stops before
    # the last shot ends. Allow one shared mixer delay of up to 75 ms.
    windows = []
    for start in starts:
        k = round(start * 8000)
        reference = music[k:k+8000:19]
        windows.append((k, reference, sum(x*x for x in reference)))

    def score(offset):
        values = []
        for k, reference, power in windows:
            sample = mix[k+offset:k+offset+8000:19]
            dot = sum(x*y for x, y in zip(sample, reference))
            values.append(dot / sqrt(max(1, power * sum(x*x for x in sample))))
        return sum(values)/len(values)

    return max(score(offset) for offset in range(-80, 601))


def check(clip):
    score = {"special": "audio/fair.wav", "homeward": "audio/round.ogg",
             "day-off": "audio/day_off.ogg", "mirror": "docs/mirror.mp3",
             "windows": "docs/windows.mp3"}[clip]
    path = f"build/{clip}.mp4"
    info = json.loads(check_output([
        "ffprobe", "-v", "error", "-show_streams", "-show_chapters", "-of", "json", path
    ]))
    chapters = info["chapters"]
    count, length = (10, 2) if clip == "windows" else (4, 4)
    duration = count * length
    assert len(chapters) == count
    for i, chapter in enumerate(chapters):
        assert float(chapter["start_time"]) == length*i
        assert float(chapter["end_time"]) == length*(i+1)
        assert chapter["tags"]["title"].strip()
    streams = info["streams"]
    video, = [s for s in streams if s["codec_type"] == "video"]
    audio, = [s for s in streams if s["codec_type"] == "audio"]
    assert (video["codec_name"], video["avg_frame_rate"], video["nb_frames"]) == ("h264", "24/1", str(24*duration))
    assert audio["codec_name"] == "aac" and audio["channels"] == 2
    assert abs(float(audio["duration"])-duration) < 0.05
    starts = [2*i+.25 for i in range(10)] if clip == "windows" else (1.5, 4.5, 8.5, 12.1)
    match = similarity(mono(path), mono(score), starts)
    print(f"{clip} · {24*duration} frames · stereo · {score} correlation {match:.3f}")
    assert match > 0.40, f"Missing or mistimed {score} in {path}"


if __name__ == "__main__":
    check(sys.argv[1])
