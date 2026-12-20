import damageskin.DamageColors;
import damageskin.GameAccess as G;
import damageskin.HitStack;
import damageskin.NumberLayout;
import damageskin.PopMotion;
import damageskin.SkinAtlas;
import damageskin.SkinDisplay;
import damageskin.SkinSettings;
import damageskin.SkinTexture;
import damageskin.TargetHeight;
import damageskin.TextKind;
import damageskin.ZenMode;

class DamageSkinTest {
    static var checks = 0;
    public static var atlas:SkinAtlas;

    public static function eq(actual:Dynamic, expected:Dynamic, message:String):Void {
        checks++;
        if (actual != expected) throw '$message: expected $expected, got $actual';
    }
    public static function ok(value:Bool, message:String):Void eq(value, true, message);

    public static function layout(text:String, set = "normal", scale = 1.0, burst = false, label = false):Array<Placement>
        return NumberLayout.number(atlas, text, {set: set, scale: scale, burst: burst, label: label});
    static function names(text:String, set = "normal", burst = false, label = false):String
        return [for (p in layout(text, set, 1.0, burst, label)) p.name].join(" ");

    static function main():Void {
        atlas = SkinTexture.metrics();
        testAtlas();
        testLayout();
        testGrouping();
        testStack();
        testMotion();
        testSettings();
        testColors();
        testDisplay();
        testTypedDisplay();
        testWords();
        testHeight();
        testZen();
        testZenChoices();
        TextsTest.run();
        testFailures();
        testBrokenTexture();
        trace('Damage skin checks passed ($checks checks)');
    }

    static function testAtlas():Void {
        for (set in ["normal", "critical", "heal", "violet"]) for (char in "0123456789.,".split("")) {
            ok(atlas.get('$set/$char') != null, 'Atlas has $set/$char');
            if (char != "." && char != ",") ok(atlas.get('$set/big/$char') != null, 'Atlas has $set/big/$char');
        }
        for (layer in ["rim", "fill", "fade"]) for (char in "0123456789.,".split("")) {
            ok(atlas.get('$layer/$char') != null, 'Atlas has $layer/$char');
            if (char != "." && char != ",") ok(atlas.get('$layer/big/$char') != null, 'Atlas has $layer/big/$char');
        }
        for (name in ["burst", "word/critical", "word/miss", "word/guard", "word/resist"]) ok(atlas.get(name) != null, 'Atlas has $name');
        var bytes = haxe.Resource.getBytes("damage-skin/atlas.png");
        // PNG header: big-endian width and height at offsets 16 and 20.
        var width = bytes.get(18) << 8 | bytes.get(19), height = bytes.get(22) << 8 | bytes.get(23);
        for (name in atlas.names()) {
            var g = atlas.get(name);
            ok(g.x >= 0 && g.y >= 0 && g.x + g.w <= width && g.y + g.h <= height, '$name lies inside the atlas');
        }
    }

    static function testLayout():Void {
        eq(names("407"), "normal/big/4 normal/0 normal/7", "Only the leading digit is oversized");
        eq(names("40", "critical", true), "burst critical/big/4 critical/0", "The burst is drawn behind the digits");
        eq(names("40", "critical", true, true), "burst critical/big/4 critical/0 word/critical", "The label is drawn last");
        eq(layout(""), null, "Empty text keeps the native display");
        eq(layout("12k"), null, "Unknown characters keep the native display");
        eq(layout(null), null, "Missing text keeps the native display");
        var number = layout("1234567");
        for (i in 1...number.length) {
            ok(number[i].x > number[i - 1].x, "Digits run left to right");
            var gap = number[i].x - (number[i - 1].x + number[i - 1].glyph.w * number[i - 1].scale);
            ok(gap < 0, "Sprites overlap like the classic numbers");
            var fillEnd = number[i - 1].x + (number[i - 1].glyph.ox + number[i - 1].glyph.advance) * number[i - 1].scale;
            ok(number[i].x < fillEnd, "Each digit covers part of the one before it");
        }
        var baselines = [for (p in number) p.y + p.glyph.oy * p.scale];
        ok(baselines[1] > baselines[0] + 2, "The second digit hangs lower");
        near(baselines[2], baselines[0], "The third digit is level with the first");
        var half = layout("1234567", "normal", 0.5);
        ok(Math.abs(half[6].x * 2 - number[6].x) < 0.001, "Scale applies to spacing as well as sprites");
        var critical = layout("99", "critical", 1.0, true);
        eq(critical[1].x, 0.0, "The burst cannot push the number off centre");
        ok(critical[0].x < 0, "The burst sticks out to the left");
        for (p in layout("99", "critical", 1.0, false, true)) ok(p.y >= 0, "Labelled numbers stay within their own box");
    }

