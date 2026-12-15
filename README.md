# Aimbot UI

An all-in-one interface addon suite for **World of Warcraft Forever** (interface 16001).

**Current version: 2.47.0**

Open it in game with `/aimbot` (or `/aui`). Every module has its own tab and its own on/off switch, and if one module hits a problem it reports in chat and the rest keep running.

## What's new in 2.47.0

- **New module: Item Level** (QoL group, on). Shows the item level of gear:
  - in **every item tooltip**: bags, bank, auction house, loot, vendors, quest rewards and chat links ("Item Level 66"). It's skipped if the tooltip already shows one.
  - on your **character sheet**: the number on each equipped item, plus your **average item level**.
  - on the **inspect window**: the same for the person you inspect.

  The numbers can be coloured by item quality, resized, and placed at the top, middle or bottom of each item. They follow the Game Font when that module is on. Open it with `/aimbot ilvl`. **New file:** close the game completely and start it again (a `/reload` won't load it).

## What's new in 2.46.8

- **Fixed a chat error** with Game Font's combat text: "error in Game Font combat text ... attempt to compare local 'done' (a secret boolean value)". The text itself already looked right; only the error message is gone. `/reload` is enough.

## What's new in 2.46.7

- **Lowercase shield and heal text, properly this time.** The game's combat text style carries a hidden "fixed height" setting, and that was what spread the lowercase letters out. The lowercase font now goes on without it. Critical heals keep the game's font. `/reload` is enough.

## What's new in 2.46.6

- **Fixed: shield text disappeared completely.** With 2.46.5 the "absorb" text from Ice Barrier didn't show at all. The game's own text is now only hidden once Aimbot UI's lowercase copy is confirmed on screen. If the copy can't be shown, the game's text appears as normal. Aimbot UI also records what happens to the last few combat lines (`/aimbot diag` shows them) so the lowercase version can be finished. `/reload` is enough.

## What's new in 2.46.5

- **Shield and heal text, third try.** The green "+856(absorb)" text was spread out again in 2.46.4. Aimbot UI now draws its own copy of each line in the lowercase font. The copy follows the game's line as it floats up and fades, and the game's copy is hidden. Critical heals still use the game's font. `/reload` is enough.

## What's new in 2.46.4

- **Fixed: unreadable green text over your character.** In 2.46.2 the shield and heal text ("+856(absorb)") was squashed into a dotted line. Each new line now gets the lowercase font at normal size. Critical heals keep the game's font. `/reload` is enough.

## What's new in 2.46.3

- Game Font's preview at the top of the tab now reads "aimbot from ascension". `/reload` is enough.

## What's new in 2.46.2

- **Shield and heal text is lowercase too.** The floating text over your character, such as "+856(absorb)" from a shield, now uses the lowercase font with normal letter spacing. Game Font → "Floating combat text too" (on). `/reload` is enough.

## What's new in 2.46.1

- **Game Font leaves floating combat text alone.** Text like "+856 (absorb)" over a shield came out with huge gaps between letters in the lowercase font. Combat numbers now keep the font from the Damage Font tab. `/reload` is enough.

## What's new in 2.46.0

- **New module: Game Font** (Style group, off until you turn it on). Puts one font on the whole interface: unit frames, quest tracker, chat, tooltips, menus and nameplates. It comes with two all-lowercase fonts, where every capital letter is drawn as a small one, like the streamer UIs: **Aimbot Lowercase** (bold, condensed) and **Aimbot Lowercase Alt** (narrower). Names above heads change too, after you log out to character select and back in. Both fonts also appear in the font lists of Details!, WeakAuras and other SharedMedia addons, and in the Aimbot UI window's own font setting. Open it with `/aimbot gamefont`. **New files:** close the game completely and start it again (a `/reload` won't load them).

## What's new in 2.45.8

- **Chat Mute stays off the game's system chat lines.** Its repeat filter there could taint the game's battleground summary code, which then fails every frame ("attempted to iterate a table that cannot be accessed while tainted") and keeps re-posting "N players have joined the battle." The same game bug can be set off by other addons that filter system chat. `/reload` is enough.

## What's new in 2.45.7

- **Urgent fix:** 2.45.6's battleground change caused a flood of "attempted to iterate a table that cannot be accessed while tainted" errors. It's removed. `/reload` is enough.

