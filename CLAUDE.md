# CLAUDE.md

Damage Skin, a Farever mod in Haxe 4.3.7, compiled to HashLink bytecode and loaded by [HLX](https://github.com/hlx-framework/hlx-core).

## Commands

```sh
haxe test.hxml               # tests
haxe compile.hxml            # output in build/hlx
cd art && python build.py    # redraw the atlas (Pillow, numpy, scipy)
```

To release, push a tag such as `v1.2.0`. GitHub Actions tests, builds and publishes the ZIP.

## How it works

`DamageSkinMod` hooks the `init` of the game's floating numbers → `SkinDisplay` swaps the text for sprites → `HitStack` decides row and delay → `PopMotion` gives position and fade → `NumberLayout` places the digits. `TargetHeight` moves the anchor above the target's head. `ZenMode` hides the floating texts and the HUD feed, each kind with its own setting.

The game writes what happens to you in `ui.hud.EffectsFeed`, not in floating widgets. A feed line only holds a text, so the hooks tell `FeedDisplay` what is coming before the game adds it. `FeedDisplay` then takes the line out of the game's list and moves, fades and removes it itself.

Words in the game's language: `TextLayout` writes them with the alphabet from `art/letters.py`, all rims first. It returns null when a letter is missing, and the game's text stays.

Settings: every `TextKind` has the same seven, named `<kind><setting>` such as `takenX`. `SkinSettings` builds, checks and migrates them from lists, and `SkinSettings.style` reads them. A new setting also needs an entry in `configFormats.json`; a test compares the two. `ExampleTexts` makes the game show one of each.

Colored numbers: `DamageKinds` reads the type of a hit (the game calls it affinity) and the element of its skill, `DamageColors` picks the colors, and `NumberLayout` places three layers per digit: `rim`, `fill` and `fade`, the last two tinted. The colors are in `TYPES` in `art/build.py`, which writes them into `atlas.json`.

`HitStack`, `PopMotion`, `DamageColors`, `NumberLayout`, `TextLayout`, `SkinSettings` and `Examples` are pure. Keep them that way.

The game removes a floating number when `lifetime` passes `maxLifetime`, so `SkinDisplay` holds `lifetime` at zero until a line has finished. `bindUpdate` only works before an element's first update, so call it from the hook that created the element.

## Things that bite

- Game objects are `Dynamic`. Reach them only through `GameAccess`.
- HashLink is not the interpreter: arithmetic and comparisons on two `Dynamic` numbers can be wrong there. Assign them to a typed `Float` first. Check the type of a value from a file in a function that takes it as a parameter: a local variable is converted before the check. CI runs the tests on both.
- Check game class and field names against the game's `hlboot.dat`; updates rename things. Never commit game files.
- Close the game before replacing the mod's files.

## Rules

- Public repository: no keys, player names, logs or personal paths.
- Never accept compiled files from a pull request, and look closely at changes to `.github/`, `.hxml` files and macros.
- Commit messages use `feat:`, `fix:`, `docs:`, `refactor:`, `test:` or `chore:`.
