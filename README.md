# Ballistic

Simultaneous artillery for the Atari 2600 (NTSC, 1-4 paddles). Destroy every enemy gun.

    make        # build build/ballistic.bin  (needs dasm and python3)
    make run    # open it in Stella
    make test   # play scripted and random games in a headless emulator

## Playing

| Control | Action |
|---|---|
| SELECT | Choose the game (big number; the top rows show who plays, `CP` = CPU) |
| RESET or any fire button | Start |
| Paddle | Barrel angle, 0 (right) to 180 (left), shown top left and by the dot near the gun |
| Hold fire | Force sweeps from zero to max and back (bar, top right); release to shoot |
| Left difficulty | CPU aim: A = sharp, B = sloppy |

| Game | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Humans | 2 | 3 | 4 | 1 | 2 | 1 |
| CPUs | 0 | 0 | 0 | 1 | 1 | 2 |

Everybody aims and fires at the same time. Your guns take turns, one shot each.
Blasts remove terrain and destroy any gun they touch, including your own; a gun
that loses its footing drops. The bottom layer is bedrock. If the last guns die
together the game is a draw.

## Hardware notes

- 12K "CBS RAM Plus" cartridge (FA) with 256 bytes of RAM, half of it for the 40x20 terrain bitmap.
- The two sprites are repositioned and recoloured in each of ten bands, so all 16 guns show in
  every frame. Guns only take turns while three or more stand in the same band. With 3-4
  players the shells and aiming dots still alternate between teams (30 Hz).
- Never use an indexed access whose base is just below the cartridge RAM's read port ($F100):
  the 6502's dummy read would hit the write port and corrupt RAM. `make test` checks for this.
- `src/ballistic.asm` is the game. `tools/gen.py` generates the trig/AI tables and the
  cycle-exact scanlines that reposition sprites between playfield writes.
