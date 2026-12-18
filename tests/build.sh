#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
touch build/.gdignore
godot --headless --import
# Godot can log a failed assertion in a nested function and still return 0.
run_suite() {
  local suite="$1" result="$2"
  shift 2
  local log="build/$suite-test.log"
  timeout 90 godot --headless -s "tests/$suite.gd" "$@" 2>&1 | tee "$log"
  grep -q "$result tests passed" "$log"
  if grep -q 'ERROR:' "$log"; then exit 1; fi
}
run_suite service Service
run_suite campaign Campaign
run_suite valley Valley
run_suite railway Railway -- --integration
run_suite desk Desk -- --integration
XDG_DATA_HOME="$(mktemp -d "$PWD/build/launch-XXXXXX")" run_suite launch Launch
godot --headless --export-release Linux build/Station.x86_64
chmod +x build/Station.x86_64
timeout 90 build/Station.x86_64 --headless -- --smoke | grep 'Station ready'
godot --headless --export-release Mac build/Station.zip
unzip -p build/Station.zip '*/MacOS/*' > build/mac-bin
file build/mac-bin | grep arm64
