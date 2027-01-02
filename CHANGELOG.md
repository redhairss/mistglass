# Changelog

## 0.44.0 (1 January 2027)

- New: Ex gear for your squad mates. The game's trade window won't offer an Ex item to the newer squad mates, because it sees them as player characters. In a trade with your own squad mate, Mistglass now offers Ex gear (like the costume pieces from golden caskets) for you when you choose it, and the server decides. A line under the list says what can go, and why something wasn't taken
- In that trade, what can't be given is grey, with the reason. That goes for Ciphers too: only Classic squad mates can use those
- Trades with other players are as they were. Its switch is in `/mist`, Menus and shops. On XI: Forever Offline

## 0.43.0 (1 January 2027)

- New: your own pins on the maps, with a note and one of six colours. Put one down with `/mist pin Good camp`, from My pins on the full map, or with a right click on the full map. They show on the minimap and the full map. With the Wayfarer add-on, Lead me there takes you back to one from anywhere
- New: NM timers. When a notorious monster falls near you, a small list shows the earliest it can be back, and the latest. The times are the server's own, for 539 of them. Some take the place of an ordinary monster: for those you see when they can be back at all, and after that it's luck. Monsters you call with an item have no timer
- New: an automaton panel for puppetmasters: its HP, MP and TP, your maneuvers with their time left, and the overload chance the server gave at your last maneuver. That chance falls while you wait, but the server doesn't say how far, so the panel doesn't guess. It only shows while an automaton is out
- New: marks while you sell to a shop. Each item in your list gets a warning if a quest, a gear set, an outfit or your item watch needs it, if you wear it, or if it's Rare or Ex. It gets a tick if nothing Mistglass knows of needs it, and no mark where that can't be told, like for gear. The line below says why. What quests need comes from the Wayfarer add-on, 1.16.0 or newer. It never sells anything by itself
- Pins work with a controller too: pick the spot with the D-pad or the right stick, and pick a ready name and colour from a list. For your own words, use `/mist`, Map, My pins, or `/mist pin name` and the note
- NM timers stay when you log out. On a server on your own PC they stop while you are out of the game, as the server's own do. `/mist nms list` shows them all
- All four have a switch in `/mist`

## 0.42.3 (1 January 2027)

- New: many more places of quests and missions on the maps and in the Quest places list, like the ???, doors, monuments and tracks a quest sends you to. They come from going over every quest with the Wayfarer add-on

## 0.42.2 (1 January 2027)

- New: the auction house shows Rare and Ex beside an item's name, in the list and on the item's card

## 0.42.1 (1 January 2027)

- New: with a controller, the right stick moves Mistglass's full map whenever it is open. Left and right on the D-pad still zoom, and the camera stays still until you close the map
- It follows the camera stick in the game's own controller settings, for PlayStation and Xbox controllers

## 0.42.0 (31 December 2026)

- New: the maps mark the places of every quest and mission you have open: who to see, what to examine, where a fight is. On the minimap, and on Mistglass's full map
- New: Quest places, on the full map. A list of what you have open; pick one to see all of its places in any area, and pick a place to go there on the map. Where every place gives its own key item, like the seven headstones, the ones you have done are ticked
- New: Lead me there. With the Wayfarer add-on (1.14.0 or newer), pick a place, or the nearest one left, and you get the areas to go through in order, the way drawn on both maps, an arrow and a line on the ground. Places that are only reached through a cave next door are led to through that cave
- New: ways out with the name of the area they lead to, home points, Survival Guides, outposts, chocobos, shops, guilds, delivery and auction houses. Choose what shows with What it shows
- New: the full map can use the game's own map pictures, map packs included, one level at a time
- New: map squares on Mistglass's own pictures, so the (H-6) in a guide is easy to find. Only in areas with a single map
- The full map is off until you turn it on: `/mist`, Map, Our full map

## 0.41.2 (31 December 2026)

- Fixed: your mounts were missing from the Abilities list. They have their own category now, Mounts, with the time until you can call one again
- New: mounts can be put on the hotbar and in macros, from the same list

## 0.41.1 (31 December 2026)

- New: the radio pauses when a cutscene begins, so you hear the cutscene and its own music, and goes on by itself afterwards
- Talking to an ordinary NPC doesn't stop it. Want the radio during a cutscene anyway? Press play, or turn this off in `/mist`, More, Radio

## 0.41.0 (31 December 2026)

