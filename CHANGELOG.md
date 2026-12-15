# Changelog

All notable changes to Aimbot UI, newest first. The latest version is also summarised under "What's new" in [README.md](README.md).

## 2.47.0

- **New module `Modules/ItemLevel.lua` ("Item Level", QoL, `enabled = true`)**, written from scratch (user request: item level of all gear).
  - Tooltips: `TooltipDataProcessor.AddTooltipPostCall(Item)` (fallback `OnTooltipSetItem` on GameTooltip, ItemRefTooltip and the shopping tooltips). The item comes from `tooltip:GetItem()`, then `data.hyperlink`, then `data.id`. The line is `ITEM_LEVEL` formatted, and it is skipped if `data.lines` or the tooltip's text already matches it. Gear only: not bags, quivers or non-equippable items. Once per tooltip until it is cleared or hidden. Secret values are skipped.
  - Item level: `C_Item.GetItemInfo` (or `GetItemInfo`), raised to `GetDetailedItemLevelInfo(link)` when the client has it.
  - Character sheet and inspect window: our own font strings on the `Character<Slot>Slot` / `Inspect<Slot>Slot` buttons (created with `CreateFontString`, kept in our own table, no fields written). Read with `GetInventoryItemLink`. The inspect unit is `InspectFrame.unit` (read), falling back to `target`. Updated on `OnShow` (HookScript), `PLAYER_EQUIPMENT_CHANGED`, `UNIT_INVENTORY_CHANGED` (player), `INSPECT_READY`, and throttled on `GET_ITEM_INFO_RECEIVED`. Items still loading are retried after 0.5 s. No work is done while the frames are closed.
  - Average: 17 slots (shirt and tabard left out, ranged / relic counted), empty slots count as 0, and a 2H weapon counts twice when the off hand is empty. Shown at the top of the character model / inspect model.
  - Options: tooltip, character, inspect, average, colour by quality, text size 9-20, position (bottom / top / middle). The numbers use the Game Font when it is on. Slash aliases: `ilvl`, `itemlevel`, `gear`, `gearscore`. `/aimbot diag` shows the hook type, counts and your average.
- Tests: new `test_itemlevel.lua` (38): lookups (link, bag, cloth, unknown, secret); tooltip line, no duplicate, existing line, non-gear, secret, option off; average maths; character slots, colour, empty slot, unequip, options, position, module off, closed sheet; inspect with a secret link; OnShow hooks; TOC; no leaked globals. It fails on 2.46.8 (no module).

## 2.46.8

- **Chat error** (user screenshot): `GameFont.lua:271: attempt to compare local 'done' (a secret boolean value, while execution tainted by 'aimbotui')`. On this client `FontString:SetFont` can return a secret boolean, and the code compared it (`done ~= false`). The font had already been applied, so only the log entry was skipped and the error reported. New `Refused(done)`: a secret answer counts as success, and only a readable `false` counts as refused. Used for the combat text lines and the font object pass.
- Tests: `test_gamefont.lua` 13 (Refused helper; secret answer keeps our font and reports no error). It fails on 2.46.7. 54 checks in total.

## 2.46.7

- **Cause found from 2.46.6's saved `combatLog`:** `CombatTextFont`'s flags on this client are `"FILTER, FIXEDHEIGHT"`. Every earlier attempt passed those flags on: 2.46.0 (font object), 2.46.4 (SetFont on the line) and the 2.46.5 twin. `FIXEDHEIGHT` spreads out or squashes any font but the game's. The log also showed the message, the line's position and the twin's width are all secret here (`msgSecret = true`, `width/x/y = <secret>`). So the twin approach can't verify itself, and it is removed.
- Now: the post-hook on `CombatText:AddMessage` gives the newest `activeFontStrings` line (non-crit) `SetFont(ourFile, CombatTextConstants.MessageHeight or 25, flags without FIXEDHEIGHT)`. `FILTER` and any outline are kept. Crit lines are left alone, and a refused file falls back to `SetFontObject(CombatTextFont)` + `SetTextHeight(25)`. `combatLog` keeps logging (`line set`: game flags, flags used, resulting size and flags).
- Tests: `test_gamefont.lua` 11 rewritten (flag stripping; absorb line gets our font at 25 with `FILTER` only and no `SetTextHeight`; crit, refused file, option off and module off keep the game setup; log; hooked once). It errors on 2.46.6. 49 checks in total.

## 2.46.6

- **No text at all on Ice Barrier with 2.46.5** (user). The game's line was made see-through but the twin was not seen, and the cause can't be told offline. Fail-safe: after the twin is set up, its `IsVisible()`, `GetStringWidth()` and `GetCenter()` are checked. The game's line is only made see-through when the twin is visible, has a non-zero, non-secret width and has a position. Otherwise the twin is hidden and the game's line stays as it is.
- Diagnostics: `combatLog` (last 12 entries) in `AimbotUIDB.mod.gamefont`, saved on `/reload`. Each entry holds the step (`twin set` / `twin not usable, game line kept` / `twin SetFont refused` / `twin SetText failed` / `twin SetPoint failed` / `twin hidden early`), the twin's visibility, width and centre, the game line's centre and alpha, whether the message is secret, and the font flags. `/aimbot diag` prints the last 5.
- Tests: `test_gamefont.lua` adds: invisible twin keeps the game line visible; no twin left showing; failure and success are logged; log capped at 12. 3 of the new checks fail on 2.46.5. 54 checks in total.

## 2.46.5

- **Combat text spread out again with 2.46.4** (user screenshot: "+ 8 5 6 ( a b s o - b )"). `SystemFont_World` (which `CombatTextFont` inherits) is declared `fixedSize="true"`. A combat text font string lays out any non-game font with wide gaps, whatever size `SetFont` gets. So the game's lines are no longer given our font.
  - Twin lines: the post-hook on `CombatText:AddMessage(message, scroll, r, g, b, displayType)` takes the newest `activeFontStrings` entry (read only). For non-crit lines it shows one of our own font strings (on our own full-screen frame, MEDIUM strata). The twin is anchored CENTER to the game's line, with `message`, `r,g,b`, our font at `CombatTextConstants.MessageHeight` (25), `CombatTextFont`'s flags and a 1,-1 black shadow. The game's line gets `SetTextColor(r,g,b,0)` and `SetShadowColor(0,0,0,0)`, so it keeps moving and fading underneath. Our `OnUpdate` copies its `GetAlpha()` to the twin and hides the twin once the line is no longer visible.
  - On every `AddMessage` the reused line's old twin is hidden first. The game's own `SetTextColor(r,g,b)` resets the line's alpha, so crits and option-off lines show normally. If `SetFont` or `SetText` on the twin fails (for example a secret message), the game's line is left untouched.
- Tests: `test_gamefont.lua` 11 rewritten (twin font and size; text; colour; game line see-through; follows fade; hidden at release; crit reuse shows the game copy; option off; module off; one twin; hooked once; no leaked globals). 6 of its checks fail on 2.46.4. 49 checks in total.

## 2.46.4

- **Combat text squashed into a dotted line** (user screenshot after 2.46.2). Building `CombatTextFont` at 25 with our font and letting the game call `SetTextHeight(25)` made the glyphs tiny. Any non-game font reacts badly to the `SetTextHeight` shrink. The 2.46.2 resize is removed: `CombatTextFont` / `CombatTextFontOutline` are skipped again and keep their file and size.
  - Instead: `hooksecurefunc(CombatText, "AddMessage", ...)`, hooked at load, on `ADDON_LOADED` of `Blizzard_CombatText`, and in `Apply`. After the game has set up the line, the newest entry of `CombatText.activeFontStrings` (read only) gets `SetFont(ourFile, CombatTextConstants.MessageHeight or 25, CombatTextFont's flags)`. No `SetTextHeight` scaling applies to it. Crit lines (`displayType == "crit"`) are skipped, because they animate with `SetTextHeight`. The message text is never read. If the client refuses the file, the line gets `SetFontObject(CombatTextFont)` + `SetTextHeight(25)` back. Reused lines start from `CombatTextFont` again (`InitializeFontString`), so turning the option or module off works for new lines at once.
  - `/aimbot diag`: combat text hooked, lines set.
- Tests: `test_gamefont.lua` 11 rewritten against a stub CombatText frame: style untouched; absorb line at 25 with no `SetTextHeight`; crit untouched; refused file; option off; module off; hooked once; no leaked globals. 5 of its checks fail on 2.46.3. 43 checks in total.

## 2.46.3

- Game Font live preview text changed from "Yesmasterxo Forever" to "Aimbot from Ascension" (user request). The lowercase font draws it as "aimbot from ascension".
- Tests: `test_gamefont.lua` 12 (preview text). It fails on 2.46.2. 40 checks in total.

## 2.46.2

- **Combat text over your character uses the lowercase font, spaced correctly** (user: wants "+856(Absorb)" lowercase without the 2.46.0 gaps). Cause of the gaps: Blizzard's `CombatTextFont` / `CombatTextFontOutline` inherit `SystemFont_World` (built at the big world size), and `CombatTextMixin:AddMessage` shrinks each line with `SetTextHeight(CombatTextConstants.MessageHeight)` (25). With the replacement font the glyphs shrink but the advances keep the build size. Now these two font objects get our font at `CombatTextConstants.MessageHeight` (fallback 25), so normal lines draw at scale 1. Their original file and size are remembered and put back. Crits grow to 30-60 with `SetTextHeight`, so they may sit a little tighter.
- New option `combat` (on): "Floating combat text too". `SystemFont_World` and other world text stay skipped.
- Tests: `test_gamefont.lua` 11 rewritten (combat font at 25 with outline kept; option off and module off restore file and size; world text untouched; no leaked globals). 4 of its checks fail on 2.46.1. 39 checks in total.

## 2.46.1

- **Game Font skips combat text and world text** (user screenshot: the shield absorb text "+856 (absorb)" drawn with huge gaps between letters). The game draws floating combat text in the 3D world (Slug) and spaces it badly with the replacement font. Font objects whose name matches `^CombatText`, `^SystemFont_World`, `^WorldFont` or `Damage` are skipped. If one was changed earlier in the session, its original font is put back. Damage numbers stay with the Damage Font module. The tab note says so.
- Tests: `test_gamefont.lua` 11 (combat and world text fonts untouched, normal UI fonts still changed). It fails on 2.46.0. 32 checks in total.

## 2.46.0

- **New module `Modules/GameFont.lua` ("Game Font", Style group, `enabled = false` by default).** User asked for the all-lowercase streamer look (screenshot: every word lowercase across unit frames, quest tracker and the damage meter). The lowercase comes from the font file itself, so the module ships two fonts and applies one to every Font object:
  - `media/fonts/lowercase1.ttf` "Aimbot Lowercase": Roboto Condensed at weight 700 (static instance), closest match to the screenshot. `lowercase2.ttf` "Aimbot Lowercase Alt": Barlow Condensed Bold. In both, the cmap points every capital (Latin, accented, Cyrillic, Greek) at its lowercase glyph, and the fonts are renamed. SIL OFL 1.1, licence texts in `media/fonts`, noted in CREDITS.txt.
  - Walks `GetFonts()` (falls back to a list of ~80 common Font object names) and calls `SetFont(path, size, flags)` on each one, keeping its size and outline. Method calls in pcall only, no fields written. Secret values are skipped. The original file of each object is remembered and put back when the module is turned off. If the client refuses the file (`SetFont` returns false), that object is restored. If `C_UIFileAsset` says the file isn't registered yet (copied in while the game was running), nothing changes and the tab says to restart the game.
  - "Names above heads too" (on): sets `UNIT_NAME_FONT` at `ADDON_LOADED`, the way Damage Font sets `DAMAGE_TEXT_FONT`. Applies after a log out to character select.
  - Re-applies one frame after any other addon loads, so new font objects are covered.
  - Registers both fonts with LibSharedMedia-3.0 ("Aimbot Lowercase", "Aimbot Lowercase Alt", western + ruRU) when it's loaded, whether the module is on or not.
  - Settings tab: font picker, names option, live preview, status line (how many text styles were changed), and the Sharp style live preview. `/aimbot diag` reports the font, whether the file is known, styles changed, `UNIT_NAME_FONT` and SharedMedia.
- Window font list (`UI.FONTS`): adds both lowercase fonts. Slash aliases: `gamefont`, `uifont`, `lowercase`, `globalfont`.
- Tests: new `test_gamefont.lua` (29), which fails on 2.45.8 (module missing). It covers: off by default; switching keeps size and outline; restoring on off; names option; refused file; unregistered file; secret sizes; the `GetFonts`-less fallback; SharedMedia; files shipped.

## 2.45.8

- **No filter on CHAT_MSG_SYSTEM** (user: same taint error, 74,506x, after 2.45.7). The user's `!BugGrabber.lua` shows the same "attempted to iterate a table that cannot be accessed while tainted" error blamed on TellMeWhen (Dec 2, 2,104), LuckyMenu (Dec 9, 2,079), QuestieTrace (Dec 11, 81,181) and Aimbot UI (Dec 11, 71,827). The flood and the error are one game bug: `BattlegroundChatFiltersMixin` runs its own `CHAT_MSG_SYSTEM` message filter. Once its execution is tainted (an addon filter ran before it in the same filter loop), its `OnUpdate` can't clear `ADDED_PLAYERS` / `SUBTRACTED_PLAYERS`, so it errors and re-posts the summary every frame. BugSack blames whichever addon last tainted it. Chat Mute's repeat filter (since 2.44.1) is removed from `CHAT_MSG_SYSTEM`; it stays on the `CHAT_MSG_BG_SYSTEM_*` events, which the game's summary doesn't use.
- Tests: `sysrepeat_test.lua` checks there's no filter on `CHAT_MSG_SYSTEM`.

## 2.45.7

- **Reverted 2.45.6's source stop** (user, BugSack: "63307x attempted to iterate a table that cannot be accessed while tainted (execution tainted by 'AimbotUI')"). Calling the game's `StopBGChatFilter` from addon code tainted the battleground chat code, and its OnUpdate then errored every frame. `BGSourceInit` is no longer started, `StopBGSource` returns at once, and the setting and checkbox are gone. Never call into `BattlegroundChatFiltersMixin`. The 2.45.5 removal (post-hook on `AddMessage` plus `RemoveMessagesByPredicate`) stays.
- Tests: `bgflood_test.lua` 9 (StopBGChatFilter never called).

## 2.45.6

- **Battleground summary switched off at its source** (user: still spammed with 2.45.5; diagnostics: 10 chat windows hooked, 0 repeats removed). The frame using `BattlegroundChatFiltersMixin` is found by walking `EnumerateFrames` for `StartBGChatFilter` + `StopBGChatFilter` (pcall per frame). `StopBGChatFilter` removes its `CHAT_MSG_SYSTEM` filter and clears `ADDED_PLAYERS` / `SUBTRACTED_PLAYERS`, so the summary has nothing to post. It's called from a post-hook on `StartBGChatFilter` (next frame), 1 s after `PLAYER_ENTERING_WORLD` / `PLAYER_ENTERING_BATTLEGROUND`, and at load. Method calls only. New setting `bgSummaryOff` (on) with a checkbox.
- The 2.45.5 removal stays as a backup; its predicate now also accepts a line entry table (`.message`), in case the window hands those over.
- Chat Mute diagnostics: whether the summary code was found, how often it was switched off, battle lines seen, repeats marked, repeats removed.
- Tests: `bgflood_test.lua` 10.

## 2.45.5

- **Battleground summary flood fixed** (user screenshots: "11/12/35 players have joined the battle." flooding chat). The 2.45.4 counts showed 102,804 lines added to ChatFrame1 with no chat event (`_direct`); the 2.45.1 stacks showed them coming from `Blizzard_ChatFrame/Mainline/BattlegroundChatFilters.lua:125` (`AddMessage`). That's the game's own battleground join/leave summary, meant to post once every 5 s, which on Forever keeps re-posting. Its text is readable.
  - Fix: a post-hook on every chat window's `AddMessage`. A line containing "joined the battle" / "left the battle" that the same window showed less than `sysRepeatSeconds` (10 s) ago is marked. On the next frame one `RemoveMessagesByPredicate` pass per window removes the extra copies and keeps one. Secret lines and other lines are untouched. Same `sysRepeat` toggle.
  - The game's own posting still runs; only what reaches the chat window is cleaned.
- The 2.45.1-2.45.4 probe is no longer started (diagnosis done). Chat Mute diagnostics now show chat windows hooked and repeats removed.
- Tests: new `bgflood_test.lua` (7).

## 2.45.4

- **Probe: which event adds each line.** The 2.45.1 recording showed the flood lines have secret text (the call stack came back secret too) and still reach `ChatFrame1:AddMessage` via the chat frame's `MessageEventHandler`, while the message filters never see them (Chat Mute counted 0). A `HookScript("OnEvent")` post-hook on ChatFrame1 now books every line `AddMessage` added during that event under the event's name. `AimbotUIDB.chatProbeCounts[event]` holds `seen` / `lines` / `secret`; lines with no chat event in the same frame go under `_direct`. Fresh each session; a secret stack is saved as "(secret)".
- Tests: `probe_test.lua` 10.

## 2.45.3

- **Privacy: own head name kept** (user: hide friendly / enemy names but keep their own). New setting `keepOwnHead` (default on): while private with "hide head names" on, every head-name CVar goes to 0 except `UnitNameOwn`, which is set to 1 and put back to its earlier value when private mode goes off (same saved-CVar path as before). The head-names checkbox label now lists what it hides.
- Tests: new `privacy_head_test.lua` (9); 3 of them fail on 2.45.2.