    static function typed(text:String, burst = false):Array<Placement>
        return NumberLayout.number(atlas, text, {set: "normal", scale: 1.0, burst: burst, label: false, colors: {top: 0x112233, bottom: 0x445566}});

    static function testColors():Void {
        var types = ["Raw", "Physical", "Magic", "Fire", "Water", "Nature", "Wind", "Chaos", "Light", "Cheese", "Shadow", "Spark", "Honey",
            "Flower", "Lava", "Violence", "Earth", "Electric", "Ice"];
        var seen:Map<String, String> = [];
        for (type in types) {
            var colors = atlas.colors(type);
            ok(colors != null, '$type has colors');
            var key = colors.top + "-" + colors.bottom;
            ok(!seen.exists(key), '$type does not look like ${seen[key]}');
            seen[key] = type;
        }
        eq(atlas.colors("Unheard of"), null, "Other types have no colors of their own");

        var physical = {id: "Physical", parent: "", element: ""}, fire = {id: "Magic", parent: "", element: "Fire"};
        var ice = {id: "Ice", parent: "Magic", element: ""}, novel = {id: "Moon", parent: "Magic", element: "Moon"};
        var pick = (hit, mode) -> DamageColors.pick(atlas, hit, mode);
        eq(pick(physical, SkinSettings.CLASSIC), null, "Classic numbers are not tinted");
        eq(pick(physical, SkinSettings.BY_TYPE), atlas.colors("Physical"), "Physical damage has its color");
        eq(pick(fire, SkinSettings.BY_TYPE), atlas.colors("Magic"), "By type, a fire skill is magic damage");
        eq(pick(fire, SkinSettings.BY_ELEMENT), atlas.colors("Fire"), "By element, the skill decides");
        eq(pick(ice, SkinSettings.BY_TYPE), atlas.colors("Magic"), "By type, ice damage is magic damage");
        eq(pick(ice, SkinSettings.BY_ELEMENT), atlas.colors("Ice"), "By element, the element of the hit itself counts too");
        eq(pick(physical, SkinSettings.BY_ELEMENT), atlas.colors("Physical"), "Skills without an element show their type");
        eq(pick(novel, SkinSettings.BY_ELEMENT), atlas.colors("Magic"), "An element added by a game update shows its type");
        eq(pick({id: "", parent: "", element: ""}, SkinSettings.BY_TYPE), null, "Damage of no known type stays classic");

        var number = typed("40");
        eq([for (p in number) p.name].join(" "), "rim/big/4 fill/big/4 fade/big/4 rim/0 fill/0 fade/0", "Each digit is complete before the next one covers it");
        eq([for (p in number) StringTools.hex(p.tint, 6)].join(" "), "FFFFFF 445566 112233 FFFFFF 445566 112233", "Only the fill is colored");
        for (p in layout("40")) eq(p.tint, 0xFFFFFF, "Classic sprites keep their own colors");
        near(number[1].x + number[1].glyph.ox * number[1].scale, number[0].x + number[0].glyph.ox * number[0].scale, "The layers of a digit line up");
        near(number[4].y + number[4].glyph.oy * number[4].scale, number[3].y + number[3].glyph.oy * number[3].scale, "The layers share a baseline");
        var classic = layout("40");
        near(number[3].x + number[3].glyph.ox * number[3].scale, classic[1].x + classic[1].glyph.ox * classic[1].scale, "Colored numbers are as wide as classic ones");
        eq(typed("40", true)[0].name, "burst", "The burst stays behind the digits");
        var loss = typed("-407");
        eq([for (p in loss) if (StringTools.startsWith(p.name, "rim")) p.name].join(" "), "rim/- rim/big/4 rim/0 rim/7", "After a minus, the first digit is still the big one");
        near(loss[0].x, 0, "The minus counts as part of the number");
        near(loss[9].y + loss[9].glyph.oy * loss[9].scale, loss[3].y + loss[3].glyph.oy * loss[3].scale, "The digits hang the same with a minus");
        eq(names("+340", "heal"), "heal/+ heal/big/3 heal/4 heal/0", "Healing can start with a plus");
        eq(layout("-5"), null, "Only colored numbers have a minus");
        eq(typed("4x"), null, "Unknown characters keep the native display");
    }