- New: job groups on the prestige page, for the Prestige mod 0.9.0 or newer. Each group shows its step, what it gives you now, and what the next step needs. The group of the job you picked lights up
- New: a banner when a group reaches a new step, right after the one for your new rank
- With an older Prestige the page looks the same as before

## 0.40.0 (30 December 2026)

- New: missing buffs. Pick the buffs you want on each job, and one that is missing or about to run out shows on your screen. `/mist`, You, Missing buffs
- New: a summary after every Boss Rush and dungeon run: your time, who fell, everyone's share of the damage and what you got. One button copies it for Discord. `/mist summary` shows the last one again
- New: item watch. Counts what you farm, like Beehive Chip 7 / 12, and warns you when ammo or tools run low. `/mist watch Beehive Chip 12`
- New: this session. EXP, gil and items since you logged in, and how long the next level takes. Off until you turn it on with `/mist session`
- New: share codes. Give your layout, a hotbar setup or a gear set to somebody else as a code. `/mist share`
- New: a What's new page in `/mist`, or `/mist new`. After an update one line in the chat tells you about it
- Commands in somebody else's hotbar are shown to you before you save it

## 0.39.0 (30 December 2026)

- New: boss timers, for the Boss Rush and Dungeons mods. Every trick with a clock gets a bar that runs down: how long you have to stun, how long a guard or ward stays up, when helpers leave, how long the boss is tired
- New: in the dungeons it also says what the boss does next and at which part of its health, on Normal, Heroic and Mythic
- They have their own page in `/mist`, Battle, Boss timers, and can be moved, resized or turned off
- New: the narrator knows the moves of the bosses in the three newest dungeons, in all ten voices

## 0.38.0 (30 December 2026)

- New: voices for quests and missions. Every line is read aloud, with a voice for each race. This is optional and needs a separate free download, Mistglass Voices. Without it Mistglass works the same
- New: auto-advance. In quests, missions and cutscenes the next line comes by itself: when the voice is done, or after long enough to read. It never answers a question for you. No download needed. `/mist auto`
- Both are off until you turn them on, in `/mist`, Chat, NPC speech

## 0.37.0 (30 December 2026)

- New: three looks for the NPC speech window. Speech bubble (cream paper, dark letters), Cinematic (a soft dark fade with a thin gold line) and Retro blue (a pixel box with a white edge). Pick one in `/mist`, Chat, NPC speech, under Window style
- "Match my skin" is still the one you start with, so nothing changes until you pick another

## 0.36.0 (30 December 2026)

- New: NPC speech. What an NPC says shows in a window of its own in the middle of the screen, with their name, letters that appear as they talk, and items and key items in colour. Your Confirm button goes to the next line, as always. It works in cutscenes too
- Off until you turn it on with `/mist balloon`, or in `/mist`, Chat, NPC speech. There you can also set the letter size and speed, keep these lines out of the chat, and hide the chat in cutscenes
- It can show the NPC's face if you have pictures of them: the ones in the Balloon add-on's folder, or your own in `VanaCore\settings\addons\mistglass\npcs`. None come with Mistglass
- The idea is from the Balloon add-on by Hando, Yuki, Ghosty and onimitch

## 0.35.1 (30 December 2026)

- Fixed: after logging out by hand, the hotbar, party list and chat stayed on the title screen

## 0.35.0 (29 December 2026)

- The narrator below only works with the Boss Rush mod and the Dungeons mod. It was built for those two and speaks in their fights only: the server you play on needs Boss Rush, Dungeons or both installed. Without them everything else in Mistglass works as before
- New: a narrator that calls out what a boss does in Boss Rush and Dungeons, and what to do about it: stun it, use magic, heal the tank, helpers coming and about 40 more. It also says the names of the boss's moves
- Ten voices to pick from: moogle, Tarutaru, Galka, Mithra, Elvaan, goblin, dark lord, announcer, grumpy moogle and a calm lady
- Off until you turn it on with `/mist voice` or in `/mist`, Battle, Boss Rush, Dungeons. It has a volume of its own, the radio plays on, and `/mist voice warnings` leaves out the names of moves

## 0.34.0 (29 December 2026)

- New: a card with what your gear does. On the equipment screen, point at a piece or move to it with the keys or controller, and its level, jobs, stats and augments show beside it. It works on what you wear and on the pieces you can change to
- New: point at another piece in that list and the card also shows what would change if you wore it
- New: the same card in your gear sets. Turn it off in `/mist`, Command menu, "What your gear does"
- The stats come from your own game's files, so items your server changed show its own text

