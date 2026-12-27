# SUPER GALAXY RESCUE 64

A rescue-flight game for the Commodore 64 with a CMD SuperCPU and 16 MB of SuperRAM.
The mining colonies of a ringed giant's moons are coming apart. Take your ship down to the
habitats' landing decks, bring the crews aboard, and fly them home to the station.

Download `galaxyrescue64.d81` from the
[releases page](https://github.com/xlar54/galaxyrescue64/releases), or build it yourself (it is written
to `target\`). Then `LOAD"*",8,1` and `RUN`.

## Playing

| Control | Action |
|---------|--------|
| Up / W | Main drive. Gravity pulls you down whenever it is off. |
| Left, Right / A, D | Side drives. Push the other way to stop quickly; with them off you slow down only gradually. |
| Fire / Return | Plasma lasers, in the direction you are travelling, while you move left or right. When you are not moving sideways, fire drops a bomb instead. |
| Space | Force field: about 3 seconds in which nothing can hurt you, then about 4 to recharge (gauge `S` left of the radar). Nobody can get on or off while it is on. |

- **Only land on a deck or the station.** Touching open ground destroys the ship, unless the
  force field is up: then you bounce off.
- **Touch down gently.** `V` beside the radar is your descent speed: green is safe. Coming
  down on a deck or the station in the red destroys the ship and kills everyone aboard (with the
  force field up you bounce). Hitting the side of a deck costs hull.
- Every habitat has a raised landing deck with a lamp at each end. The doors open when you come
  close and people wait outside. Once you are down they run up and climb in; when you leave, the
  rest run back off the deck. The ship holds 8.
- Never land on anyone: it kills them. That goes for the station too.
- Land on the station platform (middle of the map) to let people off. The hull is repaired there.
- The big rocket beside the pad is everyone's way out: people walk aboard as you set them down.
  When nobody is left on the ground, bomb every camp that still stands (blinking on the radar),
  500 points each. More drones attack while you do. Then land back at the station:
  your ship flies into the rocket's hangar, and it counts down and leaves.
- From the title you go to the galaxy map: the rocket flies from home to each of the five worlds in
  turn, and back home when all are evacuated. Fire skips the flight.
- Bombs fall in an arc and destroy crawlers near where they land; two will destroy a turret. They
  also kill people. A camp that is hit is reduced to rubble, and everyone inside runs out.
- Each world starts with the big rocket landing and your ship coming out of it. Fire skips this.
- Each world has a quota. Lose too many to reach it and there is no launch.
- If the ship is shot down or touches the ground, the people aboard bail out and walk to the nearest deck, or to the station.
  Lava kills anyone who falls in it.
- Shells, drone shots and lava bombs landing next to people on the ground kill them.
- Worlds 3 to 5 have turrets. When the lamp blinks, a rocket is about to come: it steers towards you
  for about two seconds and costs 2 hull. Outrun it, shoot it down, or raise the field. Three hits
  destroy a turret.
- On world 5 meteorites fall in pairs. They kill people, wreck camps and cost your ship 3 hull. Shoot
  them down, or use the field.
- Radar: tall mark = station, blinking marks = habitats with people inside, upper dots = drones.
- Clearing a world earns an extra ship (up to 5). After the trip home it starts again with more drones.

| World | Vesper | Rime | Mirefall | Pall | Kiln |
|---|---|---|---|---|---|
| Gravity | 0.3 G | 0.2 G | 0.4 G | 0.5 G | 0.7 G |
| Quota | 8 of 24 | 12 of 32 | 14 of 32 | 18 of 40 | 22 of 40 |

Handling is set by `SHTIME`, `SHFULL` (force field), `THRUST`, `SIDE`, `MAXVX`, `MAXVY` and `SOFT` at the top of `src/game.asm`;
gravity is in the level table in `src/terrain.asm`.

## How it uses the SuperCPU

- The whole picture (160x160 multicolour) is drawn in software and double-buffered, one frame
  per 1/50 s: three parallax layers, objects, up to 96 particles. The ship and drones are
  hardware sprites, with images copied in from fast RAM as needed.
- Terrain is grown from a seed when a world starts, so the program is only 39 KB on disk.
- `$15-$EB` is a cache with one finished 6400-byte background for each of the 2145 camera
  positions. Missing ones are drawn on demand; spare time fills in the rest.
- Banks `$03-$04` hold generated code that compares each frame with the hidden buffer and
  writes only changed words over the 1 MHz bus. `$D075` mode keeps all other writes at full speed.

- The title and galaxy map are full-screen pictures with their own cell colours, in bank `$EC`.
  All art is packed on disk and unpacked into SuperRAM at the start.
- For the launch the whole picture is redrawn lower on every frame, with the sky colours, cell
  colours and 36 stars moving to match (`src/launch.asm`).

The full memory map is at the top of `src/zp.asm`.

## Building

`build.bat` needs Python 3 with Pillow; it draws the art (`tools/build_assets.py`), assembles with
`64tass.exe` and writes the D81 with `c1541.exe`. `run.bat` also starts it in VICE (`xscpu64`);
the VICE and ROM paths are set in that file.

The two build tools are included in this repository:

- **64tass**, the 65816 cross assembler, from SourceForge: <https://sourceforge.net/projects/tass64/>
- **c1541**, the disk image tool that comes with the VICE emulator: <https://vice-emu.sourceforge.io/>

`dbgjoy` in `src/zp.asm` is ORed into the joystick, so a test script can fly the ship.

## License

Copyright (C) 2026 Scott Hutter. Super Galaxy Rescue 64 is free software under the GNU General Public
License, version 3; see [LICENSE](LICENSE). It comes with no warranty.

[64tass](https://sourceforge.net/projects/tass64/) and c1541 (part of
[VICE](https://vice-emu.sourceforge.io/)) are separate programs with their own authors and licenses,
included only for building.
