# Damage Skin for Farever

**Big, chunky, stacking damage numbers for [Farever](https://store.steampowered.com/app/3672400), in the style of classic 2D side-scrolling MMOs.**

![Damage numbers stacking up and fading out](art/demo.gif)

## Features

- Multi-hits pop up one after another and cover each other, then rise and fade out.
- Orange damage, red critical hits with a burst (or a **Violet flame** style), and blue healing.
- **Colors by damage type:** one color each for Physical, Magic and Raw damage, or the color of the skill's element, such as Fire, Ice or Light. [See all of them](#damage-types).
- MISS, GUARD and RESIST word art, in English.
- **Height above target:** numbers start above the target's head, and a slider moves them up to ten digits higher.
- **Zen mode:** hides floating combat numbers and words, for a clean screen. Experience gains stay visible, and you choose what else does.
- **Farever default numbers:** one click brings the original look back.
- Optional CRITICAL label, thousands separators, and sizes from 50% to 200%.

Only the look changes. Amounts, and which hits are shown, stay the game's own. Damage and healing you receive still use the game's feed next to your character. Zen mode also hides that feed and the bonus seconds in timed events; each has its own switch. Health bars, cast bars and skill effects stay.

## Damage types

![One number in the colors of each damage type](art/damage-types.png)

Numbers are orange until you choose **Damage type** or **Element** under **Colors** in the settings.

- **Damage type** uses the game's three types: Raw, Physical and Magic.
- **Element** uses the element of the skill that hit. Skills without one show their damage type. Farever counts most fire or ice damage as plain Magic, so this option looks at the skill, not only at the hit.

These are all 19 types in the game's data. Some may never appear in a fight.

## Install

1. Close Farever.
2. Install [HLX Core](https://github.com/hlx-framework/hlx-core/releases) (0.0.8 or newer) and [Better Mod Settings](https://www.nexusmods.com/farever/mods/10), if you don't have them yet.
3. Download **`farever-damage-skin.zip`** from the [latest release](https://github.com/Ovalvoi/farever-damage-skin/releases/latest) and extract it into your Farever folder, the one with `Farever.exe`.
4. Start Farever. Adjust everything in **Game Menu → Mod Settings → Damage Skin**; changes apply to the next number.

To update, extract the new ZIP over the old one. Your settings are kept. To remove the mod, delete `hlx\mods\damage-skin`.

If you also use xWink's More Settings, its damage number limit and skill icons still apply. Its colors, scale and opacity affect only numbers that Damage Skin leaves alone.

## Build it yourself

You need [Haxe 4.3.7](https://haxe.org/download/) and [Git](https://git-scm.com/downloads). Set up the HLX runtime once:

```sh
haxelib git hlx-runtime https://github.com/hlx-framework/hlx-core.git main hlx-runtime/src
```

Then:

```sh
haxe test.hxml       # tests
haxe compile.hxml    # output in build/hlx
```

Copy `build/hlx` and then `configFormats.json` (into `hlx/mods/damage-skin`) to your Farever folder.

## Artwork

![Sprite sheet](art/sprite-sheet.png)

`art/build.py` draws everything: run `python art/build.py` (needs Pillow, numpy and scipy). The digits are original vector shapes. Word art uses [Luckiest Guy](https://fonts.google.com/specimen/Luckiest+Guy) under the Apache License 2.0, included in `art/`. No artwork is taken from another game.

## Contributing

Ideas, bug reports and pull requests are welcome. For a bug, open an [issue](https://github.com/Ovalvoi/farever-damage-skin/issues) with a screenshot and `hlx/logs/hlx.log`; remove anything private from the log first. For code, add a test and run `haxe test.hxml`. Please don't commit compiled files, or art from any game. Report security problems [privately](https://github.com/Ovalvoi/farever-damage-skin/security/advisories/new).

## License

[MIT](LICENSE), except the font. This is an unofficial fan project.
