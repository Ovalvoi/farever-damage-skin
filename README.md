# Damage Skin for Farever

**Big, chunky, stacking damage numbers for [Farever](https://store.steampowered.com/app/3672400), in the style of classic 2D side-scrolling MMOs.**

![Damage numbers stacking up and fading out](art/demo.gif)

## Features

- Multi-hits pop up one after another and cover each other, then rise and fade out.
- Orange damage, red critical hits with a burst (or a **Violet flame** style), and green healing.
- **Colors by damage type:** one color each for Physical, Magic and Raw damage, or the color of the skill's element, such as Fire, Ice or Light. [See all of them](#damage-types).
- **Damage you take** in red, with a minus, on your left, and **healing you receive** in green, with a plus, on your right. Critical hits on you get the burst too.
- **The game's own words in the same style:** Dodged!, Perfect Block!, Immune, combat started and ended, experience, and bonus seconds.
- MISS, GUARD and RESIST word art, in English.
- **Make it yours:** every kind of text has its own size, position, opacity, time on screen and stacking, and can go back to the game's look.
- **Show examples:** shows every text around your character, so you can see your settings without a fight.
- **Settings inside the game:** one page in Mod Settings, sorted by kind of text, with an explanation on most options. No files to edit.
- **Zen mode:** hides floating combat numbers and words, for a clean screen. Experience gains stay visible, and you choose what else does.
- **Farever default numbers:** one click brings the original look back.
- Optional CRITICAL label and thousands separators.

Only the look changes. Amounts, and which hits are shown, stay the game's own. Health bars, cast bars and skill effects stay.

## Messages

![The game's messages in the style of the numbers](art/texts.png)

These use your game's language. The letters cover English, French, German, Spanish, Portuguese and Polish. In Russian, Chinese, Japanese and Korean the words keep the game's font; numbers always get the skin.

## Settings

Each kind of text has the same settings: damage you deal, damage you take, healing you give, healing you receive, words on targets, words on you, experience, and combat messages.

| Setting | What it does |
| --- | --- |
| Use this skin | Off brings back the game's own look and place for this kind. |
| Size | 50% to 200%, on top of the size of everything. |
| Move left or right (X), down or up (Y) | Distance from the usual place. 0 is the usual place. |
| Opacity | 10% to 100%. |
| Seconds on screen | Half a second to three seconds. |
| Stack | Several at once appear one above the other. |

Settings from older versions are kept, including the height above the target.

## Damage types

![One number in the colors of each damage type](art/damage-types.png)

The damage you deal is orange and the damage you take is red until you choose **Damage type** or **Element** under **Colors** in the settings. The damage you take can also be violet.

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

`art/build.py` draws everything: run `python art/build.py` (needs Pillow, numpy and scipy). The digits are original vector shapes. Words use [Luckiest Guy](https://fonts.google.com/specimen/Luckiest+Guy) under the Apache License 2.0, included in `art/`. No artwork is taken from another game.

## Contributing

Ideas, bug reports and pull requests are welcome. For a bug, open an [issue](https://github.com/Ovalvoi/farever-damage-skin/issues) with a screenshot and `hlx/logs/hlx.log`; remove anything private from the log first. For code, add a test and run `haxe test.hxml`. Please don't commit compiled files, or art from any game. Report security problems [privately](https://github.com/Ovalvoi/farever-damage-skin/security/advisories/new).

## License

[MIT](LICENSE), except the font. This is an unofficial fan project.
