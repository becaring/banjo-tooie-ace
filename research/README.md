# Search scripts

These are the scripts we used to find the inputs. You don't need them for the replay, and they won't run as they are: they expect folders and savestates we haven't included, and we've only ever used them on our own setup. `TOOIE_ROOT` stands in for our project folder.

Some of them load savestates, and a few helpers can write to memory (`flags.lua`, and the `REHEARSE` mode of `jb_ace.lua`). The replay doesn't use any of them.

| Script | What it does |
|---|---|
| `jb_full4`, `jb_full5b`, `jb_p5prep` | Gets from power-on to Banjo alone on the warp pad |
| `jb_run2` | Builds the value pair (steps 0 to 4) |
| `jb_edit` | Replays a layout we found with a different stick angle |
| `jb_fire2` | Looks for running code under the target slot and pushes the jump |
| `jb_ace` | Types the instructions and waits for the demo |
| `jb_lib`, `lib`, `pimlib`, `nav`, `cp4common`, `flags` | Helpers |
