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

- 8K F8 cartridge with Superchip RAM (F8SC). The extra 128 bytes hold the 40x20 terrain bitmap.
- With 3-4 players the two sprites alternate between teams, so guns flicker at 30 Hz.
- `src/ballistic.asm` is the game. `tools/gen.py` generates the trig/AI tables and the
  cycle-exact scanlines that reposition sprites between playfield writes.
