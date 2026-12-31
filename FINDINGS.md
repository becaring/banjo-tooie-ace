# How it works

![The chain](diagrams/chain.svg)

## PIM

Everything here is built on Pack Index Manipulation, which the community found and documented well before us (see [CREDITS.md](CREDITS.md)).

The game keeps a small stack of analog stick settings for the player, 28 bytes (seven words) per entry. Snooze Pack saves the current entry and restores it when you get up. If you interrupt it at the right moment, the game restores without having saved, and the entry number drops by one. It's a single byte, so it eventually wraps from 0 to 255 and points way outside the stack.

From there, an interrupted Snooze copies 28 bytes from slot *n* into the live stick settings. We call that a pop. A full Snooze also copies the live settings out over a slot first, which we call a push. Slot *n* is at `stick + 28 * n`, so what you hit depends on how the game has laid out its memory.

## Getting a useful number out of the stick

The first word of the live settings is where the stick sits between two markers:

    word0 = (d - m0) / (m1 - m0)      d = how far the stick is tilted

After PIM the markers are whatever you popped. If you can get the right pair in there, your stick angle picks the bits that get written. This is the pair we use:

| Marker | Bits | Value |
|---|---|---|
| m0 | `3D98E8D4` | 0.0747 |
| m1 | `76E05E44` | 2.275e33 |

m1 is so big that word0 comes out around 3.9e-34. As raw bits that's `0801E6D1`, which happens to be a MIPS jump: `j 0x80079B44`. The stick is at (-19,-58) for that one.

`76E05E44` is already sitting in memory near the Cauldron Keep warp pad in this run. `3D98E8D4` isn't, so we have to make it:

1. Push with the stick at (-13,-53). That writes `3D98E8D4` into a data block.
2. Pop it back in as a marker.
3. Push with the stick at (-8,-11), which puts it right before `76E05E44`.
4. Pop both together as m0 and m1.

Step 3 also tramples the header of that memory block, and a few low bits in there decide whether the game can still move the block (`core1/defrag.c` in the decomp). Only some stick angles leave it movable. Ours writes `3F5A8A66`. We lost a lot of time before we noticed that.

## Where the jump goes

The game copies raw controller input to fixed addresses: 16 bits of buttons, then stick X and stick Y.

![Controller words in memory](diagrams/controller-words.svg)

Controllers 2 to 4 are only read up to the file select, and their last inputs stay in memory after that. We hold D-pad Up, C-Right and the stick at (-26,-48) on controller 3 while picking the file. Those inputs spell `0801E6D0`, or `j 0x80079B40`, a jump to controller 1's inputs. The words in between are zero, which does nothing.

So once the CPU lands in there it goes round and round, running whatever controller 1 is holding as an instruction.

## Typing code

The last push drops `0801E6D1` onto code the game is about to run. In this run that's in the overlay `chpodiumbankaz`, at `0x801B5BB4`. The picture freezes for about 2.5 seconds while controller 1 types this:

| Word | Instruction | What it's for |
|---|---|---|
| `340A8012` | `ori t2, zero, 0x8012` | top half of the address |
| `000A4C00` | `sll t1, t2, 16` | t1 = 0x80120000 |
| `2408007A` | `addiu t0, zero, 0x7A` | the value |
| `A52875EC` | `sh t0, 0x75EC(t1)` | store 0x7A at 0x801275EC (this is the one that matters) |
| `340A801B`, `000A4C00` | same as above | t1 = 0x801B0000 |
| `3408D701`, `A5285BB6` | load and store | repair, bottom half |
| `34080806`, `A5285BB4` | load and store | repair, top half: 0x801B5BB4 is now `j 0x801B5C04` |
| `0806D701` | `j 0x801B5C04` | leave through the broken function's own exit |

The whole payload is one 16-bit store. The rest cleans up so the game keeps running.

We call it ACE because the player picks the instructions and can store chosen values at chosen addresses. It does have limits. Two of the 16 button bits are unused, so some instructions can't be typed directly, and each word runs over and over while it's held, so whatever you type has to be fine with that.

## Getting out of the demo

`0x801275EC` holds the ID of a pending cutscene, and Save & Quit doesn't clear it. The Mayahem Temple attract demo picks it up, plays the end of that cutscene and does a normal warp to the map stored next to it, which here is Cauldron Keep. Demos give Banjo all 40 moves, and the warp drops you out of demo mode with no file loaded.

TSR Stormed had already shown a stored cutscene making a demo warp out on Xbox. That one softlocked because there was no player. From reading the code, we think the difference is a flag stored next to the ID that decides whether Banjo gets created.

If you play the same run without `A52875EC`, the game just keeps cycling through its demos.

## How we found the inputs

Everything has to line up in memory, so we searched: shuffle things around, look at memory, keep what fits, save, carry on. We used savestates for the searching, but the final run doesn't have any.

If you want to try something similar:

- Keep a few candidates at every stage. Lots of them die later for reasons you can't see yet.
- If a write lands but the value is bad, replay the same inputs with a different stick angle. The layout stays the same and only the value changes.
- Skip landing spots in functions that have already restored their return address. The jump works, but the game can't carry on afterwards.
- Check your starting save for active cheats. We lost hours to that one.

## The same thing on Ares

The inputs from Mupen don't sync on Ares, so we searched again there with the same method. It has its own route to the warp pad and its own memory layout. What changed:

- The final jump is `0801E6D2` (stick at (-14,-57)), and it lands in the overlay `ncbapivot`, at `0x801BE7B4`.
- The repair words are different: `340A801C`, `000A4C00`, `3408F9F5`, `A528E7B6`, `34080806`, `A528E7B4`, then `0806F9F5` to leave.
- Each word is held for 40 frames.

The markers, the controller 3 trick and the store `A52875EC` are the same, and so is the way out of the demo.

## What we don't know yet

- **Console.** Untested. The CPU caches instructions, so it might keep running an old input after you've changed it. The inputs also have to be exact, to the frame and the stick unit, so it would need a playback device. Acurrz pointed out another problem: Banjo games adjust movement to the frame rate, and that has always broken TAS playback on real hardware.
- **Fresh file.** Untested. You need Snooze Pack, the split-up pads and a way into Cauldron Keep.
- **Finishing the game from here.** Not part of this kit.