## What's new in 2.45.6

- **Battleground spam, take two.** Removing the repeated summary lines after they appeared didn't catch them in game. Now Chat Mute switches the game's battleground "N players have joined the battle" summary off at its source each time a battleground starts, so it can't loop. You'll see the single "X has joined the battle." lines instead. Option: Chat Mute → "Switch off the game's battleground summary" (on). `/reload` is enough.

## What's new in 2.45.5

- **Battleground chat spam fixed.** The game's own battleground summary ("12 players have joined the battle.", "X has left the battle.") keeps re-posting itself on Forever, straight into the chat window where chat filters can't reach it. Chat Mute now removes the repeats right after they appear and keeps one copy. Same toggle: Chat Mute → "Hide repeated game messages". `/reload` is enough.

## What's new in 2.45.4

- Chat Mute's recorder now also notes which game event adds each chat line, to track down the battleground spam. Nothing changes in game. `/reload` is enough.

## What's new in 2.45.3

- **Privacy: keep your own name above your head.** While private mode hides the names above friendly and enemy players, your own name now stays on (Privacy → Names → "Keep my own name above my head", on by default). It's the game's own name text, so it shows your real character name. `/reload` is enough.

## What's new in 2.45.2

- **Fixed:** the "script ran too long" error when you open the Aimbot UI window for the first time after logging in. The window now builds its pages over a few frames and opens a moment later. `/reload` is enough.

## What's new in 2.45.1

- Chat Mute quietly records where the battleground "players have joined / left the battle" lines come from, so the spam can be tracked down. Nothing changes in game. `/reload` is enough.

## What's new in 2.45.0

- **New module: Disenchant Values.** Hover any green, blue or purple weapon or armour piece (rings, necks, trinkets and cloaks too) to see what it disenchants into, with the chance of each result. With Auctionator installed it also shows each material's price, the expected disenchant value of the item, and whether disenchanting beats selling it to a vendor. Options: chances, prices, vendor comparison, Shift-only. **New file: restart the game** (a `/reload` won't pick it up).

## What's new in 2.44.3

- **Privacy: private mode is off by default.** It no longer switches itself on at every login and reload, so names stay visible unless you turn it on (the box in the Privacy tab, your key binding or `/aprivacy`). Want it on every time? Tick "Turn private mode on at every login / reload". `/reload` is enough.

## What's new in 2.44.2

- **Repeated game messages stopped in battlegrounds too.** Inside battlegrounds the game hides chat text from addons, so 2.44.1 couldn't tell the lines were repeats. Now a burst of those lines shows only the first 3; the rest are hidden until they stop for 3 seconds. Same toggle: Chat Mute → "Hide repeated game messages". `/reload` is enough.

## What's new in 2.44.1

- **Chat Mute hides repeated game messages.** Sometimes the game sends the same system line over and over, for example "X has left the battle." dozens of times a second after someone leaves a battleground. Now only the first one shows; the rest stay hidden until the stream stops for 10 seconds. Toggle and window: Chat Mute → "Hide repeated game messages". `/reload` is enough.

## What's new in 2.44.0

- **Damage meter: Details look.** A new look modelled on the Details! damage meter, now the default: flat bars with a faint light sheen, no borders between rows, a see-through black background and a dark title bar. Lorti Style → Damage meter → **Look** switches between Details and the Lorti look; **Background opacity** sets how see-through it is. `/reload` is enough.

## What's new in 2.43.1

- **Damage meter skin fixed.** The game's title bar and the dark background behind each bar now get the Lorti look too; 2.43.0 left them as they were. `/reload` is enough.

## What's new in 2.43.0

- **Lorti Style skins the game's damage meter.** The built-in damage meter gets the Lorti look in a dark version: a dark grey frame with a near-black edge, a near-black inside, a dark title bar, and every player row with a glossy class-coloured bar, a near-black background and a dark 1 px border. The text is left as the game draws it. Lorti Style → "Damage meter" has an on/off switch, a frame brightness slider and a glossy/flat bars switch. `/reload` is enough.

## What's new in 2.42.9

- **Fixed:** the "Attempt to access forbidden object from code tainted by an AddOn" error (hundreds of times) from Easy Frames' portrait aura icons (big defensives / crowd control / external defensives on the target and focus portrait). `/reload` is enough.

