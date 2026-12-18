# Somewhere Station

An 1887 Southwestern model railway in Godot 4.7.2. Early playable prototype with procedural placeholder models.

## Play

Open project.godot in the standard editor and press F5. Alternatively download Somewhere-Station from a successful Railway Actions run. Extract Station.zip on macOS for the universal app (native arm64 and x86_64, ad hoc signed, not notarized). If Gatekeeper prevents launching it, use the editor. On Linux run `chmod +x Station.x86_64 && ./Station.x86_64`.

Drag to orbit, right-drag to pan, scroll to zoom, Home to reset, F to follow the locomotive, M to mute or unmute, L to switch between daylight and dusk. The platform lamps also come on during a trip. Prepare all three services and depart. A lap takes 14 seconds. Invest earnings in the next town project to raise revenue. Progress and graphics settings autosave after each action. Reloading resumes at the platform after any dispatched trip.

## Iterate on Linux

Install matching release templates via Godot. Run these from the checkout with godot on PATH.

- `bash tests/build.sh` checks service rules, terrain clearance, the follow camera and wheel travel, exports and smoke tests Linux, exports Mac and verifies arm64 in the Mach-O binary.
- `bash tests/render.sh` renders nine benchmark PNGs plus a locomotive close-up and logs three reproducible camera passes in build/. Use xvfb-run -a with Mesa Vulkan on a displayless Linux host.
- `godot -- --portrait` writes a locomotive close-up to build/engine.png after the build.
- `bash tests/film.sh` records the Balanced pass and uses FFmpeg to encode an MP4. Ignore timing output while recording.
- `godot --disable-vsync --resolution 960x540 -- --bench --eco` runs without capture. Substitute --balanced or --ultra.

## Performance practice

Railway runs on Ubuntu on every main push. Compare the same view, resolution, driver and tier. Inspect screenshots alongside peak draw calls and primitives. CI warns on increases over 10% against tests/budget.py. Review the images and update that baseline only after profiling intentional changes. Investigate increases over 10% at each scenery or rendering milestone and repeat timings without capture before drawing conclusions. Software Vulkan measures work, not Mac frame rates. Eco uses 67% internal resolution, reduced clutter, a single shadow projection and no depth blur or SSAO. Balanced uses 85%, two shadow splits, SSAO and selective focus. Ultra uses native resolution, four splits, full clutter and 4x MSAA.

Use Run workflow with the Metal option only for occasional relative checks on a GPU-capable Apple Silicon runner. Compare repeated passes on the same VM. Physical M1 and M5 Max measurements remain separate.

The wheels and sound share one distance counter. Four exhaust pulses per drive wheel revolution follow the speed of the train. Run `python3 tests/sound.py` at the repository root to regenerate the four original synthesized sounds. No sample packs are needed.

### Measured scene cost

Peak counts on the same 960 × 540 Mesa software Vulkan camera path. Each cell gives draw calls / primitives. The capture includes the train and empty town site. It does not yet measure a fully built town. Compare matching presets and camera paths.

| Scene | Eco | Balanced | Ultra |
| --- | ---: | ---: | ---: |
| Initial station, b3d9a8e | 35 / 108,574 | 35 / 124,584 | 45 / 194,538 |
| Valley and lamps, d2b21f6 | 41 / 111,282 | 41 / 125,632 | 51 / 170,232 |
| Working locomotive, e44addb | 46 / 117,430 | 46 / 131,780 | 58 / 179,320 |

Separate passes for land, water, lamps, the rotor, rolling stock and particles increased draw calls. The rail bed, ground cover and water receive light without drawing into every shadow cascade. Repeated wheel parts share a single batch. Treat these figures as a regression reference only. The runs shared CPU resources with other jobs and do not establish player frame rates.
