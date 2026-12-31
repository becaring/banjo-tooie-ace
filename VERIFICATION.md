# What we checked

## Mupen

We ran all three modes on 2026-12-30 from copies of this kit in a separate folder, with a clean BizHawk 2.11.1 that had none of our settings or saves. The only other thing it used was the ROM.

| Check | Result |
|---|---|
| One session from power-on | Yes, 43,375 frames |
| Memory edits or savestates | None. `ace_replay.lua` has no call that writes memory or loads a state |
| Cheats | None on at any point we logged in the escape or control run |
| Typed code runs | The CPU reaches 0x80079B40 at frame 37296, and the cutscene ID turns into 7A while `A52875EC` is held |
| Escape | Banjo is in play at Cauldron Keep, out of the demo |
| End state | 40 of 40 moves, 0 Jiggies, 0 note flags, save slot -1 |
| Memory checkpoints | 7 of 7 match in both the escape and control runs |
| Still playable | Banjo moves in all three stick directions we tried |
| Without the store | The ID never changes, and the game is still in its demos at frame 52,191 |
| Turning the cheats off | Gives `start-cheats-off.SaveRAM` byte for byte |

We also played both `.bk2` movies in a clean BizHawk with default settings and no save file. All 7 checkpoints matched in each. The escape movie ended in play at Cauldron Keep with 40 moves, and the control movie ended in a demo. A small script watched memory during these and pressed nothing (`logs/bk2-escape.log` and `logs/bk2-control.log`).

For 1.1 we reran the escape and control scripts from a fresh copy, because the script had changed. Same results. We didn't rerun `cheats-off` or the Mupen movies.

## Ares

We ran both modes on 2026-12-30 from separate copies of this kit, with a clean BizHawk 2.11.1.

| Check | Result |
|---|---|
| One session from power-on | Yes, 34,541 frames (9:36) |
| Memory edits or savestates | None, same script |
| Cheats | None on at any point we logged |
| Typed code runs | The CPU is in the controller data at frame 28343, and the cutscene ID turns into 7A while `A52875EC` is held |
| End state | In play at Cauldron Keep, 40 of 40 moves, save slot -1 |
| Memory checkpoints | Escape 7 of 7, control 6 of 6 |
| Still playable | Banjo moves in all three stick directions we tried |
| Without the store | The ID never changes, and the game is still in a demo at the same frame |

Both Ares movies matched the same checkpoints in a clean BizHawk with default settings and no save file. The movie log for the escape says "7 of 6", which is a counting mistake in the small test script. All seven are listed in it.

## Limits

We edited the documents after these runs. The scripts, inputs, movies, saves and configs are the ones we tested.

We did all this ourselves on one Windows PC, and we don't know of anyone outside the project who has confirmed it yet. We used `-Fast` for these runs and didn't test `-Play` in this package. The memory hashes cover the 4 MB of base memory and leave out the expansion memory and the rest of the console's state.