## What's new in 2.42.8

- **Lorti Style skins ItemRack's buttons.** ItemRack's slot buttons get the same look as your action buttons: black border, square-cropped icon, dark slot; ItemRack's red border is hidden. Toggle: Lorti Style → "Same look on ItemRack's buttons". Left alone if Masque is installed. `/reload` is enough.

## What's new in 2.42.7

- **Easy Frames: "Portrait position" slider** in the Bar heights section of the Player, Target and Focus pages. It moves the round portrait up or down, a pixel at a time, so you can line it up with the bars the way you like (0 = centred on the frame). The black fill beside the portrait also scales correctly now. `/reload` is enough.

## What's new in 2.42.6

- **Easy Frames bar heights: the gaps beside the portrait are filled in black.** The see-through corners above and below where the frame's box meets the round portrait ring are now dark. `/reload` is enough.

## What's new in 2.42.5

- **Easy Frames bar heights: the frame stays joined to the portrait.** With a taller health bar, the frame's top border no longer stops short of the round portrait ring (the gap you saw). The top, middle and bottom borders now run all the way to the ring at whatever height they end up, and the ring keeps its own shape. `/reload` is enough.

## What's new in 2.42.4

- **Easy Frames bar heights: only the health bar changes, and the portrait follows.** The mana (power) bar no longer moves: the health bar grows upward from where it sits, and the portrait (with its ring, mask, level number, level circle, skull and elite dragon) moves up to stay centred on the taller frame. `/reload` is enough.

## What's new in 2.42.3

- **Easy Frames bar heights stay lined up with the portrait:** the bars and the frame's box now grow evenly above and below the portrait's centre instead of only upward. `/reload` is enough.

## What's new in 2.42.2