    static function testGrouping():Void {
        for (pair in [["1", "1"], ["999", "999"], ["1000", "1,000"], ["9999999", "9,999,999"], ["1234.56", "1,234.56"], ["", ""]])
            eq(NumberLayout.group(pair[0]), pair[1], "Thousands separators");
    }

    public static function near(actual:Float, expected:Float, message:String):Void
        ok(Math.abs(actual - expected) < 0.001, '$message: expected $expected, got $actual');

    static function rows(stack:HitStack, target:String, start:Float, gap:Float, count:Int):String
        return [for (i in 0...count) stack.take(target, start + i * gap, 1, 1).row].join("");

    static function testStack():Void {
        var stack = new HitStack();
        for (i in 0...5) {
            var line = stack.take("a", 1, 10, 1);
            eq(line.row, i, "Simultaneous hits climb row by row");
            near(line.wait, i * HitStack.DELAY, "Each line appears a moment after the one below");
            near(line.lift, i * 10, "Each line sits on top of the ones below");
            near(line.drift, i * HitStack.DELAY, "The whole cluster rises together");
        }
        var other = stack.take("b", 1, 10, 1);
        eq(other.row, 0, "Each target has its own cluster");
        near(other.wait, 0, "Other targets do not wait");
        stack.take("late", 5, 10, 1);
        var late = stack.take("late", 5 + HitStack.DELAY + 0.05, 10, 1);
        eq(late.row, 1, "A slightly later hit joins the cluster");
        near(late.wait, 0, "Hits that are already spaced out are not delayed further");
        eq(rows(stack, "slow", 10, HitStack.GAP + 0.05, 4), "0000", "Separate attacks start at the bottom");
        eq(rows(stack, "steady", 20, 0.25, 9), "012301230", "A long barrage returns to the target");
        for (_ in 0...6) stack.take("combo", 25, 10, 1);
        var next = stack.take("combo", 25.4, 10, 1);
        eq(next.row, 0, "A new attack does not join a combo that is still appearing");
        near(next.wait, 0, "A new attack does not wait for an older combo");
        var flood = [for (_ in 0...200) stack.take("flood", 30, 1, 1)];
        for (line in flood) ok(line.row < HitStack.ROWS && line.wait <= HitStack.MAX_WAIT + 0.001, "A flood of hits stays bounded");
        var back = stack.take("slow", 1, 10, 1);
        eq(back.row, 0, "A clock moving backwards starts over");
        near(back.wait, 0, "A clock moving backwards does not block new lines");
        for (i in 0...500) stack.take("target" + i, 100 + i, 1, 1);
        ok(stack.size() <= 65, "Old targets are forgotten");
    }

    static function testMotion():Void {
        eq(PopMotion.alpha(-0.01, 1), 0.0, "Waiting lines are invisible");
        eq(PopMotion.alpha(0, 1), 1.0, "Lines appear instantly");
        eq(PopMotion.alpha(0.5, 1), 1.0, "Lines are solid for the first half");
        near(PopMotion.alpha(0.75, 1), 0.5, "The fade is linear");
        eq(PopMotion.alpha(1, 1), 0.0, "Lines end invisible");
        eq(PopMotion.alpha(5, 1), 0.0, "Lines stay gone");
        eq(PopMotion.alpha(1, 2), 1.0, "Lines that stay longer are solid for longer");
        near(PopMotion.alpha(1.5, 2), 0.5, "Their fade takes longer as well");
        near(PopMotion.rise(0.2, 1) - PopMotion.rise(0.1, 1), PopMotion.rise(0.9, 1) - PopMotion.rise(0.8, 1), "The speed is constant");
        ok(PopMotion.rise(0.5, 1) < PopMotion.rise(0, 1), "Lines rise");
        near(PopMotion.rise(0.5, 2), PopMotion.rise(0.5, 1) * 2, "Motion grows with the size setting");
        ok(PopMotion.lineHeight(1, true) > PopMotion.lineHeight(1, false), "Labels need taller lines");
        eq(PopMotion.sway(0, 1), 0.0, "The first line is centred");
        for (row in 0...HitStack.ROWS) ok(Math.abs(PopMotion.sway(row, 1)) < NumberLayout.DIGIT_HEIGHT / 2, "Lines stay in a column");
        // The sprite of a digit reaches below its baseline and above its fill; both must meet.
        var glyph = atlas.get("normal/8"), size = NumberLayout.DIGIT_HEIGHT / atlas.body;
        ok(glyph.h * size > PopMotion.lineHeight(1, false), "Lines overlap");
    }

