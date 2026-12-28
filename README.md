# No Mouse

A mod for **Aragami** (2016), Windows / Steam. [Nexus Mods page](https://www.nexusmods.com/aragami/mods/17)

Makes the game ignore the mouse completely, for people who play with a controller.

> **Sticks stuttering or cutting out?** That is a different problem. Try [Duplicate Controller Fix](https://www.nexusmods.com/aragami/mods/16) first.

## What it does

- Mouse movement, buttons and wheel do nothing.
- The cursor stays hidden and locked.
- Menus ignore mouse hovering and clicks.
- The keyboard and controller still work.

It changes ten methods in `Assembly-CSharp.dll`.

## Installation

1. Close Aragami.
2. Download the zip from this repo's **Releases** page and extract it anywhere. Keep all the files together.
3. Run `install.bat`.

It finds the Steam version by itself. If it can't, it asks for the game folder.

**To uninstall:** close Aragami and run `uninstall.bat`.

## Good to know

- Contains no game files. It edits your own copy of `Assembly-CSharp.dll` and makes a backup first.
- Checks the exact game version and changes nothing if it doesn't match.
- `patcher.ps1` is readable PowerShell and doesn't connect to the internet.
- A Steam update or "Verify integrity of game files" removes the mod. Run `install.bat` again afterwards.
- Works together with the [Duplicate Controller Fix](https://www.nexusmods.com/aragami/mods/16) mod, in any order.

## Limitations

- Menus need a controller or keyboard.
- The level editor's mouse controls won't work properly. Uninstall the mod before using the editor.
- Tested on one PC. Not tested on GOG or in online co-op.

## Credits

Aragami is made by Lince Works. This is an unofficial mod.

**AI disclosure:** the code and this text were generated with Claude (Anthropic). The mod was tested in the game by the uploader.
