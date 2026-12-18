#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
touch build/.gdignore
godot --headless --import
timeout 90 godot --headless -s tests/service.gd | grep 'Service tests passed'
timeout 90 godot --headless -s tests/campaign.gd | grep "Campaign tests passed"
timeout 90 godot --headless -s tests/valley.gd | grep "Valley tests passed"
timeout 90 godot --headless -s tests/railway.gd -- --integration | grep "Railway tests passed"
timeout 90 godot --headless -s tests/desk.gd -- --integration | grep "Desk tests passed"
godot --headless --export-release Linux build/Station.x86_64
chmod +x build/Station.x86_64
timeout 90 build/Station.x86_64 --headless -- --smoke | grep 'Station ready'
godot --headless --export-release Mac build/Station.zip
unzip -p build/Station.zip '*/MacOS/*' > build/mac-bin
file build/mac-bin | grep arm64