## 0.33.0 (29 December 2026)

- New: banners for Boss Rush's Heroic and Mythic fights: what a boss changes at half health, who it turns on, its last stand, and what to do about it (Boss Rush 0.18.0 or newer)
- New: the prestige page shows Time Mage from the Kingdom of Altonis mod (Prestige 0.7.0 or newer). Without Altonis the page looks the same as before

## 0.32.0 (29 December 2026)

- New: gear sets. Save what you wear under a name and put all of it back on in one go. Each job has its own sets, up to 20. Open them with the Gear sets button on the equipment screen or `/mist sets`
- New: swap in a fight with `/mist set NAME` in a macro, or right click a hotbar box and pick Gear sets. Pieces you already wear aren't sent again, so a set with the same weapon keeps your TP
- New: change any piece of a set and see what it does to your numbers. A slot can also be left as it is. One set for each job can go on by itself when you change to that job
- If a piece isn't with you or your level is too low, Mistglass names it and puts the rest on
- On a server with auto-gear, the slots of a set you put on are locked, so auto-gear leaves them alone. "Auto-gear's choice" at the top of the list unlocks them all

## 0.31.0 (29 December 2026)

- New: banners for the Dungeons mod (coming soon), like the ones for Boss Rush: the next fight and the way to it, what to do about each boss's tricks, and at the end your time and the coins you earned. Turn them off in `/mist` with the Boss Rush banners
- New: `/mist merits` switches between earning EXP and merit points on a level 75 job. The EXP bar shows which one you're on
- Changed: enemies that a server mod adds, like the ones in Boss Rush, should show as red dots on the minimap, drawn on top of your own marker. Not checked in every fight yet: tell me if you still miss some
- Fixed: characters that a server mod adds were missing from the map's list of people nearby

## 0.30.0 (29 December 2026)

- New: in a cutscene the party list, minimap, hotbars and everything else step aside until it ends. The chat and questions stay, so you can follow the story. Talking to an NPC hides nothing. Turn it off in `/mist` > Home: "Hide it all in cutscenes"
- Fixed: the question at your Mog House door ("Which area do you want to exit to?") was still in the game's own window. It's in Mistglass's look now

## 0.29.0 (28 December 2026)

- The Prestige page shows Dancer, Scholar, Geomancer and Rune Fencer on a server that has them switched on (Forever v0.5.10 with Prestige 0.5.0). Without them it looks the same as before

## 0.28.0 (28 December 2026)

- New: open menus with a key of your own, like C for Equipment, I for Items and M for the map. 17 things to choose from. The same key closes it again. Pick them in `/mist` > Keys and Tab, or type `/mist keys`. No key is taken until you pick one
- New: Tab picks targets in your order: the nearest enemy first, then chests, then the rest, or however you set it. Shift+Tab goes back. Turn it on in `/mist` > Keys and Tab
- New: healers get their own Tab order: your party first, whoever has the least HP on top, then enemies. You choose which jobs count as healers
- New: for macros: `/mist open equipment`, `/mist tab` and `/mist tab back`

## 0.27.0 (28 December 2026)

- New: pick your font. Ten easy-to-read ones, each shown in its own letters: `/mist` > Skins > Font, or `/mist font` and a name. The font you know stays until you pick another
- New: text size, from 80% to 150%, for all the words in Mistglass: the same place, or `/mist font 120`. Numbers in tight places, like the party's HP and the status timers, shrink to fit
- New: Secret Code, a joke font that turns letters into little pictures. Numbers stay readable. `/mist font mistglass` brings you back
- Fixed: a long item name could run into its number in the loot messages

## 0.26.1 (28 December 2026)

- Fixed: after you used an item, spell or ability, the command menu went back to its first row (Chat) every time. It now opens where you were, so using many items in a row is just pressing confirm. It lasts half a minute, on the same target: a new enemy still starts on Attack
- Fixed: when you used the last of a stack, the item list jumped to the top. It now stays where it was
- You can turn it off in `/mist` > Menus and shops: "Remember your place"

## 0.26.0 (28 December 2026)