- **Easy Frames bar heights: the frame now really grows with the bars.** 2.42.0 / 2.42.1 drew the stretched frame invisibly (it copied the faded original's transparency), so only the black border disappeared. `/reload` is enough.

## What's new in 2.42.0

- **Easy Frames bar heights move the frame too:** on the Player, Target and Focus frames the frame's box now grows with the bars (up with a taller health bar, down with a taller mana bar), while the round portrait ring keeps its shape. Pet and Boss frames: the bars only. `/reload` is enough.

## What's new in 2.41.1

- **Easy Frames bar heights:** a taller health bar now grows upward instead of down over the mana bar; mana bars grow downward. The frame art doesn't stretch (its round portrait ring would turn oval); to make a whole frame bigger use the game's Edit Mode. `/reload` is enough.

## What's new in 2.41.0

- **Presets:** General tab > Presets > "Use Aimbot's setup" (or `/aimbot preset`) gives you the author's whole Aimbot UI setup in one click: every module, the settings window's look and Easy Frames. It asks first, works like Import (your muted lists and Privacy name stay yours, logs and caches aren't touched, the window stays put) and offers a reload. Needs a full game restart (new file).

## What's new in 2.40.0

- **Easy Frames: bar heights.** A new "Bar heights" section on the Player, Target, Focus, Pet and Boss pages of the Easy Frames tab: health bar height and mana bar height (4 to 40), plus a button to go back to Easy Frames' own heights. Nothing changes until you move a slider. Easy Frames' frame art has fixed slots, so taller bars run past the border and shorter ones leave a gap. Party frames aren't included (they use the game's own bars). Needs a full game restart (new file).

## What's new in 2.39.3

- **Fixed the "AimbotUI tried to call the protected function SpellStopCasting()" error** when pressing Escape (2.39.0 to 2.39.2). The Easy Frames port re-assigned the game's popup list, which made Escape's popup / cast handling count as Aimbot UI's. `/reload` is enough.

## What's new in 2.39.2

- **Easy Frames: the target's mana bar is blue again.** Lorti Style's "Flat health and mana bar texture" repainted it flat white on every target change while Easy Frames was running (and then, correctly, didn't colour it). Lorti now leaves every bar Easy Frames owns alone. `/reload` is enough.

## What's new in 2.39.1

- **Easy Frames:** Frame Style no longer draws over Easy Frames' frames when its own switch is on (that was the grey mana bar, the round portrait and the "100% / number" bar text). Lorti's "Hide hit numbers" leaves Easy Frames' own hit indicator switch in charge.
- **Easy Frames tab:** every font option says what it is for ("Mana bar font size", "Font size of the player name"): in Easy Frames these were all just "Font style / Font family / Font size". `/reload` is enough.

## What's new in 2.39.0

- **New: Easy Frames tab** (Style group). Easy Frames by Mirmidonis, ported into Aimbot UI with the author's permission: coloured, restyled Player, Target, Focus, Pet, Party and Boss frames, with every Easy Frames setting on the tab (General, Player, Target, Focus, Pet, Party, Boss). Off until you turn it on; turning it on or off needs a `/reload`. While it runs, Frame Style is off and Lorti Style leaves those frames alone. If the standalone Easy Frames addon is still enabled, this one stays off (turn the standalone one off in the AddOns list). `/ef` opens the tab.
  - Left out: Easy Frames' "Limit the number of buffs and debuffs" (it works by writing fields of the game's Target / Focus frames), its Profiles page (Aimbot UI's profiles cover it) and its Language option (English only).

## What's new in 2.38.2

- **Memory clean-up:** Proc Glow, Range Alert, Party Death Alert and a shared helper no longer create throwaway data several times a second, so Aimbot UI makes far less garbage for Lua to clean up. Proc Glow's animation does no work at all while nothing is glowing.
- **Memory Cleaner** now saves its last 12 per-addon readings (and `/aimbot diag` lists the 10 biggest addons and how much each grew), so a leaking addon can be spotted after you log out. `/reload` is enough.

## What's new in 2.38.1

- **Toggle UI** now shows in the settings window's bottom bar (it was hidden for lack of room). `/reload` is enough.

## What's new in 2.38.0

- **New: Toggle UI** (settings window toolbar, or `/aimbot move`): unlocks every movable Aimbot UI frame at once so you can drag them; Lock puts every frame back to its own lock setting, keeping the new positions. `/reload` is enough.

## What's new in 2.37.6

- **Settings window:** the title sits in the centre of the title bar (General > Theme > "Window title position" for left). `/reload` is enough.

## What's new in 2.37.5

- **Settings window:** the "Aimbot UI" title is a vivid colour gradient (your theme's colours, purple to blue, and more; General > Theme > "Window title"). `/reload` is enough.

## What's new in 2.37.4

- **Proc Glow:** fixed an error that fired every frame in combat ("calling 'SetAlpha' on bad self"), which also fed BugGrabber's "too many errors" message. `/reload` is enough.

## What's new in 2.37.3

- **Settings window:** the side menu stays where it is when you click a category (it used to jump back to the top). `/reload` is enough.

## What's new in 2.37.2

- **Settings window:** a thin accent-coloured line runs from each section title to the right edge (General > Theme > "Line after section titles" to switch it off). `/reload` is enough.

## What's new in 2.37.1

- **Fix:** "error in Lorti Style: portraits ... secret keys" after leaving a group. Class portraits and class-coloured bars (Lorti Style, Skin, Frame Style) now wait while the game hides a unit's class. `/reload` is enough.

## What's new in 2.37.0

- **New: Error Filter** (QoL, on by default). Hides iMorph's recurring scrambled `[string ""]` errors before BugSack sees them, so no more error spam; real errors still show. New file: needs a full game restart.

## What's new in 2.36.5

- **Proc Glow:** Heating Up lights Pyroblast only at 3 stacks (Hot Streak still lights it right away). `/reload` is enough.

## What's new in 2.36.4

- **Proc Glow:** the proc ring keeps animating in combat (the game plays the animation now). `/reload` is enough.

## What's new in 2.36.3

- **Proc Glow:** real fix for the yellow pixel squares; buff procs glow again with the retail proc ring (no flash for buff procs, the game doesn't allow it). `/reload` is enough.

## What's new in 2.36.2

- **Proc Glow:** fixed dotted gold squares on the action bars (the old ants picture is laid out differently on Forever). Without the retail ring art it now uses the Simple glow. `/reload` is enough.

## What's new in 2.36.1

- **Proc Glow** now looks like the game's own proc glow: the modern ring running around the button with a flash when the proc comes up (or classic marching ants, or a small simple glow), in the game's gold, a custom colour or your class colour. `/reload` is enough.

## What's new in 2.36.0

- **New: Proc Glow** (Combat). Action buttons and their keybinds light up while a spell has a proc, for every class, in combat too: buff procs (Fingers of Frost, Hot Streak, Shadow Trance, The Art of War, Sudden Death...) through the game's own aura display, plus Overpower / Revenge / Riposte when they unlock. New files: needs a full game restart.

## What's new in 2.35.1

- **Proc Glow removed.** The module added in 2.35.0 is gone. Needs a full game restart.

## What's new in 2.35.0

- **New: Proc Glow** (Combat). Action buttons and their keybinds light up while a spell has a proc: the game's own proc alerts, Overpower / Revenge / Riposte after a dodge, block or parry, buff procs like Hot Streak, Shadow Trance or The Art of War, and your own "buff > spell" rules. New file: needs a full game restart.

## What's new in 2.34.1

- **Lorti Style:** the green / red strip behind the target's name no longer flashes when you pick a target. `/reload` is enough.

## What's new in 2.34.0

- **Settings window (Sharp style):** each tab's sections are tabs along the top of the page, one section at a time, instead of one long scrolling page. Switch back under General > Theme > Sections. `/reload` is enough.

## What's new in 2.33.1

- **Export / Import buttons** in the settings window's bottom bar (shift-click Export to include your lists and names). `/reload` is enough.

## What's new in 2.33.0

- **New: Export / Import** (General tab, `/aimbot export`, `/aimbot import`). Turn your whole setup into one line of text to share or move to another account, and paste one in to get the same setup. Logs, caches and the whisper inbox are never included; your mute lists and Privacy name only when you ask. New file: needs a full game restart.

## What's new in 2.32.9

- **FPS / MS:** the 60 fps watch measures frame times to tell whether the game is LOCKED to 60 by something outside it (monitor, Windows, driver) or STRUGGLING because the computer is busy. `/reload` is enough.

## What's new in 2.32.8

- **FPS / MS:** a 60 fps watch that logs when the frame rate gets stuck at 60 (time, zone, frame-rate caps, V-Sync, window mode, what changed) with a guess at the cause, and tells you in chat. `/reload` is enough.

## What's new in 2.32.7

- **Frame Style:** the class icon is locked to the bar block, its black ring joining the block's border. `/reload` is enough.

## What's new in 2.32.6

- **Frame Style:** nearly square bar block (small rounded corners) and a dark health number, like the reference. `/reload` should be enough; restart once if the corners still look round.

## What's new in 2.32.5

- **Frame Style:** health and power now sit in one block with a single thick black border, at the reference sizes; the portrait sits beside the block with a thick black ring. `/reload` is enough.

## What's new in 2.32.4

- **Frame Style:** round portraits connect to the frames (overlapping the bars, thick black ring, red in combat) and the bars have rounded corners with a rounded black border. New image files: needs a full game restart.

## What's new in 2.32.3

- **Frame Style:** your portrait sits on the left of your bars, mirroring the target frame. `/reload` is enough.

## What's new in 2.32.2

- **Frame Style:** reworked toward the reference look: round portraits with their own mask (the player portrait is back), classic glossy bars in class / power colours, all leftover frame decoration hidden, name centred. Saves a short frame report to help match the layout exactly. `/reload` is enough.

## What's new in 2.32.1

- **Cast Bar:** a Scale slider makes the whole bar bigger without stretching the classic border; Height now goes up to 40. `/reload` is enough.

## What's new in 2.32.0

- **New: Frame Style** (Style tab). Restyles the game's player, target and target-of-target frames: name above a big health bar with the number, a thin power bar, black borders, round class-icon portraits with a red ring in combat. Still the game's frames, so menus and targeting keep working. New file: needs a full game restart, not just `/reload`.

## What's new in 2.31.2

- **Cast Bar:** the game's own cast bar no longer shows its red "Interrupted" when a cast is stopped or interrupted. `/reload` is enough.

## What's new in 2.31.1

- **Cast Bar:** spell name and timer centred in the bar, with a "Text up / down" slider to fine-tune. `/reload` is enough.

## What's new in 2.31.0

- **New: Cast Bar** (Combat tab). A classic-style cast bar for your own casts in place of the game's modern one: classic border, spark and flash, yellow casts, green channels, red "Interrupted". Hides the game's bar while it's on. Movable, with options for icon, timer, latency and colours. New file: needs a full game restart, not just `/reload`.

## What's new in 2.30.3

- **Buff Bar:** all elixirs, flasks and scrolls show (the tooltip check now only applies to food and "other"), and potions that give a buff go with the elixirs. `/reload` is enough.

## What's new in 2.30.2

- **Buff Bar:** finds elixirs and flasks the game files under other categories (anything named "Elixir" or "Flask"), reads "Lasts 1 hour" style durations, keeps checking tooltips that load late, and has a new "Print what the bar sees in my bags" button that says where each item went or why it was left out. `/reload` is enough.

## What's new in 2.30.1

- **Buff Bar:** hover a button to open its list of the other items of that kind; no arrow to click. Works in combat. `/reload` is enough.

## What's new in 2.30.0

- **Buff Bar:** one button per kind (food, elixirs & flasks, scrolls, oils & stones ...). Hovering the button opens a list of the other items of that kind, going upwards. Picking one uses it and makes it that kind's main button. The list works in combat; the main button swaps after combat. Options: group by kind, and open upwards, downwards or away from the screen edge. `/reload` is enough.

## What's new in 2.29.2

- **Buff Bar:** items such as the Basic Campfire Kit, whose text mentions a time only as a condition ("nearby for 1 min will gain benefits"), are no longer shown.
- **Buff Bar:** a switch for each kind: Food & Drink, Elixirs & Flasks, Potions, Scrolls, Weapon Oils & Stones, Bandages, Other Usable, with "Reset kinds" and "Show hidden items again". `/reload` is enough.

## What's new in 2.29.1

- **Buff Bar:** only shows items that actually give a buff. Each item's "Use:" text must say how long the effect lasts ("for 30 min", "well fed"), so plain food and water, healing and mana potions are left out. Pinned items always show. `/reload` is enough.

## What's new in 2.29.0

- **New: Buff Bar** (Quality of Life tab). A bar of buttons for the buff items in your bags: food, elixirs, flasks, scrolls, weapon oils and stones. Click to use; weapon oils and stones go on the main hand with a click and the off hand with a right-click.
  - Fills itself from your bags, starts at the top centre of the screen, and can be dragged anywhere until you lock it.
  - Buttons dim and show the time left when the buff is already on you (or hide instead). Low stacks turn red.
  - Shift+right-click hides an item, Ctrl+right-click pins it.
  - New file: needs a full game restart, not just `/reload`.

See [CHANGELOG.md](CHANGELOG.md) for every version.

## Download

Download **[AimbotUI.zip](https://github.com/itsalotoflust/Aimbot-UI-WoW-Forever-/raw/main/AimbotUI.zip)**. The addon source is also in the `AimbotUI` folder in this repo.

## Install

1. Delete any old copies of `AimbotUI`, `ForeverDark` and `ForeverSparkle` from your AddOns folder.
2. Unzip, then copy the `AimbotUI` folder into:
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   You should end up with `...\AddOns\AimbotUI\AimbotUI.toc`.
3. Start the game. On the character screen click **AddOns** and make sure Aimbot UI is ticked. If it is greyed out, tick "Load out of date AddOns".
4. In game, type `/aimbot`.

## What is inside

| Module | What it does |
| --- | --- |
| **General** | Drag, resize and lock the window. Scale, opacity, text size and colours. Module list with a switch for each tab. Reset. |
| **Lorti Style** | The Lorti UI look, rebuilt for Forever's frames: flat dark action buttons, short keybind text, class coloured health bars, class portraits, darkened frame art, hidden gryphons, dark windows, minimap wheel zoom. Each option is separate. |
| **Damage Font** | Eight NiceDamage fonts for floating combat text. Needs a full game restart, `/reload` is not enough. |
| **Button Flash** | The classic jButtonFlash look by default: a white star pops to 1.5x and shrinks away, spinning 90 degrees in 0.3 seconds. Presets, live preview, press or release trigger, colour modes, size, speed, extra layers. Also flashes Bartender4, Dominos and ElvUI buttons. |
| **Mana Cost** | Shows the mana or resource cost on action bar spells, with position options. |
| **Range Alert** | Action button icons turn red when your target is out of range. Optional distance readout. |
| **Spell Trainer** | A WhatsTraining-style list of what you can learn. Open your class trainer once per class to fill it. |
| **Chat Mute** | Mute players, guilds and words, with speak times when muted people may talk, a never-mute list, and filters for links, shouting, repeats and strangers. |
| **FPS / MS** | Frame rate and latency counter at the bottom centre of the screen. |
| **Privacy** | Stream mode: fake name and BattleTag, class names, whisper inbox (or an "Allow whispers from everyone" switch that shows them normally), and a Be right back screen. |
| **Diminish** | Diminishing returns icons on target, focus, enemy nameplates and yourself (your own icons can be dragged anywhere, by default just below your character). Border shows what the next crowd control will do (green 50%, yellow 25%, red immune), with a reset timer. First version, not yet tested in game. |
| **Queue Timer** | Countdown bar, sound and taskbar flash when a dungeon, battleground or arena queue pops. |
| **Nameplate Icons** | Class icons above friendly players, healer icons on healers, and enemy players' PvP racial on their nameplate. |
| **Combat Indicator** | Crossed swords or "Zzz" next to your target and focus frames, so you can see whether they are in combat. |
| **Interrupt Ready** | Your interrupt next to enemy cast bars: green when it's ready, grey with a timer when it isn't. |
| **Double Press (Wannabe AHK)** | Optional. Every action bar key presses twice, on key down and key up. Off by default. |
| **Memory Cleaner** | A Clear Cache button that runs a garbage collection without freezing the game. |
| **Export / Import** | One line of text with your whole setup to share or copy to another account; paste one in to get the same setup. |
| **Frame Style** | Restyles the player, target and target-of-target frames: big health bar with the number, thin power bar, black borders, round class-icon portraits. |
| **Cast Bar** | Classic-style player cast bar (classic border, spark, flash) in place of the game's modern one. Yellow casts, green channels, red interrupts. |
| **Proc Glow** | Lights up action buttons and their keybinds while a spell has a proc, for every class and in combat: buff procs (Fingers of Frost, Hot Streak, Shadow Trance, The Art of War...), abilities that unlock (Overpower, Revenge, Riposte...) and your own "buff ID > spell" rules. |
| **Error Filter** | Hides iMorph's recurring scrambled `[string ""]` errors before BugSack or the game's error window sees them; errors from every other addon still show. |
| **Buff Bar** | Clickable buttons for the food, elixirs, flasks, scrolls and weapon oils in your bags. Dims buffs you already have, shows time left, red count when low. Movable, starts at the top centre. |

## Slash commands

```
/aimbot  or  /aui            open or close the window
/aimbot lorti | damage | sparkle | mana | range | trainer | double | mute | fps | privacy | dr | general
/sparkle on | off | test
/amute target | guild | allow 15 | stop | status | unmute NAME | on | off
/aprivacy on | off | toggle | inbox | brb | status
/aimbot diag                 print a diagnostic report to chat
```

## If something does not look right

Forever's frame names could not all be tested from outside the game. Run `/aimbot diag` and send the output with your report. Some options need a `/reload` to fully undo after you turn them off. Lorti's "Thick Frames" option is not included.

## Credits and licences

- **Lorti UI Classic** artwork in `media/`, and its look and feature set: Lorti, Chordsy, Macumba, Knall, Jozh, Xyz, Arrone and Redskin. The logic was rewritten for Forever's frames.
- **NiceDamage** fonts in `media/fonts/`: Montyburns.
- **What's Training?** by Sveng (MIT licence): the spell, quest spell and weapon skill data in `Data/` is taken from that addon. See `Data/LICENSE-WhatsTraining.txt`.
- **Diminish** by Wardz (MIT licence): the idea and look of the Diminish tab. The Aimbot UI version is new code; nothing was copied.
- The window, Button Flash, Spell Trainer, Mana Cost, Range Alert and the other modules are original to Aimbot UI. See `CREDITS.txt` in the addon folder.

World of Warcraft is a trademark of Blizzard Entertainment. Aimbot UI is a fan-made addon and is not affiliated with Blizzard or with the authors above.
