# Reproducing it

## What you need

| | |
|---|---|
| ROM | Banjo-Tooie (USA), `.z64`, 33,554,432 bytes. SHA-1 `AF1A89E12B638B8D82CC4C085C8E01D4CBA03FB3`, MD5 `40E98FAA24AC3EBE1D25CB5E5DDF49E4` |
| Emulator | BizHawk 2.11.1, Windows x64 |
| Core | Mupen runs: Mupen64Plus, CPU core setting 1, RSP 0, expansion slot enabled (`config/bizhawk-2.11.1-n64.json`). Ares runs: Ares64, a Controller Pak in all four controllers (`config/bizhawk-2.11.1-n64-ares.json`) |
| Controllers | All four ports plugged in. The script handles that, so you don't need a real controller |
| Shell | Windows PowerShell 5.1 or later |

If Windows blocks the script, use `powershell -ExecutionPolicy Bypass -File .\run-replay.ps1 ...`.

## The five modes

| Mode | Starts from | Frames | You should see |
|---|---|---|---|
| `escape` | `start-cheats-off.SaveRAM` | 43,375 | `7 match, 0 differ`, `RESULT: ESCAPED` |
| `control` | `start-cheats-off.SaveRAM` | 52,191 | `7 match, 0 differ`, `RESULT: NOT ESCAPED` |
| `escape-ares` | `start-cheats-off.SaveRAM` | 34,541 | `7 match, 0 differ`, `RESULT: ESCAPED` |
| `control-ares` | `start-cheats-off.SaveRAM` | 34,541 | `6 match, 0 differ`, `RESULT: NOT ESCAPED` |
| `cheats-off` | `before-cheats-off.SaveRAM` | 13,097 | `cheats on: none`, resulting save identical |

The control runs are the same runs with one typed word missing, the store `A52875EC`. In the Mupen pair the seventh checkpoint is right before the last Snooze, so memory matches in both runs up to there. In the Ares pair, six checkpoints come before the jump, and the escape run has a seventh at the very end.

The launcher checks your ROM, puts a fresh copy of the save and a config in `output/`, and starts BizHawk. The log and a final screenshot end up there too. It doesn't touch your own BizHawk settings or saves.

Two things will break the sync:

- Starting the script from the Lua Console after the game is already running. It has to start with the ROM, and it stops with a message if it didn't.
- Reusing a save. BizHawk rewrites the save when it closes, so start from a fresh copy every time. The launcher does this for you.

## BizHawk movies

`movies/` has the escape and control runs as `.bk2` files, for Mupen and for Ares (the ones with `ares` in the name). They hold the same inputs as the text files, plus the starting cartridge save and the controller setup, so they play without the script. The save is embedded as SaveRAM (`MovieSaveRam.bin`, identical to `start-cheats-off.SaveRAM`). There is no savestate in them, and they start from power-on. BizHawk warns you if your ROM or version doesn't match.

We made them from the text inputs with BizHawk's own movie code, so the rerecord count in the header doesn't mean anything. Movie frame numbers are one higher than the ones in the checkpoint files, because the script starts one frame after power-on.

## Input files

One line per frame for controller 1: `buttons,stick x,stick y`. The letters are explained at the top of `ace_replay.lua`. Controllers 2 and 4 stay neutral. Controller 3 holds D-pad Up, C-Right and the stick at (-26,-48) during the file select: the first 4,500 frames on Mupen, input lines 1,616 to 1,902 on Ares.

The `*.checkpoints.txt` files list a frame, a hash and a name. The hash is the start of BizHawk's hash of the 4 MB of base memory. The script compares and logs them, and they never affect the inputs.

## The saves

These are normal cartridge saves (SaveRAM). They aren't savestates.

| File | SHA-256 |
|---|---|
| `before-cheats-off.SaveRAM` | `1980c2f6d4090f723faa1d52282e21ae79b7ea18c4cd1dd62af8de2f9272af0c` |
| `start-cheats-off.SaveRAM` | `9bd97002597856d4b5a60fc0f90b861f5b083c5e08a78b04a088f59608eb4ebb` |

The original is a completed 90 Jiggy save that Arrowbow1 made and shared as "Banjo-Tooie 100% Save USA with M64 Plus emulator used". The page listed V6, last updated November 20, 2024, when we wrote down the credit.

`before-cheats-off.SaveRAM` is that save after being loaded and saved once more in the emulator. We compared it with the download (`.eep`, 2,048 bytes, SHA-256 `f42df14bfd6e81460e87a30f69cc7fd3670aea690de8a75d882a9408a1c6594b`). In the block the game loads for file 1, only a counter and the checksum differ. The other differences are in the spare block the game rotates through when it saves.

The download has seven cheats switched on. We turned them off in the game, by controller, in one session from power-on. `-Mode cheats-off` replays that session and gives you `start-cheats-off.SaveRAM` byte for byte. The escape starts from that file.
