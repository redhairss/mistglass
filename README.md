# Mistglass

A textured blue glass interface for FFXI on [XI: Forever Offline](#what-you-need), inspired by the look of Final Fantasy XII. It redraws the HUD and almost every menu, and everything can be moved.

![The HUD in a fight](docs/hud.png)

![The four painted skins](docs/skins-painted.png)

![The four other skins](docs/skins.png)

![The FFXIV style skin in the FFXIV layout](docs/ffxiv.png)

![The settings window](docs/settings.png)

| | |
|---|---|
| ![Your squad and their gambits](docs/squad.png) | ![The auction house](docs/auction.png) |
| ![Mistglass's own full map](docs/map.png) | ![The item bag](docs/items.png) |
| ![The macro editor](docs/macros.png) | ![Magic beside the command menu](docs/magic.png) |

*Previews drawn by the add-on's own test tools, with made-up characters.*

## What it does

- **Skins**: blue glass, Dynamis, Bastok, Shadow Lord, Old Parchment, FFXIV style, and four painted ones: Wyrmking, Sky Temple, Sunken Cathedral and Star Tree. Pick one on the first page of `/mist`, or type `/mist skin` and its name.
- **Fonts**: ten easy-to-read ones and a text size of your own, in `/mist` > Skins.
- **FFXIV layout**: one button puts every piece where FFXIV has it, and another brings your own layout back (`/mist` > Layout). It goes with the FFXIV style skin and works with the others too.
- **Settings**: `/mist` opens a window with a page for each part of the screen and a search box. It wears the skin you picked.
- **Move and resize**: `/mist edit`, then drag a piece to move it or one of its corners to resize it. A chat window can also be pulled wider or taller by its sides. Undo puts it all back.
- **HUD**: party list, target, status icons with timers, minimap, chat with tabs, cast bar, XP bar, macro bar, cooldowns, skillchains, monster info, damage, enmity, a radio, and your portrait.
- **Portrait**: you, in the corner: picture, name, jobs, HP, MP and TP. The picture can be hidden, which leaves slim bars. Pick one of eight portraits or use any picture of your own (`/mist` > You). Your picture stays on your computer.
- **Cooldowns**: every ability and spell you've used that isn't ready yet, soonest first, with its time left. Trusts can be shown too.
- **Skillchains**: while one is open on your target, a timer, your weapon skills that continue it and what they make, and the elements to burst with.
- **Monster info**: your target's level, whether it attacks and how it notices you, what it's weak to, what it resists and what never works on it. The data is read from the [MobDB](https://github.com/ThornyFFXI/mobdb) add-on's folder (by Thorny, MIT): keep that folder, but the add-on itself can be off.
- **Damage**: what everyone in your party does in a fight, per second and in all. A pet's damage goes to its owner. Poison, Dia and other damage over time can't be counted, because the game never tells.
- **Enmity**: who the monster last went for. On a server that also runs `server/mistglass_enmity.lua` from the repository, how much it wants each of you, with a warning when you get close to the top.
- **Dynamis**: inside Dynamis, how much time is left, how much can still be added, and which monsters add time, checked off as they go down. Needs a server that also runs `server/mistglass_dynamis.lua` from the repository.
- **Radio**: shuffles the VanaSync albums that come with XI: Forever Offline, and your own MP3s, inside the game. A folder of MP3s in `VanaCore\settings\addons\mistglass\music` becomes its own album. The game's own music is silent while it plays. It pauses in cutscenes and goes on afterwards. `/mist radio play`, `pause`, `next` or `back`.
- **Boss timers** (only with the [Boss Rush](https://github.com/redhairss/xi-boss-rush) and [Dungeons](https://github.com/redhairss/xi-dungeons) mods): a bar runs down for every trick with a clock, such as how long you have to stun or how long a guard stays up. In the dungeons it also says what the boss does next, and at which part of its health.
- **Narrator** (only with the [Boss Rush](https://github.com/redhairss/xi-boss-rush) and [Dungeons](https://github.com/redhairss/xi-dungeons) mods): a voice calls out what the boss does and what to do about it, and the names of its moves. It was made to go together with those two mods and stays silent in every other fight, so the server you play on needs Boss Rush, Dungeons or both. Ten voices, off until you type `/mist voice on`; `/mist voice test` lets you hear it, `/mist voice 1` to `10` picks one, `/mist voice warnings` leaves out the names of moves
- **Loot**: items, gil and key items you get, shown for a few seconds in the lower middle of the screen. What your party gets can be shown too. On a server with the Boss Rush add-on, the Relic Marks you earn show here, and a banner adds them up when the run ends.
- **Second chat window**: off until you ask for it. `/mist split battle` puts battle lines in a window of their own; it also takes `linkshell`, `party` and `tells`, and `/mist` lets you pick any mix.
- **Hotbar**: for keyboard and mouse. Right click a box to put a spell, ability, item, macro or command on it, then click it or press its key (1 to =). It shows cooldowns, what you're out of MP or TP for, and how many of an item you have. Drag a box onto another to swap them. Each job has its own, and every skin has its own frame around it. `/mist hotbar` turns it off. Save a bar as a setup with a name and use it on any job: `/mist` > Hotbar > Saved setups.
- **Cross hotbar for controllers**: hold L2 or R2 and press the D-pad or a button, like in FFXIV. Both together give eight more, and L1 and R1 go through up to four sets. Each job has its own, with cooldowns on the boxes, and you can fill it with only the controller. Turn it on with `/mist crossbar`.
- **Missing buffs**: pick the buffs you want on each job, such as Food, Protect, Haste or Reraise. One that is missing or about to run out shows on your screen
- **NM timers**: when a notorious monster falls near you, a small list counts down to the earliest it can be back, and the latest. Some take an ordinary monster's place by chance, and the list says so.
- **Automaton**: for puppetmasters, its HP, MP and TP, your maneuvers with their time left, and the overload chance at your last one.
- **Marks while you sell**: at a shop, a warning on what a quest, a gear set or an outfit still needs, and a tick where nothing known does. What quests need comes from [Wayfarer](https://github.com/redhairss/wayfarer), 1.16.0 or newer. It never sells anything.
- **Ex gear for squad mates**: in a trade with your own squad mate you can offer Ex gear too, and what can't be given is grey with the reason (XI: Forever Offline)
- **Item watch**: counts what you farm, like Beehive Chip 7 / 12, and warns you when ammo, ninja tools or anything else you pick runs low
- **This session**: EXP, gil and items since you logged in, and how long the next level takes. Off until you turn it on
- **Run summary** (only with the Boss Rush and Dungeons mods): after a run you see your time, who fell, who did how much damage and what you got. One button copies it for Discord
- **Share codes**: your layout, a hotbar setup or a gear set as a code somebody else can paste. You see what is in a code before you use it
- **Gear sets**: save what you wear under a name and swap the whole set in one go, with its own sets for each job. Change single pieces, leave slots as they are, or let one set go on by itself when you change jobs. Open it with the Gear sets button on the equipment screen or `/mist sets`; for macros there is `/mist set NAME`, and the hotbar can hold sets too.
- **Outfits**: choose how you look, whatever you wear. Save outfits with names, change any piece while you see yourself in it, and give each job its own. Open it with the Outfits button on the equipment screen or `/mist outfits`. It uses the game's own Style Lock, so other players see it too, and you can only show pieces you own.
- **Party with the mouse**: click someone in the party list to target them. Right click for more: target what they fight, follow, check, and for other players a tell or, if you lead, party leader and remove. The switch is in `/mist` > Party.
- **Keys of your own**: open Equipment, Items, the map and other menus with one key each (`/mist keys`). The same key closes it again. Off until you pick a key.
- **Tab your way**: Tab goes to the nearest enemy, then chests, then NPCs, or any order you set. Healer jobs have an order of their own that starts with the party member who has the least HP. Off until you turn it on in `/mist keys`.
- **A welcome the first time**: pick a skin, a layout and whether you want the hotbar. `/mist welcome` brings it back.
- **What a status effect does**: point at an icon, yours or a party member's, to see its name, what it does and how long yours still lasts.
- **NPC speech**: `/mist balloon` shows what NPCs say in a window of its own, in cutscenes too. It matches your skin, or pick a speech bubble, a cinematic look or a retro blue box. The idea is from the Balloon add-on. Faces show if you have pictures of them: from Balloon's folder, or a PNG with the NPC's name in `VanaCore\settings\addons\mistglass\npcs`. None are included.
- **Voices for quests and missions** (optional, a separate free download): NPCs read their quest and mission lines aloud, each race with its own voice. The sound is made on your own PC. You don't need it for anything else in Mistglass. Get it at [Mistglass Voices](https://github.com/redhairss/mistglass-voices/releases/latest); how to set it up is in its README
- **Auto-advance**: in quests, missions and cutscenes the next line comes by itself, when the voice is done or after long enough to read. It never answers a question for you. `/mist auto`
- **Cutscenes**: everything but the chat and questions hides while a cutscene plays. `/mist` > Home turns that off. If you hide add-ons during cutscenes (VanaCore's switch, or an add-on like cleancs), the game's own chat and questions come back until the cutscene ends. To see Mistglass's chat there instead with VanaCore's switch on, right click Mistglass in `/vana` > Addons and turn on Keep visible during cutscene.
- **Bag space**: how full your inventory is, as a number and a square for each place. Yellow when it's nearly full, red when it is. The Mog Satchel, Sack and Case can be counted too. `/mist bag` turns it off.
- **Gil**: under your portrait until you move it. `/mist gil` turns it off.
- **Menus**: the main menu and command menu, with everything they open standing right beside them. Move the menu and the rest follows.
- **Equipment**: the camera comes round to your own character. Pick a slot to see only what you can wear, and what each piece would change, before you put it on. A card shows the stats of the piece you point at or move to. Drag to turn, wheel to zoom.
- **Quest places**: both maps mark where your open quests and missions take you, plus ways out, home points and shops. On the full map (`/mist`, Map, Our full map) Quest places lists them for any area, and with [Wayfarer](https://github.com/redhairss/wayfarer) 1.14.0 or newer it leads you there. With a controller, the right stick moves the full map and the D-pad zooms
- **Your own pins**: mark a place on the maps with a note and a colour, from the full map (My pins, or a right click) or with `/mist pin Good camp`. With Wayfarer you can be led back to it.
- **Minimap**: your game's own maps, map packs like Remapster included, in a slim ring. Mistglass's engraved maps are a switch away. Your map square, Vana'diel's time and the weather are underneath.
- **Macros**: see a whole page at once, and build lines by picking a spell, ability or item and who it's for. Your macro files are copied to a backup folder before the first change each day.
- **Keys, controller and mouse** all work, with your own button settings.

## What you need

XI: Forever Offline with the VanaCore that comes with its launcher. It was made and tested on XI: Forever Offline 0.5.3 to 0.5.9, on Linux through Proton. A player has it working on Windows too.

Set VanaCore's renderer to DirectX 12 or 11 (`/vana` > Graphics > Renderer, then close the game and the launcher and start again). With DirectX 8 the game's own menus can show behind Mistglass's.

Seeing the game's own menus as well as Mistglass? Check the renderer first. If it's already DirectX 12 or 11, your VanaCore may be too old to hide them: update it, then start the game again.

Turn off other add-ons that replace the same windows, such as YunaUI or XIUI.

## Install

1. Download `mistglass-0.44.0.zip` from [Releases](../../releases) and unzip it.
2. Put the `mistglass` folder in `Ashita\addons` inside your XI: Forever Offline folder, so you have `Ashita\addons\mistglass\mistglass.lua`.
3. In the game, type `/addon load mistglass`.

To load it every time, close the launcher, open `config.json` in the XI: Forever Offline folder and add this line (if `vanacore_extra` is already there, add the text to its list):

```json
"vanacore_extra": ["/addon load mistglass"],
```

## Updates

From 0.8.0 on, Mistglass looks for a new version on GitHub when it loads, and shows a small window if there is one. Nothing is installed until you click **Update now** (or type `/mist update`). It fetches only the files that changed, and your settings stay. You can turn this off under `/mist` > Updates.

Coming from 0.7.0? Install 0.8.0 by hand this once: put the new `mistglass` folder over the old one.

## Commands

| | |
|---|---|
| `/mist` | Settings |
| `/mist edit` | Move pieces by dragging, resize them by their corners or with the wheel |
| `/mist skin ffxiv` | Change the skin (also `glass`, `dynamis`, `bastok`, `shadow`, `parchment`, `wyrmking`, `sky`, `cathedral`, `startree`) |
| `/mist font inter` | Change the font, or the text size with a number from 80 to 150, like `/mist font 120` |
| `/mist layout ffxiv` | Every piece where FFXIV has it; `/mist layout back` brings your own layout back |
| `/mist party` | Turn a piece on or off (also `target`, `status`, `map`, `chat`, `menu`, `cast`, `xp`, `cooldowns`, `skillchains`, `monster`, `dps`, `enmity`, `dynamis`, `portrait`, `radio`, `loot`, `hotbar`, `bag`, `gil`, `helpline`, `macros`, `balloon`) |
| `/mist balloon` | What NPCs say, in a window of its own in the middle of the screen, on or off |
| `/mist speak` | Quests and missions read aloud, on or off (needs the Mistglass Voices download) |
| `/mist auto` | The next line comes by itself in quests, missions and cutscenes, on or off |
| `/mist help` | List every command |
| `/mist keys` | Pick keys for menus and set up Tab. In a macro: `/mist open equipment`, `/mist tab`, `/mist tab back` |
| `/mist welcome` | The first choices again: skin, layout, hotbar |
| `/mist crossbar` | The controller's cross hotbar, on or off. `/mist crossbar save Raid`, `load`, `delete`, `undo` and `list` work as for the hotbar |
| `/mist hotbar save Raid` | Save the hotbar you have now as a setup called Raid. `load`, `delete` and a name, `undo` and `list` work too |
| `/mist split battle` | A second chat window for battle lines (also `linkshell`, `party`, `tells`); `/mist split off` puts it away |
| `/mist dps reset` | Start the damage count over |
| `/mist prestige` | The prestige page (on a server with the Prestige add-on) |
| `/mist merits` | Switches between earning EXP and merit points (level 75 job, needs the Limit Breaker key item) |
| `/mist new` | What changed in the newest versions |
| `/mist share` | Give or get a share code |
| `/mist summary` | The summary of your last Boss Rush or dungeon run |
| `/mist pin Good camp` | Puts a pin where you stand. `/mist pin off` takes the nearest away, `/mist pin name NOTE` renames it, `/mist pins` lists them |
| `/mist nms list` | The monsters with a timer. `/mist nms clear` takes them all off, `/mist nms` hides or shows the list |
| `/mist watch Beehive Chip 12` | Counts an item. `/mist watch low Shihei 30` warns you, `/mist watch off NAME`, `list` and `clear` |
| `/mist buffs`, `/mist session` | Turns that piece on or off. `/mist session reset` starts counting again |
| `/mist sets` | Your gear sets for this job. `/mist set NAME` puts one on, `/mist set save NAME` saves what you wear, `/mist set list` names them |
| `/mist outfits` | Your outfits. `/mist outfit NAME` wears one, `/mist outfit off` shows your real gear; `list` and `save NAME` work too |
| `/mist squad` | The squad page (on an XI: Forever Offline server) |
| `/mist update` | Look for a new version, or install the one it found |
| `/mist record` | Start or stop writing down the game's window layouts to a file on your PC (`VanaCore\settings\addons\mistglass\recording.txt`), for a problem report. It includes names, items and gil the windows showed |
| `/mist reset` | Everything back to how it started |

## Good to know

- The auction house opens in one window when you talk to a counter, or with `/mist ah`: search by name, stock, past prices, bidding, selling and your listings. The idea is from CatsEyeXI's auction house add-on by Carver; the code here is its own. The game's own is one switch away under `/mist` > Menus and shops.
- On a server with the Prestige add-on: stars by your name for the jobs you've prestiged, and a page of every job's rank, bonus and capstone with `/mist prestige`. With Prestige 0.9.0 or newer it shows your job groups too. Its idea is from CatsEyeXI's prestige stars.
- On an XI: Forever Offline server: a squad page with `/mist squad`, or Squad in the main menu. Call and dismiss squad mates, see their levels, EXP, stats and spells, change or lock their gear, switch, make and edit their gambits (one mate's or everyone's at once), and spend a recruited mate's merit points while it's with you.
- These stay the game's own: the equipment set editor and typing a delivery's recipient. The big maps are your own, in a glass frame.
- The gardening and furniture layout menus are drawn from the game's own menu files and haven't been tried in the game yet.
- Shops, trades, delivery and NPC choices can be given back to the game under `/mist` > Menus and shops.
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