## 2.45.2

- **"script ran too long" on first open fixed** (user, BugSack: UI.lua:2270 in RefreshTabs ← AddTabs ← NewTab ← Create ← Toggle ← /aimbot). `Create` built the General page and every module's page in one call; with 35+ modules (Easy Frames' pages are large) that went over the game's time limit for a single script. Now `Create` builds the General page straight away, then the module pages from an OnUpdate driver, as many per frame as fit in about 25 ms (`debugprofilestop`). `UI.Show` / `UI.Toggle` called during the build remember the asked-for tab and open it when the build is done; a failing page is reported and skipped. `UI.IsBuilding()` added.
- Tests: new `uibuild_test.lua` (30 stub modules at 10 ms each: not all built in the first call, built over several frames, all built in the end); it fails on 2.45.1.

## 2.45.1

- **Probe for the battleground chat flood.** 2.44.2 diagnostics during the spam showed the message filter saw 0 lines, so the game adds them straight to the chat window. A post-hook on `ChatFrame1:AddMessage` now records, for the first 12 lines per session containing "the battle" (and up to 4 with secret text), the time, the text, the call stack (`debugstack`) and how often roster / battlefield events fired in the 2 s before. They're saved to `AimbotUIDB.chatProbe`, read after a /reload. Nothing is hidden or changed. Chat Mute diagnostics show whether it's hooked and how many it recorded.
- Tests: new `probe_test.lua` (4).

## 2.45.0

