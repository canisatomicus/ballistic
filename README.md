# Ballistic

A classic artillery game for the Atari 2600 supporting up to 4 players.

![Mandatory Screenshot](ballistic.png),

## Build Instructions

The binary is checked in in the repository as `build/ballistic.bin`. You can use it with an emulator, or load it in a cartridge like the UnoCart+ or the Harmony Encore and play it in a real console.

To build the binary yourself

```
    make        # build build/ballistic.bin  (needs dasm and python3)
    make run    # open it in Stella
    make test   # play scripted and random games in a headless emulator
```

## Playing

This game uses the paddle controllers.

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