- New: a cross hotbar for controllers, like FFXIV's. Hold L2 or R2 and press the D-pad or a button. Both together give eight more. Turn it on with `/mist crossbar`
- New: up to four sets. While you hold L2 or R2, press L1 or R1 to switch
- New: fill it with only the controller. Press an empty box and pick a spell, ability, item, macro or command. To change one, hold L2 or R2, press Create (Share, Back), then the box
- New: it has a frame in every skin, and the side you hold glows in the skin's color
- New: saved setups work for it too: `/mist crossbar save Raid` and `/mist crossbar load Raid`, or in its settings
- New: copy your macros over in one go: open an empty bar's box and pick "Fill the bar from my macros"
- Good to know: while it is on, L2 and R2 no longer open the macros. Ctrl and Alt on a keyboard still do. You can use L1 and R1 instead, in `/mist` > Hotbar > Cross hotbar

## 0.25.0 (28 December 2026)

- New: outfits. Look the way you want, whatever you wear. Save outfits with names and change any piece while you see yourself in it. Open it with the Outfits button on the equipment screen, or `/mist outfits`
- New: give a job its own outfit and it goes on when you change to that job. Other jobs keep the outfit you had on. You can turn that off in `/mist` > Outfits
- New: `/mist outfit NAME` wears an outfit from a macro, `/mist outfit off` shows your real gear
- Good to know: outfits use the game's own Style Lock. You can only show pieces you own that one of your jobs can wear, and a weapon can only look like another one of its kind

## 0.24.0 (28 December 2026)

- New: use the party list with the mouse. Click someone to target them, right click for more: target what they fight, follow, check or send a tell. You can turn it off in `/mist` > Party
- New: name and rename your hotbar setups right in the window, in `/mist` > Hotbar. No command needed
- New: the first time you use Mistglass, a welcome window lets you pick a skin, a layout and the hotbar. `/mist welcome` brings it back
- Fixed: the item search behind shops, the auction house and loot did too much at once and filled VanaCore's log. It now does a little each frame
- Changed: `/mist help` lists the commands. To switch the help line, type `/mist helpline`
- Fixed: the game's own menu could show for a moment after you changed a setting
- Switching a piece off now says how to get it back

## 0.23.0 (28 December 2026)

- Fixed: the hotbar was empty after an update or a restart. Your boxes were still saved but weren't found again. They come back with this version, and each job keeps its own bar
- New: saved hotbar setups. Save the bar you have under a name and use it on any job, copy another job's bar, or undo. In `/mist` > Hotbar, or `/mist hotbar save Raid` and `/mist hotbar load Raid`
- New: point at a status icon to see its name, what it does and how long it lasts. It works on your own icons and in the party list
- Fixed: chests and NPCs showed the same line two or three times when another add-on puts the time in front, like `[3:14:21am]`
- Fixed: no dialogue in cutscenes when add-ons are hidden during them. The game's own chat and questions now come back until the cutscene ends

## 0.22.0 (28 December 2026)

- New in the radio: make your own albums. A folder of MP3s inside `VanaCore\settings\addons\mistglass\music` becomes an album with that folder's name, with its own switch in `/mist` > Radio. Name songs `Artist - Title.mp3` and the player shows both

## 0.21.1 (28 December 2026)

- Fixed: parts of the settings window that couldn't be clicked, like the skins on the right, Home or Move everything. It happened when VanaCore had scaled or moved the add-on's windows. Clicks now land where you see the button, in every Mistglass window
- Fixed: the hotbar's decorated frame no longer lies over the pieces beside it

## 0.21.0 (28 December 2026)

- New settings window: `/mist` opens pages in a list on the left, with switches, sliders and pictures of the skins on the right. It wears the skin you picked. Type a word like "timer" in its search box and change what it finds right there. Every option from before is still there
- "Move everything" resizes too: drag a corner of a piece to make it bigger or smaller, or a side of a chat window for its width or height. A small bar has Undo, the grid, the size of everything and Done. The sliders and the mouse wheel still work
- New skin: FFXIV style. Slim glowing bars, wide numbers, job squares in the party list, a bronze minimap ring and dark windows with a thin gold edge. Your portrait stays. `/mist skin ffxiv`
- "FFXIV layout" puts every piece where FFXIV has it, and "Back to my own layout" brings yours back. Also `/mist layout ffxiv` and `/mist layout back`
- The hotbar has a decorated tray in every skin, for any number of bars and boxes. It can be turned off
- Gil is a piece of its own: move it, resize it or turn it off. Until you move it, it stays under the portrait. `/mist gil`
- The portrait can be hidden: only slim HP, MP and TP bars are left, in any skin