- **New module: Disenchant Values** (`Modules/DisenchantValue.lua`, key `devalue`; user: "gives me disenchant values of every single piece of gear and rarity that I find"). An item tooltip post-call (`TooltipDataProcessor`, Item; `OnTooltipSetItem` as a fallback) adds "Disenchants into" with each result's chance and count:
  - **Eligible:** quality 2-4 weapons (class 2) and armour (class 4), not cosmetic, shirts, tabards, bags or ammo.
  - **The table:** the Classic disenchant table by item level (base level from `GetItemInfo`; required level + 5 when it's missing). Green: armour 75% dust / weapons 75% essence, shards 5% (10% at 21-25, none up to 15). Blue: one shard, plus a 0.5% Nexus Crystal at 56+. Purple: 2-4 radiant/brilliant shards, a Nexus Crystal at 56-60, 1-2 at 61+. WoW Forever keeps the Classic materials (checked against Forever disenchanting guides, which list the same rows by required level).
  - **Prices:** `Auctionator.API.v1.GetAuctionPriceByItemID` (caller "Aimbot UI"): each material's average stack value, the expected value per item, and a line saying whether disenchanting beats the vendor price.
  - **Options:** chances, prices, vendor comparison, Shift only, heading colour.
  - Diagnostics: hook, Auctionator found, tooltips added, the Illusion Dust price.
- New file in the TOC: the game has to be restarted once.
- Tests: new `devalue_test.lua` (37).

## 2.44.3

- **Private mode off by default** (user: it kept enabling itself and hiding names; at level 60 they want to see names). `Init` used to call `SetActive(true)` at every login whenever the module was on, ignoring `startOn`. Now it does only when `startOn` is set. `startOn` defaults to false; old saves (where `startOn = true` did nothing) are reset to false once, marked with `startOnV2`. New checkbox "Turn private mode on at every login / reload". Head-name settings are restored from `savedBubbles` as before when private mode goes off.
- Tests: new `privacy_start_test.lua` (7); 5 of them fail on 2.44.2.

## 2.44.2

- **Repeated game messages in battlegrounds** (user screenshot: "4 players have joined the battle." flooding chat with 2.44.1 installed). `CHAT_MSG_SYSTEM` is `SecretInChatMessagingLockdown`: in battlegrounds and instances its text is secret, and 2.44.1 let secret lines through because they can't be compared. Secret system lines are now rate limited per chat window without reading them: up to 3 in 2 s show; past that, secret lines are hidden until none has come for 3 s. Readable lines still use the exact-repeat check.
- Chat Mute diagnostics: how many hidden-text game lines were seen and how many were dropped in floods.
- Tests: `sysrepeat_test.lua` 19 (secret flood: 3 shown / 27 hidden, still hidden while flooding, shown again after 3 s quiet, single secret lines unaffected); the new checks fail on 2.44.1.

## 2.44.1

- **Repeated game messages hidden** (user screenshot: "Luiche Mage has left the battle." about 30 times every 0.5 s in a battleground). The lines come from the game, not from Aimbot UI: no module adds chat lines or filters system events. New chat filter in Chat Mute on `CHAT_MSG_SYSTEM` and `CHAT_MSG_BG_SYSTEM_NEUTRAL` / `_ALLIANCE` / `_HORDE`. A line identical to one the same chat window showed less than `sysRepeatSeconds` (10) ago is hidden; each hidden repeat restarts the clock, so a steady stream stays hidden until it pauses. Kept per chat window, since the filter runs once per window. Secret text is left alone; old entries are pruned every 30 s.
- Settings `sysRepeat` (on) and `sysRepeatSeconds` (10), shown in Chat Mute next to the spam options. Chat Mute's diagnostics print how many lines were hidden and the last one.
- Tests: new `sysrepeat_test.lua` (14).

## 2.44.0

- **Damage meter: Details look** (user: "I dont want glossy bars, I honestly want it to have more of a Details Damage Meter look"). New setting `dmStyle` (`"details"`, default, or `"lorti"`) and `dmAlpha` (0.70). Details look:
  - flat `WHITE8X8` bars, whatever `dmGloss` says, with our own sheen texture over the filled part (vertical gradient, white 0 to 14%; flat 6% if `SetGradient`/`CreateColor` aren't there);
  - row background black at 35%, no row borders;
  - window: no grey frame, black at `dmAlpha` inside, a 1 px black edge, title strip 0.07 at `dmAlpha` + 25%, no line under it.
  The Lorti look is unchanged. No Details code or textures used; the look is drawn with plain colour textures.
- Settings: "Look" (Details / Lorti), "Background opacity (Details look)"; the frame brightness and glossy switches now say they're for the Lorti look.
- Tests: `dmskin_test.lua` 59 (Details look: flat bars even with gloss on, no frame, no row borders, see-through background, sheen on each bar, opacity slider, switching back to Lorti).

## 2.43.1

- **Damage meter skin fixed** (user: "it doesnt look like its changed much"; diagnostics showed 1 window, 6 rows, only 2 game textures hidden). The user's damage meter report (`AimbotUIDB.dmDump`) showed:
  - `DamageMeterSessionWindow1.Header` is a **texture** (atlas `ui-damagemeters-header-bar`, 285x32), not a frame, so the title bar code skipped it. Now it fades out, and our 0.13 strip plus the 0.04 line under it are drawn on the window over the header's place;
  - each row's `StatusBar.Background` (atlas `UI-HUD-CoolDownManager-Bar-BG`) and `StatusBar.BackgroundEdge` (`ui-damagemeters-bar-shadowedge`) report no readable size, so the size rule left them on top of our row background. They're now hidden by name and restored when the skin is off.
- Tests: `dmskin_test.lua` 47 (header as a texture, bar textures with no size); the new checks fail on 2.43.0.

## 2.43.0

- **Damage meter skin** (user: "can we please skin the default damage meter", picked mockup B, the darker Lorti look). New Lorti Style step `damage meter` for Blizzard_DamageMeter (`DamageMeter`, `DamageMeterSessionWindow1`-`10` and any child of `DamageMeter` with a `Header`):
  - our own textures behind each window: frame (brightness `dmShade`, default 0.15), a 1 px near-black line (0.04), and the inside (0.08, 96%);
  - title bar: our own 0.13 fill with a 1 px 0.04 line under it;
  - the game's background textures fade to alpha 0, their alpha remembered and restored when the skin is off. That covers wide or large textures on the window, its NineSlice, its Header, `MinimizeContainer.Background`, and each row and its bar. Small square art (icons, the resize grip, buttons) stays;
  - each row's StatusBar: `UI-StatusBar` (glossy) or `WHITE8X8` (flat, `dmGloss` off), with a 0.02 background and a 1 px 0.10 border on our own child frame. The game's colour is kept. A post-hook on the bar's `SetStatusBarTexture` puts our texture back when the game resets it.
- Pooled rows are picked up by a 0.5 s ticker that runs only while a meter window is shown and the skin is on. It also runs on ADDON_LOADED and PLAYER_ENTERING_WORLD with the other Lorti steps. Windows that are protected in combat wait for the next pass. No meter values are read.
- New settings: `damageMeter` (on), `dmShade` (0.15), `dmGloss` (on). Lorti Style tab gets a "Damage meter" section with a button "Save a damage meter report", which writes the meter's frame/region tree (types, sizes, atlases) to `AimbotUIDB.dmDump` for tuning. Lorti diagnostics print windows / rows skinned / textures hidden.
- Turning the skin off gives the backgrounds back at once; the game's own bar texture returns after a /reload.
- Tests: new `dmskin_test.lua` (39): sweep keeps icons and the grip, frame layers and colours, glossy/flat, the reset hook, new pooled rows skinned once, brightness, off restores, meter not loaded, report, no fields written on the game's frames.

## 2.42.9

- **Forbidden object error fixed** (user, BugSack: 687x "Attempt to access forbidden object from code tainted by an AddOn", `SetPoint` in Main.lua:651 from `CreatePortraitAuraSlot`, via Target:ApplySettings -> UpdateTargetPortraitAuraIcon). The slot button that `AuraContainer:AddAuraSlot` returns is restricted to addon code; the port set its points and frame level after the call. Those calls (and the cooldown font) now happen inside `initializeFrame`, where the button may still be set up, and the returned value isn't used. Target and focus share the code.
- Tests: `test_easyframes.lua` 184: the returned button is never touched (counted with a trap object; the old code touched it 6 times for 2 slots), slots placed on the portrait inside initializeFrame.

## 2.42.8

- **ItemRack's buttons skinned** (user, /fstack screenshot of `ItemRackButton13`: "can we skin these, so the border is black?"). Lorti Style's `StyleButton` takes an optional `extra` (`on`, `icon`, `hide`), and `ApplyItemRack` runs it on `ItemRackButton0`-`30` with the icon `<name>ItemRackIcon` and fades `<name>Border` (the red frame) and `<name>NormalTexture`. Same look as the action buttons: Lorti gloss border, solid edge in the edge colour (black), dark slot, outer shadow, square crop, Lorti pushed / hover / checked textures. Runs with every button pass (login, loading screens, ADDON_LOADED). New option `itemRack` (default on); off, Lorti buttons off or Masque loaded put ItemRack's look back / leave it alone. Lorti's diagnostics print how many ItemRack buttons were styled.
- ItemRack has no license file; no ItemRack code was read: only the region names the game's /fstack shows.
- (Modules/Skin.lua is not in the TOC and unused; Lorti Style is the button skin.)
- Tests: new `test_lorti_itemrack.lua` (13).

## 2.42.7

- **"Portrait position" slider** (user: the portrait is too high compared to the health bar frame). New setting `portraitOffset` (player / target / focus, -20 to 20, default 0) in the Bar heights section: the ring piece and the portrait regions move up by `(dh - dm) / 2 + portraitOffset`. A nudge alone (bars at Easy Frames' heights) also draws the art in pieces so the ring can move. The "Easy Frames' heights" button resets it too. Offline measurement of the user's screenshot: the black fill lines up with the box's borders and the portrait's place relative to the bars didn't change from 2.42.5, so how high the portrait should sit is left to the user.
- Gap fill: its frame takes the art's effective scale (`SetScale(art / unit frame)`), so its offsets are in the art's units even if the unit frame and the art's container are scaled differently; its top / bottom edges sit inside the borders (image rows 48.5 / 95) instead of on their centre rows.
- Tests: `test_easyframes.lua` 181: slider get / set, ring and portrait moved by the nudge, nudge alone, reset, no slider on the pet page, fill scale.

## 2.42.6

- **Gaps beside the ring filled black** (user, screenshot: the see-through corners above and below where the box meets the ring). While the frame art is drawn in pieces, one opaque black rectangle (`SetColorTexture(0, 0, 0, 1)`) sits on a frame of ours (`CreateFrame("Frame", nil, unitFrame)`, BACKGROUND stratum, level 0, so it hides with the unit frame and is drawn under everything of it: the art container, the portrait and the bars). It spans u 150-205 (from under the bars to under the portrait) and from the box's top border to its bottom border (both centre rows, moving with them), so it only shows through the frame's see-through spots. Hidden with the pieces. Player / target / focus. `/aimbot diag` lists it as "gap fill".
- Tests: `test_easyframes.lua` 173: colour, parent / stratum, rectangle, shown and hidden.

## 2.42.5

- **Frame joined to the portrait** (user, screenshot on 2.42.4: a gap between the box's top-left corner and the ring; asked whether it could just be attached to the portrait). Positions were already relative; the gap was the art: in UI-TargetingFrame-V3 the box's top border runs into the ring at image row ~47 (x 172-191 belong to the ring piece), so once the box top rose more than the ring (by (dh + dm) / 2 relative to it) the border stopped at x 172 while its end stayed with the ring. Now:
  - The ring piece uses a ring-only texture (new `media/EasyFrames/TargetingFrame/UI-TargetingFrame-V3-Ring.tga` and `-Target-V3-Ring.tga`, 256x128: the art plus 8 empty rows, with everything left of the ring's centre outside a 41 px circle around (211, 73.5) cut away, edge anti-aliased), starting at u 160/256; its v coordinates are scaled by 120/128.
  - The box pieces end at u 166/256 (left of the ring's edge and its shadow, so no ghost of the ring's edge moves with the box).
  - Three border strips ("bridges": `btop`, `bsep`, `bbot`), a plain stretch of each border (u 100-140, image rows 44-51 / 77-84 / 92-101) stretched from the box to 4 px into the ring's band at the row where the border now meets the ring (`BAND`, where the band starts per image row 34-112, measured from the ring-only art, identical in both textures; `BandEndU` interpolates and clamps). They move with their border and sit one sublevel under the ring. Without a ring-only texture the 2.42.4 split is used and no strips are shown.
  - Checked with offline renders of the Lua layout (health +6 / mana +4 and health +16): all three borders meet the ring.
- Tests: `test_easyframes.lua` 167: ring-only texture and scaled v, top / bottom strip ends and heights, strips under the ring and shown, band lookup clamped.

## 2.42.4

- **Only the health bar changes; the portrait follows** (user, on 2.42.3: "it is moving the power bar as well, I need it to just move the HEALTH bar and also adjust it to fit the portrait frame"). The bar block shift is gone: `PlaceBar(..., shift 0)`, so a taller health bar grows up from its bottom edge and the mana bar stays exactly where Easy Frames put it (a taller mana bar grows down from its top edge). The art's box pieces no longer shift: the box top moves up with the health bar, the bottom down with the mana bar. Instead the ring piece and the portrait move up by `(health's extra - mana's extra) / 2`, so the portrait stays centred on the box.
- `BH.MovePortrait(unit, up)` shifts the y offsets of every anchor of: player `PlayerPortrait`, `PlayerPortraitMask`, `PlayerLevelText`, Easy Frames' dragon (new `Player:GetDragonTexture()`); target / focus `Portrait`, `PortraitMask`, `LevelText`, `HighLevelTexture` (skull), `BossPortraitFrameTexture` (elite dragon). Easy Frames' level circle is anchored to the level text and follows it. A region anchored to another one of the list (the mask to the portrait) follows it and isn't moved twice. Base tracking like the bars: if Easy Frames or the game places a region again, that becomes the new base; heights back to 0 put every region back. None of these regions is held by Easy Frames' `Core:MoveRegion` hook (checked), so plain SetPoint is used. Out of combat only, like the rest. Re-applied after `Player:SetDragon` too (6 hooks).
- `/aimbot diag` lists the portrait shift and each portrait part's place.
- Tests: `test_easyframes.lua` 159: mana bar unmoved for +6 / +16 health and a taller mana bar; centre-anchored target health keeps its bottom; ring piece up by half; box top up 6 / bottom down 4; portrait / level up 5 for +10, mask follows its anchor, no double move, re-basing, 0 restores.

## 2.42.3

- **Bar block centred on the portrait** (user: the box rose but the portrait didn't line up). `PlaceBar(bar, base, h, keepBottom, shift)` replaces `KeepBottom`: health bars keep their bottom edge, mana bars their top edge (both now anchored by us, with the same re-basing when Easy Frames places them again), then both move down by `shift = (health's extra height - mana's) / 2` on player / target / focus (Pet / Boss: 0). The art's box pieces (all but the ring) move by the same shift, so the box grows evenly around the portrait's centre; the portrait, ring and level circle are not moved (none of the game's portrait regions touched). Instead of a /reload-only mode the user offered: not needed, it applies live (still never in combat).
- Tests: `test_easyframes.lua` 153: player health / mana positions for +6, +16, a taller mana bar, re-basing and 0; a centre-anchored target health bar keeps its centre; art box top / bottom with the shift.

## 2.42.2

- **Easy Frames frame art pieces were invisible** (user's `/aimbot diag`: every piece placed right, top moved up 16, the gap slice 16 high, but alpha 0.0). A texture's alpha is its vertex colour's alpha: once the game's art was faded to 0, `SyncLook` copied `GetVertexColor()`'s alpha 0 onto every piece on the next redraw. Pieces now take r, g, b only, with alpha 1 (`SetVertexColor(r, g, b, 1)` + `SetAlpha(1)`). The test mock now ties SetAlpha to the vertex colour's alpha like the game; the new check (pieces opaque after redraws, the game's art still faded) fails on 2.42.1. 152 checks.

## 2.42.1

- Easy Frames diagnostics: `/aimbot diag` lists, for the player / target / focus frames, the bar height settings, whether the frame art is drawn in pieces, the art's size / texture coordinates / alpha / colour / layer / parent, the health and mana bars' screen rectangles, and each art piece's shown / visible / alpha / rectangle / layer / colour / texture. (User: the art pieces of 2.42.0 don't show in the game; no error was recorded.)

## 2.42.0

- **Frame art grows with the bars** (user: "it's just moving the bar"). `BH.ApplyArt(unit, dh, dm)` for player / target / focus: while a height differs from Easy Frames' own, the art (UI-TargetingFrame-V3 / -Target-V3, 256x120, Easy Frames' texture coordinates, the player's mirrored) is drawn as six textures of our own on the art's parent: ring (u >= 172/256, unmoved), box top (v < 64/120, moved up by the health bar's extra height), a stretched 1-pixel row at v 64 over that gap, box middle (64-88, unmoved), a stretched row at v 88, box bottom (moved down by the mana bar's extra height). Split / cut lines measured from the image and checked with offline renders (x 168 / 172 / 176 / 180 / 184 compared: 172 keeps the ring round and gives the box a right edge). Shorter bars bring the box in, limited to the bar windows. The game's art is faded (SetAlpha 0, kept at 0 by a post-hook) while the pieces show and set back to 1 at Easy Frames' heights; pieces copy colour / desaturation / shown state and are re-laid out after the art's SetVertexColor / SetDesaturated / Show / Hide / SetShown / SetTexCoord / SetSize / SetWidth / SetHeight / SetParent (post-hooks). Pet / Boss (other art): bars only. Port off or textures off: art put back.
- Tests: `test_easyframes.lua` 150 (+16): pieces drawn, game art faded, ring full height and unmoved on the left of the player frame, box on the right with mirrored coordinates, top up 6 / gap slice 6 / mana slice 4 / bottom down 4, colour and greying copied (first draw included: fixed the order), hidden with the game's art, no top slice at Easy Frames' health height, game art back at Easy Frames' heights, shorter health bar limited.

## 2.41.1

- **Bar heights grew into the mana bar** (user's screenshot, player health at 40): health bars now keep their bottom edge. `KeepBottom` moves the bar's single Easy Frames anchor up by the added height (top anchor: Player), by half (centre / side anchor: Target, Focus) or not at all (bottom anchor: Pet, Boss, which already grew up). Easy Frames' anchor is the base; the anchor we last set is remembered, so re-applying never adds up, and when Easy Frames places the bar again its new anchor becomes the base. 0 puts back Easy Frames' height and place. Mana bars unchanged (top anchors: they grow down). The tab's note says so and points to Edit Mode for a bigger frame (the art isn't stretched).
- Tests: `test_easyframes.lua` 134 (+8): player bar moved up by the added height and not further on re-apply, re-based after Easy Frames re-places it, restored at 0; target moved up by half; pet not moved; mana not moved.

## 2.41.0

- **Presets** (`Data\Presets.lua`, after Profiles.lua in the TOC): `NS.Presets.list` / `Get(key)` / `Apply(key)`. A preset is an Export string (`!AUI1!`, checksum-verified, our own parser) kept in the addon and applied with `NS.Profiles.Decode` + `Apply`, so the import rules hold: every module replaced (unmentioned settings back to default), RUNTIME logs / caches untouched, PERSONAL lists and names kept, window position kept. "Aimbot's setup" = the author's saved settings (SavedVariables of 6 Dec 2026 18:19) exported by Aimbot UI's own `Profiles.Export(false)` offline: all 31 modules (26 changed), 11 window settings, no lists or names; 13.5 KB.
- UI: General tab > "Presets" section (note, each preset's name / description / date, "Use <name>" button) above Export / Import; confirm popup `AIMBOTUI_PRESET` (preset passed as popup data), then the import reload popup. `/aimbot preset [key]`; listed in the Help commands.
- Tests: new `test_presets.lua` (15, +1 with the author's SavedVariables): every file loads, the preset decodes, carries no lists / names, covers every module; applied to a fresh install it sets every module, keeps own muted players / Privacy name / window position, and exports back to exactly the preset; unknown preset refused; (with the SavedVariables) the preset equals the saved settings.

## 2.40.0

- **Easy Frames bar heights** (`Modules\EasyFrames\BarHeights.lua`, Aimbot UI's own code, not part of Easy Frames). Settings `healthBarHeight` / `manaBarHeight` in the player / target / focus / pet / boss sections of the Easy Frames profile (0 = Easy Frames' height; added to `EF.defaults` before Module.lua builds the module defaults). Resizes Easy Frames' own health bars (+ `tempMaxHealthLossBar`, `healAbsorbBarLeft/RightShadow`, the other overlays follow through their two anchor points), its player / pet / boss mana bars, and the game's Target / Focus mana bar (which Easy Frames already sizes in `FitTargetManaBar`). Easy Frames' height is remembered per bar (weak table) before the first change; 0 puts it back. Applied when the port starts (Module.lua, after every part's OnEnable), after `Player:PlayerFrame_ToPlayerArt` (it re-sizes the mana bar on shapeshift / vehicle), `Target` / `Focus:PlayerEnteringWorld`, `Pet:CreateOwnBars`, `Boss:CreateManaBar` (post-hooks on the port's own tables), and on a setting change; never in combat (waits for PLAYER_REGEN_ENABLED); only with useEFTextures. Options injected after `EF:SetupOptions` as an inline "Bar heights" group after the page's bar groups: a note, two sliders (4-40; while 0 they show Easy Frames' current height), "Easy Frames' heights" button; greyed without Easy Frames' textures. Party left out (the game's own bars, fixed in their frames).
- Tests: `test_easyframes.lua` 126 (+29): defaults, the section on the 5 pages only, sliders show / save, bars + overlays resized, re-applied after Easy Frames' player layout, waits in combat, 0 restores, textures off leaves bars alone, Target mana bar, all 5 boss frames; loading hooks no game function (only the port's own parts).

## 2.39.3

- **ADDON_ACTION_FORBIDDEN SpellStopCasting() on Escape** (user's BugSack: ToggleGameMenu -> securecallfunction -> SpellStopCasting): `Modules\EasyFrames\Shim.lua` had `StaticPopupDialogs = StaticPopupDialogs or {}`, an assignment to the game's global (same table, but the global became tainted). ToggleGameMenu runs the popup Escape handling (reads StaticPopupDialogs) before SpellStopCasting, so the call ran tainted. Line removed (the table always exists; adding our own entry to it is fine).
- New `test_globals.lua`: compiles every Aimbot UI file (`texluac -l`) and fails on any write to a global other than Aimbot UI's own (AimbotUIDB, SLASH_AIMBOT*, AimbotUI* frame names). Fails on 2.39.2; the only writes left are AimbotUIDB and SLASH_AIMBOTMUTE1.

## 2.39.2

- **Grey target mana bar under Easy Frames** (user's screenshot, Lorti `flatBars` on): Lorti's `UnitFrameManaBar_UpdateType` post-hook called `SetFlat` (white `TEX.flat`) without `Owned(unit)`, on every target change; its `Recolor` then stepped aside for Easy Frames, so the native Target / Focus mana bar stayed white. The hook now checks `Owned(info.unit)` like every other Lorti unit-frame path (all Lorti hooks re-checked: name strip, value-changed recolour, hit indicator, health update, portrait all guarded). The player's bar was fine because Easy Frames draws its own mirror of it.
- 2.39.1's note was wrong: the frames in the screenshot were Easy Frames' own (black custom border), not Frame Style's (Frame Style was off in the user's settings). The Frame Style fix stays (it would have drawn over Easy Frames with its switch on).
- Tests: `test_easyframes.lua` +5 (Lorti's mana-type hook paints nothing on the target mana bar while Easy Frames runs, and works with it off; the first check fails on 2.39.1). 97 checks. LortiStyle exposes `_t_ApplyBarList` / `_t_MANA_BARS` for it.

## 2.39.1

- **Frame Style vs Easy Frames:** `ApplyUnit` read `s.enabled` instead of `On()`, so with Frame Style's switch on it still restyled Player / Target / ToT on top of Easy Frames at every apply (grey power fill, round portrait, bar texts). It now returns at once while `NS.EasyFramesOn()` (not even the restore path, which would undo Easy Frames' own changes). The Frame Style tab says so while Easy Frames is on.
- **Lorti:** "Hide hit numbers on the player portrait" steps aside while Easy Frames runs (it has its own Show hit indicator switches).
- **Easy Frames tab labels:** an option whose name is used more than once in its group, or is a bare "Font style" / "Font family" / "Font size", is labelled with its tooltip ("Mana bar font size", "Font size of the boss names"). Inventory check against the original option tables: 366 options, 363 drawn (the 3 left out on purpose); the mana bar options (text format, custom text, font style / family / size) are on each frame's page.
- Tests: `test_easyframes.lua` +6 (Frame Style looks up no frame while Easy Frames is on, and works again with it off; this check fails on 2.39.0; mana / health bar font labels on all 6 frame pages). 92 checks.

## 2.39.0

- **Easy Frames port** (`Modules\EasyFrames\`, key `easyframes`, Style group, off by default). Easy Frames v1.4.0 for Forever by Mirmidonis, BSD-style license + the author's permission (Discord, Dec 2026); the license notice is kept at the top of every ported file and in `Modules\EasyFrames\LICENSE-EasyFrames.txt`; credited in CREDITS.txt and the TOC.
  - `Shim.lua` (new): stand-ins for AceAddon (`NewModule` / `GetModule` / `IterateModules`, modules in Easy Frames' order), AceEvent (`RegisterEvent` / `UnregisterEvent`, one event frame per part), AceHook (`SecureHook` / `Unhook` / `IsHooked`: one `hooksecurefunc` per function, turned off / on by a flag, never a replaced function), AceConsole (`RegisterChatCommand`, `/ef` and `/easyframes` only while the port runs), AceLocale (English: the key is the text), LibSharedMedia (`Register` / `Fetch` / `HashTable` / `List`, using a real LibSharedMedia when another addon brought one, with the game's fonts as a fallback), AceConfigDialog's confirm popup (a StaticPopup of ours, data passed as an argument).
  - Ported files (`Main.lua` = EasyFrames.lua, `Config.lua`, `Core.lua`, `Player.lua`, `Target.lua`, `Focus.lua`, `Pet.lua`, `General.lua`, `Party.lua`, `Boss.lua`, `Test.lua`) converted by script and reviewed: 170 fields Easy Frames wrote on the game's frames (`frame.EasyFrames*`, `EFOverlayFrame`, `EFLossBarHolder`, `EFLevelOverlayFrame`, `__hiddenByAddon__`) now live in a weak-keyed side table `EF.S(frame)`; texture paths point at `AimbotUI\media\EasyFrames\`; AceDB replaced by `EF:BindDB()` (Aimbot UI's `NS.db.mod.easyframes.profile` / `.global`, the module defaults being Easy Frames' defaults); the player overlay frame is made at start instead of when the file loads; the welcome line is off by default.
  - Left out: "Limit the number of buffs and debuffs" (+ Max buffs / Max debuffs): it writes `maxBuffs` / `maxDebuffs` on TargetFrame / FocusFrame; the three functions return at once and the options are not drawn. Profiles page and Language option not shown.
  - `Module.lua` (new): starts the port at the first apply after login (Easy Frames' `OnInitialize` / `OnEnable` of the main object and every part, each in a pcall), unless the standalone Easy Frames addon is loaded (it then stays off and says so). A Reset tab / profile switch rebinds the settings and calls each part's `OnProfileChanged`. Draws Easy Frames' own AceConfig tables: toggle -> switch, range -> slider (`isPercent` shown as %), select -> dropdown (LSM font / texture lists by name), color -> colour button, input -> text box, execute -> button, header / description -> notes, every group -> a section ("Player: Health bar text"); inherited `get` / `set` / `arg` / `disabled` / `hidden` / `confirm`; options with a confirm (reload) ask first; `hidden` / `disabled` functions are live (rows hide, greyed rows ignore changes). With the port off, changing an option saves it and its part calls do nothing (`EF.optionsOnly`).
  - `NS.EasyFramesOn()`: true while the port runs, and at login before it starts when it is going to. Frame Style's `On()` and `NS.FrameStyleOwns` are false then; Lorti's `Owned(unit)` is true for every unit, its frame-art shading and name-strip hiding leave the frames alone.
  - UI.lua: rows and sections can hide themselves (`row.visible` / `card.visible`, both layouts; an error in the function keeps it shown); new `Page:TextSetting(label, get, set, desc)` (half-width row, Enter saves, Escape restores).
  - Tests: `test_easyframes.lua` (86: TOC order, stand-ins, saved settings, every option type drawn and saved, custom-format rows hidden until Custom, reload confirm, left-out options, standalone addon), `test_easyframes_start.lua` (6: the whole port starts against stand-in game frames with no error and writes no field on the game's frames), `test_rowvisible.lua` (19). `test_procglow2.lua`: the mock CreateFrame keeps its frames alive (the driver frame was collected by the test's garbage collector about half the time).

## 2.38.2

- **Memory / garbage audit** (every per-frame and ticker handler checked; caches checked for limits).
  - Proc Glow: driver returns at once when none of our own frames are lit; `LoopUV` / `AntsUV` fill one reused table each instead of a new one per frame; Refresh reuses its `seen` / `want` tables, keeps each button's key table, and builds slot key strings once per button / spell / stack rule (`SlotKey`, weak-keyed cache, reset when the rules change); `RefreshSoon` uses one named callback instead of a new closure per call.
  - Range Alert: the tick (every 0.15 s) reuses its state / bar / seen tables and two named button callbacks instead of two closures and three-plus tables per tick; the readout string is only rebuilt when the yards change.
  - Party Death Alert: raid / party unit lists built once instead of 40 strings + a table twice a second; scan reuses its seen table.
  - `NS.Resolve`: plain names go straight to `_G`; dotted paths are split once and remembered (it ran a `gmatch` closure per call from per-frame code such as the Privacy tag watcher).
  - Checked and fine: Chat Mute learned guilds (capped at 3000, pruned), Chat Mute log (50 lines / 15 min), chat-bubble notes (15 s), FPS episode log, Aura Timers GUID store (expires), Buff Bar caches (bounded by items / spells).
  - Memory Cleaner: each leak scan saves a reading in `NS.db.memWatch` (time, total, top 20 addons with KB and growth since the baseline; last 12 kept). `/aimbot diag` lists the 10 biggest addons with growth and the number of saved readings.
  - Tests: `test_procglow2.lua` +5 (UV tables reused, slot keys cached, memory flat over 3000 refreshes + frames; 168 checks), new `test_range.lua` (12), `test_resolve.lua` (9), `test_memwatch.lua` (9).

## 2.38.1

- **Toggle UI visible in the toolbar** (user's Sharp window, 686 px wide: the button was hidden by `FitToolbar` because it didn't fit after Import).
  - Sharp toolbar buttons narrower: Test 70, Reset tab 74, Reload UI 74, Export 60, Import 60, Toggle UI 74, Undo 76 (Done unchanged).
  - `FitToolbar`: if not everything fits, Export / Import hide first and Toggle UI re-anchors after the last left-hand button (Reload UI, or Test... in styles without it); Toggle UI hides only when even that doesn't fit.
  - Tests: `test_movemode.lua` +10 checks (686 / 560 / 380 px in Modern and Sharp; mock frames no longer answer lower-case data fields as methods). 45 checks; the Sharp 686 px check fails on 2.38.0.

## 2.38.0

- **Move mode ("Toggle UI")**: new toolbar button (84 px, after Import; hidden first when the toolbar is too narrow) and `/aimbot move` (`unlock` / `lock` / `toggle`).
  - `UI.MOVABLE` lists each movable frame's lock setting: castbar, autoshot, lossofcontrol, queuetimer, fps (`locked`), range (`readoutLocked`), buffbar, disenchant, deathalert, talentalert, durability (`locked`), combatind (`text.locked`), diminish (`playerLocked`, only while `playerFree`). `UI.SetMoveMode(true)` saves every current value in `NS.db.moveSaved` (plus the window's own lock), sets them unlocked, refreshes those modules (their existing unlocked look shows each frame with its drag tint / label), hides the settings window and shows a move-mode bar with Lock at the top of the screen. Off puts every saved value back (frames already unlocked stay unlocked), refreshes, reopens the window if move mode closed it. Positions dragged meanwhile are kept (each frame saves on drop).
  - `NS.db.moveSaved` left by a /reload or logout during move mode is restored at the next `PLAYER_ENTERING_WORLD`.
  - Tests: `test_movemode.lua` (all locks off incl. nested, Diminish rule, window lock, modules refreshed, originals remembered, button label, bar, slash command off, everything restored, restore after reload, every list entry checked against the real module defaults). 35 checks.

## 2.37.6

- **Window title centred** (window setting `titleAlign`, default `"center"`; General > Theme > "Window title position", live): the title is anchored to the title bar's centre in every style; the Sharp logo / the accent mark stay at the left edge. `"left"` restores the old placement after the logo / mark. Tests: `test_titlegradient.lua` +5 checks (centre / left in Sharp and Modern).

## 2.37.5

- **Window title gradient** (window setting `titleGradient`, default `"theme"`; General > Theme > "Window title", applied live through `UI.ApplyStyle` -> `UI.PaintTitle`).
  - `UI.GradientText(text, c1, c2)`: each letter gets its own `|cffRRGGBB` colour along the gradient (spaces plain). `UI.TitleColors(mode)`: presets `purple` (0.80,0.36,1 -> 0.36,0.58,1), `fire`, `ice`, `gold`, or `theme`: the accent made vivid (saturation >= 0.75, value >= 0.95) to a brighter neighbour 40 degrees round the colour wheel.
  - Title gets the window font 2 px larger with `THICKOUTLINE` and a soft shadow; base colour white. `off` keeps the old one-colour title (own title colour / Classic gold); picking an own title colour switches to `off`.
  - Tests: `test_titlegradient.lua` (gradient string, theme / preset colours, title built in the window with codes + outline, Plain, own colour, live preset). 14 checks; fails on 2.37.4.

## 2.37.4

- **Proc Glow fix: forbidden slot access in combat.** BugGrabber log: `ProcGlow.lua:675: calling 'SetAlpha' on bad self (Attempt to access forbidden object from code tainted by an AddOn)` x15387 in one session (the animation driver set alphas on aura-container slot textures every frame; the client forbids those objects in combat), feeding BugGrabber's "too many errors" stop.
  - `SlotUsable(sl)`: out of combat and `IsForbidden()` false. Slots are placed / styled / enabled / re-started only then; their look (`SlotAlpha`) is set once there; the per-frame driver no longer touches slots (only our own frames). Settings changes in combat re-place slots after combat. `onlyCombat` now applies to our own frames (unlocked abilities) only.
  - Tests: mock slot frames and everything on them error on any call while forbidden; driver, events, Apply and settings changes in combat run clean; look set again after combat; forbidden out of combat left alone. 163 checks; fail on 2.37.3 with the client's message.
- **Error Filter diag** checks live whether the filter is still in front of the error handler.

## 2.37.3

- **Settings window: side menu keeps its scroll position.** `SelectTab` and the + / - dropdown toggle called `UI.LayoutSidebar(true)`, which reset the scroll to 0 on every click.
  - `UI.LayoutSidebar(resetScroll, keepInView)`: records each tab button's position (`sideTop` / `sideBottom`); without `resetScroll` it keeps the current scroll, clamped to the menu's new length; with `keepInView` (used by `SelectTab`) it scrolls only if the open tab's button is outside the visible part, just enough to show it. Dropdown toggle and `Page:Open` keep the position. Search remembers the menu's scroll and restores it when the search is left.
  - `UI._sideScroll` exposed for tests. New `test_sidebarscroll.lua` (whole window built with mock frames, 40 modules: visible pick keeps position, off-screen below / above scrolled into view, dropdown keeps position, clamp). Fails on 2.37.2 (scroll went to 0).

## 2.37.2

- **Settings window: line after section titles** (window setting `sectionLines`, default on; General > Theme > "Line after section titles", applied live through `UI.ApplySectionLines`).
  - Modern: 1 px accent line (`UI.Accent`, 0.55) from the title's right edge to 16 px from the card's right edge, at the title's height. Classic: same in gold; Blizzard's divider under the title shows only while the line is off.
  - Sharp: on the header bar from the title (or after the grey description) to the fold button. The description now has a measured width (its text width, never past the fold button, shrunk to leave the line at least 30 px); recomputed when the card resizes (`HookScript("OnSizeChanged")`); the line hides only when even that doesn't fit.
  - Tests: `test_sectionlines.lua` (UI.lua loaded with mock frames; all three styles: line exists, 1 px, starts at the title, right end at the title's height, live off / on, Classic divider swap; Sharp description width, shrink, no-room hide, off case). 33 checks; fails on 2.37.1.

## 2.37.1

- **Fix: secret unit class used as a table key** (user saw `error in Lorti Style: portraits: LortiStyle.lua:583: attempted to index a table that cannot be indexed with secret keys` right after "You leave the group"). `UnitClass` returned a secret class file and `CLASS_FILES[class]` indexed with it.
  - New Core helpers: `NS.SafeUnitClass(unit, playersOnly)` (class file or nil; nil when `UnitExists`, `UnitIsPlayer` or the class is secret) and `NS.UnitTruth(fn, unit)` (true / false, nil when secret or failing).
  - Lorti Style: class portraits, `ClassColor`, `HealthColor` (exists / player / player-controlled / tap-denied checks) use them; the game portrait call no longer pre-checks `UnitExists`. Skin: class-coloured health bars. Frame Style: two `UnitExists` checks. Nameplate Icons was already safe.
  - Tests: `test_secretclass.lua` (helpers with readable / secret / missing units; source scan: no direct `UnitClass` / `UnitIsPlayer` / `UnitExists` calls left in Lorti Style, Skin, Frame Style). Fails on 2.37.0.

## 2.37.0

- **New module: Error Filter** (`Modules/ErrorFilter.lua`, key `errfilter`, QoL group, on by default; loaded right after `Core.lua` so it is in place while other addons load; new file: needs a full game restart).
  - Puts its own handler in front of the game's error handler (`geterrorhandler` / `seterrorhandler`) as the file loads; BugGrabber (`!`, loads earlier) is the handler it passes to. BugGrabber (All Rights Reserved) is not read or changed.
  - Drops only errors whose own location is code with an empty name, `[string ""]:N:` or `[]:N:` (how iMorph's scrambled code reports); everything else, including named snippets like `[string "--[==[ Error in 'X' ..."]` and messages that merely mention `[string ""]` later, goes to the previous handler with all its arguments. Secret or missing messages are passed on without comparing them. Off: everything passes on (the handler stays, so it never undoes another addon's).
  - If another addon replaces the handler later, it steps back in front (checked at login, world enter and 5 s later; at most 5 re-installs). If the handler can't be replaced, it leaves it alone and diag says so.
  - Diag: in front or not (and why), hidden count, errors passed on, last hidden message.
  - Tests: 21 checks (dropped / passed cases with extra arguments, default on before settings load, off, secret message, step back in front, re-install cap, refusal reported, diag, page).

## 2.36.5

- **Proc Glow: Heating Up -> Pyroblast only at 3 stacks.** On Forever 400625 is Heating Up (1-3 stacks; SpellActivationOverlay's Forever effect has 1/2/3-stack overlays), but the data came from Season of Discovery, where 400625 is the full Hot Streak. Data entries can now carry `stacks`; `Data/ProcData.lua` has `{ buff = 400625, spells = { 11366 }, stacks = 3 }`.
  - Buff index is now spell name -> stacks -> buff IDs; each button gets one slot per stack rule (key `button|spell|stacks|rulesVersion`), so Pyroblast has an any-count slot (Hot Streak 48108) and a 3-stack slot (Heating Up).
  - A stack slot draws its glow on a `StatusBar` inside the slot (no-range fill, starts hidden) handed to the game with `SetApplicationBar(bar, { minApplications = 3, maxApplications = 3 })`; the game shows the bar only at that count, without our code reading the secret stacks (SpellActivationOverlay's technique for stack overlays). If the slot can't take a stack bar, that glow is left off (never lit at any count) and diag says so.
  - Tests: 160 checks (+ two slots for Pyroblast with the right buff IDs, stack bar range / fill / hidden, glow only on the bar, no stack support leaves it off and is reported).

## 2.36.4

- **Proc Glow ring animation is played by the game:** the ring texture uses `SetAtlas("UI-HUD-ActionBar-Proc-Loop-Flipbook")` with a looping `FlipBook` animation (6 rows, 5 columns, 30 frames, 1 s) started once when the glow is built (SpellActivationOverlay starts its aura-button animations the same way). In game the driver-stepped ring sometimes stood still in combat. The driver now only sets alpha for it; frame stepping stays as a fallback when FlipBook animations can't be made. Out of combat a stopped animation is re-started. Diag says which way the ring is animated.
- Tests: 149 checks (atlas + looping FlipBook 6 x 5 x 30 playing, driver leaves the frames alone, re-start only out of combat, fallback stepping inside the atlas cell; driver lookup in the tests made deterministic).

## 2.36.3

- **Proc Glow fix (from the user's diag):** `buff slots: 0 made`, `last slot error: Button:SetShown(): Cannot be called with secrets due to existing script handlers.` The 2.36.1 `OnShow` hook on each aura-container slot frame (for the flash) made the container's secret `SetShown` fail, so `AddAuraSlot` errored after `initializeFrame` had already built our textures: an orphan frame showing the whole ring atlas (the "yellow pixel squares"), recreated on every refresh. 2.36.2's "no ring art" reading was wrong: diag shows the atlas (252.5 x 303, i.e. 5 x 6 cells of 50.5 px).
  - No script handlers on slot frames; buff procs get the ring without the flash (own frames still flash).
  - Decor textures start at alpha 0, so only managed glows are ever visible; a refused slot hides what it built and sets `slotBroken` (no retries until reload; diag says so).
  - Test mock container now drives slot visibility with a secret and errors on frames with scripts, like the client. 145 checks; the new ones fail on 2.36.2.

## 2.36.2

- **Proc Glow fix:** in game the action bars showed smeared dotted squares. Cause: the retail ring atlas is missing on Forever, so `retail` fell back to `classic`, and Forever's `IconAlertAnts` file is not the old 256 px sheet of 48 px cells. Now `retail` without the atlas draws `simple`; `classic` is removed (old saves holding it draw `simple`); the flash uses our own `squareglow` instead of the `IconAlert` sheet. Tests: 141 checks (old `classic` saves never draw the ants, missing ring art detected, flash found by its own texture).

## 2.36.1

- **Proc Glow look** (user: "a solid HUGE square"). New `style` setting:
  - `retail` (default): the game's atlas `UI-HUD-ActionBar-Proc-Loop-Flipbook`, stepped through a 5 x 6 grid (30 frames, 1 s loop) by the shared driver with `SetTexCoord` inside the atlas rectangle, drawn on a square 1.4x the button (button width read with a guarded `GetWidth`, fallback 36). Falls back to `classic` when `C_Texture.GetAtlasInfo` finds no such atlas.
  - `classic`: `Interface\SpellActivationOverlay\IconAlertAnts` (48 px cells, 22 frames, 0.01 s each) at 85% of that square.
  - `simple`: the old soft glow + border, now `outset` 3 by default.
  - `flash`: the IconAlert glow square shrinks from twice the button onto it and fades over 0.35 s when a proc comes up (slot frame `OnShow` hook for buff procs; first light for our own frames).
  - `tint`: `game` (art's own gold), `custom` or `class` (desaturated art, vertex colour). `size` slider for ring / ants. `colorMode` replaced by `tint`.
  - Diag line shows the style in use and the ring atlas size.
  - Tests: 141 checks (+ ring frame inside the atlas and one grid cell, animation advances, ants cell, styles hide each other, flash on slot show and ends, tint).

## 2.36.0

- **New module: Proc Glow** (`Modules/ProcGlow.lua` + `Modules/ProcGlow.xml`, data `Data/ProcData.lua`, key `procs`, Combat group; three new files in the TOC after `FrameStyle.lua`: needs a full game restart).
  - **Buff procs** go through the game's aura container: `CreateFrame("AuraContainer", ..., "CustomAuraContainerTemplate")` (after loading `Blizzard_AuraContainer`), `SetUnit("player")`, one `AddAuraSlot(key, "HELPFUL", { templateNames = {"AimbotUIProcSlotTemplate"}, candidateFilters = { includeSpellIDs = ... } })` per action button holding a spell that a buff lights, anchored over the button. The game shows the slot only while one of those buffs is on the player, so it works while Forever keeps the buffs secret in combat; our code never reads them. Technique learned from SpellActivationOverlay's spell alerts (MIT).
  - Data: 75 buff -> spells entries for every class (`NS.ProcData`), generated from SpellActivationOverlay's Forever glow list (only entries it switches on, no stack-count or "buff missing" rules; Fulmination and the fake Freeze ID left out), plus Forever's Fingers of Frost (400670) -> Ice Lance 30455 / Deep Freeze 44572. Spells matched by name (every rank; macros through `NS.SpellForAction`). Own rules `BuffID[, BuffID] > Spell name` (`rules = { {ids, spell} }`).
  - **Unlocked abilities** (Overpower, Revenge, Riposte, Counterattack, Mongoose Bite, Victory Rush; optional `execute`: Execute, Hammer of Wrath, Kill Shot) use `C_Spell.IsSpellUsable` (readable in combat, as SpellActivationOverlay uses it) on our own child frame; `hideOnCD`.
  - Combat safety: slots are made, moved and switched (`SetAuraSlotEnabled`) only out of combat; a slot whose button changed spell mid-fight is made see-through by the pulse driver and switched off after `PLAYER_REGEN_ENABLED`; new buttons get their slot then.
  - Look: soft `squareglow` + 4-edge border + coloured keybind copy (own font string anchored to the HotKey; the game's HotKey is not touched; hidden keybinds stay hidden), shared pulse driver, custom / class colour, opacity, `onlyCombat`, third-party bar names.
  - Test menu entry; `/aimbot diag`: class rule count, container ready / why not, slot errors, slots in use per button (shown / hidden / secret), unlocked abilities lit.
  - Credits: SpellActivationOverlay (MIT) in CREDITS.txt with `Data/LICENSE-SpellActivationOverlay.txt`. ProcGlows (All Rights Reserved) was not read.
  - Offline tests: 124 checks (data shape, container set-up, slot per button with both Fingers of Frost IDs, macros, keybind copy, no protected calls in combat, stale slot switched off after combat, unlocked abilities + cooldown + secrets, own rules, test, disable, missing container, diag, page).

## 2.35.1

- **Proc Glow removed** at the user's request. `Modules/ProcGlow.lua` deleted and taken out of the TOC; README module table entry removed. No other module referenced it. Leftover `AimbotUIDB` settings under `mod.procglow` are unused and harmless. Needs a full game restart (TOC changed).

## 2.35.0

- **New module: Proc Glow** (`Modules/ProcGlow.lua`, key `procglow`, Combat group; new file in the TOC after `FrameStyle.lua`: needs a full game restart). Lights every action button whose spell has a proc, plus its keybind text.
  - Sources: `SPELL_ACTIVATION_OVERLAY_GLOW_SHOW` / `_HIDE` (seeded at login with `C_SpellActivationOverlay.IsSpellOverlayed` / `IsSpellOverlayed` for spells on the bars); reactive abilities (Overpower, Revenge, Riposte, Counterattack, Mongoose Bite, Victory Rush) lit while `IsUsableAction` says usable; optional execute group (Execute, Hammer of Wrath, Kill Shot, `useExecute`, off); buff -> spell table (25 entries: Shadow Trance, Backlash, Molten Core, Decimation, Missile Barrage, Hot Streak, Brain Freeze, Fingers of Frost, Impact, Firestarter, The Art of War, Infusion of Light, Sudden Death, Taste for Blood, Slam!, Sword and Board, Victorious, Lock and Load, Improved Steady Shot, Surge of Light, Eclipse x2, Predator's Swiftness, Freezing Fog, Killing Machine) matched by buff ID or name from `C_UnitAuras.GetAuraDataByIndex` (`UnitBuff` fallback); own rules `rules = { {buff, spell} }` entered as `Buff > Spell` (also `->`, `=`, `:`), added / removed on the page.
  - Spells matched by lower-cased local name (every rank; macros through `NS.SpellForAction`). `hideOnCD` (on): reactive and buff procs not lit while the action's cooldown is longer than a global cooldown. `onlyCombat`, `thirdParty` (BT4 / Dominos / ElvUI names).
  - Look: our own child frame per button (soft `media/sparkle/squareglow` ADD glow with `outset`, 4-edge `border` of `borderSize`), one shared `OnUpdate` pulse (`pulse`, `pulseSpeed`, `pulseMin`, `opacity`), `colorMode` custom / class. `keybind`: our own font string anchored to the button's HotKey with its text in the glow colour at `keybindScale`; the game's HotKey is set to alpha 0 with a pcall'd `SetAlpha` and restored to its earlier alpha when the glow ends; keybinds already at alpha 0 (Lorti's "hide keybinds") are left hidden; the range dot is skipped.
  - Read-only toward Blizzard frames (no fields written; tested with locked mock buttons). Secret values never compared: unreadable spell IDs, usability, cooldowns or aura fields mean no glow. Refreshes are throttled to one per 0.05 s.
  - Test menu entry (5 s on every button with an action); `/aimbot diag` lists event count, glows started by source, what is lit and why, procced spells, reactive buttons' usable / cooldown readings and the last 10 proc events.
  - Offline tests: 60 checks (events, ranks, login seed, reactive + cooldown, secret usable / aura / spell ID, buff by ID and by name, own rules, keybind hide and restore, combat-only, disable, test mode, macros, diag and page build).

## 2.34.1

- **Lorti Style: name strip hidden at once.** Post-hooks on each name strip texture (`Show`, `SetShown`, `SetVertexColor`, `SetAlpha`, `SetColorTexture`) put its alpha back to 0 straight away when it should be hidden (Lorti's "Hide the colored background behind names", or Frame Style restyling that frame); our own `SetAlpha` is guarded against re-entry; when shown, the game's alpha is left alone. `ApplyNameBg` also runs directly in the `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED` / `UNIT_FACTION` handlers (not only on the next frame). Classic names `TargetFrameNameBackground` / `FocusFrameNameBackground` added.

## 2.34.0

- **Sharp style: sections as tabs again (default).** New window setting `sectionTabs` (default true) and General > Theme > "Sections (Sharp style)": Tabs at the top / One long page (needs Reload). `UI.WantSectionTabs(n)` decides: Sharp shows a page's sections as tabs along the top when it has 2 or more (the 2.20 tab row in the header, re-enabled), unless set to one long page (the 2.22 layout); other styles keep the side menu list for 3 or more. In tab mode sections never fold and the fold button is hidden. Search, pinned previews and the side menu are unchanged.

## 2.33.1

- **Export / Import in the toolbar:** two footer buttons (70 x 24) after Reload UI (Sharp) or Test... (other styles). Export calls `UI.ShowExport(IsShiftKeyDown())` (shift = include lists and names), Import calls `UI.ShowImport()`, both with tooltips. `FitToolbar` (on the footer's `OnSizeChanged`) hides them when the left-hand buttons would reach Undo / Done.

## 2.33.0

- **New: Export / Import** (`Profiles.lua`, new file in the TOC after `Core.lua`: needs a full game restart). General tab section "Export / Import" and `/aimbot export` (`/aimbot export all` with lists and names) / `/aimbot import`.
  - Export: every module's settings and the settings window's look, as differences from the defaults (an all-default setup is about 630 characters), serialized (strings, numbers, booleans, tables; sorted keys, so the same settings give the same string), base64, with an Adler-32 checksum: `!AUI1!<base64>!<adler32>`. No `|` characters.
  - Never exported or overwritten: `fps.log60`, `mute.cache` / `total` / `allowUntil`, `privacy.inbox` / `savedBubbles`, `auratimers.savedCVar`, `framestyle.sizeVersion`, the window position, top-level logs and caches. Personal, only with "Include my lists and names": `mute.players` / `guilds` / `words` / `keepPlayers` / `keepGuilds`, `privacy.ownName` / `tag`.
  - Import: strict parser of our own (no `loadstring`; size limit 600 000 characters, depth 20), checksum checked; each module set to defaults plus the string's differences, keeping runtime data and (unless the string carries them) the importer's personal lists; the window position is kept; modules the string doesn't know keep their settings; unknown modules skipped. `ApplyAll`, UI refresh, then a Reload prompt. Whitespace and line breaks from pasting are ignored.
  - The copy window (`UI.ShowText`) takes an optional action button and hint; unlimited text length.

## 2.32.9

- **60 fps watch: frame times.** An `OnUpdate` on our own invisible frame feeds every frame's `elapsed` into per-second stats (count, sum, sum of squares, min, max); during an episode they are merged into totals. At the end the episode stores average, shortest, longest, jitter (standard deviation) and seconds with a frame over 33 ms, and a pattern: `locked` (jitter <= 1 ms, shortest >= 14.5 ms, average 16.0 to 17.4 ms) or `struggling`. The guess names the pattern and, when locked, whether windowed / borderless (Windows' compositor) or fullscreen (monitor / driver). Chat end note and report include it. Raw totals are not saved.

## 2.32.8

- **FPS / MS: 60 fps watch** (`watch60`, `watchChat`, `log60`; all in `Modules/FPS.lua`). A 1 s ticker samples `GetFramerate()`; 15 s in 58.5 to 61.5 opens an episode (not when your own `maxFPS` cap is about 60), 5 s outside closes it. Each episode stores start / end snapshots (time, zone, combat, addon memory, CVars `maxFPS`, `useMaxFPS`, `maxFPSBk`, `useMaxFPSBk`, `targetFPS`, `useTargetFPS`, `vsync`, `gxVSync`, `gxMaximize`, `gxWindow`, `gxRefresh`, `gxMonitor`, `RenderScale`, `graphicsQuality`, `LowLatencyMode` where present), the difference between them, `CVAR_UPDATE`s and display / loading / combat / cinematic events during it, duration, and a guess (background cap when the rate equals `maxFPSBk`, V-Sync, Target FPS, or outside the game). Last 30 kept. Chat notes on start / end; settings buttons to print and clear; `/aimbot diag` shows the current settings and last guess. Read-only: no `SetCVar` (tested).

## 2.32.7

- **Frame Style: portrait locked to the block.** The portrait frame is anchored to the block frame (`LEFT` to block `RIGHT` for the target, `RIGHT` to block `LEFT` for the player and target of target), centred vertically, 0 px offset; its ring (border-thickness px outside the portrait) overlaps the block's border so they join. Falls back to the old frame-relative spot only when there is no block. `Geometry` now returns `mirror`.

## 2.32.6

- **Frame Style:** `media/ui/round_bar.tga` and `round_thin.tga` redrawn with corner radius 7 / 3 (was 20 / 7), about 3 px on screen, so the block is nearly square like the reference.
- New option `darkText` (on): health number in near-black (0.08) without outline, faint white shadow (1, -1); off: white with outline.

## 2.32.5

- **Frame Style: one block.** A single black block per frame (own frame one level under the bars; rounded shape or square) from the health bar's top-left to the power bar's bottom-right, `border` px outside; the power bar sits 1 px under the health bar so a black line divides them. Per-bar borders removed. Each bar's fill and dark background are masked with the block's inner area, so only the block's outer corners are rounded.
  - Defaults now follow the reference: border 3, health 120 x 22, power 7, portrait 50, health text 17. Saved size settings are reset to these once (see `sizeVersion`).
  - Portrait no longer overlaps: it sits 4 px beside the block (player left, target right), centred on the block, ring = border thickness. Target of target: 60 x 9 health, 4 power, 32 portrait on the left, border up to 2.
  - Name sits `2 + border` px above the block.

## 2.32.4

- **Frame Style: connected portraits and rounded bars.** New files: `media/ui/round_bar.tga` (256 x 64) and `media/ui/round_thin.tga` (256 x 16), white rounded rectangles with an anti-aliased alpha shape (original assets). Needs a full game restart.
  - Our own portrait per frame: a frame on the unit frame at +12 levels (above the bars) with a black disc ring (`media/ui/circle`, 1.5 x border thickness, red in combat) and a round-masked texture: class icon for players, `SetPortraitTexture` otherwise. Repainted on `UNIT_PORTRAIT_UPDATE`, `UNIT_FLAGS`, target changes and `UnitFramePortrait_Update`. The game's portrait is no longer moved or masked; the sweep hides it (and puts it back when off).
  - The portrait overlaps the bars' end by 30% of its size (player: left end, target: right end; ToT likewise).
  - New option `rounded` (on): each bar gets a black rounded border shape (`BACKGROUND -8`, border px outside), a dark rounded inner background, and a mask with the same shape on the fill texture (re-added after the game's masks are removed). Thin shape for bars 10:1 or longer. Square borders when off.

## 2.32.3

- **Frame Style:** player frame mirrored: portrait on the left (x 24), bars to its right (x 24 + portrait + 8). Target frame unchanged (bars left, portrait right). `Geometry(s, small, mirror)`; `UNITS.player.mirror = true`.

## 2.32.2

- **Frame Style rework.**
  - Masks are never hidden any more (`SetAlpha(0)` on `PlayerPortraitMask` hid the player portrait). The game's masks are removed from the moved portrait and our own round mask (`TempPortraitAlphaMask`) is added; removed again when the frame is turned off.
  - New sweep: every Texture / FontString region (not masks) of each frame's containers (`PlayerFrame`, its `PlayerFrameContainer`, `PlayerFrameContentMain`, `PlayerFrameContentContextual`, `HealthBarsContainer`, `ManaBarArea`; the target equivalents; `TargetFrameToT`) gets alpha 0 unless it's the portrait, name, bars, level (option), raid target icon or one of our own textures. Original alphas are remembered and put back when off. Runs before the named art list so the art comes back correctly when off.
  - Bars get `Interface\TargetingFrame\UI-StatusBar` (the client's own bar atlases have their colour baked in, so tints didn't show). Post-hooks on each bar's `SetStatusBarTexture` / `SetStatusBarColor` put our texture and colour back when the game resets them (guarded against re-entry). Power bars coloured from `PowerBarColor[token]`.
  - Name width set to the health bar's width so it centres over it.
  - New structure report: `M.Dump()` walks `PlayerFrame`, `TargetFrame`, `TargetFrameToT` (depth 5, up to 600 lines: names / parent keys, type, size, shown, alpha, atlas, texture, first anchor) into `AimbotUIDB.frameDump`, 5 s after login and from a settings button.

## 2.32.1

- **Cast Bar: scale.** New option `scale` ("Scale (whole bar, keeps its shape)", 0.5 to 3, default 1) applied with `SetScale`, so the classic border art grows in proportion. Height slider range 8 to 40 (was 30).

## 2.32.0

- **New module: Frame Style** (Style group, `Modules/FrameStyle.lua`). New file in the TOC: needs a full game restart. Original code; the look follows a screenshot (Easy Frames has no license, so its code and textures were not opened).
  - Restyles the game's `PlayerFrame`, `TargetFrame` and `TargetFrameToT` (modern names first, classic names as fallback). Frame art, flash, portrait mask and the name strip get `SetAlpha(0)`; health bar (default 130 x 24) and power bar (8 high) moved under the name, with a black background texture and our own black border (2 px) and text on a child frame; round portrait (54) to the right with a black ring behind it (red while `UnitAffectingCombat`), class icons for players. Target of target: small portrait left, short bars right, name under.
  - Bar masks are removed from the moved bars' fill textures so they aren't clipped. The game's own bar texts get alpha 0. Health colour: class colour for players, grey for tap-denied, reaction red / yellow / green.
  - Health text: number, percent, both or none; "Dead" when dead. Secret health is handed straight to `SetText` (no maths, no comparison); percent mode shows nothing then. Texts update from an `OnValueChanged` hook on the game's bars.
  - Layout put back (next frame) after `PlayerFrame_UpdateArt`, `PlayerFrame_ToPlayerArt`, `PlayerFrame_ToVehicleArt`, `TargetFrame_CheckClassification`, `TargetFrame_Update`, `UnitFrame_Update`, the frames' `CheckClassification` / `Update` / `UpdateArt` methods, target changes and combat start / end. In combat, protected parts (`IsProtected`) aren't moved; combat end puts them in place.
  - Method calls and post-hooks only; no fields written on game frames (tested).
  - **Lorti:** new `NS.FrameStyleOwns(unit)`; Lorti's bar colouring, flat-bar masks, class portraits and name-strip alpha skip frames Frame Style restyles.
  - `/aimbot diag`: which parts were found per frame, layouts, secret health shown raw, errors.

## 2.31.2

- **Cast Bar: the game's bar stays hidden on interrupts.** `SetAlpha(0)` wasn't enough: its interrupt / fade alpha animations override the frame alpha. While hiding, the game's bars (`PlayerCastingBarFrame`, `OverlayPlayerCastingBarFrame`, `CastingBarFrame` when present) now get `UnregisterAllEvents()`, `Hide()`, `SetAlpha(0)` and every animation group `Stop()`ped. Post-hooks on `Show` / `OnShow` hide it again; a post-hook on its `SetUnit` (the game re-linking it, e.g. Edit Mode) unregisters again. Turning the option or the module off calls `SetUnit("player", true, true)` (or `CastingBarFrame_SetUnit`) to give it its events back; if neither exists, `/aimbot diag` says to `/reload`. Method calls only.

## 2.31.1

- **Cast Bar: text centred.** The spell name and timer are lifted `height * 3.5 / 13` px above the bar's centre (3.5 px at the classic 13 px, as the classic bar does), since letters sit low in their font box. New option `textNudge` ("Text up / down (pixels)", -6 to 6).

## 2.31.0

- **New module: Cast Bar** (Combat group, `Modules/CastBar.lua`). New file in the TOC: needs a full game restart.
  - `AimbotUICastBar` (StatusBar, strata HIGH), classic look: 195 x 13, `UI-StatusBar` fill, `UI-CastingBar-Border` / `-Flash` art (256 x 64 sitting 28 px above the bar, scaled with the bar size), `UI-CastingBar-Spark`, black 50% background. "Simple" border option draws a 1 px line instead of the art.
  - Player only. `UNIT_SPELLCAST_START` / `CHANNEL_START` read `UnitCastingInfo` / `UnitChannelInfo`; `DELAYED` / `CHANNEL_UPDATE` take the new times; `SUCCEEDED` / `STOP` finish a cast (green, full, flash in 0.2 s, fade 0.5 s); `CHANNEL_STOP` fades a channel; `INTERRUPTED` / `FAILED` turn it red with the game's "Interrupted" / "Failed" text, hold 1 s, fade. Cast GUIDs are compared so a failed attempt at another spell doesn't fail the running cast; `SUCCEEDED` at a channel's start and `FAILED` during a channel are ignored. A cast that passes its end by 0.5 s with no event finishes by itself.
  - Secret cast times: full bar with the name, no timer or spark, ends on the stop event; no arithmetic on secret values.
  - The game's `PlayerCastingBarFrame` (and `CastingBarFrame` if present) is hidden with `SetAlpha(0)` from a `hooksecurefunc` post-hook on `Show` plus a `HookScript("OnShow")`; alpha 1 when the module or the option is off. No fields written.
  - Options: hide the game's bar, lock / move back, border, width, height, text size, icon, seconds left, spark, latency zone (`GetNetStats` world latency), colours (cast, channel, finished, failed). Test entry. `/aimbot diag`: counts, state, which game bars are hidden.

## 2.30.3

- **Buff Bar: elixirs no longer dropped by the buff check.** `BUFF_FILTERED` is now food and other only; elixirs, flasks and scrolls always count (they were left out when their "Use:" text had no matching duration or hadn't loaded yet).
- **Buff potions with the elixirs:** a potion (sub-class 1) whose tooltip text names a duration is filed under `elixirs`. Only when the text was actually read: if the client has no tooltip API the potion stays under Potions. Healing and mana potions stay under Potions.

## 2.30.2

- **Buff Bar: more elixirs found.** `Classify` now takes the item name (from the bag slot's hyperlink, else `C_Item.GetItemNameByID` / `GetItemInfo`). A class 0 item whose name contains "elixir" or "flask" is an elixir whatever its sub-class (some are filed as generic consumable, other or potion); "Scroll of ..." is a scroll. English names.
- **Buff check:** "Lasts N unit" and "Duration: N unit" count as durations too.
- **Unloaded tooltips:** retried every 3 seconds up to 40 times (was 2 seconds, 5 times).
- **New: "Print what the bar sees in my bags"** (`M.Report`): every consumable with its name, ID, kind, class/sub-class and where it ended up (on the bar, in the hover list) or why it was left out (not a kind, kind off, hidden, tooltip not loaded, no duration, bar full).

## 2.30.1

- **Buff Bar: pop-up lists open on mouseover.** The arrow tab is gone. Main buttons are now `SecureActionButtonTemplate,SecureHandlerEnterLeaveTemplate`; their `_onenter` snippet shows the list when the button has one (`hasfly` attribute, set out of combat) and registers `RegisterAutoHide(0.4)` with the main button, so it opens and closes in combat too. Tooltips are hooked (`HookScript`) so the template's enter/leave handlers stay in place. A small arrow texture on the edge the list opens from marks buttons that have a list. The tooltip moves to the other side of the button so it doesn't cover the list.

## 2.30.0

- **Buff Bar: grouped by kind, with pop-up lists.** New options `grouped` (on), `flyDir` (`up` default, `down`, `auto`) and `preferred` (kind -> item ID on the main button).
  - `GroupList` folds the item list into one main entry per kind; the rest of the kind (up to 12) goes in that entry's pop-up list. Main = the item last picked for that kind if you still have some, else the first in bag order. Pinned items keep their own buttons. `maxButtons` now caps main buttons.
  - Each main button with more than one item gets an arrow tab (`AimbotUIBuffBarButton<i>Arrow`, `SecureHandlerClickTemplate`) on its top edge (bottom edge when opening downwards). Its `_onclick` snippet shows / hides the list frame (`AimbotUIBuffBarButton<i>List`, `SecureFrameTemplate`, strata DIALOG) and registers `RegisterAutoHide(1.5)` with the arrow and main button, so it works in combat.
  - List buttons (`AimbotUIBuffBarButton<i>List<j>`) are secure item buttons like the main ones (weapon items: right-click off hand). Picking one stores it in `preferred`; the swap happens at once out of combat, after `PLAYER_REGEN_ENABLED` in combat. Shift+right-click hides, Ctrl+right-click pins, as on the bar.
  - Counts, dimming, time left and cooldowns update on list buttons too. Time-left text moved to the centre of the button so the arrow tab doesn't cover it. Fade until mouseover keeps the bar visible while a list is open.
  - Layout changes now compare the list contents as well, so a change inside a list waits for combat end like any other.

## 2.29.2

- **Buff Bar:** the buff-only filter no longer counts a duration that is part of a condition (Basic Campfire Kit: "Players sitting or crafting nearby for 1 min will gain benefits"). "for N sec/min/hour/hr" now counts only when the unit is followed by punctuation (`. , ; ) !`) or ends the text. "Well fed" still counts anywhere.
- **Buff Bar: kind switches.** "Kinds" section: Food & Drink, Elixirs & Flasks, Potions, Scrolls, Weapon Oils & Stones, Bandages, Other Usable, "Reset kinds" (kind switches only; hidden and pinned items stay) and "Show hidden items again".
  - New kinds: `scrolls` (consumable sub-class 4, was part of elixirs; on) and `bandages` (sub-class 7, was never shown; off). Default for `other` is now off (saved settings keep their value).
  - The buff-only filter applies to food, elixirs, scrolls and other. Potions and bandages skip it when switched on; oils and stones always state a duration.

## 2.29.1

- **Buff Bar: only items that give a buff.** New option `onlyBuffs` (on by default). The item's "Use:" lines from `C_TooltipInfo.GetItemByID` (fallback: `C_Spell.GetSpellDescription` on the item's spell) must contain a duration: "for N sec/min/hour/hr" or "well fed". "Restores N health", "over N sec" effects and "for N health" don't count. English text only.
  - Text not loaded yet (or secret) leaves the item out for now and retries every 2 seconds, up to 5 times, then on the next bag change; results are cached per item ID. If the client has neither API, items are shown as before.
  - Pinned items always show. `/aimbot diag`: left out (no buff), text not loaded yet, where the text came from.

## 2.29.0

- **New module: Buff Bar** (QoL group, `Modules/BuffBar.lua`). New file in the TOC: needs a full game restart.
  - One secure action button (`AimbotUIBuffBarButton1`..`24`, parent `AimbotUIBuffBar`) per buff consumable found in bags 0 to 4, one button per item ID. Categories from `GetItemInfoInstant` (class 0): food & drink (5); elixirs, flasks, scrolls (2, 3, 4); item enhancement (6) plus a short list of oil/stone item IDs filed under Trade Goods; potions (1, off by default); other (0, 8) only with a "Use:" spell. Bandages and quest items never.
  - Normal items: `type1=item`, `item1=item:<id>`. Weapon oils and stones: macro `/use item:<id>` + `/use 16` on left-click, `/use 17` on right-click; Shift/Ctrl+right-click set to a no-op type so they don't use the item.
  - Default position top centre (`TOP`, 0, -40), draggable while unlocked. Settings: categories, pin by name or ID, clear pins, show hidden items, active-buff mode (dim / hide / normal), time left, low-stock threshold (default 3), size, spacing, buttons per row, max buttons (16), vertical, fade until mouseover, lock, move back. Test entry shows 6 sample icons for 15 seconds.
  - Buff detection: `C_UnitAuras.GetPlayerAuraBySpellID` on the item's spell, `GetAuraDataBySpellName` as a fallback; food also checks "Well Fed" (not for drinks); weapon items use `GetWeaponEnchantInfo` (main hand). Secret values count as unknown and never dim a button.
  - Combat: no attribute, show/hide or position changes in combat; a changed item list waits for `PLAYER_REGEN_ENABLED`. Counts, dimming, time left and item cooldowns update any time.
  - Shift+right-click hides an item (`ignore`), Ctrl+right-click pins / unpins (`pinned`, shown first even at 0).
  - **Button Flash:** new `NS.SparkleOwnButton(btn)` so Buff Bar clicks flash like action buttons (respects on/off, mouse and combat-only settings).
  - `/aimbot diag`: items found per category, pinned, scans, layouts, waiting for combat, clicks, how auras were read, secret reads.

## 2.28.2

- **Settings window:** the side menu header for the Style group reads "STYLE" instead of "LOOK".

## 2.28.1

- **Disenchant Helper:** the default bag highlight is vibrant green (0.15, 1, 0.25) instead of purple. A saved colour that is still the old purple default is switched once on login (marked with `colorV`); a colour picked by hand is kept.

## 2.28.0

- **New module: Fast Loot** (QoL group, `Modules/FastLoot.lua`). New file in the TOC: needs a full game restart.
  - **Fast loot:** on `LOOT_READY` (and `LOOT_OPENED`, once per corpse) with auto loot on (the event's flag, or `autoLootDefault` flipped by the auto loot modifier), every slot is taken with `LootSlot`. The loot window is kept at alpha 0 meanwhile (a method call; nothing else on it changes) and made visible again on a locked or refused slot, `LOOT_BIND_CONFIRM`, or a UI error while it's hidden (full bags, unique items). Alpha goes back to 1 on `LOOT_CLOSED`.
  - **Auto greed:** on `START_LOOT_ROLL`, green items (blue with the option) get `RollOnLoot` Greed, or Disenchant when offered and preferred. Bind on Pickup is skipped unless switched on; then only the confirmations for rolls Fast Loot made itself are accepted. Never Need; purple and above and below green are left to you. Rolls are written to chat.
  - Secret values (quality, locked flags, ids) are treated as unknown: the item is left to you. `/aimbot diag`: corpses, items taken and left, window shown again, rolls made and skipped, last roll.

## 2.27.0

- **Aura Timers: every debuff on enemies.** Winter's Chill (and any debuff you don't cast yourself: talent procs, other players' debuffs) never appeared. Enemy icons are built from your own casts (`UNIT_SPELLCAST_SUCCEEDED`), because aura lookups return nothing for enemies on this client, and the game's icons, which do list them, were hidden as soon as one cast-timed icon existed.
  - New option `own.allEnemyDebuffs`, on by default ("Enemies: show every debuff"): on a unit you can attack, the game's own icons are shown and Aimbot UI's row is hidden, so nothing shows twice. The existing number overlay puts countdowns on the game's icons wherever the game runs a timer.
  - Off: the 2.19.5 behaviour (cast-timed icons, game icons hidden unless nothing can be read). Friendly units, and units whose reaction the game hides, are unchanged.
  - `/aimbot diag`: the "game icons used instead" reason reads "enemy, every debuff (game's icons)".

## 2.26.0

- **New module: Spell Coefficients** (QoL group, `Modules/SpellCoeffs.lua`). New file in the TOC: needs a full game restart.
  - Adds "Spell power coefficient" and "+N damage from your X <school> spell power" to spell tooltips (spellbook, action bars, links), through `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell)`, with `OnTooltipSetSpell` as a backup. A spell is never added twice to one tooltip.
  - Spells are matched by name plus the rank the game reports (`C_Spell.GetSpellSubtext`), so no spell IDs are needed. If the rank isn't reported, the range across ranks is shown.
  - Data: 16 damaging Mage spells, every rank, from the WoW Forever client (beta build 1.60.1) as published by RankedBoost. For spells with damage over time (Fireball, Pyroblast, Frostfire Bolt) the figure covers the whole cast; channels are for the whole channel; area spells are per target. Frostfire Bolt uses the higher of your Fire and Frost spell power. Ice Lance (~0.10, fitted from beta logs by the ElliotWood/Forever simulator; the client has no value) and Arcane Blast (may predate the 15 Oct 40% cut) are marked "not certain". Shields have no published value yet. Forever's low-rank penalty is not applied (its size isn't known).
  - Secret spell IDs, names or spell power are skipped. `/aimbot diag`: hook in use, tooltips added, last spell shown.
  - CREDITS.txt names the data sources.

## 2.25.0

- **New module: Disenchant Helper** (QoL group, `Modules/Disenchant.lua`). New file in the TOC: needs a full game restart.
  - **Highlights** disenchantable items in your bags with a coloured border and a small Disenchant icon. Uses one post-hook on `SetItemButtonQuality`, which both Bagnon and the default bags call, and only acts on buttons that report a bag and slot (Bagnon `GetBag`/`GetID`, default `GetBagID`/`GetID`). Bank bags and Bagnon's cached (other character) views are skipped. The marks are our own textures; no fields are written on the buttons.
  - **Disenchant button:** a secure action button (`AimbotUIDisenchantButton`) whose macro is `/cast Disenchant` + `/use bag slot` for the next eligible item. One cast per click or key press, as the game requires. It registers for key-down or key-up clicks to match `ActionButtonUseKeyDown`, so a bound key casts once. Its target is only changed out of combat; changes during combat wait for combat to end. A "Disenchant next item" key binding (`CLICK AimbotUIDisenchantButton:LeftButton` in Bindings.xml) is under Key Bindings > AddOns > Aimbot UI.
  - **Rules:** quality green (blue and purple behind switches), weapon or armour class, a real equip slot (no shirts, tabards, bags, ammo), not cosmetic, soulbound unless Bind on Equip is switched on, not on the never list, not locked. Right-click skips an item for the session, Shift+right-click adds it to the never list (clearable in the settings). When the game refuses with "skill too low" or "can't be disenchanted", that item is skipped automatically.
  - `/aimbot diag`: knows Disenchant, eligible count, next item, the button's macro, hook status, buttons seen in Bagnon / the default bags, click mode, combat wait.

## 2.24.0

- **Settings window, Sharp style:** rounded window corners (radius 10) to go with the rounded side menu buttons.
  - The background, title bar (top corners) and side menu (bottom-left corner) are built from flat pieces plus quarter circles that never overlap, so see-through colours stay even. The border's straight edges stop at the curve, and a quarter circle in the border colour sits under each background corner. The background moves in by the border thickness, so a thicker border keeps an even curve.
  - The drop shadow stops before the corners, and the resize grip sits a few pixels further in.
  - No new files: the existing circle image is reused, so `/reload` is enough. The Modern and Classic styles are unchanged.

## 2.23.0

- **Settings window, Sharp style:** rounded side menu buttons.
  - Each category is a rounded button with a thin outline. The selected one is filled with the theme's accent colour, outlined in it and has white text; hovering lightens the others.
  - Drawn with the addon's existing circle image (half on each end plus a flat middle), so no new files and no game restart are needed. The colours follow the theme and update when it changes; the on/off power button's centre matches the button behind it.
  - A little more space between the buttons. The Modern and Classic styles are unchanged.

## 2.22.1

- **Mana Costs:** macros show their cost again. Newer clients report a macro that shows a spell with that spell's own ID (subtype "spell"); we treated it as the macro index. Both styles are handled, with the macro name as a last resort. Range Alert shares the lookup.
- **/aimbot diag:** Mana Costs lists each macro on your bars with the spell and cost it resolved.
- **Sharp style:** wider slider value box, so "100%" isn't cut off.

## 2.22.0

- **Sharp style: one long scrolling page per tab** instead of tabs along the top. Every section is stacked under its own header bar (name in the highlight colour, description in grey, a coloured line under it, clear space before the next section). A - / + button folds a section away and the choice is remembered; search opens a folded section when it jumps to a setting.

## 2.21.0

- **Sharp style: settings that belong together share one line.** A colour that goes with a setting becomes a swatch on its line; a "Show ..." switch becomes an eye on the line it controls (the line dims while hidden); font / outline / text-size settings, move left/right + up/down (Position), and Width + Height (Size) go into a pop-out behind a gear. Undo and search still work (search opens the pop-out). Runs of several colours stay as rows. Other styles are unchanged.
- **Live previews** at the top of 11 tabs in Sharp: Aura Timers, Auto Shot Timer, Combat Indicator, Damage Font, Durability Alert, FPS / MS, Loss of Control, Party Death Alert, Queue Timer, Range Alert, Talent Alert.
- **Polish:** row hover highlight, thin dividers between lines, soft glow on the selected side menu item.

## 2.20.0

- **Settings window: new "Sharp (compact)" style** (General > Theme > Style, then Reload). Your current style stays until you switch.
  - Switches, sliders, colours and dropdowns sit two to a line in each section; notes, buttons and lists keep the full width. Narrow windows fall back to one column. Labels cut short show in full on hover.
  - A tab's areas become tabs along the top of the page (wrapping if needed) instead of a list in the side menu.
  - A power button on each module in the side menu turns it on or off; modules that are off are greyed.
  - Smaller text and spacing, section titles in small grey capitals, a crosshair logo with a larger title, a boxed close button, the version at the bottom of the side menu.
  - Footer: Test..., Reset tab and Reload UI on the left; Undo and Done on the right.
  - The first time Sharp is used the window is widened to 880 so two columns fit.
- **New theme: Modern: Teal.** Picking a colour theme keeps the Sharp layout.

## 2.19.7

- **Party Death Alert:** the message no longer says "Party member". It reads "<Name> has died" with the skull. With Privacy's private mode on, the name follows the Privacy setting (class, or "Player"); if Privacy hides names entirely, the class is shown. The Test button uses the new wording.
- **Privacy:** new `DisplayName(unit)` so other modules can show the same name Privacy shows.

## 2.19.6

- **Privacy:** "Show my name in a colour" leaked onto other names. After targeting yourself and then an enemy or NPC, the target frame kept your name colour on their name, because the game reuses the same text and doesn't recolour it. Now a text that carried your colour gets its normal colour back as soon as it shows someone else. If the game has already recoloured it (nameplates do), its colour is left alone.
- **/aimbot diag:** new Privacy line: your name colour on/off, texts carrying it, and how many times another name's colour was put back.

## 2.19.5

- **Aura Timers:** other players' buffs were invisible under the target / focus frame. On this client the aura lookups can come back empty for a friendly player's buffs, so Aimbot UI's own icon row was empty while the game's icons stayed hidden. The "show the game's icons when nothing can be read" fallback only covered enemies.
  - On anyone you can't attack: if no buffs can be read, the game's own icons are shown and ours are hidden (so debuffs don't show twice). If the buffs can be read, our icons with timers stay.
  - Enemies are unchanged: the game's icons only come back when nothing at all can be read, so your cast timers are kept. If the game hides whether a unit can be attacked, the enemy rule is used.
  - `/aimbot diag`: the "game icons used instead" line now covers target and focus of any kind, with the reason.

## 2.19.4

- **Escape menu:** fixed the error `Texture:SetScale(): Scale must be > 0` when opening the menu (the button was squeezed to no height for a moment, which breaks the game's button art).
- The Aimbot UI button is now the game's own button height, centred in the space after Shop, as wide as the other buttons, so it lines up with them instead of being a thin bar.
- Its name is Aimbot UI blue again.

## 2.19.3

- **Escape menu:** the Aimbot UI button now uses the same button style as the game's own menu entries (same look and text), is exactly as wide as them, and fills the whole space between Shop and AddOns. It can't be taller than that space without moving the game's buttons.

## 2.19.2

- **Aura Timers:** switching target no longer wipes your timers. They stay with the enemy you put them on (by its GUID), and come back with the right time left when you target it again. A timer that ran out while you were away isn't brought back; an enemy you don't return to is forgotten after 10 minutes. If the client hides an enemy's GUID, switching still clears.
- **Escape menu:** the button still stayed above the menu. The game's button names may be drawn as a separate text on each button rather than as the button's own text, which the last version couldn't read; both are read now. The first time you open the menu each session, a chat line says where the button went and which menu buttons it could read.

## 2.19.1

- **Escape menu:** the Aimbot UI button now goes into the menu list, between Shop and AddOns. The earlier tries measured where the game's buttons are, but on this client their sizes and positions are hidden from addons, so nothing was found and the button stayed above the menu. It now finds the buttons by their names and menu order, and is anchored to Shop and AddOns so the game itself works out the fit (nothing is measured).

## 2.19.0

- **Settings window:** a bar along the bottom with
  - **Test...** (bottom left): one list of every feature that has a test (Auto Shot Timer, Combat Indicator, Party Death Alert, Diminish, Durability Alert, Loss of Control, Queue Timer, Talent Point Alert). Pick one to try it from any tab. The Test buttons are gone from the tabs.
  - **Undo:** puts back your last change (switches, sliders, dropdowns, colours), one at a time; a slider drag counts as one change. It shows how many changes can be undone.
  - **Close.**
- **Escape menu:** the Aimbot UI button didn't move into the list in 2.18.2, because it didn't find the game's menu buttons where it looked. It now looks a few levels down for them and tries again as the menu finishes laying out. `/aimbot diag` has a line saying where it ended up.

## 2.18.2

- **Escape menu:** the Aimbot UI button now sits in the menu's list with the other buttons, in the space after Options / Shop. It only lines up with the game's buttons; none of them is moved or changed, so Log Out / Exit Game stay safe. If that space can't be found, it goes back above the menu.

## 2.18.1

- **Escape menu:** the Aimbot UI button moved from under the menu to the top, just above the "Game Menu" title.

## 2.18.0

- **Escape menu:** an "Aimbot UI" button now sits just under the game's Escape menu while it's open. Click it to close the menu and open the settings window, no typing needed.
  - It's our own button: nothing is added to the game's menu itself, so Log Out / Exit Game are never affected.
  - Turn it off in the General tab ("Show an Aimbot UI button on the Escape menu").

## 2.17.3

- **Aura Timers:** countdowns are back on your debuffs. 2.17.0 switched the icons under the target frame to copies of the target's nameplate icons, whose countdowns can't be copied on this client, so they lost their numbers. The icons are your landed casts again, with their timers (as in 2.16.4), and the nameplate is only used to tell what really landed:
  - a cast counts once a new icon shows up on the target's nameplate (debuff or crowd-control row); a miss adds no icon and is dropped, whatever else happens on the target
  - a recast on a debuff that's still up restarts its timer when the game restarts that icon's countdown; a recast that misses leaves the old timer
  - traps: placing one shows nothing; when it catches, a new icon appears on the plate (crowd control for Freezing Trap, debuffs for Immolation / Explosive) and the timer starts then. A trap that catches nothing in a minute is dropped.
  - Intimidation is timed from when the stun shows on the plate
- Without a nameplate, the older timing check is used.

## 2.17.2

- **Aura Timers:** nameplate icons still had no countdown. Your diag showed the game's timer is seen now (`SetCooldown`), but copying it failed every time: the times are hidden from addons, and the countdown widget most likely refuses hidden times handed to it this way.
  - Copying now tries, in order: the same call, then the hidden times wrapped in a duration object (the form hidden times are meant to travel in), then the expiration-time call.
  - Our countdown is also switched to "aura display time" like the game's own icon.
  - `/aimbot diag` shows which way worked, or the exact refusal if none did.

## 2.17.1

- **Aura Timers:** most nameplate-based icons had no countdown (your diag: 17 copied, 192 none). 2.17.0 only noticed a timer the game set on an icon it was already watching, but the game sets a new icon's timer the moment it makes it, before Aura Timers can look. Now every countdown the game starts is noted as it happens (through the cooldown widgets' shared methods), so the timer is there no matter when the icon is first seen.
- `/aimbot diag` also lists the fields on the first nameplate icon and whether its countdown was seen.

## 2.17.0

- **Aura Timers:** your debuffs and crowd control on your target now come from the icons the target's nameplate shows. Your diag showed those icons are visible to addons (the aura lookups still find nothing), and the game puts exactly your debuffs and crowd control there the moment they land. So while your target has a nameplate:
  - a spell that misses never shows (no icon appears on the plate)
  - a trap shows when it actually catches the target (its crowd-control icon appears)
  - Intimidation shows when the stun lands
  - countdowns are copied from the game's own icon timers, so they're exact; when one can't be copied yet, the time comes from your landed cast as before
  - crowd control is listed first
- Without a nameplate (nameplates off, or out of range), the earlier ways are used. The cast check also uses the plate now: a cast only counts once a new icon appears on it.
- `/aimbot diag` shows the nameplate icons used and where each timer came from.

## 2.16.10

- **Aura Timers diag:** `/aimbot diag` now also looks at the debuff icons your target's nameplate draws, and says whether addons can see them (how many icons, whether their pictures can be read or are hidden, and their countdowns). This tells whether landed / missed spells can be checked against the real debuffs on the nameplate. No change to what you see in game.

## 2.16.9

- **Aura Timers:** placing a Freezing Trap started its timer right away. A trap was taken as landed as soon as the target's auras changed, and on this client they change all the time.
  - Placing a trap (Freezing, Immolation, Explosive, Frost) now shows nothing.
  - The timer starts only when the game reports the trap's effect (Freezing Trap 10 / 15 / 20 s by rank, Immolation 15 s, Explosive 20 s), or announces its aura.
  - `/aimbot diag` shows traps placed and gone off.

## 2.16.8

- **Aura Timers:** hovering the space between (or just past) the icons showed some other aura's tooltip, from the game's hidden icons underneath.
  - A see-through cover now sits under our icons and over the game's, as wide as the unit frame and one row lower than ours, so hovering a gap shows nothing.
  - It only takes mouse movement, so clicks still go through. It's only there while our icons show and their tooltips are on.

## 2.16.7

- **Aura Timers:** hovering an icon showed the tooltip of a different aura. Our icons let the mouse pass through (2.13.4), so you were really hovering the game's hidden icon underneath, which is laid out differently (other size, other row length).
  - Our icons now sit on top of the game's hidden icons and show their own tooltip: always the aura that icon shows (by the aura's id; a cast-timed icon shows its spell).
  - Saved settings with our tooltips off are switched on once. "My icons show their own tooltip" in `/aimbot timers` still turns them off.

## 2.16.6

- **Aura Timers:** crowd control shows again, with its time. Since 2.16.5 a cast had to change the target's auras within a second, but Intimidation stuns on your pet's next hit, seconds later, so it was thrown away as a miss.
  - Intimidation waits up to 6 seconds for the stun to land, and traps up to 30 seconds for an enemy to step in. Their timer starts when it lands, not at the cast.
  - Known crowd control and stings count even when the client says the spell isn't harmful (Intimidation is cast on your pet): Intimidation, Scatter Shot, Concussive Shot, Scare Beast, Wyvern Sting, Viper / Scorpid Sting, Counterattack, Wing Clip, traps.
  - Known lengths are used before the description: Intimidation 3 s, Scatter Shot 4 s, Concussive Shot 4 s, Wyvern Sting 12 s (the game's own length wins once it's announced).
  - Your pet's casts count too (known debuffs only); its stun and your Intimidation show as one icon.

## 2.16.5

- **Aura Timers:** a spell that missed still showed up as a debuff. A cast can "succeed" and still miss, and the game doesn't tell addons. Now a cast only counts once the target's auras change right around it (within a second); if they don't, it's treated as a miss and never shown.
- **Aura Timers:** more ways to get real debuff times. The target's nameplate is now read too, and aura announcements made for the target's nameplate count for the target. When either works, the times are the game's own, not estimates.
- `/aimbot diag` shows casts landed / missed and what the target's nameplate gives.

## 2.16.4

- **Aura Timers:** your debuffs on enemies get their countdown from your own casts.
  - Your diag showed that most debuffs you apply reach addons only as a "full update" with no details (3 announced vs 94 full updates), and every lookup finds nothing, so there was nothing to time.
  - Now, when your harmful spell lands on your target, its icon shows with a countdown. The length comes from what the game announced for that spell before (remembered between sessions), or else from the spell's description ("over 15 sec", "for 2 min").
  - A recast restarts it, it goes when its time is up, and a new target or a dead one clears it. Spells without a debuff (Arcane Shot, Auto Shot, self buffs like Rapid Fire) are skipped.
  - Times from the description can be a little off if a talent changes the length; once the game announces that spell, the real length is used. While your own icons show, the game's icons stay hidden, so other players' debuffs on that target aren't shown.
  - `/aimbot diag` shows the casts tracked and how many spell lengths are known.

## 2.16.3

- **Aura Timers:** your debuffs on enemies lost their countdown.
  - The game does send the times (11 of 11 readable in your diag), but it also sends a "full update" many times a fight (112), and each one threw away the remembered debuffs. With nothing left, the game's own icons were shown instead, and those have no numbers.
  - Full updates now keep them. A new target or focus still clears them, and debuffs whose time ran out are dropped.

## 2.16.2

- **Aura Timers:** buffs and debuffs on the target / focus frame now wrap after 5 icons per row (it was 8, which ran far past the frame). Saved settings still on the old 8 are moved to 5; if you picked another number it is kept. Change it with "Icons per row" in `/aimbot timers`.

## 2.16.1

- **Lorti Style:** fixed the error `Backdrop.lua:226: attempt to perform arithmetic on local 'width' (a secret number value, while execution tainted by 'AimbotUI')`.
  - The outer shadow used Blizzard's backdrop template, whose code does maths on the frame's size. Since 2.15.1 the aura shadow sits on the icon, and this client keeps the icon's size secret.
  - The shadow is now made of eight plain textures (corners and edges) that just follow the icon, so no size is ever read. Same look, for action buttons too. Empty slots still get no box.

## 2.16.0

- **New tab: Auto Shot Timer** (`/aimbot autoshot`), for Hunters. A bar that fills up to your next Auto Shot, with a white marker where the shot's wind-up starts (0.5 s before haste).
  - From the marker on, moving, jumping, casting something that stops Auto Shot, or the target going out of range holds the wind-up, and the bar turns red. Zero means the shot can go; the bar waits there until the game reports the shot.
  - Timing comes from the game's own shot reports (`PLAYER_SWING`), with a successful Auto Shot cast as the backup, and follows your ranged haste.
  - **Hybrid mode** (off by default) shows your main-hand swing while the target is in melee range.
  - Colours by range, Hunter class colour or one colour. Width, height, texture, background, border, text size, marker, spark and seconds text can all be changed. Unlock to drag it.
  - **Test** button shows a 10 second preview on any class.
  - Based on the idea of AutoShotTimer Forever by Antigravity and Gornax_; written new for Aimbot UI. If AutoShotTimer_Forever is also installed you'll see two bars, so turn one off.
  - New file: needs a full game restart (not just `/reload`) the first time.

## 2.15.1

- **Lorti Style:** the borders on your own buffs and debuffs sat a little off, and empty slots showed dark boxes with nothing in them.
  - The border and shadow now sit on the icon itself, not the whole aura button (which also holds the time text, so the border came out too big and shifted).
  - A border only shows while the slot really has an aura. Empty slots and the game's placeholder frames get nothing, and when a buff runs out its box goes with it.
  - `/aimbot diag` shows how many aura icons have borders and how many empty slots were skipped.

## 2.15.0

- **Window:** the version number in the title bar is plain small text now, with no coloured box behind it. It follows the notes colour and can be hidden.
- **More ways to style the window** (General tab):
  - **Look:** font (game default, Friz Quadrata, Arial Narrow, Skurri, Morpheus, and two Aimbot UI fonts), text outline (none / thin / thick), text shadow, border thickness (modern style), and switches for the version number, the coloured mark before the title, the line under the title bar and the underline under each tab title.
  - **Colors:** highlight strength, and your own colour for the "AIMBOT UI" title.
  - **Five new themes:** Midnight, Ocean, Sand, Blood and Mono.

## 2.14.4

- **Aura Timers:** your debuffs on enemies showed without their time left. The game can hand back an empty (zero) time for an enemy aura, and that was taken as "timer set".
  - Every way of giving an icon its time is now checked, and a zero time moves on to the next way: the aura's own times first, then its id, then hidden times passed straight to the countdown.
  - `/aimbot diag` shows which way each timer came from and what the aura events carried.

## 2.14.3

- **Aura Timers:** your debuffs on an enemy could be missing from the target / focus frame. On this client the aura lookups can come back empty for an enemy even while your DoTs are on it, and the game's own icons were hidden.
  - The auras the game announces as they're applied (with their icon and time) are now remembered and shown, so a DoT you cast on your target shows with its countdown.
  - On an enemy where nothing at all can be read, the game's own icons are shown again (no timers, but your debuffs stay visible). An enemy with readable buffs keeps our icons, so the 2.13.3 enemy buff timers stay.
  - `/aimbot diag` shows the aura events seen and when the game's icons are used instead.

## 2.14.2

- **Privacy:** the BattleTag swap now covers the social window, which is where this client shows your tag (`SocialUIFrame` … `PersonalBattleTagDisplay`, found with `/fstack`).
  - 2.14.1 only looked in the old friends window, whose tag text is hidden on this client, so it swapped a text you never see.
  - The tag stays swapped while the social window is open, also when the game hides the text from addons.
  - `/aimbot diag` lists where each swapped text lives.

## 2.14.1

- **Privacy:** fixed your real BattleTag still showing in the friends window. The addon only changed one fixed text, which may not be the one this client's friends window shows (it can draw the name and the `#1234` part separately, next to a copy button).
  - BattleTag texts are now found by what they show, and the name and number parts are swapped separately.
  - They stay swapped while the friends window is open, so a redraw by the game is put right within a moment. Friends in your list are never touched.
  - `/aimbot diag` lists each BattleTag text found and what it is showing.

## 2.14.0

- New: **Loss of Control** (Combat group, `/aimbot loc`). When you are stunned, feared, silenced, rooted and so on, a big icon of the effect shows in the middle of the screen with the time left counting down on it and the effect's name underneath. Built on the game's own loss of control data.
- Options: show the name, dark swipe, hide the game's own alert, sound, icon / number / name size, name colour. Unlock to drag it, "Test" shows it for 5 seconds.
- New file: fully restart the game (not just `/reload`) after updating.

## 2.13.6

- **Fixed:** the repair, talent point, party death and +Combat / -Combat texts could stay invisible the first time they should show, until the text was unlocked and moved. The text frame was only given its screen position when a setting changed. It now gets it as soon as it's created.

## 2.13.5

- **Talent Point Alert:** also reacts to the game's talent point and level change events, so it shows sooner after you level.
- `/aimbot diag` lists every place the point count can be read.

## 2.13.4

- **Aura Timers:** no more double tooltips. The game's hidden icons still show their tooltip when hovered, and addons can't turn that off.
  - Our icons no longer show a tooltip of their own, and the mouse passes through them.
  - "My icons show their own tooltip" in the Aura Timers tab turns ours back on.

## 2.13.3

- **Aura Timers:** enemy buffs show their time-left numbers again. 2.13.2 switched to the game's icons (no numbers) on any enemy with no debuffs. That fallback is removed, since your debuffs on enemies are read fine.

## 2.13.2

- **Aura Timers:** fixed your debuffs on enemies being invisible. The usual aura lookup returns nothing for enemy debuffs on this client, and the game's icons were hidden.
  - Every other way the game offers to read auras is now tried in turn.
  - If none of them works on an enemy, the game's own icons are shown instead: no timers, but your debuffs stay visible. Ours are hidden then, so buffs don't show twice.
  - `/aimbot diag` lists what each way returned.

## 2.13.1

- **Aura Timers:** the target / focus aura row now starts right under the mana bar, lined up with its left edge.
  - The time text is sized to fit the icon, so it no longer spills over the next icon. A new "Time text size" slider sets it (0 = fit the icon).
  - There's a "Space between icons" slider and a "Reset position" button.

## 2.13.0

- **Aura Timers:** draws its own buff and debuff icons for your target and focus, each with a countdown of the time left. This client draws its target aura icons where addons can't reach them, so the game's icons are hidden instead (can be turned off).
  - Buffs first, debuffs with a red border below, stack counts, tooltips on hover.
  - Icon size, icons per row, how many, "only my debuffs" and position are all in the Aura Timers tab.

## 2.12.5

- **Aura Timers:** looks for the target and focus aura icons where this client keeps them (`TargetFrame.TargetFrameContent.TargetFrameContentContextual.Auras`).
- `/aimbot diag` lists what is inside that container, and what the aura functions return for the target with other filters.

## 2.12.4

- **Aura Timers:** also finds aura icons kept in icon pools under other names on the target and focus frames.
- `/aimbot diag` digs further for Aura Timers: how many buffs and debuffs the target really has, every cooldown widget on the target frame, its icon pools, and any frame in the game carrying an aura id.

## 2.12.3

- **Aura Timers:** also finds classic style aura buttons (`TargetFrameBuff1`, `TargetFrameDebuff1`...) and looks up their aura by slot number, so those icons get time-left numbers too.

## 2.12.2

- **Aura Timers:** now finds the buff and debuff icons on this client's target and focus frames (they are not kept where the retail client keeps them, so 2.11 / 2.12.1 found none). Nameplate icons without a game timer also get the numbers-only timer. `/aimbot diag` now also lists how the target frame's icons are built (the "probe" lines) to help if a layout is still missed.

## 2.12.1

- **Aura Timers:** buffs on enemy players (and any other target / focus aura icon the game draws no timer on) now get time-left numbers too. Aura Timers puts its own numbers-only timer on those icons, filled from the aura's own time. `/aimbot diag` shows how many icons got one.

## 2.12.0

- **Combat Indicator:** "+Combat" (red) and "-Combat" (green) in the middle of your screen when you enter and leave combat. Text size, both colors, how long it stays, and "Lock position" (untick it and drag the text anywhere). Each of +Combat / -Combat can be turned off, and there is a Test button. The target / focus icons are unchanged.
- **Party Death Alert:** a skull icon after "<Name> died" (can be turned off).

## 2.11.0

- **Aura Timers** (Combat, new module): time-left numbers on buff and debuff icons, so you can see how long your DoTs and crowd control have left on your target, focus and enemy nameplates. The game counts the time itself, so it keeps working even where the client hides aura times from addons. Choose target / focus / nameplates and the number size for each. It is a new file, so **fully restart the game once** after updating. Shortcut: `/aimbot timers`.

## 2.10.0

Three new on-screen alerts, each with its own tab and on/off switch. They are new files, so **fully restart the game once** after updating; `/reload` is not enough the first time. Only you see them; nothing is sent to chat. Each has text size, color, a Test button and "Lock position": untick it and drag the text anywhere, then lock it again.

- **Party Death Alert** (Combat): "<Name> died" in the middle of your screen when a party member dies, name in class color, with a sound. Fades after a few seconds (adjustable). Optional for raid members too. Feign Death is ignored. With Privacy's private mode on it shows the class instead of the name.
- **Durability Alert** (Quality of life): a pulsing "Repair your gear: 35%" that stays on screen while your gear is below 40% (adjustable), until you repair. Measures your most damaged item or the average of all gear, counts broken items, sound when it first drops.
- **Talent Point Alert** (Quality of life): a pulsing "1 unspent talent point" that stays on screen until you spend it. Hidden in combat and while the talent window is open (both optional), sound when you get a new point.
- New `/aimbot` shortcuts: `death`, `repair`, `talent`.

## 2.9.4

- **Lorti Style:** new "Hide the colored background behind names" option under "Frame art and portraits" (on by default). Removes the red / yellow / green strip behind the target and focus name. Untick it to bring the strip back.

## 2.9.3

- Removed the Lorti Style "Solid name background" option from 2.9.1 / 2.9.2. The strip behind unit names is the game's own art again, exactly as before.

## 2.9.2

- **Lorti Style "Solid name background":** the solid bar now lines up with the health bar under it (same width, same height as the game's strip) instead of running under the portrait. The game's faded strip is hidden while it is on and comes back when you untick it.

## 2.9.1

- **Lorti Style:** new "Solid name background (no fade)" option under "Frame art and portraits" (on by default). The colored strip behind the target and focus name (red, yellow, green) is the game's own art, which fades out toward the edge; it is now drawn as a solid bar in the same color. Untick it to get the game's faded art back. `/aimbot diag` lists the name bars it found.

## 2.9.0

Four new modules, each with its own tab and on/off switch. They are new files, so **fully restart the game once** after updating; `/reload` is not enough the first time.

- **Queue Timer** (Quality of life): when a dungeon, battleground or arena queue pops, a bar counts down the seconds left to accept, a sound plays through the Master channel (heard even with game sounds down), it ticks every second near the end, and the game's taskbar icon flashes. Battlegrounds and arenas show the real time left; the dungeon finder counts from 40. Has a Test button, and the bar can be resized and moved.
- **Nameplate Icons** (Combat): class icon above friendly players (optionally instead of their name, or only while Privacy's private mode is on), a healer icon on healers (enemy healers in arenas from their spec, anywhere else once they cast a healer-only spell; your group's healers from their role), and enemy players' PvP racial (Will of the Forsaken, Every Man for Himself, Stoneform...) next to their health bar.
- **Combat Indicator** (Combat): crossed swords next to your target / focus frame while they are in combat, "Zzz" while they are not. Optional on yourself too, with size and position sliders.
- **Interrupt Ready** (Combat): while an enemy casts, your interrupt (Kick, Pummel, Shield Bash, Counterspell, Earth Shock, Silence, Spell Lock...) shows next to their cast bar on nameplates, target and focus: green edge = ready, grey with a timer = on cooldown. Hides on casts that can't be interrupted.
- New `/aimbot` shortcuts: `queue`, `plates`, `combat`, `kick`.

## 2.8.18

- Privacy: new "Friendly name range (yards)" slider under "Show friendly players' names above heads" (default 60). While friendly names are on it raises how far away nameplates show, so friendly names appear from further away (this also applies to enemy plates). The game has its own maximum; the note under the slider shows the distance the game is really using. Your own range is put back when private mode is turned off. `/aimbot diag` shows it on the "friendly names" line.

## 2.8.17

- Privacy "Show friendly players' names above heads" now actually turns on. This client uses the newer names for the friendly nameplate settings (`nameplateShowFriendlyPlayers`, `nameplateShowOnlyNameForFriendlyPlayerUnits`...), and 2.8.14 only set the older names, which the game ignored. Both sets are now listed and whichever exists is used. While it is on, friendly pet, guardian, minion and totem plates are also off so only players get a name; everything is put back when private mode is turned off. `/aimbot diag` shows the real values of these settings.
- Side menu a little wider again so "Double Press (Wannabe AHK)" fits without "...".

## 2.8.16

- Renamed "Button Sparkle" to "Button Flash". Your settings carry over. `/sparkle` still works, and `/aimbot flash` now opens its tab too.
- Renamed "Double Press" to "Double Press (Wannabe AHK)". The side menu is a little wider, and a "(...)" note at the end of a name is drawn smaller and grey so the full name fits.

## 2.8.15

- Fixed the "AddOn 'AimbotUI' tried to call the protected function 'UNKNOWN()'" error from Double Press. The invisible key watcher (used to flash Button Sparkle on your doubled keys) re-set a keyboard setting on every key press, and the game blocks that call in combat. It is now set once, out of combat, and the key presses themselves no longer touch it. The "never double" key picker got the same guard.

## 2.8.14

- Privacy: new option "Show friendly players' names above heads (as their Privacy name)". While private mode is on it turns on the game's friendly nameplates in names-only mode (no health bar) and swaps each friendly player's name for your Privacy name (class, "Player" or nothing), so you can still see who is on your side. Friendly NPC plates stay off and your own name is not shown. Your nameplate settings are put back when private mode is turned off.
- In dungeons and raids the game locks friendly nameplates (an addon can't change their text), so they stay off there and come back when you leave. Nameplate settings can't change in combat, so a change waits until combat ends.

## 2.8.13

- New **Classic** style for the window, made to look like the game's own option panels: a stone (or gold) dialog border, a dark textured background, gold labels with white section titles and a divider under each, the game's checkboxes on the left of each setting, red game-style buttons, game-style sliders and drop-down boxes. This is now the default look.
- Real drop-down lists: clicking a choice box (themes, modes, positions...) opens a list to pick from, instead of stepping through the options one click at a time. Works in both styles.
- More themes (General tab > Theme). Classic: Stone, Gold trim, Rock, Marble, Tooltip, Horde, Alliance. Modern: Aimbot Blue, Crimson, Emerald, Violet, Gold, Ember, Frost, Fel, Rose, Graphite, Pure black. Plus "Style" (Classic or Modern), "Classic border" (Stone, Gold trim, Thin, None) and "Classic background" (Dark, Rock, Marble, Plain color). Switching between Classic and Modern needs a reload ("Reload now" button); borders, backgrounds and colors change live.
- "Reset all window colors" now resets to the theme you picked instead of always Aimbot Blue.

## 2.8.12

- A more modern look for the Aimbot UI window: round toggle switches (pill track with a round knob), round slider handles and round on/off dots in the side menu; flat buttons with a soft accent wash on hover; flatter text boxes; softer cards with a faint top light, a round accent dot before the title and their short description underneath; a bigger page title with an accent underline and "On"/"Off" next to each tab's switch; the version as a small chip in the title bar, a close button that turns red on hover, a soft shadow around the window and a thinner scrollbar.
- The round shapes use a new image (`media/ui/circle.tga`), so fully restart the game once after updating. Until then they show as squares and everything still works.
- Fixed: in 2.8.11 the General tab stopped part way (the module on/off list was missing). It builds fully again.

## 2.8.11

- Side menu tidied up. Diminish and Spell Trainer moved into Quality of Life, so each group now shows once: LOOK, COMBAT, then QUALITY OF LIFE, with the modules A-Z inside each group (the module list on the General tab uses the same order). Group names have a thin divider line and a bit more space above them, the on/off dots are a little smaller and the +/- markers are softer.
- Help: the list of `/aimbot` tab names now includes mute, fps, privacy and dr.

## 2.8.10

- Privacy: targeting yourself (or anyone) no longer flashes the real name for a moment before your Privacy name shows. The name on the target, target-of-target and focus frames is now swapped in the same instant the game draws it, instead of on the next check a moment later. The name texts are looked up once and remembered, and the fix only runs when you change target or focus, so there is no extra work every frame and no FPS cost. `/aimbot diag` now shows how many instant fixes ran.

## 2.8.9

- Every slider in the window now lets you type a value. Click the number on the right of a slider, type the value you want and press Enter. Escape, or clicking somewhere else, puts the old value back. A typed value is kept inside the slider's range and rounded to its step, and you can type "%" or "s" after it or use a comma for the decimal point. The drag bar still works as before.

## 2.8.8

- Diminish: YOUR own DR icons now sit in the middle of the screen, just below your character, instead of under the player frame, and you can drag them anywhere. Diminish tab > Your icons: tick "Unlock your icons to drag them", drag the blue box, then untick it to lock them. They have their own size slider (bigger by default), "Back to the middle of the screen" resets them, and "Your icons go" switches back to the player frame if you prefer.

## 2.8.7

- Diminish (new tab "Diminish", or /aimbot dr): diminishing returns icons on your target and focus frames, on enemy nameplates, and for yourself (under your player frame). One icon per kind of crowd control (stuns, incapacitates, disorients, roots, silences, and optionally disarms). The border shows what the NEXT one will do: green 50%, yellow 25%, red immune, and the timer counts down to the reset. "Show test icons" lets you line them up. Size, spacing, colours, timer / % text and the position of each group can be changed. Inspired by the Diminish addon by Wardz (MIT); new code. Forever closes the combat log that Diminish used, so this reads the game's own DR event, and falls back to crowd-control debuffs the game lets addons see (classic rules: 18 s reset, 50% / 25% / immune; a 2-step mode is in Tracking). FIRST VERSION, written without being able to test it in game: run /aimbot diag after some PvP. It records what the game's DR event sends, so it can be fixed for Forever. Grey icons mean the game sent the DR with hidden (secret) details.

## 2.8.6

- Privacy: new switch "Allow whispers from everyone (real names)" (Privacy tab > Chat). While private mode is on, whispers from everyone - other characters AND Battle.net friends, ones you get and ones you send - show in chat exactly as normal, with the sender's real name instead of "Player" or a class name, so you can see who it is and reply with R or by clicking the name. Off by default. It wins over "Keep whispers out of chat". Names in those whispers WILL be visible on stream.
- /aimbot diag now says how whispers are being handled.

## 2.8.5

- Double Press + Button Sparkle FIX: Double Press was reading its own key bindings back as if they were yours, so every rescan wrapped the action button in another hidden helper button (194 of them instead of about 50) and the sparkle was drawn on an invisible helper. It now always finds the real button, so the sparkle shows on the button you pressed. The helper buttons also stop piling up.
- The raw-key backup path no longer gets stuck if a key release is missed.

## 2.8.4

- Privacy performance fix (FPS drop / lag with nameplates): private mode no longer re-scans every frame several times a second. Names are now changed only when the game redraws that one name (raid frames, nameplates) or when you target / focus / group changes, with a light once-a-second safety check. Chat bubble and minimap settings are only touched when something actually changes.

## 2.8.3

- Privacy: private mode is now ALWAYS switched on at login and /reload (no toggle needed each time). The key / /aprivacy still toggles it for the current session; the Privacy tab's Enabled switch turns the whole module off.

## 2.8.2

- "/aimbot diag" (and Maintenance > Run diagnostics) now opens a copy window with the whole report (Ctrl+A, Ctrl+C to copy it), still prints it to chat, and also saves it in your settings file as "lastDiag" (written to disk when you /reload or log out).
- Double Press + Button Sparkle: the flash now also listens on the real action button itself, so any press that reaches it (including the Double Press proxy buttons) flashes, whatever path it took.
- Diagnostics for Sparkle now show real-button clicks seen, the last few triggers, and why any flash was dropped (hidden button, empty slot, debounce, combat-only, module off).

## 2.8.1

- Privacy fix: your name on the player frame / portrait (and target, focus, party) is now found by what the text says, anywhere inside the unit frame, so it works with restyled frames such as BetterBlizzFrames instead of relying on a guessed path.
- Privacy: new option "Hide the names the game draws above heads (including yours)": the green name over your character (and other players / pets, plus guild and title lines) is the game's own setting, so it is switched off while private and put back afterwards (also after a crash or logout).
- "/aimbot diag" Privacy lines now list every name text found and what it currently shows.

## 2.8.0

- Privacy / stream mode (new tab "Privacy", or /aprivacy). One switch (a key in Key Bindings > Aimbot UI, /aprivacy, or "turn on at login") makes the game safe to show on stream:
  - other players' names on unit frames, party/raid frames and nameplates become their class, "Player" or nothing; NPCs and pets keep theirs
  - YOUR name shows as a name you type (optionally in a colour), and your BattleTag in the friends window shows as a made-up one
  - chat shows the same swapped names (your own lines use your made-up name); emotes too
  - whispers are kept out of chat and stored in a private inbox you read later; chat only says how many are waiting; chat bubbles are hidden (and put back afterwards, even after a crash)
  - minimap zone name and clock can be hidden; optional small PRIVATE MODE tag
  - Be right back screen: /aprivacy brb or its key covers the screen with your message and a timer Turn private mode off and everything is put back. This is NEW CODE written for Aimbot UI from the public feature description of ForeverEnhancedPrivacy. That addon is "All rights reserved" and forbids copying, so none of its code was used or read. Not covered (the game does not let addons change them, or I did not attempt them): names in tooltips, some right-click menu titles, the guild roster / news / mail / group finder names, gold, the world map, zone-change banners. See the "Good to know" area. It is not a security tool. If ForeverEnhancedPrivacy is also loaded, turn one of the two off.

## 2.7.1

- Double Press + Button Sparkle: the flash now has a second, independent trigger. An invisible key watcher in Double Press listens to the real key down / key up of every doubled key and tells Button Sparkle which button was pressed (it lets the key carry on to the game, so nothing is blocked). It works alongside the old hand-off from the hidden click-buttons; duplicates are dropped. "/aimbot diag" now shows how many key downs / ups the watcher saw and how many it handed to the sparkle.

## 2.7.0

- Search box at the top of the side menu. Type part of a setting's name (e.g. "red color", "lock", "outline") and the side menu turns into a list of matches from every tab, each showing which tab and area it lives in. Click one (or press Enter for the first) and it jumps there and flashes the setting. Escape or the x clears the search. Tab names and area names are searchable too.
- FPS / MS counter (new tab "FPS / MS", or /aimbot fps). Shows frame rate and latency at the bottom centre of the screen, e.g. "144 fps   23 / 41 ms" (home / world latency). Choose home, world or both, show or hide either number, colour them green / yellow / red by how good they are, change size, outline and background, and unlock it to drag it anywhere ("Back to bottom centre" resets it).

## 2.6.2

- The big "Choose an area" list and the "< All areas" button are gone: the side menu dropdown replaces them. Clicking a tab opens its first area straight away (Chat Mute opens on Muted players), and the dropdown rows switch areas. The side menu is wider, rows have a guide line, the current area has an accent bar, and notes in brackets are left off the short side labels.

## 2.6.1

- Side menu dropdowns: every tab now has a + / - on the right. Click a tab and it opens a list of its areas right under it (like a settings tree); click an area to jump straight to it, click the tab again to close the list. Only one list is open at a time, the current area is highlighted, and the side menu scrolls with the mouse wheel when a list is long. The "< All areas" button inside the page still works.

## 2.6.0

- Chat Mute (new tab "Mute", or /amute). Mute players, whole guilds, words and phrases (* is a wildcard), plus optional filters for links, ALL-CAPS shouting, repeated messages and strangers in public chat. Muted people are hidden from chat (and their speech bubbles in the open world), and their old lines are cleared from your chat windows. SPEAK TIMES: set when muted people may talk, e.g. "mon-fri 6pm-9pm" or "daily 8:00-10:00" (local or server time, midnight crossing works). Mode "Muted, except during these times" or the reverse. Quick "let them talk for N minutes" button and /amute allow 15, /amute stop. A "Never mute" list (players, guilds, friends, your guild, your group) always wins. Guilds are learned passively when you target or mouse over a player, or see them in your group (no /who spam). A mute of a guild only works for people the game has shown you. Optional: auto-decline guild/group invites, duels and trades from muted people. /amute target, /amute guild, /amute unmute NAME, /amute status. This is NEW CODE written for Aimbot UI from OlympusMute's public feature list. OlympusMute is "All Rights Reserved", so none of its code was copied. They can run side by side, but then turn one of them off so lines are not filtered twice. Not included: a tooltip line, /who scans.
- Range Alert: the red is now Bartender's look: the whole button icon turns red (default 0.8, 0.1, 0.1) while your target is out of range, and goes back to normal when you are in range. It replaces the old see-through red overlay. Same idea as Bartender, original code (Bartender is also "All Rights Reserved"). "Per button" and "Whole bar" modes and the distance readout are unchanged.

## 2.5.0

- Spell Trainer now uses the Forever spell data from the What's Training? addon you have installed (class spells with costs, required ranks and talents, quest-reward spells, weapon skills and the cities that teach them). The data is built in, so you no longer need to visit a trainer first. Hover a spell for details, right-click to ignore it, shift-click to link it. Colors are editable. Not included: hunter pet abilities, warlock demon tomes and profession recipes.

## 2.4.1

- Memory Cleaner: fixed stutter. Automatic cleans are now done in tiny slices (no freeze), stop when combat starts, and happen at most every 5 minutes. "Clean after combat" is off by default. The heavy per-addon memory scan now runs only on its button and about every 20 minutes while idle.

## 2.4.0

- Cleaner window: every tab now opens a LIST OF AREAS. Click an area to see just its options, then click "All areas" (or the tab name again) to go back. No more giant scrolling pages. Previews (Button Sparkle, Damage Font) stay on screen while you tweak.
- Color themes for the window (General > Theme) plus separate colors for the background, title bar, side menu, border, highlight and text.
- More colors: Mana Costs (one color per resource, can't-afford color, font, opacity), Range (readout in/out of range colors, outline), Lorti Style (your own health and mana bar colors, macro name and item count colors). Lorti's options are split into 7 areas.

## 2.3.0

- Memory Cleaner (QoL tab, or /aimbot clean): "Clear Cache" button that runs a full garbage collection, optional automatic cleaning (timed, after loading screens, after combat - never in combat), and a Leak Watch that lists the biggest addons and warns when one stays far above its starting size after a clean. It can't free memory an addon is truly holding on to (only /reload does) and can't delete the game's Cache folder on disk.

## 2.2.4

- Damage Font checks that the game has registered the font file, and says so if not (fully quit and restart WoW once after installing new files).

## 2.2.3

- Button Sparkle: survives secret-value geometry errors (e.g. in combat) and reports them in /aimbot diag.

## 2.2.2

- Button Sparkle works again for keys handled by Double Press.

## 2.2.1

- Fixed "execution tainted by AimbotUI" errors (health bars / pet frame / WeakAuras). Lorti Style no longer calls Blizzard's health bar code itself. Do a /reload.
- Damage Font: re-applied after every addon loads, warns about other combat text addons (e.g. the standalone NiceDamage - disable it, this tab replaces it), shows whether floating damage numbers are on, and has a button to turn them on. A new font needs you to LOG OUT TO THE CHARACTER SELECT SCREEN and back in. /reload is not enough.
