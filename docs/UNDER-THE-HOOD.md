# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `picot.rom` (32,768 bytes, sha1 `1cf39e12313ff3064353c136262f176a56ab20a6`):

    make comprueba    # the sha256 of the dump
    make              # the listing, the byte for byte rebuild and the checks
    make test         # the tests (the ones on the game need gcc and an MSX BIOS)
    make web          # the pages, with Jekyll

## The figures

| | |
|---|---|
| bytes | 32,768 |
| of them, code | 15,329 |
| and data, with a name | 17,439 |
| unidentified bytes | 0 |
| instructions | 7,954 |
| commented instructions | 3,999 (50.3%) |
| routines and labels | 732 |

Some of the comments are placed by a program of ours that says which variable each instruction touches.

The title, the street, the 160 rooms and those between floors, drawn from the ROM and compared with the cartridge running: **0 pixels differ in 174 screens**, with all 308 enemies in place. Everything is measured on our emulator, not on an MSX.

## 160 rooms in under 4 KB

A room is a 15 by 10 grid. Each square is one of four things: empty, brick or one of two other blocks chosen by the room. **Two bits per square**, 34 bytes per room.

There are 160 rooms and only 106 different plans: the rest are **the same plan seen in a mirror**, or one that repeats with another guardian. One byte per room says which.

## The screen

- The MSX only shows four sprites per line. The game keeps two lists and swaps them every frame: you see **eight**, flickering.
- The wait between turns is shortened for each enemy that moves. That way the game runs almost as fast with many as with few: about thirteen turns a second.

## A cousin of Alpha Roid

The first 300 positions of the program are the same, byte for byte, as in Alpha Roid: the start-up, the controls and the screen. So is the table of notes. The sound engine is another.

## The copies

**Sammi** changed the names on the title:

![the Sammi copy](imagenes/copia_sammi.png)

**Aiuto Pippo**, from two Italian magazines, is the same game under another title. *Premi il fuoco per iniziare*, "press fire to start", and the title ignores the joystick:

![Aiuto Pippo](imagenes/copia_aiuto_pippo.png)