## 0.20.0 (27 December 2026)

- New: a hotbar for keyboard and mouse. Right click a box and pick a spell, ability, item, macro or command, then click it or press its key. The first bar has the keys 1 to =, and any box can have another key.
- The hotbar shows cooldowns, dims what you can't use right now, and counts your items. Drag a box onto another to swap them. Each job has its own bar, up to three bars of 12, and it can be locked.
- New: bag space. A number and a small square for each place show how full your inventory is. It turns yellow when it's nearly full and red when it is.
- Play with a controller? `/mist hotbar` turns the hotbar off. An empty box never takes a key, and keys you've bound yourself stay yours.
- `/mist bag` turns the bag counter off, and `/mist edit` moves both.

## 0.19.0 (27 December 2026)

- New: on a server with the Boss Rush add-on, the Relic Marks you earn pop up after each boss, with how many you have now.
- New: when a Boss Rush run ends, a banner shows all the Relic Marks it paid, bonuses included, and how many you have. A run you lose shows what you earned too.
- New: Battle Marks pop up the same way, on a server that pays them.
- The pop-ups can be turned off in `/mist` under Loot. The banner goes with the Boss Rush banners.

## 0.18.0 (27 December 2026)

- New: a loot pop-up. Items, gil and key items you get show for a few seconds in the lower middle of the screen, so you don't have to read the chat. The same item again adds to its number. `/mist loot` turns it off.
- New: a second chat window, to keep battle, linkshell, party or tells apart from the rest. Type `/mist split battle` (or `linkshell`, `party`, `tells`), and `/mist split off` for one window again. Any other mix can be picked in `/mist`.
- New: the Mog House moogle's menu and its list of storage places are in Mistglass style, and your storage and your bag stand side by side.
- Fixed: gil in the delivery box, such as what the auction house sends, said "Empty". It shows how much it is now.
- The gardening and furniture layout menus are in Mistglass style too, but nobody has tried those in the game yet. Tell me if one looks wrong.

## 0.17.1 (27 December 2026)

- Fixed: something an NPC said could show up two or three times in the chat. It shows once now, and talking to the same NPC again still shows the line again.

## 0.17.0 (26 December 2026)

- New: four painted skins with shapes of their own. Wyrmking (a dragon round the minimap, horns, claws, spikes), Sky Temple (marble columns, wings, golden suns), Sunken Cathedral (spires and stained glass) and Star Tree (branches, flowers, mushrooms and a tree on the party window). Pick one at the top of `/mist`, or type `/mist skin` and its name.
- Their horns, wings and spires stand out past the windows. The portrait and the minimap move a little when they would leave the screen.

## 0.16.2 (26 December 2026)

- Faster: a spell, ability or weapon skill you pick from the Mistglass lists goes off right away when it's for your target or yourself. Before, it waited for the menu to close first. Where you still choose somebody, it waits as before.
- New: banners for Boss Rush, a server add-on of mine that isn't out yet. They show the next boss, the blessing that was picked, what to do about a boss's tricks ("Stun it now!") and the names of its special moves, right above your target bar. On any other server you won't see them. They can be turned off in `/mist`.
- The VanaCore log has a "mistglass timing" line for each pick, to help find out where a delay comes from.

## 0.15.1 (25 December 2026)

Found by Errol, thank you!

- Fixed: typing a macro's name or line stopped after one letter. The auction house search and the squad's text boxes had the same fault.
- Fixed: while the macro editor is open, keys and pad buttons no longer reach the game, so you don't walk off and no menu moves behind it. The sticks still work.
- Fixed: Craft Skills and Profile are now as tall as their text.
- Changed: using an item opens its box to the right of your bag, so the list stays where it is.
- Changed: the list of equipment sets and what you can do with one are in Mistglass style. Picking the gear for a set is still the game's own window, and nothing of Mistglass covers it now.
- Changed: Help Desk is the game's own window again, because its cursor couldn't be followed.

## 0.15.0 (25 December 2026)

- New: skins. Dynamis, Bastok, Shadow Lord and Old Parchment change the frames, bars, panels and text colours. Blue glass is still the one you start with.
- Pick one with the buttons at the top of `/mist`, or type `/mist skin` and a name. It changes right away.
- Your own place, size and settings for every piece stay as they are. Icons and the engraved maps look the same in every skin.

## 0.14.3 (25 December 2026)

