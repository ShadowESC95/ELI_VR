# Commands

From the ELI VR folder. Release folders have the launchers and `tools/register_eli_bundle.py`; everything else here is for a checkout.

## Start

Linux, the whole session (desktop helper, app, clean stop of the VR runtime on exit):

```bash
./launch/eli-vr.sh                 # system OpenXR runtime, flat if there is none
./launch/eli-vr.sh --monado        # start native Monado first
./launch/eli-vr.sh --eli           # with the link to ELI v3
./launch/eli-vr.sh --flat          # no headset   (--xr forces one, --compat is OpenGL)
./launch/eli-vr.sh --no-desktop    # no desktop helper
```

The AppImage takes the same options. Ones you always want go on one line in `~/.config/eli-vr/launch.conf`.

Through Godot, any OS:

```bash
./launch/run-linux.sh              # auto | xr | flat | compat
./launch/run-macos.command
```

```powershell
.\launch\run-windows.ps1 -Mode flat
.\launch\run-windows.ps1 -Eli
```

Anything after `--` goes to the app and applies to that run only:

| Option | Meaning |
|---|---|
| `--eli-room=<id>` | Start in this room |
| `--eli-environment=<id>` | Use this place for it |
| `--eli-theme=<id>` | Theme |
| `--eli-quality=low\|medium\|high\|ultra` | Quality profile |
| `--eli-xr=auto\|on\|off` | Headset or not |
| `--eli-desktop=on\|off` | The desktop screen |
| `--eli-link=on\|off` | The link to ELI v3 |
| `--eli-endpoint=<url>` | ELI v3's local server, if not the default. Loopback only |
| `--eli-model=<name>` | Ask ELI to load one of its models, for this run. Names are the ones on the ELI'S MIND panel |
| `--eli-say="..."` | Send a sentence to ELI as if spoken, once the link is up. Several separated by `\|`; `@build`, `@play` and `@undo` do what those buttons do, `@wait` waits. For trying the link without a microphone |

## Settings

```bash
python3 tools/eli_vr.py show
python3 tools/eli_vr.py reset
python3 tools/eli_vr.py rooms
python3 tools/eli_vr.py environments
python3 tools/eli_vr.py themes

python3 tools/eli_vr.py room workshop
python3 tools/eli_vr.py environment mountain_observatory
python3 tools/eli_vr.py environment default
python3 tools/eli_vr.py theme solar
python3 tools/eli_vr.py quality high
python3 tools/eli_vr.py xr auto
python3 tools/eli_vr.py desktop on
python3 tools/eli_vr.py eli on
python3 tools/eli_vr.py model Some-Model-Q4.gguf   # asked for when ELI has nothing loaded; "any" clears it

python3 tools/eli_vr.py set desktop.distance_m 4.5
python3 tools/eli_vr.py set xr.move_speed 2.5

python3 tools/eli_vr.py launch                     # start it through Godot; --xr, --flat or --compat
```

Every key is in [SETTINGS.md](SETTINGS.md).

## ELI v3

```bash
./launch/eli-vr.sh --register-eli               # put this copy on ELI v3's list of bundles
./launch/eli-vr.sh --unregister-eli
python3 tools/register_eli_bundle.py            # the same, any OS
python3 tools/register_eli_bundle.py --show     # print it, write nothing
python3 tools/register_eli_bundle.py --remove
python3 tools/register_eli_bundle.py --into DIR # ELI v3's bundles folder, if not the usual one
```

With the Python package installed (`pip install -e .`):

```bash
eli-vr bundle show | register | unregister
eli-vr where                                    # which copy would be started, and how
```

In ELI v3: `eli --bundles` lists what it found, `eli --bundle vr` opens ELI VR. See [ELI_INTEGRATION.md](ELI_INTEGRATION.md).

## Desktop helper

```bash
./launch/start-desktop-bridge-linux.sh
./launch/start-desktop-bridge-macos.command
```

```powershell
.\launch\start-desktop-bridge-windows.ps1
```

Building the native one:

```bash
./native/desktop_bridge/build-linux.sh          # or build-macos.sh, build-windows.ps1
./native/desktop_bridge/target/release/eli-vr-desktop-bridge --fps 20 --width 1920 --monitor 1      # --no-input: show it, never click
```

