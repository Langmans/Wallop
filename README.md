# Wallop

[![CI](https://github.com/Langmans/Wallop/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Wallop/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Combat text with a punch: what you deal, what you take and your heals, each in its own place.

> [!NOTE]
> **Inspiration:** [FallenCombatText](https://www.curseforge.com/wow/addons/fallencombattext-wow-forever), which gives every hit a
> move. I wanted that in ElvUI's look, with the places moved the way I move everything else. The dimmed hits come from
> Forever Simple SCT, a number that grows in its place from ClearCombatText, and the big one from CritBurst. No code
> of theirs is in it.

![Numbers going up on the right for what you deal, down on the left for what you take, and heals above your character](docs/at-work.svg)

*Drawn after the addon's own measures, not a screenshot.*

- **Three places:** what you deal, what you take, and heals. Each can go up, down, spray like a fountain or stand still,
  with its own size and speed, or be off.
- **Crits** are bigger and bounce in. You choose the move, from all that LibAnimate has.
- **Wallops:** a hit far above your average is bigger yet and shakes. The average follows your last hits, so it goes along
  with your level and your gear.
- **It adds up:** the same thing within 0.4 seconds becomes one number that grows in its place, such as `1,105 x3`.
- **The icon** of the spell or the weapon it came from, and magic in the colour of its school.
- **Also on others you fight,** not only on your target. That takes the nameplates of enemies.
- **The look:** ElvUI's own combat font when you have it, the game's otherwise, or any from LibSharedMedia.
- **The place:** moved with what you move the rest with: ElvUI's movers, EllesmereUI's Unlock Mode, BlizzMove, or the
  game's Edit Mode. An example fight plays while you do.
- **The game's own numbers** can go, so that you do not see everything twice. Switch that off and you have back what
  there was. Do so before you remove the addon: these are settings of the game.
- **Light:** the game itself moves the text. The addon does nothing between two hits, and uses its lines again.

## Options

![The page General: the example, what shows, and the game's own numbers](docs/options.svg)

![The page Places: per place whether it shows, which way the text goes, its size, seconds and distance](docs/options-places.svg)

![The page Look: font, outline, icons, crits, wallops and colours](docs/options-look.svg)

| Command | |
|---|---|
| `/wal test` | starts or stops an example fight |
| `/wal options` | the options |

`/wallop` does the same as `/wal`.

## What the game doesn't allow

Forever tells an addon that something was hit, and not by whom.

- **Alone,** everything on your target counts as yours.
- **In a group** your swings and casts tell which hits are yours
  ([LibWasThatMe](https://github.com/Langmans/LibWasThatMe-1.0)). For what flies (arrows, bolts), what ticks and what
  your pet does they cannot. Those show dimmed; you can also have them show as any other, or not at all.
- **Hidden numbers:** the game may hide an amount from addons. It still shows, but does not add up, and is never a wallop.
- **Heals** you give show for your target only.

## Development

- `UNIT_COMBAT` → `Core/Hits.lua` (whose is it, which icon) → `Core/Words.lua` (text, colour, size) → `Core/Area.lua`
  (a line and its way) → `Core/Punch.lua` (crits and wallops).
- `tools/drawing.mjs` draws `docs/at-work.svg`, and `node ../AddonTemplate/tools/options-drawings/draw.mjs` the options.
- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).
