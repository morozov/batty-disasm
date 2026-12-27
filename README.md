# Batty Disassembly

This project reverse engineers [Batty](https://spectrumcomputing.co.uk/entry/472/ZX-Spectrum/Batty), a game for the ZX Spectrum 48K published by Hit Pak in 1987, from the original tape image using [SkoolKit](https://skoolkit.ca).

<p align="center">
    <img src="resources/loading-screen.png" width="512" height="384" alt="The Batty loading screen">
</p>

## Building the Disassembly

To build the HTML disassembly, install the Python packages in `tools/requirements.txt` and run `make html`. The site build is in `vendor/zx-game-disasm/`, so it needs nothing else. The build downloads the Batty tape image from Spectrum Computing.

`make` and the other development targets also need the [`zx-game-disasm`](https://github.com/morozov/zx-spectrum-skills/tree/main/zx-game-disasm) skill and its requirements. If the skill is not in `~/.agents/skills/zx-game-disasm`, run `make SKILL=<path to the skill>`.

`make html` writes the HTML disassembly to `build/html/batty/`. `make` also writes the assembly source to `build/batty.asm`.

## Earlier Disassemblies

These earlier disassemblies of Batty informed this one:

- [CityAceE/Batty](https://github.com/CityAceE/Batty) by CityAceE.
- [pobtastic/batty](https://github.com/pobtastic/batty) by Paul Maddern, also made with SkoolKit.
