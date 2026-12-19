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

`DamageSkinMod` hooks the `init` of the game's floating numbers → `SkinDisplay` swaps the text for sprites → `HitStack` decides row and delay → `PopMotion` gives position and fade → `NumberLayout` places the digits. `TargetHeight` moves the anchor above the target's head. `ZenMode` hides every floating text and the HUD feed.

`HitStack`, `PopMotion` and `NumberLayout` are pure. Keep them that way.

The game removes a floating number when `lifetime` passes `maxLifetime`, so `SkinDisplay` holds `lifetime` at zero until a line has finished.

## Things that bite

- Game objects are `Dynamic`. Reach them only through `GameAccess`.
- HashLink is not the interpreter: arithmetic and comparisons on two `Dynamic` numbers can be wrong there. Assign them to a typed `Float` first. CI runs the tests on both.
- Check game class and field names against the game's `hlboot.dat`; updates rename things. Never commit game files.
- Close the game before replacing the mod's files.

## Rules

- Public repository: no keys, player names, logs or personal paths.
- Never accept compiled files from a pull request, and look closely at changes to `.github/`, `.hxml` files and macros.
- Commit messages use `feat:`, `fix:`, `docs:`, `refactor:`, `test:` or `chore:`.
