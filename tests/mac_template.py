"""Prepare an Apple Silicon release template before Godot signs the Mac app."""
import os
from pathlib import Path
from struct import unpack_from
from zipfile import ZipFile

data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
template = data / "godot/export_templates/4.7.2.stable/macos.zip"
ARM64 = 0x0100000C


def arm_slice(binary):
    magic, count = unpack_from(">II", binary)
    if magic != 0xCAFEBABE:
        raise ValueError("Expected a Mach-O universal template")
    for index in range(count):
        cpu, _, offset, size, _ = unpack_from(">5I", binary, 8 + index * 20)
        if cpu == ARM64 and offset + size <= len(binary):
            return binary[offset:offset + size]
    raise ValueError("Missing or truncated arm64 release template")


with ZipFile(template) as source, ZipFile("build/macos-arm64.zip", "w") as target:
    for entry in source.infolist():
        if entry.filename.endswith("/godot_macos_debug.universal"):
            continue
        content = source.read(entry)
        if entry.filename.endswith("/godot_macos_release.universal"):
            content = arm_slice(content)
            entry.filename = entry.filename.removesuffix(".universal") + ".arm64"
        target.writestr(entry, content)