    /** Another valid value for a setting. */
    static function another(field:String, value:Dynamic):Dynamic {
        if (Std.isOfType(value, Bool)) return value == false;
        if (Std.isOfType(value, String)) return SkinSettings.CHOICES[field][1];
        return StringTools.endsWith(field, "Seconds") ? 2.5 : 70;
    }

    /** A control that offers more than `normalize` accepts would seem to ignore the player. */
    static function checkControl(entry:Dynamic):Void {
        var key:String = entry.key;
        if (entry.type == "dropdown") eq((entry.options : Array<String>).join(","), SkinSettings.CHOICES[key].join(","), 'The page offers every choice of $key');
        if (entry.type != "slider") return;
        for (end in ["min", "max"]) {
            var limit:Float = Reflect.field(entry, end), over = SkinSettings.defaults();
            Reflect.setField(over, key, end == "min" ? -9000 : 9000);
            near(Reflect.field(SkinSettings.normalize(over), key), limit, 'The slider of $key ends where the setting does');
        }
    }

    static function testSettings():Void {
        var config = SkinSettings.defaults();
        eq(config.fareverDefault, false, "The skin is on after installing");
        eq(config.zenMode, false, "Numbers are visible after installing");
        config.zenMode = true;
        eq(SkinSettings.normalize(config).zenMode, true, "Zen mode is kept");
        config.scale = 9000; config.criticalStyle = "nonsense"; config.fareverDefault = true;
        var fixed = SkinSettings.normalize(config);
        eq(fixed.fareverDefault, true, "The Farever option is kept");
        eq(fixed.scale, 200, "Scale is limited");
        eq(fixed.criticalStyle, SkinSettings.CLASSIC, "Unknown styles fall back to Classic");
        eq(fixed.numberColors, SkinSettings.CLASSIC, "Numbers are orange after installing");
        for (mode in [SkinSettings.BY_TYPE, SkinSettings.BY_ELEMENT]) {
            config.numberColors = mode;
            eq(SkinSettings.normalize(config).numberColors, mode, '$mode is kept');
        }
        config.numberColors = "nonsense";
        eq(SkinSettings.normalize(config).numberColors, SkinSettings.CLASSIC, "Unknown colors fall back to Classic");
        // A field that is missing in `normalize` would silently reset the player's choice.
        var all = SkinSettings.defaults();
        for (field in Reflect.fields(all)) {
            var flipped = SkinSettings.defaults(), value:Dynamic = Reflect.field(flipped, field);
            var other:Dynamic = another(field, value);
            Reflect.setField(flipped, field, other);
            eq(Reflect.field(SkinSettings.normalize(flipped), field), other, '$field is kept');
            for (broken in ([null, "nonsense", {a: 1}] : Array<Dynamic>)) {
                Reflect.setField(flipped, field, broken);
                eq(Reflect.field(SkinSettings.normalize(flipped), field), value, '$field survives a damaged file');
            }
        }
        all.showExamples = true;
        var stored = SkinSettings.normalize(haxe.Json.parse(haxe.Json.stringify(all)));
        for (field in Reflect.fields(all)) eq(Reflect.field(stored, field), Reflect.field(all, field), '$field survives saving');
        var page:Dynamic = haxe.Json.parse(sys.io.File.getContent("configFormats.json"));
        var entries:Array<Dynamic> = page.configs;
        var keys = [for (entry in entries) if (entry.key != null) (entry.key : String)];
        for (field in Reflect.fields(all)) ok(keys.contains(field), '$field is on the settings page');
        eq(keys.length, Reflect.fields(all).length, "The settings page has nothing else");
        for (entry in entries) checkControl(entry);
        eq(config.scale, 9000, "Normalizing does not modify its input");
        config.scale = 1; config.criticalStyle = SkinSettings.VIOLET_FLAME;
        eq(SkinSettings.normalize(config).scale, 50, "Scale has a minimum");
        eq(SkinSettings.normalize(config).criticalStyle, SkinSettings.VIOLET_FLAME, "Violet flame is kept");
    }

