# Sensr Air case

[![Lint](https://github.com/romkey/sensr-air-case/actions/workflows/lint.yml/badge.svg)](https://github.com/romkey/sensr-air-case/actions/workflows/lint.yml)
[![CI](https://github.com/romkey/sensr-air-case/actions/workflows/ci.yml/badge.svg)](https://github.com/romkey/sensr-air-case/actions/workflows/ci.yml)
[![Build](https://github.com/romkey/sensr-air-case/actions/workflows/build.yml/badge.svg)](https://github.com/romkey/sensr-air-case/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Made with OpenSCAD](https://img.shields.io/badge/made%20with-OpenSCAD-f9d72c.svg)](https://openscad.org/)

A retro, two-colour, 3D-printable case for the Sensr air quality sensor. It
looks a bit like a 1950s rocket: grilles on the front, a sensor "eye" for each
optical sensor, and two fins that double as legs. Two wall-mounted versions
have fins on top instead.

| CPU + air | CPU + air + light |
|-----------|-------------------|
| ![Base case, front](images/base-face.png) | ![Light case, front](images/light-face.png) |
| ![Base case](images/base-front.png) | ![Light case](images/light-front.png) |
| ![Base case, back](images/base-back.png) | ![Light case, back](images/light-back.png) |
| ![Base case, exploded](images/base-exploded.png) | ![Light case, exploded](images/light-exploded.png) |

### Wall-mounted

| | CPU + air | CPU + air + light |
|-|-----------|-------------------|
| Portrait | ![Base portrait wall case](images/base-wall-portrait-front.png) | ![Light portrait wall case](images/light-wall-portrait-front.png) |
| Landscape | ![Base landscape wall case](images/base-wall-landscape-front.png) | ![Light landscape wall case](images/light-wall-landscape-front.png) |
| Landscape, exploded | ![Base landscape wall case, exploded](images/base-wall-landscape-exploded.png) | ![Light landscape wall case, exploded](images/light-wall-landscape-exploded.png) |

## What it holds

| Variant | Boards | Outside size (W × H × D) |
|---------|--------|--------------------------|
| `base`  | [CPU](https://github.com/romkey/sensr/tree/main/hw/occupancy) + [air](https://github.com/romkey/sensr-air/tree/main/hw/air-stcc4/0.4.0) | 109 × 107 × 29 mm |
| `light` | CPU + air + [light](https://github.com/romkey/sensr/tree/main/hw/light-ltr390uv/0.1) | 109 × 130 × 29 mm |
| `base-wall-portrait` | CPU + air | 77 × 131 × 29 mm |
| `light-wall-portrait` | CPU + air + light | 77 × 154 × 29 mm |
| `base-wall-landscape` | CPU + air | 122 × 87 × 29 mm |
| `light-wall-landscape` | CPU + air + light | 122 × 103 × 29 mm |

Sizes include the fins. The desk body itself is 75 mm wide. Its fins add 17 mm
a side and lift it 6 mm off the desk. The wall fins stand 30 mm (portrait) or
28 mm (landscape) above the body.

## Design

The boards screw to the back of the front panel, component side forward. A
tub-shaped shell slips over the back and is held by four screws.

- **Airflow.** The air board sits at the bottom behind a slotted grille, so
  the gas sensors are in the room's air rather than the case's. The shell has
  vents in the top, bottom, left side and back. The fins hold the bottom vents
  clear of the desk, and the CPU sits above the air board, so its warmth rises
  out of the top vents instead of past the sensors.
- **BMV080.** The particulate sensor looks out through an open funnel in the
  panel. The funnel's lip sits 0.4 mm above the lens with a 3.2 mm opening,
  then flares at 45°. Bosch's datasheet puts the sensing region about 5 mm
  above the lens and requires it to be in free air, which is what the flare is
  for. There is no cover glass.
- **Presence sensor.** The STHS34PF80 on the CPU board gets its own funnel,
  wider than the sensor's 80° field of view.
- **Light sensors.** In the `light` variant one oblong funnel covers both the
  LTR-390UV and the TSL2591.
- **Status LED.** A 2.2 mm hole in the middle of the star lines up with the
  CPU board's LED.
- **USB-C** comes out of the right side.
- **Reset and boot buttons.** Two of the vent slots on the left side line up
  with the buttons, so they can be reached with a paperclip.
- **Wall mounting.** There is a keyhole slot in the back of the desk case. The
  wall cases are made for it; see below.

### Wall cases

- **Back.** Flat and closed, because louvres against a wall do nothing. Air
  moves through the front grilles and the top, bottom and left vents. The fins
  are flush with the back.
- **Keyholes.** Two, level with each other and 20 mm below the top of the body:
  40 mm apart in portrait, 80 mm apart in landscape. They take a screw head up
  to 7.5 mm across on a shank up to 3.5 mm.
- **Portrait.** Same board layout as the desk case: the air board and its BMV080
  are below the CPU, so the CPU's warmth rises away from them. USB-C comes out
  of the right side.
- **Landscape.** The CPU sits to the right of the air board, turned so that
  USB-C comes out of the bottom and the cable hangs straight down. The reset and
  boot buttons are reached through two of the top vents. A baffle on the panel
  separates the boards, with a notch near the top for the Qwiic cable. The fins
  stand over the air board, leaving the vents above the CPU clear.

## Printing

Everything prints without supports. The shell prints on its back and the panel
prints face down, so the accent colour on the panel is only in the first
0.6 mm (three layers at 0.2 mm).

### Multicolour, one file

[`3mf/sensr-air-case-base.3mf`](3mf/sensr-air-case-base.3mf) and
[`3mf/sensr-air-case-light.3mf`](3mf/sensr-air-case-light.3mf), and the four
`-wall-portrait` and `-wall-landscape` files beside them, each hold two objects, `shell` and `panel`, already in print orientation. Each object has a
`main` part and an `accent` part.

In Bambu Studio or OrcaSlicer, open the file and the parts come in assigned to
filament 1 (main) and filament 2 (accent). The filament assignments have been
checked by loading the two desk files with OrcaSlicer 2.5.3. Other slicers read the
objects and parts but may need the filaments assigned by hand.

### Separate STLs

The same four parts are in [`stl/`](stl/) for each case, where `<variant>` is a
name from the table above:

| File | Colour |
|------|--------|
| `sensr-air-case-<variant>-shell_main.stl` | main |
| `sensr-air-case-<variant>-shell_accent.stl` | accent (the fins) |
| `sensr-air-case-<variant>-panel_main.stl` | main |
| `sensr-air-case-<variant>-panel_accent.stl` | accent (the grille faces, eye rings and star) |

The STLs share one coordinate system. Load all four at once and, when the
slicer asks, load them as a single object with multiple parts.

### Single colour

Print `shell_main` + `shell_accent` and `panel_main` + `panel_accent` in one
filament. Or print the shell in one colour and the panel in another.

## Assembly

You need:

- 8 × M2 × 6 screws for the boards (12 for the `light` variant)
- 4 × M2 × 8 countersunk screws for the shell
- a 100 mm Qwiic cable from the CPU board to the air board
- for the `light` variant, a second 100 mm Qwiic cable from the air board to
  the light board

The screws cut their own thread in 1.7 mm holes.

1. Screw each board to its standoffs on the back of the panel, components
   facing the panel. The air board goes at the bottom with the BMV080 towards
   the top. The CPU board goes above it with USB-C on the right as you look at
   the front of the panel. Make sure the BMV080 lies flat and its lens is
   under the funnel. In the landscape wall case the air board goes on the left
   and the CPU board on the right, with USB-C at the bottom.
2. Connect the Qwiic cables. Route them behind the boards. In the landscape wall
   case, run the cable from the air board's right-hand socket up between the
   board and the baffle, and lay it in the notch to reach the CPU board. The
   light board connects to the air board's left-hand socket.
3. Slide the shell over the back and fasten it with the four countersunk
   screws.

## Things to check before you print

These dimensions were taken from the KiCad files and datasheets, not measured
from assembled boards. Each is one parameter near the top of
[`sensr-air-case.scad`](sensr-air-case.scad).

- **BMV080 lens position.** The lens is on a flex cable, so its position isn't
  in the PCB file. It was measured from a photo of the 0.4.0 board as
  27.75 mm from the left edge and 6.1 mm from the top edge (`bmv_eye`).
- **SFA40 height.** The air board's standoffs are 6.5 mm tall (`air_board`),
  which assumes nothing on the board is taller than 6 mm.
- **Buttons.** The side slots assume the buttons are pressed from the board's
  left edge, as the 3D model in the KiCad file shows (`button_y`).
- **USB-C.** The CPU board sits 1 mm from the right wall (`cpu_board`).

## Building

You need [OpenSCAD](https://openscad.org/) 2021.01 or later, Python 3.9 or
later and `make`.

```bash
make          # STLs, 3MFs and images for every case
make check    # compile every part and look for collisions
make lint     # needs sca2d and ruff: pip install sca2d ruff
```

`make check` renders the overlap between the case and simple models of the
boards, and between the shell and the panel, and fails if there is any.

To explore the model, open `sensr-air-case.scad` in OpenSCAD and use the
Customizer to pick the variant, the mount and the part to show.

## License

[MIT](LICENSE)
