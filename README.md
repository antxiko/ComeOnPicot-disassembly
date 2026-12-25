# Come On! Picot - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Come On! Picot** (Pony Canyon, 1986) for the MSX, a 32 KB cartridge.

- **100 %** of the binary explained: 15,329 bytes of code and 17,439 of named data; not one byte unassigned.
- **50.3 %** of the instructions commented, 732 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- The whole tower, its 160 rooms: [THE TOWER](docs/THE-TOWER.md). Where everything is and the way to the end: [THE SOLUTION](docs/THE-SOLUTION.md).
- The keys that give all eight keys, and those that give strength and lives: [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on an MSX emulated by us.

The site: <https://antxiko.github.io/ComeOnPicot-disassembly/>
(in Spanish: <https://antxiko.github.io/ComeOnPicot-disassembly/es/>).

## Rebuilding it

The image of the original is not distributed. Put yours in the root as `picot.rom` (sha1 `1cf39e12...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