    static function display(text:String, critical = false, target = "1"):Dynamic {
        var flow:Dynamic = {children: []};
        return {type: "ui.comp.DamageDisplay", isCrit: critical, dmg: {target: target}, x: 33.0, y: 0.0, alpha: 0.0, lifetime: 0.0, maxLifetime: 1.0, flow: flow, counter: {text: text, visible: true, parent: flow}};
    }
    public static function sprites(display:Dynamic):Int return display.flow.children[0].drawn.length;

    /** One frame: the native closure runs first and is then overruled. */
    static function tick(displays:Array<Dynamic>, dt:Float):Void for (i => display in displays) {
        if (display.removed) continue;
        display.lifetime += dt;
        display.scaleX = 3.5;
        display.alpha = 0.1;
        if (display.lifetime / display.maxLifetime > 1) display.removed = true;
        G.updates[i](dt);
    }

    public static function set(config:SkinConfig, kind:TextKind, setting:String, value:Dynamic):Void
        Reflect.setField(config, kind + setting, value);

    static function testDisplay():Void {
        G.reset();
        var config = SkinSettings.defaults();
        var first = display("123"), second = display("456", true);
        SkinDisplay.number(first, config, false, 1);
        tick([first], 0.05);
        SkinDisplay.number(second, config, false, 1.05);
        eq(first.counter.visible, false, "The native text is hidden");
        eq(first.counter.text, "123", "The amount itself is never changed");
        eq(sprites(first), 3, "One sprite per digit");
        eq(sprites(second), 4, "Critical hits add the burst");
        eq(first.x, 0.0, "The first line is centred on the target");
        eq(G.texturesLoaded, 1, "The atlas is loaded once");
        eq(first.alpha, 1.0, "The first line shows at once");
        eq(second.alpha, 0.0, "The second line waits");
        tick([first, second], 0.05);
        eq(second.alpha, 0.0, "The second line is still waiting");
        tick([first, second], 0.05);
        eq(second.alpha, 1.0, "The second line follows");
        var gap:Float = first.y - second.y;
        near(gap, PopMotion.lineHeight(1, false), "The second line sits on the first");
        eq(first.scaleX, 1.0, "The native pop scale is replaced");
        var y:Float = first.y;
        tick([first, second], 0.2);
        ok(first.y < y, "Lines rise every frame");
        near(first.y - second.y, gap, "Lines rise together");
        eq(first.alpha, 1.0, "Lines stay solid at first");
        tick([first, second], 0.35);
        // Typed, because HashLink cannot order untyped floats and integers.
        var lower:Float = first.alpha, upper:Float = second.alpha;
        near(lower, 0.6, "The lower line fades first");
        near(upper, 0.84, "The upper line follows with the same delay");
        tick([first, second], 0.29);
        eq(first.removed, null, "Nothing is removed early");
        tick([first, second], 0.02);
        tick([first, second], 0.02);
        eq(first.removed, true, "The game removes a finished line");
        eq(second.removed, null, "A line that waited outlives the native lifetime");
        upper = second.alpha;
        ok(upper > 0.1, "A line that waited gets its full time");
        for (_ in 0...6) tick([first, second], 0.02);
        eq(second.removed, true, "The last line is removed as well");

        set(config, Dealt, "Stack", false);
        var scattered = display("7");
        SkinDisplay.number(scattered, config, false, 2);
        scattered.x = 99.0;
        G.updates[2](0.1);
        eq(scattered.x, 33.0, "Without stacking the native scatter is kept, without its shake");

        config.thousandsSeparators = true;
        var big = display("1234567");
        SkinDisplay.number(big, config, false, 3);
        eq(sprites(big), 9, "Separators are drawn when enabled");

        set(config, Healed, "On", false);
        var heal = display("50");
        SkinDisplay.number(heal, config, true, 4);
        eq(heal.counter.visible, true, "Healing can keep the native look");
        set(config, Healed, "On", true); config.criticalLabel = true;
        var criticalHeal = display("50", true);
        SkinDisplay.number(criticalHeal, config, true, 5);
        eq(sprites(criticalHeal), 2, "Critical heals have neither burst nor label");
        config.fareverDefault = true;
        var frames = G.updates.length;
        var native = display("50", true);
        SkinDisplay.number(native, config, false, 6);
        eq(native.counter.visible, true, "Farever's own number stays");
        eq(native.flow.children.length, 0, "Nothing is drawn over Farever's own number");
        eq(G.updates.length, frames, "Farever's own motion stays");
        config.fareverDefault = false;
        var back = display("50");
        SkinDisplay.number(back, config, false, 7);
        eq(back.counter.visible, false, "The skin comes back the same way");
    }