It also checks the licence, for the app and for you. Each prints JSON:

```bash
eli-vr-desktop-bridge licence                       # exits 0 if licensed, 3 if not
eli-vr-desktop-bridge licence activate YOUR-KEY     # 2 if it isn't a key, 3 if it doesn't cover ELI VR
eli-vr-desktop-bridge licence remove
```

No copy opens a room without one: a release build, and the source run in Godot alike (that needs the desktop helper built: `cargo build --release` in `native/desktop_bridge`).

## A picture of a room without a headset

```bash
godot --path . --xr-mode off -- --eli-xr=off --eli-environment=forest_sanctuary \
  --eli-shot=/tmp/forest.png --eli-shot-view="0,1.7,2.8,20,8" --eli-shot-clean
```

`--eli-shot-view` is `x,y,z,yaw,pitch`, several separated by `;`. `--eli-shot-clean` leaves out the panels, portals and desktop screen. It saves the pictures and quits.

## Checks

```bash
python3 tools/source_sanity.py
python3 tools/validate_project.py
python3 tools/network_audit.py
python3 -m unittest discover -s tests           # runs the Godot checks in tests/gd/ too, where Godot is installed
./tools/godot_parse_check.sh
python3 tools/make_release.py --check
python3 tools/doctor.py                         # what this machine has: GPU, OpenXR runtime, capture
```

## Export

With Godot's export templates installed:

```bash
godot --headless --path . --xr-mode off --export-release "Linux" build/linux/ELI-VR.x86_64
godot --headless --path . --xr-mode off --export-release "Windows Desktop" build/windows/ELI-VR.exe
godot --headless --path . --xr-mode off --export-release "macOS" build/macos/ELI-VR.zip
```

The release workflow does this, builds the helper on each OS and packages the lot. See [RELEASE.md](../RELEASE.md).

## Room packs

```bash
python3 tools/install_room_pack.py /path/to/room-pack.zip
```

From a local file only, unpacked into `assets/user_packs/`. ELI VR does not fetch packs, and does not load them from there yet.

## In the headset

```text
Left stick           move where you look      (click: boost)
Right stick X        snap turn
Right stick Y        up and down
Trigger              press buttons, enter portals
Grip                 grab a panel, the screen or an object
Grip + stick Y       push it away or pull it in (the desktop: larger or smaller)
Grip + stick X       turn it (the desktop: flatter or more curved)
Grip + hand in/out   the desktop: nearer or further
B / Y                show or hide the spatial console
B / Y on both, held  recalibrate the pointer
Menu (left)          wrist menu
Hold A / X           talk to ELI, with the link on
Grip on ELI's thing  move what ELI built; ELI is told where you put it
```

The hands stand where the runtime says the controllers are (the grip pose) and each pointer leaves along the controller's own ray (the aim pose), with nothing to calibrate first. Pointer not quite where you point: point the controllers at the ring on the panel, as you would point at anything, and hold B / Y on both for a second (a bar fills while you hold; a controller pulses when its pointer has been brought onto the ring). A controller that is not pointed at the panel is left as it was. On controllers without B / Y (Vive, Windows Mixed Reality, the simple profile), press RECALIBRATE POINTER on the wrist menu, then hold both triggers for a second the same way; pressing it again stops. What it finds is kept per controller in ELI VR's settings. CALIBRATE on the wrist menu opens the panel to move and turn both hands by hand with the sticks (for a runtime whose controller space is out against the headset's); both stick clicks put everything back to the runtime's poses. `F6` shows that panel, `F7` recalibrates at once. If the runtime stops tracking where a controller is (its place does not change while it turns), that hand is placed from your head and the controller's direction until its place moves again; the terminal says `position tracked by the runtime=false`.

The HUD's readouts are off for normal use: the frame rate (FPS), the controller coordinates (the calibration offsets x, y, z and yaw), the input diagnostics and the status lines. Switch each, or all at once, on the wrist menu, in the settings dock (`F1`), with `F3` or the console's HUD button; the choice is kept. What ELI just did and the second press that closes ELI VR show whatever is switched. `ELI_VR_XR_DIAGNOSTICS=1` starts ELI VR in its diagnostic mode: every readout shown, and what is switched in that run lasts that run only.
