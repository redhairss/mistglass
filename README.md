# Mistglass

A textured blue glass interface for FFXI on [XI: Forever Offline](#what-you-need), inspired by the look of Final Fantasy XII. It redraws the HUD and almost every menu, and everything can be moved.

![The HUD and command menu](docs/hud.png)

| | |
|---|---|
| ![Status pages](docs/status.png) | ![The item bag](docs/items.png) |
| ![The macro editor](docs/macros.png) | ![Magic beside the command menu](docs/magic.png) |

*Previews drawn by the add-on's own test tools, with made-up characters.*

## What it does

- **HUD**: party list, target, status icons with timers, minimap, chat with tabs, cast bar, XP bar and macro bar.
- **Menus**: the main menu and command menu, with everything they open standing right beside them. Move the menu and the rest follows.
- **Equipment**: the camera comes round to your own character. Pick a slot to see only what you can wear, and what each piece would change, before you put it on. Drag to turn, wheel to zoom.
- **Macros**: see a whole page at once, and build lines by picking a spell, ability or item and who it's for. Your macro files are copied to a backup folder before the first change each day.
- **Keys, controller and mouse** all work, with your own button settings.

## What you need

XI: Forever Offline with VanaCore. It was made and tested on version 0.5.3, on Linux through Proton. Windows hasn't been tested yet.

Turn off other add-ons that replace the same windows, such as YunaUI or XIUI.

## Install

1. Download `mistglass-0.7.0.zip` from [Releases](../../releases) and unzip it.
2. Put the `mistglass` folder in `Ashita\addons` inside your XI: Forever Offline folder, so you have `Ashita\addons\mistglass\mistglass.lua`.
3. In the game, type `/addon load mistglass`.

To load it every time, close the launcher, open `config.json` in the XI: Forever Offline folder and add this line (if `vanacore_extra` is already there, add the text to its list):

```json
"vanacore_extra": ["/addon load mistglass"],
```

## Commands

| | |
|---|---|
| `/mist` | Settings |
| `/mist edit` | Move pieces by dragging, resize them with the wheel |
| `/mist party` | Turn a piece on or off (also `target`, `status`, `map`, `chat`, `menu`, `cast`, `xp`, `help`, `macros`) |
| `/mist reset` | Everything back to how it started |

## Good to know

- These stay the game's own: trades, the delivery box, the auction house, equipment sets and the big maps.
- Shops and NPC choices can be turned on under `/mist` > Command menu. They're new and haven't had much testing.
- If a window can't be drawn, it goes back to the game's own by itself.
- The Magic and Abilities lists don't follow an order you set with the game's Rearrange. Blue Magic lists the spells you know, not the ones you have set.
- Your settings and macro backups are in `VanaCore\settings\addons\mistglass`.

## Found a problem?

Open an [issue](../../issues) and say what you were doing. A screenshot helps a lot. So do the lines with `mistglass` in them from `VanaCore\logs\vanacore.log`, but read them first: they can include your character's name.

## For developers

The add-on is in `addon/mistglass`. The tests run it against a pretend game, outside FFXI, and need LuaJIT and an XI: Forever Offline folder for the game's tables:

```sh
export XIFOREVER=/path/to/XIForeverOffline
luajit tests/mock.lua addon/mistglass test
```

`tests/render.py` draws what the add-on would put on the screen. The `make_*.py` scripts made the art, lettering and maps; the large source pictures aren't in the repository.

## Licence

Code: GPL-3.0. Maps: GPL-2.0. Lettering: OFL 1.1. See [CREDITS.md](CREDITS.md).