    static function colored(affinity:Dynamic, skill = "", critical = false):Dynamic {
        var hit = display("40", critical);
        hit.affinity = affinity;
        hit.dmg.skill = skill;
        return hit;
    }
    public static function tints(display:Dynamic):Array<Int>
        return [for (sprite in (display.flow.children[0].drawn : Array<Dynamic>)) (sprite.tint : Int)];

    static function testTypedDisplay():Void {
        G.reset();
        G.skills = [
            "Book" => {steps: [{visuals: null}, {}, {visuals: {affinity: "Fire"}}, {visuals: {affinity: "Ice"}}]},
            "Fists" => {steps: [{visuals: {}}]},
            "Odd" => {}
        ];
        var config = SkinSettings.defaults(), magic = {id: "Magic", parent: null};
        var shown = (hit:Dynamic, healing:Bool) -> {
            SkinDisplay.number(hit, config, healing, 200);
            return tints(hit);
        };
        var white = 0xFFFFFF, fill = (type:String) -> atlas.colors(type).bottom, fade = (type:String) -> atlas.colors(type).top;
        eq(shown(colored(magic), false).join(","), [white, white].join(","), "Classic ignores the type");
        config.numberColors = SkinSettings.BY_TYPE;
        eq(shown(colored(magic, "Book"), false).join(","), [white, fill("Magic"), fade("Magic"), white, fill("Magic"), fade("Magic")].join(","), "Magic damage is drawn in its colors");
        eq(shown(colored({id: "Violence", parent: "Physical"}), false)[1], fill("Physical"), "An element counts as its type");
        eq(shown(colored(null), false).join(","), [white, white].join(","), "Damage without a type stays classic");
        eq(shown(colored(magic), true).join(","), [white, white].join(","), "Healing keeps its own color");
        config.numberColors = SkinSettings.BY_ELEMENT;
        eq(shown(colored(magic, "Book"), false)[1], fill("Fire"), "The first element of the skill is used");
        for (skill in ["Fists", "Odd", "Gone", ""]) eq(shown(colored(magic, skill), false)[1], fill("Magic"), "Without an element the type is used");
        G.failOn = "skill";
        eq(shown(colored(magic, "Unreadable"), false)[1], fill("Magic"), "Skills that cannot be read only cost the element");
        G.failOn = "";
        eq(shown(colored(magic, "Book", true), false).length, 7, "Critical hits are colored behind their burst");
        eq(shown(colored(magic, "Book", true), false)[0], white, "The burst is not colored");
        config.colorCriticals = false;
        eq(shown(colored(magic, "Book", true), false).length, 3, "Critical hits can keep their own style");
        eq(shown(colored(magic, "Book"), false).length, 6, "That does not change ordinary hits");
    }

    static function word(id:String):Dynamic {
        var flow:Dynamic = {children: []};
        return {type: "ui.comp.GameBeatDisplay", beat: {id: id}, x: 0.0, y: 0.0, alpha: 0.0, flow: flow, beatText: {text: "?", visible: true, parent: flow}};
    }

    static function testWords():Void {
        G.reset();
        var config = SkinSettings.defaults();
        for (id in ["Missed", "DamageDodge", "AttackBlock", "BlockWellTimed", "InvulnerableHit"]) {
            var shown = word(id);
            SkinDisplay.word(shown, config, null, 300);
            eq(shown.beatText.visible, false, '$id uses word art');
        }
        for (id in ["Critical", "Backstabbed", "SomethingNew"]) {
            var native = word(id);
            SkinDisplay.word(native, config, null, 300);
            eq(native.beatText.visible, true, '$id stays native');
        }
        config.fareverDefault = true;
        var original = word("Missed");
        SkinDisplay.word(original, config, null, 300);
        eq(original.beatText.visible, true, "Farever's own words stay");
        config.fareverDefault = false;
        set(config, TargetWords, "On", false);
        var off = word("Missed");
        SkinDisplay.word(off, config, null, 300);
        eq(off.beatText.visible, true, "Word art can be turned off");
    }

