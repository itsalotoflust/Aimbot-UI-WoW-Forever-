AIMBOT UI  v2.47.0  -  for World of Warcraft "Forever"
=====================================================

INSTALL
1. Delete any old copies first: AimbotUI, ForeverDark, ForeverSparkle.
2. Copy the folder "AimbotUI" into:
     C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\
   You should end up with ...\AddOns\AimbotUI\AimbotUI.toc
3. Start the game. At the character screen click "AddOns" and make sure
   Aimbot UI is ticked (tick "Load out of date AddOns" if it is greyed).
4. In game type  /aimbot  (or /aui) to open the window.

NEW IN 2.47.0
  - New module "Item Level" (QoL group, on): shows the item level of gear
      * in every item tooltip - bags, bank, auction house, loot, vendors, quest rewards,
        chat links ("Item Level 66"; skipped if the tooltip already shows one)
      * on your character sheet: the number on each item, and your average item level
      * on the inspect window: the same for the person you inspect
    Numbers can be coloured by quality, sized and placed top / middle / bottom.
    Open with /aimbot ilvl. NEW FILE: close the game completely and start it again.

NEW IN 2.46.8
  - Game Font: fixed the chat error "error in Game Font combat text ... attempt to compare
    local 'done' (a secret boolean value)" that could show when combat text appeared.
    /reload is enough.

NEW IN 2.46.7
  - Game Font: shield and heal text ("+856(absorb)") in the lowercase font with normal
    spacing. The game's combat text style has a hidden "fixed height" setting that spread
    the letters out; the lowercase font now goes on without it. /reload is enough.

NEW IN 2.46.6
  - Game Font: fixed the shield text ("absorb") disappearing completely in 2.46.5. The
    game's own text is now only hidden once the lowercase copy is confirmed on screen;
    otherwise the game's text shows as normal. The last few combat lines are recorded
    (shown by /aimbot diag) to finish the fix. /reload is enough.

NEW IN 2.46.5
  - Game Font: the green text over your character ("+856(absorb)") was spread out again.
    Aimbot UI now draws its own copy of each line in the lowercase font, following the
    game's line as it floats and fades, and hides the game's copy. /reload is enough.

NEW IN 2.46.4
  - Game Font: fixed the green text over your character ("+856(absorb)") being squashed
    into an unreadable line in 2.46.2. Each new line now gets the lowercase font at normal
    size. Critical heals keep the game font. /reload is enough.

NEW IN 2.46.3
  - Game Font: the preview at the top of the tab now reads "aimbot from ascension".
    /reload is enough.

NEW IN 2.46.2
  - Game Font: the floating text over your character (heals, "+856(absorb)" from shields)
    is lowercase now too, with normal letter spacing. Option "Floating combat text too" (on).
    /reload is enough.

NEW IN 2.46.1
  - Game Font no longer changes the floating combat text (e.g. "+856 (absorb)" over a
    shield), which came out widely spaced. Combat numbers keep the Damage Font tab's font.
    /reload is enough.

NEW IN 2.46.0
  - New module "Game Font" (Style group, off until you turn it on): puts one font on the
    whole interface - unit frames, quest tracker, chat, tooltips, menus, nameplates.
    Comes with two all-lowercase fonts (every capital shows as a small letter, like
    streamer UIs): "Aimbot Lowercase" (bold, condensed) and "Aimbot Lowercase Alt".
    Names above heads change too after a log out to character select and back in.
    Both fonts also show up in Details!, WeakAuras and other SharedMedia font lists,
    and in the Aimbot UI window font list. Open with /aimbot gamefont.
    NEW FILES: close the game completely and start it again (a /reload won't load them).

NEW IN 2.45.8
  - Chat Mute no longer filters the game's yellow system lines. Its filter there could
    taint the game's battleground summary code, which then errors every frame ("attempted
    to iterate a table that cannot be accessed while tainted") and re-posts "N players
    have joined the battle." forever. /reload is enough.

NEW IN 2.45.7
  - URGENT FIX: 2.45.6 caused tens of thousands of "attempted to iterate a table that
    cannot be accessed while tainted" errors in battlegrounds. That change is removed.
    /reload is enough (the reload also clears the errors).

NEW IN 2.45.6
  - Battleground spam: the game's own "N players have joined the battle" summary is now
    switched off at its source when a battleground starts (Chat Mute option, on). You get
    the single "X has joined the battle." lines instead. /reload is enough.

NEW IN 2.45.5
  - Fixed the battleground chat spam ("N players have joined the battle." over and
    over). The game's own battleground summary keeps re-posting itself on Forever;
    Chat Mute now removes the repeats right after they're added, keeping one copy.
    /reload is enough.

NEW IN 2.45.4
  - Chat Mute's recorder also notes which game event adds each chat line (saved on
    /reload), to track down the battleground spam. Nothing changes in game.

NEW IN 2.45.3
  - Privacy: "Keep my own name above my head" (on). While private, friendly and enemy
    players' names above heads are hidden but yours stays. /reload is enough.

NEW IN 2.45.2
  - Fixed: "script ran too long" when opening the Aimbot UI window for the first time.
    The window now builds its pages over a few frames; it opens a moment later.
    /reload is enough.

NEW IN 2.45.1
  - Chat Mute records where the battleground "joined / left the battle" lines come from
    (saved on /reload) so the spam can be fixed. Nothing changes in game. /reload is enough.