- Items: the list stays where it is while you go through it. Before, it moved up and down with the length of each item's description. (Thanks to Errol.)
- If VanaCore draws with DirectX 8, Mistglass says so in the chat and how to change it. With DirectX 8 the game's own menus can show behind Mistglass's.
- Minimap settings: Mistglass's own maps, for the minimap and for the full map, are now two switches side by side at the top of the Minimap tab.

## 0.14.2 (25 December 2026)

- If your VanaCore is too old to hide the game's own windows, Mistglass now says so in the chat, with your version, and asks you to update it. Before, you got both sets of windows and no reason why.

## 0.14.1 (25 December 2026)

- Dynamis: a new piece that shows inside Dynamis. How much time is left, how much can still be added, and every monster that adds time, with its map square and a check mark once it's down. It needs a server that runs the small file `server/mistglass_dynamis.lua`. `/mist dynamis` turns it on or off.
- Squad: Everyone's gambits is easier to use. Every squad mate has a Choose set button that lists all of the saved sets for their job. The buttons at the top (Leveling, BCNM and so on) fill in everyone at once, and nothing changes until you press Use these.
- Squad: when somebody's job has no set for what you picked, Everyone's gambits says so. On a server that can change your squad's jobs, it also shows the squads that fit, and changes jobs, gambits and gear for you.

## 0.14.0 (25 December 2026)

- Monster info, under your target: its level, whether it attacks and how it notices you, if it links, what it's weak to, what it resists and what never works on it. This does what the MobDB add-on's window does, so you can turn that one off. Keep its folder, because the monster data is read from there.
- Damage: what everyone in your party does in a fight, per second and in all, with pets counted for their owner. `/mist dps reset` starts over. Damage over time can't be counted.
- Enmity: who the monster last went for. With the small server file in `server/`, how much it wants each of you, and a warning when you get close to the top.
- Squad: in Everyone's gambits you can now change the set each squad mate gets, to any saved set for their job, before you use them.

## 0.13.1 (25 December 2026)

- Radio: the songs come in a new order each time you start the game. Before, the shuffle gave the same order every time.

## 0.13.0 (25 December 2026)

- Squad: a new page for your squad mates, on an XI: Forever Offline server. See who is with you, who is away and when they can be called again, with each one's jobs and EXP. Open it with `/mist squad` or Squad in the main menu.
- Call or dismiss one squad mate, or everyone.
- Spend a recruited squad mate's merit points in the game. It asks twice, because spent points are never given back, and it tells you when your squad is using your merits instead.
- Each mate's stats, gear and spells: HP, MP and TP, attack, accuracy and the rest, every job's level, what they wear, and what they can cast and use.
- Change a mate's gear: pick a slot, then a piece from what they can wear, and press Apply changes. Pieces in your own inventory that would fit are listed too; giving one to your squad asks twice.
- A padlock on each of a mate's gear slots. Lock one so auto-equip leaves it alone, or unlock it so auto-equip chooses again.
- Each mate's gambits: the rule sets saved for its job, what each set does in plain words, and which one is in use. Switch to another set and press Apply changes.
- Make and change rule sets right there: add, move, switch off or remove rules, and pick what to do, to whom and when from lists of what that mate can use. A set the server keeps as it is becomes a copy of your own. After saving, the page reads the set back to check it.
- Everyone's gambits: switch everybody who is with you in one press, to Leveling, BCNM or whatever your sets are for. It goes by the end of a set's name: "PLD Tank - Leveling" is for Leveling.
- Rules a mate can't use right now, or that this server never uses, are marked.
- Share codes: copy a set as a code, or make a set from one you copied. They're the same codes the Gambits add-on uses, and need its folder to be there.

## 0.12.0 (24 December 2026)

- Radio: a new piece that shuffles the VanaSync albums on your computer, inside the game, with no browser window. Back, play or pause, next, and volume; or `/mist radio play`, `pause`, `next`, `back`.
- The game's own music goes silent while the radio plays and comes back when you pause it or turn it off.
- Pick the albums under `/mist` > Radio. Your own MP3s can join in: put them in `VanaCore\settings\addons\mistglass\music`.
- If you only use VanaSync for its radio, you can turn its add-on off in the launcher, and its browser window stays closed. Its battle, fishing and Mog House music need that add-on.

## 0.11.0 (24 December 2026)