    /** Puts a floating text inside an anchor widget like the game does. */
    static function anchored(display:Dynamic, screenY = 0.0):Dynamic {
        var widget:Dynamic = {type: "ui.Widget", offsetZ: 2.0, y: screenY};
        display.parent = {parent: widget};
        return widget;
    }

    static function testHeight():Void {
        G.reset();
        G.units = ["small" => {height: 1.0}, "tall" => {height: 3.5}, "giant" => {height: 30.0}, "odd" => {}];
        var config = SkinSettings.defaults();
        var offset = (target:String) -> {
            var hit = display("5", false, target), widget = anchored(hit);
            SkinDisplay.number(hit, config, false, 70);
            return (widget.offsetZ : Float);
        };
        near(offset("small"), 2.0, "Small targets keep the game's own height");
        near(offset("tall"), 3.5 + TargetHeight.CLEARANCE, "Tall targets get their numbers above the head");
        near(offset("giant"), TargetHeight.MAX_WORLD, "Numbers on giants stay in view");
        near(offset("odd"), 2.0, "An unknown height keeps the game's own");
        near(offset("gone"), 2.0, "A target that is gone keeps the game's own");

        // Returns the position of a line with this setting.
        var targets = 0;
        var y = (up:Float, screenY:Float) -> {
            set(config, Dealt, "Y", up);
            var hit = display("5", false, "y" + targets++);
            anchored(hit, screenY);
            SkinDisplay.number(hit, config, false, 80);
            return (hit.y : Float);
        };
        var usual = y(0, 900);
        near(usual, PopMotion.rise(0, 1) - TargetHeight.HOME, "Numbers start above the head");
        near(usual - y(150, 900), 150, "The setting moves numbers up");
        near(y(-100, 900) - usual, 100, "The setting moves numbers down");
        near(y(300, 0), y(300, 900), "A widget without a position yet uses the full height");
        near(y(300, TargetHeight.ROOM + 60), usual - 15, "Numbers stop before they leave the screen");
        near(y(300, 50), usual + TargetHeight.HOME, "Numbers near the top edge are not pushed down");

        set(config, Dealt, "Y", 0);
        var first = display("1", false, "pair"), second = display("2", false, "pair");
        anchored(first, 900); anchored(second, 900);
        SkinDisplay.number(first, config, false, 90);
        SkinDisplay.number(second, config, false, 90);
        var lower:Float = first.y, upper:Float = second.y;
        near(lower - upper, PopMotion.lineHeight(1, false) + PopMotion.rise(0, 1) - PopMotion.rise(HitStack.DELAY, 1), "Lines of a cluster move up together");

        var missed = word("Missed"), widget = anchored(missed, 900);
        SkinDisplay.word(missed, config, {height: 3.5, __uid: 7}, 300);
        near(widget.offsetZ, 3.5 + TargetHeight.CLEARANCE, "Words go above the head as well");
        near(missed.y, usual, "Words start at the same height");
        var known = display("5", false, "gone"), knownWidget = anchored(known);
        SkinDisplay.number(known, config, false, 92, {height: 3.5});
        near(knownWidget.offsetZ, 3.5 + TargetHeight.CLEARANCE, "A target that is already known is not looked up");

        G.failOn = "entity";
        var unresolved = display("5", false, "tall"), native = anchored(unresolved);
        SkinDisplay.number(unresolved, config, false, 95);
        eq(unresolved.counter.visible, false, "The skin works without knowing the target's height");
        near(native.offsetZ, 2.0, "Without a target the game's own height stays");
    }

