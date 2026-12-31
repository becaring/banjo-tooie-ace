# Banjo-Tooie ACE kit, v1.1

We got Banjo-Tooie (N64, US) to run code typed in on the controllers. This kit uses it to break out of the title screen demo: you end up in Cauldron Keep in normal play with all 40 moves, 0 Jiggies, 0 notes and no file loaded.

It's a TAS that works on both Mupen and Ares, two separate runs, each one continuous from power-on. It only uses controller inputs. There are no savestates, no active cheats and no memory edits.

![Banjo in play after the demo warps out](images/6-escaped.jpg)

It starts from a completed save with 30 of the 40 moves. We haven't got it working on console or from a fresh file yet, and we haven't finished the game from the escape. There's no known human-executed demonstration yet.

Most of the technical work was done with AI (Claude Code), directed by hoppi, on top of PIM research the community has been doing since at least 2024. [CREDITS.md](CREDITS.md) says who did what.

## Running it

You need BizHawk 2.11.1 on Windows and your own US ROM. The kit doesn't include one.

The easy way is the movie file. Open the ROM in BizHawk, go to File > Movie > Play Movie and pick `movies/banjo-tooie-ace-ares-escape.bk2` (Ares, about 9.5 minutes) or `movies/banjo-tooie-ace-escape.bk2` (Mupen, about 12 minutes). The cartridge save (SaveRAM, not a savestate) is built in, and both movies start from power-on. Each one also has a `control` movie, which is the same run without the instruction that matters.

The script below plays the same inputs, and it also logs what's going on in memory:

```powershell
.\run-replay.ps1 -BizHawk C:\BizHawk-2.11.1 -Rom C:\roms\tooie.z64 -Mode escape-ares
```

Use `-Mode escape` for the Mupen run. Add `-Fast` to run it muted at full speed, or `-Play` to take over with an XInput controller once Banjo is out.

If it doesn't work for you, we'd like to know. [Open an issue](https://github.com/becaring/banjo-tooie-ace/issues/new/choose) and include the log from the `output` folder (`escape-ares.log`, for example).

## Where to look

- [FINDINGS.md](FINDINGS.md) explains how it works.
- [REPRODUCTION.md](REPRODUCTION.md) has the exact versions, the expected results and where the save came from.
- [VERIFICATION.md](VERIFICATION.md) lists what we checked. The logs and final screenshots are in `logs/`.
- `ace_replay.lua` plays the inputs and only ever reads memory. The inputs are in `inputs/`, one line per frame.
- `research/` has the scripts we used to find the inputs. You don't need them for the replay.
