#!/usr/bin/env bash
# Run under Xvfb. Keep the first failure visible if the Linux software
# renderer traps while loading or compiling native code.
set -euo pipefail
if bash tests/render.sh --presets-only --release; then
  exit 0
else
  status=$?
fi
if [[ $status != 132 ]]; then exit "$status"; fi
echo "::warning::Preset renderer received SIGILL. Retrying once with empty Mesa and Godot caches."
cold=$(mktemp -d "${RUNNER_TEMP:-/tmp}/railway-cold-XXXXXX")
export MESA_SHADER_CACHE_DIR="$cold/mesa" XDG_DATA_HOME="$cold/data" XDG_CACHE_HOME="$cold/cache"
mkdir -p "$MESA_SHADER_CACHE_DIR" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
if [[ -n ${GITHUB_ENV:-} ]]; then
  printf 'MESA_SHADER_CACHE_DIR=%s\nXDG_DATA_HOME=%s\nXDG_CACHE_HOME=%s\n' \
    "$MESA_SHADER_CACHE_DIR" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" >> "$GITHUB_ENV"
fi
bash tests/render.sh --presets-only --release