- Skillchains: a new piece under your target while a skillchain is open on it. It shows what opened it, how long to wait, when to go and how long is left.
- Your own weapon skills that continue the chain are listed with what each one makes, the biggest first. They're grey until you have 1000 TP.
- After a skillchain: its level and the elements to Magic Burst with.
- Everybody's weapon skills count, squad mates and Trusts included. Move it with `/mist edit`, turn it off with `/mist skillchains`; more under `/mist` > Skillchains.

## 0.10.0 (24 December 2026)

- Portrait: the top left corner now has your portrait, name, jobs, and HP, MP and TP bars, in place of the game's small HP window.
- Use your own picture: `/mist` > Portrait > Use my own picture. PNG, JPG or BMP, with zoom and position. It stays on your computer; other players don't see it. Eight ready-made portraits are included.
- Your gil, under the TP bar.
- Status icons nobody had moved now sit below the portrait. `/mist edit` moves everything, and `/mist portrait` turns the portrait off and brings the game's own window back.

## 0.9.4 (24 December 2026)

- Cooldowns: a new piece on the screen lists the abilities and spells you've used that aren't ready yet, soonest first, with the time left and a bar. It says "Ready" for a moment when one is back. Move it with `/mist edit`; how many, Trust spells and more are under `/mist` > Cooldowns.
- Trading with an NPC: items that don't stack no longer show as Empty.
- Works with Wayfarer: its tracker and arrow make room while the equipment screen is open.
- On a server with auto-gear and its gear locks: a padlock on each slot of the equipment screen. Other servers show nothing new.

## 0.9.3 (22 December 2026)

- Items a server made itself (not in VanaCore's item tables) now show everywhere: in the equip screen's lists, with their icons, names and descriptions. XI: Forever's own Forever gear is one of them.

## 0.9.2 (22 December 2026)

- Prestige page: the chosen job's record (when it reached its rank, its best run, and how long the run you're on has taken so far). Needs Prestige 0.3.0 on the server.
- A banner when you finish a prestige run: the job is back to 75, with the run's time.

## 0.9.1 (22 December 2026)

- Prestige stars sit in a row under your name instead of beside it.

## 0.9.0 (22 December 2026)

- Prestige, on a server with the Prestige add-on: stars by your name for the jobs you've prestiged, a page with every job's level, rank, bonus and capstone and what the next rank needs (`/mist prestige`), and a banner when you reach a new rank. Mistglass asks the server only once it knows the server answers, and its answers never show in your chat. The stars can be turned off under `/mist` > General.

## 0.8.2 (21 December 2026)

- Under the minimap: your map square, like (G-8), Vana'diel's day and time, and the weather, each with its element's icon. Each can be turned off in the Minimap settings, and your own computer's time can be added.

## 0.8.1 (21 December 2026)

- The chat log in glass when you open it: a gold edge shows it's selected, with what the keys do, and confirm opens it in full. Up and Down scroll, Left and Right change tab.
- Picking a status icon shows which one you're on, with its name.
- The chat keeps the last 1,000 lines, up from 500.

## 0.8.0 (21 December 2026)

- A message in the game when a new version is out, with a button that installs it.
- Updates fetch only the files that changed and keep your settings.
- Shops, trades with people and NPCs, the delivery box, the Moogle's menus and NPC choices in glass, with item pictures and a clear amount picker.
- The minimap shows the game's own maps, map packs included, in a slim ring.
- The macro bar shows which macro you're on.
- An auction house of its own: search every item by name, see what's for sale and what it last sold for, bid, sell from your bag and take your listings down, all in one window. Opens at a counter or with `/mist ah`.
- Selection bars sit straight on what's chosen, and Yes and No stand in the middle.
- The big map gets a glass frame and keeps the maps your game has, map packs included. Mistglass's own maps, with zoom, are an option.
- `/mist update` looks for a new version. The check can be turned off under `/mist` > General.

## 0.7.0 (21 December 2026)

First public version.

- Party list, target, status icons, minimap, chat, command menu, help line, cast bar, XP bar and macro bar in blue glass.
- Magic, Abilities, Items and Trust open beside the command menu.
- An equipment screen with your own character in the middle, a list of what you can wear, and what would change before you wear it.
- A macro editor: a whole page at once, with a picker that writes the lines for you.
- Status pages, the item bag, storage, quests, missions, key items, linkshells, party, search and Yes/No questions in glass.
- Shops and NPC choices in glass, off by default while they're being tried out.
- `/mist` for settings, `/mist edit` to move and resize everything.
- Minimaps take a sixth of the space they did.