    static function testZen():Void {
        G.reset();
        var config = SkinSettings.defaults();
        var plain = display("5");
        ZenMode.floating(plain, config);
        eq(G.updates.length, 0, "Nothing is hidden while Zen mode is off");
        var line:Dynamic = {visible: true};
        ZenMode.feed(line, config);
        eq(line.visible, true, "The feed stays while Zen mode is off");
        for (original in [false, true]) {
            G.reset();
            config.zenMode = true; config.fareverDefault = original;
            var hit = display("5"), missed = word("Missed");
            ZenMode.floating(hit, config);
            SkinDisplay.number(hit, config, false, 110);
            SkinDisplay.word(missed, config, null, 300);
            eq(hit.alpha, 0.0, "Zen mode hides numbers at once");
            eq(hit.flow.children.length, 0, "Zen mode draws no numbers");
            eq(missed.flow.children.length, 0, "Zen mode draws no words");
            eq(G.updates.length, 1, "Nothing else animates a hidden text");
            hit.lifetime = 0.0;
            tick([hit], 0.01);
            eq(hit.alpha, 0.0, "Zen mode overrules the game's fade");
            tick([hit], 0.01);
            eq(hit.removed, true, "The game removes hidden texts right away");
            ZenMode.feed(line, config);
            eq(line.visible, false, "Zen mode hides the feed");
            line.visible = true;
        }
        ZenMode.feed(null, config);
    }

    static function testZenChoices():Void {
        var hiddenWith = (type:String, config:SkinConfig) -> {
            G.reset();
            ZenMode.floating({type: type, alpha: 1.0, lifetime: 0.0, maxLifetime: 1.0}, config);
            return G.updates.length == 1;
        };
        var config = SkinSettings.defaults();
        config.zenMode = true;
        eq(hiddenWith("ui.comp.ExpDisplay", config), false, "Experience stays visible in Zen mode");
        for (type in ["DamageDisplay", "HealDisplay", "GameBeatDisplay", "StatusEffectDisplay", "NotifyDisplay", "SomethingNew"])
            eq(hiddenWith("ui.comp." + type, config), true, 'Zen mode hides $type');

        var kinds = ["zenDamage" => "DamageDisplay", "zenHealing" => "HealDisplay", "zenWords" => "GameBeatDisplay",
            "zenExperience" => "ExpDisplay", "zenTimers" => "NotifyDisplay"];
        for (setting => type in kinds) {
            var only = SkinSettings.defaults();
            for (other in kinds.keys()) Reflect.setField(only, other, other == setting);
            for (other in kinds) eq(hiddenWith("ui.comp." + other, only), false, "The choices do nothing while Zen mode is off");
            only.zenMode = true;
            for (other in kinds) eq(hiddenWith("ui.comp." + other, only), other == type, '$setting decides about $type, not $other');
        }

        G.reset();
        config.zenDamage = false;
        var hit = display("5"), missed = word("Missed"), line:Dynamic = {visible: true};
        ZenMode.floating(hit, config);
        SkinDisplay.number(hit, config, false, 120);
        eq(hit.flow.children.length, 1, "Damage that Zen mode leaves visible still gets the skin");
        SkinDisplay.word(missed, config, null, 300);
        eq(missed.flow.children.length, 0, "Words are still hidden");
        config.zenFeed = false;
        ZenMode.feed(line, config);
        eq(line.visible, true, "The feed can stay in Zen mode");
    }

    /** Runs last: a failed load is remembered for the rest of the session. */
    static function testBrokenTexture():Void {
        G.reset();
        (SkinTexture.whole().texture:Dynamic).disposed = true;
        var loaded = G.texturesLoaded;
        G.failOn = "preventAutoDispose";
        for (_ in 0...3) {
            var hit = display("12");
            try SkinDisplay.number(hit, SkinSettings.defaults(), false, 60) catch (_:Dynamic) {}
            eq(hit.counter.visible, true, "Without a texture the native number stays");
        }
        eq(G.texturesLoaded, loaded + 1, "A failed texture is not decoded again on every hit");
    }

    static function testFailures():Void {
        G.reset();
        var config = SkinSettings.defaults();
        G.failOn = "addTransform";
        var broken = display("12");
        var threw = false;
        try SkinDisplay.number(broken, config, false, 50) catch (_:Dynamic) threw = true;
        ok(threw, "Drawing errors reach the caller for logging");
        eq(broken.counter.visible, true, "A failed replacement leaves the native number visible");
        eq(broken.flow.children.length, 0, "A failed replacement leaves nothing behind");
        G.reset();
        var strange = display("??");
        SkinDisplay.number(strange, config, false, 51);
        eq(strange.counter.visible, true, "Unsupported text stays native");
        eq(G.updates.length, 0, "Unsupported text keeps the native motion");
        var orphan = display("5");
        orphan.counter.parent = null;
        SkinDisplay.number(orphan, config, false, 52);
        eq(G.updates.length, 0, "A detached counter is left alone");
    }
}