NEW IN 2.45.0
  - New module "Disenchant Values": every green, blue and purple weapon and armour
    tooltip shows what it disenchants into, with the chances, each material's
    Auctionator price, the expected value, and whether that beats the vendor price.
    NEW FILE: close the game completely and start it again (a /reload won't load it).

NEW IN 2.44.3
  - Privacy: private mode no longer turns itself on at every login. It stays off unless
    you turn it on (box, key binding or /aprivacy). New option "Turn private mode on at
    every login / reload" if you want the old behaviour. /reload is enough.

NEW IN 2.44.2
  - Chat Mute: repeated game messages are now also stopped inside battlegrounds, where
    the game hides the message text from addons. A burst of such lines shows the first
    3; the rest stay hidden until they stop for 3 seconds. /reload is enough.

NEW IN 2.44.1
  - Chat Mute: "Hide repeated game messages" (on). When the game sends the same yellow
    system line over and over (e.g. "X has left the battle."), only the first one shows
    until it stops for 10 seconds. /reload is enough.

NEW IN 2.44.0
  - Damage meter: new "Details" look, now the default: flat bars with a faint sheen,
    no row borders, a see-through black background and a dark title bar. Lorti Style
    tab -> Damage meter -> "Look" switches between Details and Lorti; "Background
    opacity" sets how see-through it is. /reload is enough (the bars go flat after it).

NEW IN 2.43.1
  - Damage meter skin fixed: the title bar and the dark backgrounds behind each bar
    now change too (2.43.0 missed them). /reload is enough.

NEW IN 2.43.0
  - Lorti Style skins the game's own damage meter: dark grey frame, near-black inside,
    dark title bar, and glossy class-coloured bars on near-black rows with a dark 1 px
    border. Lorti Style tab -> "Damage meter": on/off, frame brightness, glossy or flat
    bars. /reload is enough.

NEW IN 2.42.9
  - Fixed: "Attempt to access forbidden object from code tainted by an AddOn" from Easy
    Frames' portrait aura icons (target / focus). /reload is enough.

NEW IN 2.42.8
  - Lorti Style: ItemRack's slot buttons get the same black-bordered look as your action
    buttons (ItemRack's red border hidden). Option: "Same look on ItemRack's buttons".
    /reload is enough.

NEW IN 2.42.7
  - Easy Frames: a "Portrait position" slider (Bar heights section, Player / Target / Focus
    pages) moves the portrait up or down to line it up with the bars. /reload is enough.

NEW IN 2.42.6
  - Easy Frames bar heights: the see-through corners between the frame and the portrait
    ring are filled in black. /reload is enough.

NEW IN 2.42.5
  - Easy Frames bar heights: no more gap between the frame and the portrait ring. The
    frame's borders now run all the way to the ring at any height. /reload is enough.

NEW IN 2.42.4
  - Easy Frames bar heights: the mana (power) bar no longer moves. The health bar grows
    upward and the portrait (ring, level, dragon) moves up to stay centred on the taller
    frame. /reload is enough.

NEW IN 2.42.3
  - Easy Frames bar heights: the bars and the frame's box now grow evenly above and below the
    portrait's centre, so they stay lined up with the portrait. /reload is enough.

NEW IN 2.42.2
  - Easy Frames bar heights: the frame now really grows with the bars (2.42.0 drew the
    stretched frame invisibly, so only the black border disappeared). /reload is enough.

NEW IN 2.42.0
  - Easy Frames bar heights now move the frame too: on the Player, Target and Focus frames the
    frame's box grows with the bars (up with a taller health bar, down with a taller mana bar),
    and the round portrait ring keeps its shape. Pet and Boss: the bars only. /reload is enough.

NEW IN 2.41.1
  - Easy Frames bar heights: a taller health bar now grows upward instead of covering the mana
    bar; mana bars grow downward. The frame art does not stretch (the round portrait ring would
    turn oval); to make a whole frame bigger, use the game's Edit Mode. /reload is enough.

NEW IN 2.41.0
  - Presets: General tab > Presets > "Use Aimbot's setup" (or /aimbot preset) gives you the
    author's whole setup in one click: every module, the settings window's look and Easy
    Frames. It asks first, and works like Import: your muted lists and Privacy name stay yours,
    logs and caches are not touched, the window stays where it is. Reload afterwards. Movable
    things are placed for the author's screen; use Toggle UI to move any that sit wrong.
    Restart the game once (new file).

NEW IN 2.40.0
  - Easy Frames: bar heights. On the Player, Target, Focus, Pet and Boss pages of the Easy Frames
    tab there is a new "Bar heights" section: health bar height, mana bar height, and a button to
    go back to Easy Frames' own heights. Nothing changes until you move a slider. Easy Frames'
    frame art has fixed slots, so taller bars run past the border and shorter ones leave a gap.
    Party frames are not included. Restart the game once (new file).

NEW IN 2.39.3
  - Fixed the "AimbotUI tried to call the protected function SpellStopCasting()" error when
    pressing Escape. It came from the new Easy Frames code. /reload is enough.

NEW IN 2.39.2
  - Easy Frames: the target's mana bar is blue again. Lorti Style's "Flat health and mana bar
    texture" repainted it plain white on every target change while Easy Frames was running.
    Lorti now leaves every frame Easy Frames styles alone. /reload is enough.

NEW IN 2.39.1
  - Easy Frames: fixed Frame Style drawing over Easy Frames' frames when Frame Style's own switch
    was on (grey mana bar, round portrait, "100% / number" bar text). Lorti's "Hide hit numbers"
    now leaves Easy Frames' own hit indicator switch in charge.
  - Easy Frames tab: every font option says what it is for ("Mana bar font size", "Font size of
    the player name"). The mana bar options are on each frame's page (Player, Target, ...), under
    "Health and mana bars". /reload is enough.

NEW IN 2.39.0
  - NEW: Easy Frames tab (Style group). Easy Frames by Mirmidonis is now part of Aimbot UI, with
    the author's permission: coloured, restyled player, target, focus, pet, party and boss
    frames, and every Easy Frames setting is on the tab. It is off until you turn it on; turning
    it on or off needs a /reload. While it runs, Frame Style is off and Lorti Style leaves those
    frames alone. If the standalone Easy Frames addon is still enabled this one stays off: turn
    the standalone one off in the AddOns list. /ef opens the tab.
    Left out: "Limit the number of buffs and debuffs" (it changes the game's own frames in a way
    Aimbot UI never does), Easy Frames' profiles (Aimbot UI's profiles cover it) and its
    language switch (English only).

NEW IN 2.38.2
  - Memory clean-up: Proc Glow, Range Alert and Party Death Alert no longer create throwaway
    data several times a second, so Aimbot UI makes much less garbage. Proc Glow's animation
    does nothing at all while nothing is glowing.
  - Memory Cleaner now saves its last 12 readings of how much memory each addon uses, and
    /aimbot diag lists the 10 biggest addons and how much each has grown since you logged in.
    That shows which addon (if any) is really leaking. /reload is enough.

NEW IN 2.38.1
  - The Toggle UI button now shows in the bottom bar: it was hidden because it didn't quite fit
    next to Import. The bottom-bar buttons are a little narrower, so everything fits again, and
    when a window is really narrow Export / Import make way first (they're also on the General
    tab) and Toggle UI moves up next to Reload UI. /reload is enough.

NEW IN 2.38.0
  - NEW: "Toggle UI" button in the settings window's bottom bar (also /aimbot move).
    It unlocks every movable Aimbot UI frame at once so you can drag them: Cast Bar, Buff Bar,
    Loss of Control, Queue Timer, FPS / MS, Range readout, Disenchant button, Party Death
    Alert, Talent Point Alert, Durability Alert, Combat Indicator text, Auto Shot Timer,
    Diminish (your icons, when they're set to move freely) and the settings window itself.
    The settings window hides and a bar at the top of the screen says you're in move mode;
    press Lock there (or the button again, or /aimbot move) and every frame goes back to its
    own lock setting, keeping its new position. /aimbot unlock and /aimbot lock work too.
    A /reload or logout in the middle puts the locks back at the next login. /reload is enough.

NEW IN 2.37.6
  - Settings window: the "Aimbot UI" title sits in the centre of the title bar; the logo stays
    at the left edge. General > Theme > "Window title position" puts it back on the left.
    /reload is enough.

NEW IN 2.37.5
  - Settings window: the "Aimbot UI" title is now a colour gradient across the letters,
    a bit bigger and outlined, like a logo. General > Theme > "Window title" picks it:
    your theme's colours (default), purple to blue, red to gold, cyan to violet, gold to
    orange, or Plain (one colour; "Use my own title colour" works with Plain).
    /reload is enough.

NEW IN 2.37.4
  - Proc Glow: fixed an error that fired every frame in combat (thousands of times a fight):
    "ProcGlow.lua: calling 'SetAlpha' on bad self (Attempt to access forbidden object ...)".
    The game locks the buff-proc glows in combat and Proc Glow kept touching them. Now they are
    only set up out of combat; the ring still animates (the game plays it). "Only while in
    combat" now applies to unlocked abilities (Overpower, Revenge...) only.
  - Error Filter: /aimbot diag checks right now whether it is still in front of the error
    handler. /reload is enough.

NEW IN 2.37.3
  - Settings window: the side menu no longer jumps back to the top when you click a category
    or open / close a category's sub-menu. It only scrolls when the category you picked is out
    of sight (for example picked from the search results), and then just far enough to show
    it. Leaving a search puts the menu back where it was. /reload is enough.

NEW IN 2.37.2
  - Settings window: a thin line now runs from each section's title to the right edge, in the
    theme's accent colour (gold in the Classic style). In the Sharp style it follows the grey
    description. Switch it off in General > Theme > "Line after section titles" (takes effect
    at once). /reload is enough.

NEW IN 2.37.1
  - Fixed "error in Lorti Style: portraits ... attempted to index a table that cannot be indexed
    with secret keys". Right after leaving a group (and in some other moments) the game hides
    who your target or focus is from addons; the class portrait and the class-coloured health
    bars tried to use that hidden class anyway. They now wait until the game shows it again
    (the game's own portrait / colour stays meanwhile). Same fix in the Skin module and Frame
    Style. /reload is enough.

NEW IN 2.37.0
  - NEW: Error Filter (Quality of Life tab, on by default). Hides the recurring scrambled
    errors from iMorph, the ones that look like
      [string ""]:1: attempted to perform indexed assignment ... (execution tainted by 'TellMeWhen')
    The addon named at the end only touched the game first; the error is iMorph's own and
    can't be fixed from outside. These errors are now dropped before BugSack (or the game's
    error window) sees them, so no more "too many errors" spam. Errors from every other addon
    still show as normal. /aimbot diag shows how many were hidden and the last one.
    Needs a full game restart (new file).

NEW IN 2.36.5
  - Proc Glow: Heating Up only lights Pyroblast at 3 stacks (when Pyroblast is ready), not at 1
    or 2. Hot Streak still lights it straight away. The game itself checks the stack count, so
    this works in combat too. /reload is enough.

NEW IN 2.36.4
  - Proc Glow: the proc ring now keeps running in combat. The game plays the ring's animation
    itself instead of Aimbot UI stepping it, so it no longer stalls into a still gold square.
    Buff procs still have no flash when they come up: while the game hides a buff from addons
    in combat, nothing can react to it appearing. /reload is enough.

NEW IN 2.36.3
  - Proc Glow: the real fix for the yellow pixel squares, and buff procs glow again.
    2.36.1 hooked each glow so it could flash when the proc came up, and the game refuses to
    show or hide a hooked glow for a hidden (secret) buff. Every glow failed to set up, and each
    failed try left the whole sheet of ring pictures on the button: the yellow squares.
    * Buff procs now show the retail proc ring (it does exist on Forever) without the flash.
    * Abilities that unlock (Overpower, Revenge...) still flash.
    * If the game ever refuses a glow again, nothing is left on the button and /aimbot diag says so.
    /reload is enough (it also clears the squares).

NEW IN 2.36.2
  - Proc Glow: fixed the dotted gold squares all over the action bars. This client has no
    retail proc-ring art, so 2.36.1 fell back to the old "marching ants" picture, and that
    picture is laid out differently on Forever. Now it falls back to the Simple glow instead,
    the Classic style is gone, and the proc flash uses Aimbot UI's own glow picture.
    /reload is enough.

NEW IN 2.36.1
  - Proc Glow looks like the game's own proc glow now instead of a big solid square:
    * Retail style (default): the modern proc ring that runs around the button, with a short
      flash when the proc comes up.
    * Classic style: the old marching ants. Simple style: a small soft glow and thin border.
    * Colour: the game's gold (default), a custom colour or your class colour. Ring size and
      opacity sliders. "Flash when a proc comes up" can be switched off.
    * If this client lacks the retail ring art, it uses the classic ants (/aimbot diag says so).
    /reload is enough.

NEW IN 2.36.0
  - NEW: Proc Glow (Combat tab), rebuilt from scratch. Your action buttons light up while a spell
    has a proc, and the keybind text lights up with them. Needs a full game restart (new files).
    * Buff procs for every class: Fingers of Frost / Brain Freeze / Hot Streak / Missile Barrage
      (Mage), Shadow Trance / Backlash / Molten Core / Decimation (Warlock), The Art of War /
      Infusion of Light (Paladin), Sudden Death / Bloodsurge / Sword and Board (Warrior), Lock and
      Load (Hunter), Surge of Light (Priest), Predator's Swiftness and more.
    * Works in combat. Forever hides these buffs from addons in combat (that's why the buttons
      never lit before, with any addon); the glow now lives in the game's own aura display, which
      the game shows only while the buff is on you.
    * Abilities that unlock: Overpower, Revenge, Riposte, Counterattack, Mongoose Bite, Victory
      Rush. Optional, off by default: Execute, Hammer of Wrath, Kill Shot.
    * Your own rules:  BuffID > Spell name  (e.g. 12536 > Arcane Missiles).
    * Look: soft glow, border, keybind colour, custom or class colour, opacity, pulse.
    * If you move spells around your bars during a fight, the new buttons get their glow when
      the fight ends.
    * Test: Test... > Proc Glow. /aimbot diag shows what it set up and whether the game's aura
      display is available.
    * Buff -> spell data from SpellActivationOverlay by ennvina (MIT), credited in CREDITS.txt.

NEW IN 2.35.1
  - Proc Glow removed. The module from 2.35.0 is gone from the addon and its settings tab.
    Needs a full game restart (the addon's file list changed), not just /reload.
    You can delete Modules\ProcGlow.lua from the AimbotUI folder; the game no longer loads it.

NEW IN 2.35.0
  - NEW: Proc Glow (Combat tab). Your action buttons light up while a spell has a proc,
    and the keybind in the corner turns the glow colour too, so you can see at a glance
    which key to press. Needs a full game restart (new file), not just /reload.
    * Where procs come from (each can be switched off):
      - the game's own proc alerts (the signal the game uses for its own button glow);
      - abilities that unlock after a dodge, block or parry: Overpower, Revenge, Riposte,
        Counterattack, Mongoose Bite, Victory Rush;
      - buffs that empower a spell: Hot Streak (Pyroblast), Shadow Trance (Shadow Bolt),
        The Art of War (Exorcism), Missile Barrage, Brain Freeze, Fingers of Frost,
        Sudden Death, Taste for Blood, Lock and Load, Eclipse, Rime and more;
      - your own rules: type  Buff name > Spell name  (e.g. Clearcasting > Arcane Missiles);
      - optional, off by default: execute-range abilities (Execute, Hammer of Wrath, Kill Shot).
    * Every rank of a spell lights up. Macros that show a spell light up too.
    * No glow while the spell is on cooldown (can be switched off).
    * Look: soft glow, solid border, keybind colour and size, custom or class colour,
      opacity, pulse speed. Only-in-combat option. Bartender4 / Dominos / ElvUI buttons too.
    * Test: Test... > Proc Glow lights every button for 5 seconds.
    * /aimbot diag shows which procs it saw and what lit each button.

NEW IN 2.34.1
  - Lorti Style: the coloured (green / red / yellow) strip behind the target's name no longer
    flashes when you pick a target. The game colours and shows it again on every target
    change; it is now hidden the moment that happens, instead of on the next refresh.
    Covers the focus and player frames and the classic frame names too. /reload is enough.

NEW IN 2.34.0
  - Settings window (Sharp style): each tab's sections are tabs along the top of the page
    now, so you see one section at a time instead of scrolling through one long page.
    Click a tab (e.g. Items, Pop-up lists, Look, Position on the Buff Bar) to switch.
    Search still jumps straight to any setting. Previews stay on top.
  - Prefer the long page? General > Theme > "Sections (Sharp style)" > One long page,
    then Reload now. The other window styles are unchanged. /reload is enough.

NEW IN 2.33.1
  - Export and Import buttons in the bottom bar of the settings window, next to Reload UI.
    Shift+click Export to include your own lists and names. If the window is too narrow for
    them they hide (make the window wider, or use the General tab or /aimbot export,
    /aimbot import). /reload is enough.

NEW IN 2.33.0
  - NEW: Export / Import (General tab, or /aimbot export and /aimbot import).
    Needs a full game restart (new file), not just /reload.
    * Export turns all your Aimbot UI settings into one line of text (starting with !AUI1!).
      Copy it with Ctrl+C and share it: Discord, a text file, another account.
    * Import: paste a string (Ctrl+V) and press Import. Your settings are replaced by the
      imported ones; then reload to finish (it asks).
    * Never included: logs, caches, the whisper inbox, the settings window's position.
    * Your own lists and names (muted players, guilds and words, never-mute lists, your
      Privacy name and BattleTag stand-in) are left out unless you tick "Include my lists
      and names" (for your own other account). When importing someone else's string, your
      own lists and names stay as they are.
    * Damaged or cut-off strings are refused with a plain reason; nothing changes then.

NEW IN 2.32.9
  - FPS / MS, 60 fps watch: now measures every frame's length during an episode, which tells
    the two possible causes apart:
    * LOCKED: frames arrive at an even 16.7 ms. Something outside the game is syncing it to
      60 Hz (Windows' compositor in windowed / borderless mode following a 60 Hz monitor or a
      video on another screen, the monitor switching to 60 Hz, G-Sync / FreeSync or driver
      V-Sync).
    * STRUGGLING: frames are uneven and average about 60. The computer is busy (CPU / GPU
      load, something in the background, heat or power saving).
    The chat note and "Print the 60 fps log" say which, with the frame times. /reload is enough.

NEW IN 2.32.8
  - FPS / MS: new "60 fps watch" to find out why the frame rate sometimes gets stuck at 60.
    * When it sits at 60 for 15 seconds (and your own cap is higher), a note goes to chat
      with a guess at the cause, and the episode is logged until it clears: start and end
      time, how long, zone, combat, the frame-rate caps (foreground and background), V-Sync,
      window mode, addon memory, and any game settings that changed meanwhile.
    * When the note appears, try clicking into the game window or alt-tab out and back,
      and see if it clears.
    * "Print the 60 fps log" shows the last episodes; the last 30 are kept.
    * It only reads settings, it never changes them. /reload is enough.

NEW IN 2.32.7
  - Frame Style: the class icon is locked to the bar block now. It sits right on the block's
    edge, centred on it, and its black ring joins the block's black border into one shape.
    It moves with the block, so the gap can't drift. /reload is enough.

NEW IN 2.32.6
  - Frame Style: the bar block is nearly square now, with only slightly rounded corners
    (about 3 px) like the reference, instead of a pill shape.
  - Frame Style: the health number is dark on the bright bar, like the reference. Switch:
    "Dark health number" (on); off gives white with an outline.
  - /reload should be enough. If the corners still look very round, restart the game once
    (the game may keep the old corner images until then).

NEW IN 2.32.5
  - Frame Style, matched to the reference:
    * Health and power now sit in ONE block with a single thick black border (3 px) around
      both and a thin black line between them, rounded at the outer corners.
    * Reference sizes: health bar 120 x 22, power bar 7 high, portrait 50, bigger health
      number. (Your size sliders were reset to these.)
    * The portrait sits just beside the block, centred on it, with a thick black ring,
      instead of overlapping the bars.
    /reload is enough.

NEW IN 2.32.4
  - Frame Style, closer to the reference: needs a full game restart (new image files).
    * The round portrait now connects to the frame: it overlaps the end of the bars and sits
      on top of them, with a thick black ring around it (red while that unit is in combat).
    * Rounded bars: the health and power bars have rounded corners and a rounded black
      border. Switch: "Rounded bars" (on).
    * Works the same on player (portrait left), target (portrait right) and target of target.

NEW IN 2.32.3
  - Frame Style: your own portrait (class icon) sits on the left of your bars now, so the
    player frame mirrors the target frame (whose portrait stays on the right). /reload is
    enough.

NEW IN 2.32.2
  - Frame Style, reworked to look like the reference:
    * The player portrait is back (it was hidden by its own mask) and is round on both
      frames, with its own mask.
    * Bars use the classic glossy texture, so class colours (health) and power colours
      (mana blue, energy yellow, rage red) show properly instead of the game's green.
    * All leftover decoration on the frames is hidden (the gold circles, rest Zzz and
      the like): everything except the bars, portrait, name, level and raid marker.
    * The name is centred over the health bar.
  - Frame Style: saves a short report of how the game's frames are built, so the layout can
    be matched to this client exactly. It's written to disk on /reload or logout. There's
    also a "Save a frame report" button. /reload is enough.

NEW IN 2.32.1
  - Cast Bar: new "Scale" slider (50% to 300%) that makes the whole bar bigger, border and
    text included, without stretching the classic border out of shape. The Height slider
    now goes up to 40. /reload is enough.

NEW IN 2.32.0
  - NEW: Frame Style (Style tab). Needs a full game restart (new file), not just /reload.
    * Restyles the game's own player, target and target-of-target frames: the name above a
      big health bar with the health number in the middle, a thin power bar under it, both
      with a black border, and a round portrait beside them. The frame art is hidden.
    * Players' health bars in class colour (NPCs: red / yellow / green), players' portraits
      as class icons, and the portrait ring turns red while that unit is in combat.
    * Still the game's frames: right-click menus, focus and clicking to target keep working.
    * Options: each frame on or off, health text (number, percent, both, none), power
      number, level, border thickness, bar sizes, portrait size, text size.
    * While a frame is restyled, the Lorti skin leaves its bars, portrait and name strip
      alone. Turning a frame off puts most of it back at once; a /reload restores it fully.

NEW IN 2.31.2
  - Cast Bar: the game's own cast bar no longer pops up with its red "Interrupted" when you
    stop a cast or get interrupted. It played its own animation, which ignored the way it was
    hidden before. Now it's switched off properly while Cast Bar hides it, and switching the
    option off gives it back. /reload is enough.

NEW IN 2.31.1
  - Cast Bar: the spell name and seconds left sit in the middle of the bar instead of low.
    New slider "Text up / down (pixels)" to fine-tune it. /reload is enough.

NEW IN 2.31.0
  - NEW: Cast Bar (Combat tab). Needs a full game restart (new file), not just /reload.
    * A classic-style cast bar for your own casts, in place of the game's modern one:
      the thin classic bar with the classic border, spark and flash.
    * Yellow while casting, green while channelling, a green flash when the cast finishes,
      red with "Interrupted" or "Failed" when it doesn't, then a short fade.
    * The game's own cast bar is hidden while this is on (switch: "Hide the game's own cast
      bar"). Turning the module or the switch off brings it back.
    * Starts at the classic spot, bottom centre. Unlock it in the settings to drag it.
    * Options: plain line border instead of the classic art, width, height, text size,
      spell icon, seconds left (on), spark, latency zone, the four colours.
    * Test: casts a 2.5 second Frostbolt.

NEW IN 2.30.3
  - Buff Bar: all your elixirs show. Elixirs, flasks and scrolls no longer have to pass the
    "says how long it lasts" tooltip check (they are buffs by nature); it was dropping
    elixirs whose text didn't match or hadn't loaded. The check now only applies to
    Food & Drink and Other Usable.
  - Buff Bar: potions that give a buff (protection, swiftness ...) go with Elixirs & Flasks.
    Healing and mana potions stay under Potions (off by default). /reload is enough.

NEW IN 2.30.2
  - Buff Bar: finds more elixirs and flasks. Some are filed by the game as "Consumable",
    "Other" or even "Potion" instead of Elixir / Flask, so they were missed or put under
    another kind. Any consumable with "Elixir" or "Flask" in its name now counts as an
    elixir ("Scroll of ..." as a scroll).
  - Buff Bar: also reads "Lasts 1 hour" and "Duration: 30 min" as buff durations.
  - Buff Bar: items whose tooltip hadn't loaded yet are looked at again for about two
    minutes (was 10 seconds), so they don't go missing after logging in.
  - Buff Bar: new button "Print what the bar sees in my bags". It lists every consumable,
    its kind, and whether it's on the bar, in a hover list, or why it was left out.
  - Reminder: with "Group items by kind" on, all your elixirs share one button; the rest are
    in the list that opens when you hover it. /reload is enough.

NEW IN 2.30.1
  - Buff Bar: the pop-up list opens when you hover the button. No arrow to click any more.
    It closes when the mouse leaves the button and the list. It works in combat too. A small
    arrow mark on a button means it has a list. /reload is enough.

NEW IN 2.30.0
  - Buff Bar: grouped by kind, with pop-up lists. One button per kind (food, elixirs & flasks,
    scrolls, oils & stones, ...). It uses your chosen item of that kind. A small arrow tab on
    the button's top edge opens a list of the other items of that kind, going upwards.
    * Click an item in the list to use it; it also becomes that kind's main button.
    * The list opens in combat too. Swapping the main button waits until combat ends (the
      game doesn't let addons change clickable buttons in combat).
    * The list closes 1.5 seconds after the mouse leaves it.
    * Pinned items keep their own buttons.
    * Settings, "Pop-up lists": group by kind (on), and open Upwards (default), Downwards
      or Away from the screen edge. If your bar sits at the top of the screen, pick
      Downwards or Away from the screen edge.
    /reload is enough.

NEW IN 2.29.2
  - Buff Bar: items like the Basic Campfire Kit no longer show. Its text says "nearby for 1 min
    will gain benefits", which looked like a buff duration. A duration now only counts when it
    ends the sentence, the way real buffs read ("for 1 hour.", "Lasts for 30 minutes.").
  - Buff Bar: a switch for each kind of consumable, at the top of the tab under "Kinds":
    Food & Drink, Elixirs & Flasks, Potions, Scrolls, Weapon Oils & Stones, Bandages and
    Other Usable, plus "Reset kinds" and "Show hidden items again". Scrolls and Bandages are
    new kinds. Potions and Bandages show when you switch them on, even though they aren't
    buffs. New default for Other Usable is off; if you already had it on, it stays on.
    /reload is enough.

NEW IN 2.29.1
  - Buff Bar: only items that give a buff. It reads each item's "Use:" text and keeps it only
    when the effect lasts a while ("for 30 min", "for 1 hour", "well fed"). Plain food and
    water, healing and mana potions and other instant items are left out. Switch: "Only items
    that give a buff" (on). Pinned items always show. /reload is enough.

NEW IN 2.29.0
  - NEW: Buff Bar (QoL tab). Needs a full game restart (new file), not just /reload.
    * A bar of buttons for the buff items in your bags: food and drink, elixirs, flasks,
      scrolls, weapon oils, sharpening stones and weightstones. Click one to use it.
      Potions and other buff items (Juju, firewater and the like) have their own switches.
    * Weapon oils and stones: click for the main hand, right-click for the off hand.
    * Fills itself from your bags and starts at the top centre of the screen. While it's
      unlocked, drag it anywhere; lock it in the settings.
    * A button whose buff is already on you is dimmed and shows the time left (or hide those
      buttons, or leave them alone). Counts at or under 3 turn red (you can change the number).
    * Shift+right-click a button to hide that item. Ctrl+right-click pins it: it stays on the
      bar, first, even when you run out. You can also pin an item by name or ID in the settings.
    * Size, spacing, buttons per row, vertical, fade until mouseover. Test it from Test...
    * The game doesn't let addons change clickable buttons in combat: the buttons work in
      combat, but new or used-up items are added or removed once combat ends.

NEW IN 2.28.2
  - Settings window: the side menu group "LOOK" is now called "STYLE". /reload is enough.

NEW IN 2.28.1
  - Disenchant Helper: disenchantable items in your bags are now highlighted in vibrant green
    instead of purple. If you kept the old purple default it switches by itself; a colour you
    picked yourself stays. You can still change it under "Border colour". /reload is enough.

NEW IN 2.28.0
  - NEW: Fast Loot (QoL tab). Needs a full game restart (new file), not just /reload.
    * Fast loot: with auto loot on, every item is taken the moment a corpse opens, and the loot
      window doesn't flash up. It still shows when something is left: a Bind on Pickup item to
      confirm, full bags, or a slot locked by a group roll or master loot.
    * Auto greed: rolls Greed for you on green items in group loot (an option adds blue). Can
      roll Disenchant instead when it's offered. Bind on Pickup items are left to you unless
      switched on. Never rolls Need; purple items are always left to you. Each roll goes to chat.

NEW IN 2.27.0
  - Aura Timers: enemies show every debuff. Aimbot UI's own enemy icons are timed from your
    casts, so a debuff you don't cast yourself (a talent proc such as Winter's Chill, or another
    player's debuff) never got an icon, and the game's icons that do show it were hidden. New
    option, on by default: "Enemies: show every debuff". Enemies now show the game's own icons,
    with countdown numbers added wherever the game runs a timer. Turn it off to go back to the
    cast-timed icons only. Friendly targets are unchanged. /reload is enough.

NEW IN 2.26.0
  - NEW: Spell Coefficients (QoL tab). Needs a full game restart (new file), not just /reload.
    * Mouse over a spell (spellbook, action bar, chat link) to see its spell power coefficient
      and how much damage your spell power adds, e.g. "81.4%" and "+163 damage from your
      200 Frost spell power".
    * Every damaging Mage spell, rank by rank: Fireball, Frostbolt, Frostfire Bolt, Fire Blast,
      Scorch, Pyroblast, Flamestrike, Blast Wave, Arcane Missiles, Arcane Explosion, Arcane
      Blast, Arcane Wrath, Blizzard, Cone of Cold, Frost Nova, Ice Lance.
    * Data from the WoW Forever client (beta build 1.60.1). Ice Lance (the client has no value;
      ~0.10 measured from combat logs) and Arcane Blast (cut 40% in October, may be lower) are
      marked "not certain" in the tooltip.

NEW IN 2.25.0
  - NEW: Disenchant Helper (QoL tab). Needs a full game restart (new file), not just /reload.
    * Highlights items in your bags you can disenchant: a coloured border and a small Disenchant
      icon. Works in Bagnon and in the default bags. Only shows once you know Disenchant.
    * A Disenchant button: each click disenchants the next highlighted item. The game allows one
      cast per click or key press, so it can't empty your bags by itself. For a key: Key Bindings >
      AddOns > Aimbot UI > "Disenchant next item". Turn on Auto Loot.
    * Safe by default: only soulbound green weapons and armour (rings, necks, trinkets, cloaks
      too). Bind on Equip, blue and purple items each have their own switch. Shirts, tabards
      and cosmetic items never count.
    * Right-click the button to skip the next item this session; Shift+right-click to never
      disenchant it. If the game refuses (skill too low, can't be disenchanted) the button moves
      on to the next item by itself.

NEW IN 2.24.0
  - Sharp style: the settings window has rounded corners to match the rounded side menu buttons.
    The border, title bar, side menu and shadow all follow the curve, and the resize grip sits a
    little further in so it stays inside the corner. A thicker border keeps the curve even.
    The Modern and Classic styles are unchanged.

NEW IN 2.23.0
  - Sharp style: the side menu buttons are rounded. The selected one is filled with your theme's
    accent colour and outlined in it, with white text, so you can see at a glance where you are.
    The others have a thin outline and light up when you hover over them. The buttons also have
    a little more space between them. The Modern and Classic styles are unchanged.

NEW IN 2.22.1
  - Mana Costs: macros now show their cost. Newer clients report a macro that shows a spell
    with that spell's own ID, and we were treating it as the macro's number, so nothing was
    found. Both ways are handled now, and the macro's name is tried as a last resort.
    (Range Alert uses the same lookup, so macros work there too.)
  - /aimbot diag: Mana Costs lists each macro on your bars and the spell and cost it found.
  - Sharp style: the number box next to sliders is a little wider, so "100%" isn't cut off
    to "0%".

NEW IN 2.22.0
  - Sharp window style: each tab is now one long page that scrolls down, instead of tabs
    along the top. Every section is stacked in order under its own header bar:
      * the section name in the highlight colour with its description after it in grey,
      * a coloured line under the bar and clear space before the next section, so it's easy
        to see where one section ends and the next begins,
      * a - button on the right of the bar folds that section away (+ opens it again); folded
        sections are remembered. Search opens a folded section when it jumps to a setting.
    Two-column settings, swatches, eyes, gear pop-outs and previews are unchanged.

NEW IN 2.21.0
  - Sharp window style, more like a modern UI suite (other styles are unchanged):
      * Settings that belong together now share one line:
          - a colour that goes with a setting is a small swatch on that setting's line
            (e.g. Text size + Text color);
          - a "Show ..." switch becomes an eye on the line it controls; the line dims while
            it's hidden (e.g. FPS: Latency to show);
          - font, outline and text-size settings go into a pop-out behind a gear button, and so
            do "move left / right" + "move up / down" (Position) and Width + Height (Size).
        Every setting still works the same, Undo still works, and search still finds the ones
        inside a pop-out (it opens it for you). Rows of several colours (one per state or
        resource) stay as they are.
      * Live preview at the top of 11 tabs, updating as you change settings: Aura Timers,
        Auto Shot Timer, Combat Indicator, Damage Font, Durability Alert, FPS / MS,
        Loss of Control, Party Death Alert, Queue Timer, Range Alert, Talent Alert.
      * Polish: rows light up under the mouse, thin dividers between lines, and a soft glow
        on the selected side menu item.

NEW IN 2.20.0
  - Settings window: new "Sharp (compact)" style. Pick it under General > Theme > Style, then
    click "Reload now". Your current style stays the default until you switch.
      * Settings sit two to a line in each section (switches, sliders, colours, dropdowns);
        notes, buttons and lists still use the full width. A narrow window goes back to one
        column. Hover a label that's cut short to see all of it.
      * A tab's areas are tabs along the top of the page (like Display / Colors / General)
        instead of a list in the side menu. They wrap onto a second line if needed.
      * Each module in the side menu has a power button to turn it on or off; modules that
        are off are greyed.
      * Smaller, tidier text and spacing, section titles in small grey capitals, a logo and
        larger title, a boxed close button, the version at the bottom of the side menu.
      * Footer: Test..., Reset tab and Reload UI on the left, Undo and Done on the right.
      * The first time you use Sharp the window is widened to 880 so two columns fit.
  - New theme: Modern: Teal. Picking a colour theme keeps the Sharp layout.

NEW IN 2.19.7
  - Party Death Alert: no more "Party member" in the message. It now says "<Name> has died"
    with the skull, e.g. "Bob has died". With Privacy's private mode on, the name follows your
    Privacy setting: their class ("Mage has died"), or "Player" if you chose that. If Privacy
    is set to hide names completely, the class is shown so you still know who died.
  - The Test button shows the new wording.

NEW IN 2.19.6
  - Privacy: "Show my name in a colour" no longer leaks onto other names. If you targeted
    yourself and then an enemy (or any NPC), the target frame kept your name colour on their
    name. Now only your own name gets your colour; everyone else's goes back to normal.
  - /aimbot diag: new line showing your name colour, how many texts carry it, and how many
    times another name's colour was put back.

NEW IN 2.19.5
  - Aura Timers: other players' buffs were invisible under the target / focus frame. The game
    can refuse to tell addons a friendly player's buffs, so Aimbot UI's own icon row came up
    empty while the game's icons stayed hidden. Now, on anyone you can't attack, if no buffs
    can be read the game's own icons are shown instead (no timers from Aimbot UI there, but
    nothing goes missing). Enemies work as before.
  - /aimbot diag: the "game icons used instead" line now covers friendly targets and says why.

NEW IN 2.19.4
  - Escape menu: fixed the error "Texture:SetScale(): Scale must be > 0" when opening the menu
    (the button was squeezed to no height for a moment, which breaks the game's button art).
  - The Aimbot UI button is now the game's own button height, centred in the space after Shop,
    as wide as the other buttons, so it lines up with them instead of being a thin bar.
  - Its name is Aimbot UI blue again.

NEW IN 2.19.3
  - Escape menu: the Aimbot UI button now uses the same button style as the game's own menu
    entries (same look and text), is exactly as wide as them, and fills the whole space between
    Shop and AddOns. It can't be taller than that space without moving the game's buttons.

NEW IN 2.19.2
  - Aura Timers: switching target no longer wipes your timers. They stay with the enemy you
    put them on (by its GUID), and come back with the right time left when you target it again.
    A timer that ran out while you were away isn't brought back; an enemy you don't return to
    is forgotten after 10 minutes. If the client hides an enemy's GUID, switching still clears.
  - Escape menu: the button still stayed above the menu. The game's button names may be drawn as
    a separate text on each button rather than as the button's own text, which the last version
    couldn't read; both are read now. The first time you open the menu each session, a chat line
    says where the button went and which menu buttons it could read.

NEW IN 2.19.1
  - Escape menu: the Aimbot UI button now really goes into the menu list, between Shop and
    AddOns. The earlier tries measured where the game's buttons are, but on this client their
    sizes and positions are hidden from addons, so nothing was found and the button stayed above
    the menu. It now finds the buttons by their names and menu order, and is anchored to Shop
    and AddOns so the game itself works out the fit (nothing is measured).

NEW IN 2.19.0
  - Settings window: a bar along the bottom with
    * Test... (bottom left): one list of every feature that has a test (Auto Shot Timer, Combat
      Indicator, Party Death Alert, Diminish, Durability Alert, Loss of Control, Queue Timer,
      Talent Point Alert). Pick one to try it from any tab. The Test buttons are gone from the tabs.
    * Undo: puts back your last change (switches, sliders, dropdowns, colours), one at a time;
      a slider drag counts as one change. It shows how many changes can be undone.
    * Close.
    The old "Type /aimbot to open or close" line made room for it.
  - Escape menu: the Aimbot UI button didn't move into the list in 2.18.2, because it didn't
    find the game's menu buttons where it looked. It now looks a few levels down for them and
    tries again as the menu finishes laying out. /aimbot diag has a line saying where it ended up.

NEW IN 2.18.2
  - Escape menu: the Aimbot UI button now sits in the menu's list with the other buttons, in the
    space after Options / Shop. It only lines up with the game's buttons; none of them is moved
    or changed, so Log Out / Exit Game stay safe. If that space can't be found, it goes back
    above the menu.

NEW IN 2.18.1
  - Escape menu: the Aimbot UI button moved from under the menu to the top, just above the
    "Game Menu" title.

NEW IN 2.18.0
  - Escape menu: an "Aimbot UI" button now sits just under the game's Escape menu while it's
    open. Click it to close the menu and open the settings window, no typing needed. It's our
    own button: nothing is added to the game's menu itself, so Log Out / Exit Game are never
    affected. Turn it off in the General tab ("Show an Aimbot UI button on the Escape menu").

NEW IN 2.17.3
  - Aura Timers: countdowns are back on your debuffs. 2.17.0 switched the icons under the target
    frame to copies of the target's nameplate icons, whose countdowns can't be copied on this
    client, so they lost their numbers. The icons are your landed casts again, with their timers
    (as in 2.16.4), and the nameplate is only used to tell what really landed:
    * a cast counts once a new icon shows up on the target's nameplate (debuff or crowd-control
      row); a miss adds no icon and is dropped, whatever else happens on the target
    * a recast on a debuff that's still up restarts its timer when the game restarts that
      icon's countdown; a recast that misses leaves the old timer
    * traps: placing one shows nothing; when it catches, a new icon appears on the plate
      (crowd control for Freezing Trap, debuffs for Immolation / Explosive) and the timer starts
      then (Freezing 10 / 15 / 20 s, Immolation 15 s, Explosive 20 s). A trap that catches
      nothing in a minute is dropped.
    * Intimidation is timed from when the stun shows on the plate
    Without a nameplate, the older timing check is used.

NEW IN 2.17.2
  - Aura Timers: nameplate icons still had no countdown. Your diag showed the game's timer IS
    seen now (SetCooldown), but copying it failed every time: the times are hidden from addons,
    and the countdown widget most likely refuses hidden times handed to it this way. Copying now
    tries, in order: the same call, then the hidden times wrapped in a duration object (the form
    hidden times are meant to travel in), then the expiration-time call. Our countdown is also
    switched to "aura display time" like the game's own icon.
    /aimbot diag shows which way worked, or the exact refusal if none did.

NEW IN 2.17.1
  - Aura Timers: most nameplate-based icons had no countdown (your diag: 17 copied, 192 none).
    2.17.0 only noticed a timer the game set on an icon it was already watching, but the game
    sets a new icon's timer the moment it makes it, before Aura Timers can look. Now every
    countdown the game starts is noted as it happens (through the cooldown widgets' shared
    methods), so the timer is there no matter when the icon is first seen.
    /aimbot diag also lists the fields on the first nameplate icon and whether its countdown
    was seen, in case anything is still missing.

NEW IN 2.17.0
  - Aura Timers: your debuffs and crowd control on your target now come from the icons the
    target's nameplate shows. Your diag showed those icons are visible to addons (the aura
    lookups still find nothing), and the game puts exactly your debuffs and crowd control there
    the moment they land. So while your target has a nameplate:
    * a spell that misses never shows (no icon appears on the plate)
    * a trap shows when it actually catches the target (its crowd-control icon appears)
    * Intimidation shows when the stun lands
    * countdowns are copied from the game's own icon timers, so they're exact; when one can't
      be copied yet, the time comes from your landed cast as before
    * crowd control is listed first
    Without a nameplate (nameplates off, or out of range), the earlier ways are used.
    The cast check also uses the plate now: a cast only counts once a new icon appears on it.
    /aimbot diag shows the nameplate icons used and where each timer came from.

NEW IN 2.16.10
  - Aura Timers diag: /aimbot diag now also looks at the debuff icons your target's nameplate
    draws, and says whether addons can see them (how many icons, whether their pictures can be
    read or are hidden, and their countdowns). This tells whether landed / missed spells can be
    checked against the real debuffs on the nameplate. No change to what you see in game.

NEW IN 2.16.9
  - Aura Timers: placing a Freezing Trap started its timer right away. A trap was taken as landed
    as soon as the target's auras changed, and on this client they change all the time. Placing
    a trap (Freezing, Immolation, Explosive, Frost) now shows nothing; the timer starts only when
    the game reports the trap's effect (Freezing Trap 10 / 15 / 20 s by rank, Immolation 15 s,
    Explosive 20 s), or announces its aura. /aimbot diag shows traps placed and gone off.
    If the trap goes off and still nothing shows, the client isn't reporting the effect to
    addons; paste /aimbot diag after a trap and I'll look at it.

NEW IN 2.16.8
  - Aura Timers: hovering the space between (or just past) the icons showed some other aura's
    tooltip, from the game's hidden icons underneath. A see-through cover now sits under our
    icons and over the game's, as wide as the unit frame and one row lower than ours: hovering a
    gap shows nothing. It only takes mouse movement, so clicks still go through. It's only there
    while our icons show and their tooltips are on.

NEW IN 2.16.7
  - Aura Timers: hovering an icon showed the tooltip of a different aura. Our icons let the mouse
    pass through (2.13.4), so you were really hovering the game's hidden icon underneath, which
    is laid out differently (other size, other row length), so it was a different aura.
    * Our icons now sit on top of the game's hidden icons and show their own tooltip: always
      the aura that icon shows (by the aura's id; a cast-timed icon shows its spell).
    * Saved settings with our tooltips off are switched on once. "My icons show their own
      tooltip" in /aimbot timers still turns them off.

NEW IN 2.16.6
  - Aura Timers: crowd control shows again, with its time. Since 2.16.5 a cast had to change
    the target's auras within a second, but Intimidation stuns on your pet's next hit, seconds
    later, so it was thrown away as a miss.
    * Intimidation waits up to 6 seconds for the stun to land, and traps up to 30 seconds for an
      enemy to step in; their timer starts when it lands, not at the cast.
    * Known crowd control and stings count even when the client says the spell isn't harmful
      (Intimidation is cast on your pet): Intimidation, Scatter Shot, Concussive Shot, Scare
      Beast, Wyvern Sting, Viper / Scorpid Sting, Counterattack, Wing Clip, traps.
    * Known lengths are used before the description: Intimidation 3 s, Scatter Shot 4 s,
      Concussive Shot 4 s, Wyvern Sting 12 s (the game's own length wins once it's announced).
    * Your pet's casts count too (known debuffs only); its stun and your Intimidation show as one.

NEW IN 2.16.5
  - Aura Timers: a spell that missed still showed up as a debuff. A cast can "succeed" and
    still miss, and the game doesn't tell addons. Now a cast only counts once the target's
    auras change right around it (within a second); if they don't, it's treated as a miss and
    never shown.
  - Aura Timers: more ways to get real debuff times. The target's nameplate is now read too
    (the game may share more there), and aura announcements made for the target's nameplate
    count for the target. When either works, the times are the game's own, not estimates.
    /aimbot diag shows casts landed / missed and what the target's nameplate gives.

NEW IN 2.16.4
  - Aura Timers: your debuffs on enemies get their countdown from your own casts. Your diag
    showed that most debuffs you apply reach addons only as a "full update" with no details
    (3 announced vs 94 full updates), and every lookup finds nothing, so there was nothing to
    time. Now, when your harmful spell lands on your target, Aura Timers shows its icon with
    a countdown:
    * the length comes from what the game announced for that spell before (remembered between
      sessions), or else from the spell's description ("over 15 sec", "for 2 min")
    * a recast restarts it, it goes when its time is up, and a new target or a dead one clears it
    * spells without a debuff (Arcane Shot, Auto Shot, self buffs like Rapid Fire) are skipped
    Times from the description can be a little off if a talent changes the length; once the game
    announces that spell once, the real length is used. While your own icons show, the game's
    icons stay hidden, so other players' debuffs on that target aren't shown.
    /aimbot diag shows the casts tracked and how many spell lengths are known.

NEW IN 2.16.3
  - Aura Timers: your debuffs on enemies lost their countdown. Your diag showed the game does
    send the times (11 of 11 readable), but it also sends a "full update" many times a fight
    (112), and each one threw away the remembered debuffs. With nothing left, the game's own
    icons were shown instead, and those have no numbers. Full updates now keep them; a new
    target or focus still clears them, and debuffs whose time ran out are dropped.

NEW IN 2.16.2
  - Aura Timers: buffs and debuffs on the target / focus frame now wrap after 5 icons per row
    (it was 8, which ran far past the frame). Saved settings still on the old 8 are moved to 5;
    if you picked another number it is kept. Change it with "Icons per row" in /aimbot timers.

NEW IN 2.16.1
  - Lorti Style: fixed the error "Backdrop.lua:226: attempt to perform arithmetic on local
    'width' (a secret number value, while execution tainted by 'AimbotUI')". The outer shadow
    used Blizzard's backdrop template, whose code does maths on the frame's size; since 2.15.1
    the aura shadow sits on the icon, and this client keeps the icon's size secret. The shadow
    is now made of eight plain textures (corners and edges) that just follow the icon, so no
    size is ever read. Same look, for action buttons too. Empty slots still get no box.

NEW IN 2.16.0
  - New tab: Auto Shot Timer (/aimbot autoshot), for Hunters. A bar that fills up to your next
    Auto Shot, with a white marker where the shot's wind-up starts (0.5 s before haste). From
    the marker on, moving, jumping, casting something that stops Auto Shot, or the target going
    out of range holds the wind-up, and the bar turns red. Zero means the shot can go; the bar
    waits there until the game reports the shot.
    * Timing comes from the game's own shot reports (PLAYER_SWING), with a successful Auto Shot
      cast as the backup, and follows your ranged haste.
    * Hybrid mode (off by default): shows your main-hand swing while the target is in melee range.
    * Colours by range, Hunter class colour or one colour; width, height, texture, background,
      border, text size, marker, spark and seconds text can all be changed. Unlock to drag it.
    * Test button shows a 10 second preview (works on any class).
    Based on the idea of AutoShotTimer Forever by Antigravity and Gornax_; written new for Aimbot UI.
    If AutoShotTimer_Forever is also installed you'll see two bars: turn one off.
    NEW FILE: needs a full game restart (not just /reload) the first time.

NEW IN 2.15.1
  - Lorti Style: the borders on your own buffs and debuffs sat a little off, and empty slots
    showed dark boxes with nothing in them.
    * The border and shadow now sit on the icon itself, not the whole aura button (which also
      holds the time text, so the border came out too big and shifted).
    * A border only shows while the slot really has an aura. Empty slots and the game's
      placeholder frames get nothing, and when a buff runs out its box goes with it.
    /aimbot diag shows how many aura icons have borders and how many empty slots were skipped.

NEW IN 2.15.0
  - Window: the version number in the title bar is plain small text now, with no coloured box
    behind it. It follows the notes colour, and can be hidden.
  - More ways to style the window (General tab):
    * Look: font (game default, Friz Quadrata, Arial Narrow, Skurri, Morpheus, and two Aimbot
      UI fonts), text outline (none / thin / thick), text shadow, border thickness (modern
      style), and switches for the version number, the coloured mark before the title, the
      line under the title bar and the underline under each tab title.
    * Colors: highlight strength, and your own colour for the "AIMBOT UI" title.
    * Five new themes: Midnight, Ocean, Sand, Blood and Mono.

NEW IN 2.14.4
  - Aura Timers: your debuffs on enemies showed without their time left. The game can hand
    back an empty (zero) time for an enemy aura, and that was taken as "timer set". Every way
    of giving an icon its time is now checked, and a zero time moves on to the next way: the
    aura's own times first, then its id, then hidden times passed straight to the countdown.
    /aimbot diag shows which way each timer came from and what the aura events carried.

NEW IN 2.14.3
  - Aura Timers: your debuffs on an enemy could be missing from the target / focus frame. On
    this client the aura lookups can come back empty for an enemy even while your DoTs are on
    it, and the game's own icons were hidden. Two fixes:
    * The auras the game announces as they are applied (with their icon and time) are now
      remembered and shown, so a DoT you cast on your target shows with its countdown.
    * On an enemy where nothing at all can be read, the game's own icons are shown again (no
      timers, but your debuffs stay visible). An enemy with readable buffs keeps our icons, so
      the 2.13.3 enemy buff timers stay.
    /aimbot diag shows the aura events seen and when the game's icons are used instead.

NEW IN 2.14.2
  - Privacy: the BattleTag swap now covers the social window, which is where this client
    shows your tag (SocialUIFrame ... PersonalBattleTagDisplay, found with /fstack). 2.14.1 only
    looked in the old friends window, whose tag text is hidden here, so it swapped a text you
    never see. The tag is kept swapped while the social window is open, also when the game
    hides the text from addons. /aimbot diag lists where each swapped text lives.

NEW IN 2.14.1
  - Privacy: fixed your real BattleTag still showing in the friends window. The addon only
    changed one fixed text, which may not be the one this client's friends window shows (it
    can draw the name and the "#1234" part separately, next to a copy button). It now finds the
    BattleTag texts by what they show, swaps the name and number parts separately, and keeps
    them swapped while the friends window is open, so a redraw by the game is put right within
    a moment. Friends in your list are never touched.
    /aimbot diag now lists each BattleTag text found and what it is showing.

NEW IN 2.14.0
  - New: Loss of Control (Combat group, /aimbot loc). When you are stunned, feared, silenced,
    rooted and so on, a big icon of the effect shows in the middle of the screen with the time
    left counting down on it and the effect's name underneath. Built on the game's own loss of
    control data, so it covers whatever the game reports.
    Options: show the name, dark swipe, hide the game's own alert, sound, icon / number / name
    size, name colour. Unlock it to drag it anywhere, "Test" shows it for 5 seconds.
    This is a new file: fully restart the game (not just /reload) after updating.

NEW IN 2.13.6
  - Fixed: the repair, talent point, party death and +Combat / -Combat texts could stay
    invisible the first time they should show, until the text was unlocked and moved. The text
    frame was only given its screen position when a setting changed; it now gets it as soon as
    it is created.

NEW IN 2.13.5
  - Talent Point Alert: also reacts to the game's talent point / level change events, so it
    shows sooner after you level. /aimbot diag lists every place the point count can be read.

NEW IN 2.13.4
  - Aura Timers: no more double tooltips. The game's hidden icons still show their tooltip when
    hovered (addons can't turn that off), so our icons no longer show one of their own and let
    the mouse pass through. "My icons show their own tooltip" in the Aura Timers tab turns ours
    back on.

NEW IN 2.13.3
  - Aura Timers: enemy buffs have their time-left numbers again. 2.13.2 switched back to the
    game's icons (no numbers) on any enemy with no debuffs; that fallback is removed, since your
    debuffs on enemies are now read fine.

NEW IN 2.13.2
  - Aura Timers: your debuffs on enemies were invisible (the usual aura lookup returns nothing
    for enemy debuffs on this client, and the game's icons were hidden). Every other way the game
    offers to read auras is now tried in turn. If none works on an enemy, the game's own icons
    are shown instead (no timers, but your debuffs are visible) and ours are hidden so buffs don't
    show twice. /aimbot diag lists what each way returned.

NEW IN 2.13.1
  - Aura Timers: the target / focus aura row now starts right under the mana bar, lined up with
    its left edge. The time text is sized to fit the icon so it no longer spills over the next
    icon (own slider "Time text size", 0 = fit the icon), a little more space between icons,
    and a "Reset position" button.

NEW IN 2.13.0
  - Aura Timers: draws its own buff and debuff icons for your target and focus, each with a
    countdown of the time left. This client draws its own target aura icons where addons can't
    reach them, so they can't be given numbers; the game's icons are hidden instead (can be
    turned off). Buffs first, debuffs with a red border below, stack counts, tooltips on hover.
    Icon size, icons per row, how many, "only my debuffs" and position can be changed in the
    Aura Timers tab.

NEW IN 2.12.5
  - Aura Timers: looks for the target and focus aura icons where this client keeps them
    (TargetFrame.TargetFrameContent.TargetFrameContentContextual.Auras), found with /fstack.
    /aimbot diag now lists what is inside that container, and what the aura functions return
    for the target with other filters.

NEW IN 2.12.4
  - Aura Timers: also finds aura icons kept in icon pools under other names on the target and
    focus frames. /aimbot diag now digs further: how many buffs and debuffs the target really
    has, every cooldown widget on the target frame, its icon pools, and any frame in the game
    carrying an aura id, so the next report shows exactly where this client keeps the icons.

NEW IN 2.12.3
  - Aura Timers: also finds classic style aura buttons (TargetFrameBuff1, TargetFrameDebuff1...)
    and looks up their aura by slot number, so those icons get time-left numbers too.

NEW IN 2.12.2
  - Aura Timers: now finds the buff and debuff icons on this client's target and focus frames
    (they are not kept where the retail client keeps them, so 2.11 / 2.12.1 found none). Nameplate
    icons without a game timer also get the numbers-only timer. /aimbot diag now also lists how
    the target frame's icons are built (the "probe" lines) to help if a layout is still missed.

NEW IN 2.12.1
  - Aura Timers: buffs on enemy players (and any other target / focus aura icon the game draws
    no timer on) now get time-left numbers too. Aura Timers puts its own numbers-only timer on
    those icons, filled from the aura's own time. /aimbot diag shows how many icons got one.

NEW IN 2.12.0
  - Combat Indicator: "+Combat" (red) and "-Combat" (green) in the middle of your screen when you
    enter and leave combat. Text size, both colors, how long it stays, and "Lock position" (untick
    it and drag the text anywhere). Each of +Combat / -Combat can be turned off, and there is a
    Test button. The target / focus icons are unchanged.
  - Party Death Alert: a skull icon after "<Name> died" (can be turned off).

NEW IN 2.11.0
  - New module: Aura Timers (Combat). Time-left numbers on buff and debuff icons, so you can see
    how long your DoTs and crowd control have left on your target, focus and enemy nameplates.
    The game counts the time itself, so it keeps working even where the client hides aura times
    from addons. Choose target / focus / nameplates and the number size for each. It is a new
    file, so FULLY RESTART the game once after updating. Shortcut: /aimbot timers

NEW IN 2.10.0
  Three new on-screen alerts (each has its own tab and on/off switch). They are new files, so
  FULLY RESTART the game once after updating; /reload is not enough the first time.
  Only you see them; nothing is sent to chat. Each has text size, color, a Test button and
  "Lock position": untick it and drag the text anywhere, then lock it again.
  - Party Death Alert (Combat): "<Name> died" in the middle of your screen when a party member
    dies, name in class color, with a sound. Fades after a few seconds (adjustable). Optional for
    raid members too. Feign Death is ignored. With Privacy's private mode on it shows the class
    instead of the name.
  - Durability Alert (Quality of life): a pulsing "Repair your gear: 35%" that stays on screen
    while your gear is below 40% (adjustable), until you repair. Measures your most damaged item
    or the average of all gear, counts broken items, sound when it first drops.
  - Talent Point Alert (Quality of life): a pulsing "1 unspent talent point" that stays on screen
    until you spend it. Hidden in combat and while the talent window is open (both optional),
    sound when you get a new point.
  - New /aimbot shortcuts: death, repair, talent.

NEW IN 2.9.4
  - Lorti Style: new "Hide the colored background behind names" option under "Frame art and
    portraits" (on by default). Removes the red / yellow / green strip behind the target and focus
    name. Untick it to bring the strip back.

NEW IN 2.9.3
  - Removed the Lorti Style "Solid name background" option from 2.9.1 / 2.9.2. The strip behind
    unit names is the game's own art again, exactly as before.

NEW IN 2.9.2
  - Lorti Style "Solid name background": the solid bar now lines up with the health bar under it
    (same width, same height as the game's strip) instead of running under the portrait. The
    game's faded strip is hidden while it is on and comes back when you untick it.

NEW IN 2.9.1
  - Lorti Style: new "Solid name background (no fade)" option under "Frame art and portraits"
    (on by default). The colored strip behind the target and focus name (red, yellow, green) is
    the game's own art, which fades out toward the edge; it is now drawn as a solid bar in the
    same color. Untick it to get the game's faded art back. /aimbot diag lists the name bars found.

NEW IN 2.9.0
  Four new modules (each has its own tab and on/off switch). They are new files, so FULLY RESTART
  the game once after updating; /reload is not enough the first time.
  - Queue Timer (Quality of life): when a dungeon, battleground or arena queue pops, a bar counts
    down the seconds left to accept, a sound plays through the Master channel (heard even with game
    sounds down), it ticks every second near the end, and the game's taskbar icon flashes.
    Battlegrounds and arenas show the real time left; the dungeon finder counts from 40. Has a Test
    button, and the bar can be resized and moved.
  - Nameplate Icons (Combat): class icon above friendly players (optionally instead of their name,
    or only while Privacy's private mode is on), a healer icon on healers (enemy healers in arenas
    from their spec, anywhere else once they cast a healer-only spell; your group's healers from
    their role), and enemy players' PvP racial (Will of the Forsaken, Every Man for Himself,
    Stoneform...) next to their health bar.
  - Combat Indicator (Combat): crossed swords next to your target / focus frame while they are in
    combat, "Zzz" while they are not. Optional on yourself too, with size and position sliders.
  - Interrupt Ready (Combat): while an enemy casts, your interrupt (Kick, Pummel, Shield Bash,
    Counterspell, Earth Shock, Silence, Spell Lock...) shows next to their cast bar on nameplates,
    target and focus: green edge = ready, grey with a timer = on cooldown. Hides on casts that
    can't be interrupted.
  - New /aimbot shortcuts: queue, plates, combat, kick.

NEW IN 2.8.18
  - Privacy: new "Friendly name range (yards)" slider under "Show friendly players' names above heads"
    (default 60). While friendly names are on it raises how far away nameplates show, so friendly
    names appear from further away (this also applies to enemy plates). The game has its own maximum;
    the note under the slider shows the distance the game is really using. Your own range is put back
    when private mode is turned off. /aimbot diag shows it on the "friendly names" line.

NEW IN 2.8.17
  - Privacy "Show friendly players' names above heads" now actually turns on. This client uses the
    newer names for the friendly nameplate settings (nameplateShowFriendlyPlayers,
    nameplateShowOnlyNameForFriendlyPlayerUnits...), and 2.8.14 only set the older names, which the
    game ignored. Both sets are now listed and whichever exists is used. While it is on, friendly
    pet, guardian, minion and totem plates are also off so only players get a name; everything is put
    back when private mode is turned off. /aimbot diag shows the real values of these settings.
  - Side menu a little wider again so "Double Press (Wannabe AHK)" fits without "...".

NEW IN 2.8.16
  - Renamed "Button Sparkle" to "Button Flash". Your settings carry over. /sparkle still works, and
    "/aimbot flash" now opens its tab too.
  - Renamed "Double Press" to "Double Press (Wannabe AHK)". The side menu is a little wider, and a
    "(...)" note at the end of a name is drawn smaller and grey so the full name fits.

NEW IN 2.8.15
  - Fixed the "AddOn 'AimbotUI' tried to call the protected function 'UNKNOWN()'" error from Double
    Press. The invisible key watcher (used to flash Button Sparkle on your doubled keys) re-set a
    keyboard setting on every key press, and the game blocks that call in combat. It is now set once,
    out of combat, and the key presses themselves no longer touch it. The "never double" key picker
    got the same guard.

NEW IN 2.8.14
  - Privacy: new option "Show friendly players' names above heads (as their Privacy name)". While
    private mode is on it turns on the game's friendly nameplates in names-only mode (no health bar)
    and swaps each friendly player's name for your Privacy name (class, "Player" or nothing), so you
    can still see who is on your side. Friendly NPC plates stay off and your own name is not shown.
    Your nameplate settings are put back when private mode is turned off. In dungeons and raids the
    game locks friendly nameplates (an addon can't change their text), so they stay off there and come
    back when you leave. Nameplate settings can't change in combat, so a change waits until combat ends.

NEW IN 2.8.13
  - New CLASSIC style for the Aimbot UI window, made to look like the game's own option panels: a stone
    (or gold) dialog border, a dark textured background, gold labels with white section titles and a
    divider under each, the game's checkboxes (on the left of each setting), red game-style buttons,
    game-style sliders and drop-down boxes. This is now the default look.
  - Real drop-down lists: clicking a choice box (themes, modes, positions...) opens a list to pick
    from, instead of stepping through the options one click at a time. Works in both styles.
  - More themes (General tab > Theme), each with its own look:
      Classic: Stone, Gold trim, Rock, Marble, Tooltip (thin border), Horde, Alliance
      Modern:  Aimbot Blue, Crimson, Emerald, Violet, Gold, Ember, Frost, Fel, Rose, Graphite, Pure black
    plus "Style" (Classic or Modern), "Classic border" (Stone, Gold trim, Thin, None) and
    "Classic background" (Dark, Rock, Marble, Plain color). Switching between Classic and Modern
    needs a reload, so there is a "Reload now" button; borders, backgrounds and colors change live.
  - "Reset all window colors" now resets to the theme you picked instead of always Aimbot Blue.

NEW IN 2.8.12
  - A more modern look for the Aimbot UI window:
      * round toggle switches (pill track with a round knob), round slider handles and round on/off
        dots in the side menu
      * flat buttons with a soft accent wash on hover, and flatter text boxes and slider value boxes
      * cards have a softer background, a faint top light, a round accent dot before the title and
        their short description underneath
      * a bigger page title with a short accent underline, and "On"/"Off" next to each tab's switch
      * the version shows as a small chip in the title bar, the close button turns red on hover
      * a soft shadow around the window, a thinner scrollbar, and a little more breathing room
    The round shapes use a new image (media\ui\circle.tga), so FULLY RESTART the game once (a
    /reload will not find a new file). Until then they show as squares and everything still works.
  - Fixed: in 2.8.11 the General tab stopped part way (the module on/off list was missing) because
    of the new side menu sorting. It builds fully again.

NEW IN 2.8.11
  - Side menu tidied up. Diminish and Spell Trainer moved into Quality of Life, so each group now shows
    once: LOOK, COMBAT, then QUALITY OF LIFE, with the modules A-Z inside each group (the module list on
    the General tab uses the same order). Group names have a thin divider line and a bit more space
    above them, the on/off dots are a little smaller and the +/- markers are softer.
  - Help: the list of /aimbot tab names now includes mute, fps, privacy and dr.

NEW IN 2.8.10
  - Privacy: targeting yourself (or anyone) no longer flashes the real name for a moment before your
    Privacy name shows. The name on the target, target-of-target and focus frames is now swapped in the
    same instant the game draws it, instead of on the next check a moment later. The name texts are
    looked up once and remembered, and the fix only runs when you change target or focus, so there is no
    extra work every frame and no FPS cost. /aimbot diag now shows how many instant fixes ran.

NEW IN 2.8.9
  - Every slider in the window now lets you type a value. Click the number on the right of a slider,
    type the value you want and press Enter. Escape, or clicking somewhere else, puts the old value
    back. A typed value is kept inside the slider's range and rounded to its step, and you can type
    "%" or "s" after it or use a comma for the decimal point. The drag bar still works as before.

NEW IN 2.8.8
  - Diminish: YOUR own DR icons now sit in the middle of the screen, just below your character, instead of
    under the player frame, and you can drag them anywhere. Diminish tab > Your icons: tick "Unlock your
    icons to drag them", drag the blue box, then untick it to lock them. They have their own size slider
    (bigger by default), "Back to the middle of the screen" resets them, and "Your icons go" switches
    back to the player frame if you prefer.

NEW IN 2.8.7
  - Diminish (new tab "Diminish", or /aimbot dr): diminishing returns icons on your target and focus
    frames, on enemy nameplates, and for yourself (under your player frame). One icon per kind of crowd
    control (stuns, incapacitates, disorients, roots, silences, and optionally disarms). The border shows
    what the NEXT one will do: green 50%, yellow 25%, red immune, and the timer counts down to the reset.
    "Show test icons" lets you line them up. Size, spacing, colours, timer / % text and the position of
    each group can be changed.
    Inspired by the Diminish addon by Wardz (MIT); new code. Forever closes the combat log that Diminish
    used, so this reads the game's own DR event, and falls back to crowd-control debuffs the game lets
    addons see (classic rules: 18 s reset, 50% / 25% / immune; a 2-step mode is in Tracking).
    FIRST VERSION, written without being able to test it in game: run /aimbot diag after some PvP. It
    records what the game's DR event sends, so it can be fixed for Forever. Grey icons mean the game
    sent the DR with hidden (secret) details.

NEW IN 2.8.6
  - Privacy: new switch "Allow whispers from everyone (real names)" (Privacy tab > Chat). While private
    mode is on, whispers from everyone - other characters AND Battle.net friends, ones you get and ones
    you send - show in chat exactly as normal, with the sender's real name instead of "Player" or a
    class name, so you can see who it is and reply with R or by clicking the name. Off by default.
    It wins over "Keep whispers out of chat". Names in those whispers WILL be visible on stream.
  - /aimbot diag now says how whispers are being handled.

NEW IN 2.8.5
  - Double Press + Button Sparkle FIX: Double Press was reading its own key bindings back as if they were
    yours, so every rescan wrapped the action button in another hidden helper button (194 of them instead
    of about 50) and the sparkle was drawn on an invisible helper. It now always finds the real button,
    so the sparkle shows on the button you pressed. The helper buttons also stop piling up.
  - The raw-key backup path no longer gets stuck if a key release is missed.

NEW IN 2.8.4
  - Privacy performance fix (FPS drop / lag with nameplates): private mode no longer re-scans every
    frame several times a second. Names are now changed only when the game redraws that one name
    (raid frames, nameplates) or when you target / focus / group changes, with a light once-a-second
    safety check. Chat bubble and minimap settings are only touched when something actually changes.

NEW IN 2.8.3
  - Privacy: private mode is now ALWAYS switched on at login and /reload (no toggle needed each time).
    The key / /aprivacy still toggles it for the current session; the Privacy tab's Enabled switch turns
    the whole module off.

NEW IN 2.8.2
  - "/aimbot diag" (and Maintenance > Run diagnostics) now opens a copy window with the whole report
    (Ctrl+A, Ctrl+C to copy it), still prints it to chat, and also saves it in your settings file as
    "lastDiag" (written to disk when you /reload or log out).
  - Double Press + Button Sparkle: the flash now also listens on the real action button itself, so any
    press that reaches it (including the Double Press proxy buttons) flashes, whatever path it took.
  - Diagnostics for Sparkle now show real-button clicks seen, the last few triggers, and why any flash
    was dropped (hidden button, empty slot, debounce, combat-only, module off).

NEW IN 2.8.1
  - Privacy fix: your name on the player frame / portrait (and target, focus, party) is now found by
    what the text says, anywhere inside the unit frame, so it works with restyled frames such as
    BetterBlizzFrames instead of relying on a guessed path.
  - Privacy: new option "Hide the names the game draws above heads (including yours)": the green name
    over your character (and other players / pets, plus guild and title lines) is the game's own setting,
    so it is switched off while private and put back afterwards (also after a crash or logout).
  - "/aimbot diag" Privacy lines now list every name text found and what it currently shows.

NEW IN 2.8.0
  - Privacy / stream mode (new tab "Privacy", or /aprivacy). One switch (a key in Key Bindings > Aimbot UI,
    /aprivacy, or "turn on at login") makes the game safe to show on stream:
      * other players' names on unit frames, party/raid frames and nameplates become their class, "Player"
        or nothing; NPCs and pets keep theirs
      * YOUR name shows as a name you type (optionally in a colour), and your BattleTag in the friends
        window shows as a made-up one
      * chat shows the same swapped names (your own lines use your made-up name); emotes too
      * whispers are kept out of chat and stored in a private inbox you read later; chat only says how many
        are waiting; chat bubbles are hidden (and put back afterwards, even after a crash)
      * minimap zone name and clock can be hidden; optional small PRIVATE MODE tag
      * Be right back screen: /aprivacy brb or its key covers the screen with your message and a timer
    Turn private mode off and everything is put back.
    This is NEW CODE written for Aimbot UI from the public feature description of ForeverEnhancedPrivacy.
    That addon is "All rights reserved" and forbids copying, so none of its code was used or read.
    Not covered (the game does not let addons change them, or I did not attempt them): names in tooltips,
    some right-click menu titles, the guild roster / news / mail / group finder names, gold, the world map,
    zone-change banners. See the "Good to know" area. It is not a security tool.
    If ForeverEnhancedPrivacy is also loaded, turn one of the two off.

NEW IN 2.7.1
  - Double Press + Button Sparkle: the flash now has a second, independent trigger. An invisible
    key watcher in Double Press listens to the real key down / key up of every doubled key and tells
    Button Sparkle which button was pressed (it lets the key carry on to the game, so nothing is blocked).
    It works alongside the old hand-off from the hidden click-buttons; duplicates are dropped.
    "/aimbot diag" now shows how many key downs / ups the watcher saw and how many it handed to the sparkle.

NEW IN 2.7.0
  - Search box at the top of the side menu. Type part of a setting's name (e.g. "red color", "lock",
    "outline") and the side menu turns into a list of matches from every tab, each showing which tab and
    area it lives in. Click one (or press Enter for the first) and it jumps there and flashes the
    setting. Escape or the x clears the search. Tab names and area names are searchable too.
  - FPS / MS counter (new tab "FPS / MS", or /aimbot fps). Shows frame rate and latency at the bottom
    centre of the screen, e.g. "144 fps   23 / 41 ms" (home / world latency). Choose home, world or both,
    show or hide either number, colour them green / yellow / red by how good they are, change size, outline
    and background, and unlock it to drag it anywhere ("Back to bottom centre" resets it).

NEW IN 2.6.2
  - The big "Choose an area" list and the "< All areas" button are gone: the side menu dropdown
    replaces them. Clicking a tab opens its first area straight away (Chat Mute opens on Muted
    players), and the dropdown rows switch areas. The side menu is wider, rows have a guide line,
    the current area has an accent bar, and notes in brackets are left off the short side labels.

NEW IN 2.6.1
  - Side menu dropdowns: every tab now has a + / - on the right. Click a tab and it opens a list of
    its areas right under it (like a settings tree); click an area to jump straight to it, click the
    tab again to close the list. Only one list is open at a time, the current area is highlighted,
    and the side menu scrolls with the mouse wheel when a list is long. The "< All areas" button
    inside the page still works.

NEW IN 2.6.0
  - Chat Mute (new tab "Mute", or /amute). Mute players, whole guilds, words and phrases
    (* is a wildcard), plus optional filters for links, ALL-CAPS shouting, repeated messages
    and strangers in public chat. Muted people are hidden from chat (and their speech bubbles in
    the open world), and their old lines are cleared from your chat windows.
    SPEAK TIMES: set when muted people may talk, e.g. "mon-fri 6pm-9pm" or "daily 8:00-10:00"
    (local or server time, midnight crossing works). Mode "Muted, except during these times" or the
    reverse. Quick "let them talk for N minutes" button and /amute allow 15, /amute stop.
    A "Never mute" list (players, guilds, friends, your guild, your group) always wins.
    Guilds are learned passively when you target or mouse over a player, or see them in your group
    (no /who spam). A mute of a guild only works for people the game has shown you.
    Optional: auto-decline guild/group invites, duels and trades from muted people. /amute target,
    /amute guild, /amute unmute NAME, /amute status.
    This is NEW CODE written for Aimbot UI from OlympusMute's public feature list. OlympusMute is
    "All Rights Reserved", so none of its code was copied. They can run side by side, but then
    turn one of them off so lines are not filtered twice. Not included: a tooltip line, /who scans.
  - Range Alert: the red is now Bartender's look: the whole button icon turns red (default 0.8, 0.1,
    0.1) while your target is out of range, and goes back to normal when you are in range. It replaces
    the old see-through red overlay. Same idea as Bartender, original code (Bartender is also
    "All Rights Reserved"). "Per button" and "Whole bar" modes and the distance readout are unchanged.

NEW IN 2.5.0
  - Spell Trainer now uses the Forever spell data from the What's Training? addon you have installed
    (class spells with costs, required ranks and talents, quest-reward spells, weapon skills and the
    cities that teach them). The data is built in, so you no longer need to visit a trainer first.
    Hover a spell for details, right-click to ignore it, shift-click to link it. Colors are editable.
    Not included: hunter pet abilities, warlock demon tomes and profession recipes.

NEW IN 2.4.1
  - Memory Cleaner: fixed stutter. Automatic cleans are now done in tiny slices (no freeze), stop
    when combat starts, and happen at most every 5 minutes. "Clean after combat" is off by default.
    The heavy per-addon memory scan now runs only on its button and about every 20 minutes while idle.

NEW IN 2.4.0
  - Cleaner window: every tab now opens a LIST OF AREAS. Click an area to see just its options,
    then click "All areas" (or the tab name again) to go back. No more giant scrolling pages.
    Previews (Button Sparkle, Damage Font) stay on screen while you tweak.
  - Color themes for the window (General > Theme) plus separate colors for the background,
    title bar, side menu, border, highlight and text.
  - More colors: Mana Costs (one color per resource, can't-afford color, font, opacity),
    Range (readout in/out of range colors, outline), Lorti Style (your own health and mana bar
    colors, macro name and item count colors). Lorti's options are split into 7 areas.

NEW IN 2.3.0
  - Memory Cleaner (QoL tab, or /aimbot clean): "Clear Cache" button that runs a full garbage
    collection, optional automatic cleaning (timed, after loading screens, after combat - never
    in combat), and a Leak Watch that lists the biggest addons and warns when one stays far
    above its starting size after a clean. It can't free memory an addon is truly holding on
    to (only /reload does) and can't delete the game's Cache folder on disk.

NEW IN 2.2.4
  - Damage Font checks that the game has registered the font file, and says so if not
    (fully quit and restart WoW once after installing new files).

NEW IN 2.2.3
  - Button Sparkle: survives secret-value geometry errors (e.g. in combat) and reports them in /aimbot diag.

NEW IN 2.2.2
  - Button Sparkle works again for keys handled by Double Press.

NEW IN 2.2.1
  - Fixed "execution tainted by AimbotUI" errors (health bars / pet frame / WeakAuras).
    Lorti Style no longer calls Blizzard's health bar code itself. Do a /reload.
  - Damage Font: re-applied after every addon loads, warns about other combat text addons
    (e.g. the standalone NiceDamage - disable it, this tab replaces it), shows whether
    floating damage numbers are on, and has a button to turn them on.
    A new font needs you to LOG OUT TO THE CHARACTER SELECT SCREEN and back in. /reload is not enough.

WHAT IS INSIDE (each one is its own tab with its own on/off switch)
  General        Window size, opacity, colors, scale, lock; module list; reset
  Lorti Style    The Lorti UI look, rebuilt for Forever's Retail-style frames:
                 action button borders/shadows/icon crop, hotkey and macro text,
                 dark frame art, class/reaction colored health bars, class
                 portraits, hide hit numbers, buff/debuff borders, dark windows,
                 minimap wheel zoom. Every option can be toggled separately.
                 Every action button gets a solid black edge (thickness and
                 color adjustable) so no stray corner pixels show.
  Damage Font    NiceDamage fonts (8 styles) for floating combat text.
                 IMPORTANT: needs a FULL game restart, /reload is not enough.
  Button Flash   jButtonFlash-style flash on your action buttons. Defaults match
                 jButtonFlash exactly (white star pops to 1.5x, shrinks away
                 spinning 90 degrees in 0.3s). Options: 6 presets, live preview,
                 press or release trigger, keyboard / mouse, 7 shapes, custom /
                 class / random color, opacity, size, speed, padding, linear or
                 eased motion, draw layer, and optional extra layers (burst,
                 ring, flying stars) each with their own timing.
                 Also flashes Bartender4 / Dominos / ElvUI buttons if present.
                 (/sparkle on|off|test)
  Mana Cost      Mana/resource cost on action bar spells. Position: top / bottom /
                 any corner / center, plus left-right and up-down nudge sliders.
  Range Alert    Action button icons turn red when your target is out of range,
                 red clears when in range. Optional distance readout.
  Chat Mute      Mute players / guilds / words, with speak times when they may talk.
  FPS / MS       Frame rate and latency counter, bottom centre of the screen.
  Privacy        Stream mode: fake name / BattleTag, class names, whisper inbox, Be right back screen.
  Queue Timer    Countdown bar, sound and taskbar flash when a queue pops.
  Nameplate Icons  Friendly class icons above heads, healer icons, enemy PvP racials.
  Combat Indicator Swords / Zzz next to target and focus: are they in combat?
  Interrupt Ready  Your interrupt next to enemy cast bars, green when ready.
  Diminish       DR icons on target, focus, enemy nameplates and you (green 50%, yellow 25%, red immune).
  Spell Trainer  WhatsTraining-style list. Open your class trainer once per
                 class to fill it, then it is remembered.

  Double Press (Wannabe AHK)   (category QoL) RougeUI's "Wannabe AutoHotKey": every action bar key
                 presses twice, on key down and on key up. Off by default; turn on
                 with the Enabled switch. Keys you add to the list stay single
                 (use "Add a key", then press it), and macros with /cancelaura or
                 any /cancel... command are skipped automatically. Click a key in
                 the list to switch it between double and single. Works with the
                 default bars, Dominos and Bartender4. Turn off RougeUI's own
                 AutoHotKey option, or the two will fight over your keys.

COMMANDS
  /aimbot  /aui                open or close the window
  /aimbot lorti | damage | sparkle | mana | range | trainer | double | mute | fps | privacy | dr | general
  /sparkle on | off | test
  /aprivacy  (on | off | toggle | inbox | brb | status)
  /amute  (target | guild | allow 15 | stop | status | unmute NAME | on | off)
  /aimbot diag                 prints a diagnostic report (see below)

IF SOMETHING DOES NOT LOOK RIGHT
  Forever's frame names could not be tested from outside the game. Every part
  of the Lorti Style module is isolated, so if one part cannot find a frame it
  is skipped and the rest keeps working. Open the Lorti Style tab and press
  "Run diagnostics" (or type /aimbot diag) and send me the output.
  Some options need /reload to fully undo after turning them off.

NOT PORTED
  Lorti's "Thick Frames" option is not included (it edits Blizzard frame
  layouts, which is not safe on Forever's engine).

CREDITS
  Lorti UI Classic artwork and feature set: Lorti, Chordsy, Macumba, Knall,
  Jozh, Xyz, Arrone, Redskin. NiceDamage fonts: Montyburns.
  Logic re-written for Forever. See CREDITS.txt inside the addon folder.
