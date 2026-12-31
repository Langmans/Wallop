# Wallop

[![CI](https://github.com/Langmans/Wallop/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Wallop/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Combat text with a punch: what you deal, what you take and your heals, each in its own place.

> [!NOTE]
> **Inspiration:** [FallenCombatText](https://www.curseforge.com/wow/addons/fallencombattext-wow-forever), which gives every hit a
> move. I wanted that in ElvUI's look, with the places moved the way I move everything else. The dimmed hits come from
> Forever Simple SCT, a number that grows in its place from ClearCombatText, the big one from CritBurst, and the
> reactions from Elemental Combat Text. No code of theirs is in it.

![Numbers going up from the nameplates of your target and another enemy, and a heal from that of a friend. The other enemy dies and its nameplate goes; its last number goes on in the place of what you deal, and the killing blow shows over you](docs/nameplates.svg)

With nameplates on, numbers go up from who you hit and from who you heal. Without, each has its own place:

![Numbers going up on the right for what you deal, down on the left for what you take, heals and buffs above your character, the killing blow on it, and a Whirlwind on four enemies as one number under it](docs/at-work.svg)

*Drawn after the addon's own measures, not screenshots.*

- **Six places:** what you deal, what you take, heals, killing blows, one blow on several, and buffs and debuffs. Each can
  go up, down, spray like a fountain or stand still, with its own size and speed, or be off.
- **Over nameplates:** what you deal goes up from who you hit, and your heals from who you heal. Without a nameplate they
  show in their own place, and you can have them always do that. When a nameplate goes, its numbers go on there: the
  game does not tell where it was.
- **Where it starts over a nameplate** is yours to choose, so that it clears your buffs and debuffs:
  [see below](#where-the-text-starts-over-a-nameplate).
- **Killing blows** show in the middle too, in gold, with a skull and *K.O.* The nameplate is gone by then.
- **One blow on several:** a Whirlwind, Cleave or Holy Nova that hits two enemies or more is one number too, such as
  `Whirlwind 1,830 x4`, with *Critical* before it when all of it is. It comes in as a wallop does, sound and all.
- **Buffs you gain in combat,** such as Blessing of Freedom, by name. Debuffs too, and what ends if you like.
- **Who heals you,** by name: `+377 [Uther]`. Your own heals and what heals over time come without.
- **Large numbers** are short from 10,000 up (`12K`), from 1,000 up (`2.1K`), or never.
- **Crits** are bigger and bounce in. You choose the move, from [the 46 there are](docs/moves.md). When a place is full
  they stay, and the oldest normal hit makes room.
- **Wallops:** a hit far above your average is bigger yet and shakes. The average follows your last hits, so it goes along
  with your level and your gear.
- **Reactions:** your magic on an enemy that another school hit in the last 3 seconds names the two together, such as
  *Frostfire* or *Shadowflame*, from the one colour to the other. Somebody else's magic counts as the first.
- **Sounds** for a crit, a wallop and a killing blow, and for the buffs you choose, such as Blessing of Freedom. Eight of
  its own, or any from LibSharedMedia. Several at once are one.
- **It adds up:** the same thing within 0.4 seconds becomes one number that grows in its place, such as `1,105 x3`.
- **The icon** of the spell or the weapon it came from, and magic in the colour of its school. You can change
  those colours, for every addon that uses [LibOldSchool](https://github.com/Langmans/LibOldSchool-1.0) at once or only
  for Wallop.
- **Also on others you fight,** not only on your target. That takes the nameplates of enemies.
- **The look:** ElvUI's own combat font when you have it, the game's otherwise, or any from LibSharedMedia.
  A crit, a wallop, a killing blow and each school of magic can have a font of their own.
- **The place:** moved with what you move the rest with: ElvUI's movers, EllesmereUI's Unlock Mode, BlizzMove, or the
  game's Edit Mode. An example fight plays while you do, and dots show the way the text goes.
- **See what you change:** choose another move, or how the text of a place goes or how large it is, and an example of it
  shows at once, on top of the options.
- **The game's own numbers** can go, so that you do not see everything twice. Switch that off and you have back what
  there was. Do so before you remove the addon: these are settings of the game.
- **Light:** the game itself moves the text. The addon does nothing between two hits, and uses its lines again.

## Where the text starts over a nameplate

![An example nameplate with four debuffs. Numbers start in the middle of them, until a handle is dragged above the debuffs; from then on the numbers start there](docs/nameplate-start.svg)

`/wallop options`, *Places*, *Choose where it starts* brings an example nameplate with numbers going up from it. Drag the
handle to where they should start, or use the two sliders. The right button puts it back. What you deal and your heals
each have a start of their own.

With ElvUI's nameplates it is the test nameplate ElvUI has itself, with buffs and debuffs where your settings put them.
Else it is drawn after the game's own nameplates. The example fight brings it too. A real fight takes it away.

## How crits and wallops come in

![A crit and a wallop that come in, over and over, each with the move chosen for it](docs/moves.svg)

A crit comes in with: [Bounce in](docs/moves.svg#bounceIn) · [Back in down](docs/moves.svg#backInDown) · [Back in left](docs/moves.svg#backInLeft) · [Back in right](docs/moves.svg#backInRight) · [Back in up](docs/moves.svg#backInUp) · [Bounce in down](docs/moves.svg#bounceInDown) · [Bounce in left](docs/moves.svg#bounceInLeft) · [Bounce in right](docs/moves.svg#bounceInRight) · [Bounce in up](docs/moves.svg#bounceInUp) · [Fade in](docs/moves.svg#fadeIn) · [Fade in bottom left](docs/moves.svg#fadeInBottomLeft) · [Fade in bottom right](docs/moves.svg#fadeInBottomRight) · [Fade in down](docs/moves.svg#fadeInDown) · [Fade in down big](docs/moves.svg#fadeInDownBig) · [Fade in left](docs/moves.svg#fadeInLeft) · [Fade in left big](docs/moves.svg#fadeInLeftBig) · [Fade in right](docs/moves.svg#fadeInRight) · [Fade in right big](docs/moves.svg#fadeInRightBig) · [Fade in top left](docs/moves.svg#fadeInTopLeft) · [Fade in top right](docs/moves.svg#fadeInTopRight) · [Fade in up](docs/moves.svg#fadeInUp) · [Fade in up big](docs/moves.svg#fadeInUpBig) · [Jack in the box](docs/moves.svg#jackInTheBox) · [Move down](docs/moves.svg#moveDown) · [Move left](docs/moves.svg#moveLeft) · [Move right](docs/moves.svg#moveRight) · [Move up](docs/moves.svg#moveUp) · [Slide in down](docs/moves.svg#slideInDown) · [Slide in left](docs/moves.svg#slideInLeft) · [Slide in right](docs/moves.svg#slideInRight) · [Slide in up](docs/moves.svg#slideInUp) · [Zoom in](docs/moves.svg#zoomIn) · [Zoom in down](docs/moves.svg#zoomInDown) · [Zoom in left](docs/moves.svg#zoomInLeft) · [Zoom in right](docs/moves.svg#zoomInRight) · [Zoom in up](docs/moves.svg#zoomInUp)

A wallop comes in with: [Tada](docs/moves.svg#tada) · [Bounce](docs/moves.svg#bounce) · [Flash](docs/moves.svg#flash) · [Head shake](docs/moves.svg#headShake) · [Heart beat](docs/moves.svg#heartBeat) · [Pulse](docs/moves.svg#pulse) · [Rubber band](docs/moves.svg#rubberBand) · [Shake x](docs/moves.svg#shakeX) · [Shake y](docs/moves.svg#shakeY) · [Wobble](docs/moves.svg#wobble)

In the addon each of the two can have any of them, or nothing. [All 46 next to each other](docs/moves.md).

## Options

![The page General: the example, what shows, and the game's own numbers](docs/options.svg)

![The page Places: per place whether it shows, which way the text goes, its size, seconds and distance](docs/options-places.svg)

![The page Look: font, outline, icons, crits, wallops, reactions, colours, and a font per kind of hit](docs/options-look.svg)

![The page Sounds: one for a crit, a wallop, a killing blow and a buff, and the buffs that have it](docs/options-sounds.svg)

| Command | |
|---|---|
| `/wal test` | starts or stops an example fight |
| `/wal options` | the options |

`/wallop` does the same as `/wal`.

## What the game doesn't allow

Forever tells an addon that something was hit, and not by whom.

- **Alone,** everything on your target counts as yours.
- **In a group** your swings and casts tell which hits are yours
  ([LibWasThatMe](https://github.com/Langmans/LibWasThatMe-1.0)). What flies (arrows, bolts) and what ticks it knows by the
  lines of the combat log. For that, leave the filter of the Combat Log window on *My actions*, the one the game starts
  with, and add your pet to it if you have one. What nobody can tell of shows dimmed; you can also have it show as any
  other, or not at all.
- **Hidden numbers:** the game often hides an amount from addons in a fight. It still shows, but does not add up, and is never a wallop.
- **Heals** you give show for your target, and with heals over nameplates also for others with a friendly nameplate.
- **Who heals you** the game tells apart from the amount, and it can hide the name: it shows, but cannot be read. So a
  heal waits 0.05 seconds for its name, and has none when it is not certain which name goes with it. A hidden name is
  left out too right after a cast of yours, and when you are not in a group: then it is most likely your own.
- **Overkill** is not told, and the health of your target is hidden. So a killing blow shows its whole amount.
- **The hit you kill with** is not always told. Then the skull and *K.O.* show without a number.
- **One blow on several** counts who is your target or has a nameplate, by your cast and the hits of its school at that
  moment. In a group a hit of somebody else can slip in. What flies there or goes on for a while, such as Multi-Shot
  or Blizzard, is not in it. Hidden numbers cannot be added: then it is `Whirlwind x4`, and each hit has
  its own number, as always.
- **Names of buffs** are hidden in combat. They can be shown, not read: you cannot choose which ones show, and only a
  buff that follows your own cast has an icon. You can choose which ones you hear, as the game itself plays those. A
  change to that in a fight waits until it is over.

## Development

- `UNIT_COMBAT` → `Core/Hits.lua` (whose is it, which icon) → `Core/Words.lua` (text, colour, size) → `Core/Area.lua`
  (a line and its way) → `Core/Punch.lua` (crits and wallops).
- `Core/React.lua` gets the colours of magic from LibOldSchool, and names two schools together with the game's own name for them.
- `Core/Plates.lua` finds the nameplate, and lets go of its lines when it goes. `Core/Kills.lua` takes the last hit on who
  `PARTY_KILL` says you killed. `Core/Auras.lua` listens to `COMBAT_TEXT_UPDATE`.
- `Core/Sweeps.lua` adds up one blow on several. `node tools/sweeps.mjs` makes its list of spells from the game's data.
- `Core/Sounds.lua` plays what goes with a line, and has the game play the buffs' (`C_UnitAuras.AddAuraSound`).
  `node tools/sounds.mjs` makes the files in `Sounds/` from tones and noise; that takes VLC.
- `tools/drawing.mjs` draws `docs/at-work.svg`, `docs/nameplates.svg` and `docs/nameplate-start.svg`, `tools/moves.mjs` the moves from LibAnimate's
  own keyframes, and `node ../AddonTemplate/tools/options-drawings/draw.mjs` the options.
- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/Wallop/blob/main/Licenses/README.md).
