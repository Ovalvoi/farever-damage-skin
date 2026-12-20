import DamageSkinTest.*;
import damageskin.Examples;
import damageskin.FeedDisplay;
import damageskin.GameAccess as G;
import damageskin.NumberLayout;
import damageskin.PopMotion;
import damageskin.SkinDisplay;
import damageskin.SkinSettings;
import damageskin.TextKind;
import damageskin.TextLayout;

/** Everything besides the damage you deal: the settings of each kind, the game's own words, and the feed next to you. */
class TextsTest {
    public static function run():Void {
        testText();
        testStyles();
        testMigration();
        testFloatingTexts();
        testFeed();
        testFeedPlaces();
        testFeedColors();
        testFeedFailures();
        testExamples();
    }

    static function testText():Void {
        var red = {top: 0x112233, bottom: 0x445566};
        var line = (text:String) -> TextLayout.line(atlas, text, red, 1);
        var written = (text:String) -> {
            var placed = line(text);
            return placed == null ? null : [for (p in placed) if (StringTools.startsWith(p.name, "text/rim/")) p.name.substr(9)].join("");
        };
        eq([for (p in line("Ab")) p.name].join(" "), "text/rim/A text/rim/B text/fill/A text/fill/B text/fade/A text/fade/B", "Rims never cover a letter");
        eq([for (p in line("Ab")) StringTools.hex(p.tint, 6)].join(" "), "FFFFFF FFFFFF 445566 445566 112233 112233", "Only the fill is colored");
        eq(written("Combat started"), "COMBATSTARTED", "Words are written in capitals");
        eq(written("<b>+5</b> seconds"), "+5SECONDS", "Markup is not written");
        for (text in ["Combat terminé", "Blocage parfait\u00A0!", "Kampf beendet", "Walka zakończona", "Walka rozpoczęta", "¡Bloqueo perfecto!", "+12 EXP", "Spaß"])
            ok(written(text) != null, 'The letters can write $text');
        eq(written("Spaß"), "SPASS", "The German ß has a capital");
        for (text in ["戦闘開始", "Бой начался", "전투", "", " ", null]) eq(line(text), null, 'The game writes "$text" itself');
        eq(TextLayout.line(atlas, "A", null, 1), null, "Unknown colors keep the native text");
        near(line("A B")[1].x - line("AB")[1].x, TextLayout.HEIGHT * 0.4, "Words have space between them");
        near(TextLayout.line(atlas, "AB", red, 2)[1].x, line("AB")[1].x * 2, "Size applies to spacing as well");
        ok(NumberLayout.width(line("ABC")) > line("ABC")[2].x, "The width includes the last letter");
        var critical = layout("99", "critical", 1.0, true), plain = layout("99", "critical");
        near(NumberLayout.width(critical), NumberLayout.width(plain), "The burst does not count as width");
        eq(TextLayout.experience("+1200XP", false), "+1200 XP", "Experience has space before its name");
        eq(TextLayout.experience("+1200XP", true), "+1,200 XP", "Experience can have separators");
        eq(TextLayout.experience("odd", true), "odd", "Anything else stays the same");
    }

    static function testStyles():Void {
        var config = SkinSettings.defaults();
        for (kind in TextKind.ALL) {
            var style = SkinSettings.style(config, kind);
            ok(style.on && style.stack, '$kind has the skin after installing');
            near(style.size, 1, '$kind has its normal size');
            near(style.opacity, 1, '$kind is solid');
            ok(style.x == 0 && style.y == 0, '$kind is in its usual place');
        }
        config.scale = 50;
        set(config, Taken, "Size", 150);
        set(config, Taken, "X", -40);
        set(config, Taken, "Opacity", 30);
        set(config, Taken, "Seconds", 2.5);
        var taken = SkinSettings.style(config, Taken);
        near(taken.size, 0.75, "The size of everything applies on top");
        near(taken.x, -40, "X is kept");
        near(taken.opacity, 0.3, "Opacity is a part of 1");
        near(taken.seconds, 2.5, "Seconds are kept");
        near(SkinSettings.style(config, Dealt).size, 0.5, "Other kinds keep their own size");
        config.fareverDefault = true;
        eq(SkinSettings.style(config, Taken).on, false, "The Farever look goes for every kind");
    }

    static function testMigration():Void {
        var config = SkinSettings.defaults();
        var moved = SkinSettings.migrate(config, {height: 7, stackHits: false, healing: false, statusWords: false, zenMode: true});
        near(SkinSettings.style(moved, Dealt).y, 60, "The old height is the same distance");
        near(SkinSettings.style(moved, TargetWords).y, 60, "Words had the same height");
        near(SkinSettings.style(moved, Taken).y, 0, "New kinds start in their usual place");
        eq(SkinSettings.style(moved, Dealt).stack, false, "Stacking stays off");
        eq(SkinSettings.style(moved, Healed).on, false, "Healing stays off");
        eq(SkinSettings.style(moved, TargetWords).on, false, "Words stay off");
        eq(SkinSettings.style(moved, Taken).on, true, "New kinds are on");
        near(SkinSettings.style(SkinSettings.migrate(config, {height: "odd"}), Dealt).y, 0, "A damaged height is the usual place");
        near(SkinSettings.style(SkinSettings.migrate(config, {zenMode: true}), Dealt).y, 0, "A very old file has no height");
        set(config, Dealt, "Y", 25);
        near(SkinSettings.style(SkinSettings.migrate(config, {dealtOn: true, height: 9}), Dealt).y, 25, "New files are left alone");
        near(SkinSettings.style(SkinSettings.migrate(config, null), Dealt).y, 25, "Without a file there is nothing to keep");
    }

    static function floating(type:String, label:String, text:String):Dynamic {
        var flow:Dynamic = {children: []};
        var shown:Dynamic = {type: "ui.comp." + type, x: 33.0, y: 0.0, alpha: 0.0, lifetime: 0.0, maxLifetime: 1.0, flow: flow};
        Reflect.setField(shown, label, {text: text, visible: true, parent: flow});
        return shown;
    }

    static function testFloatingTexts():Void {
        G.reset();
        var config = SkinSettings.defaults();
        var gain = (useRest:Bool, place:String) -> {
            var shown:Dynamic = floating("ExpDisplay", "text", "+120XP");
            Reflect.setField(shown, "useRest", useRest);
            SkinDisplay.experience(shown, config, place, 400);
            return shown;
        };
        var first = gain(false, "a"), second = gain(true, "a"), apart = gain(false, "b");
        eq(first.text.visible, false, "Experience gets the skin");
        eq(sprites(first), 18, "Every character is drawn in three layers");
        eq(tints(first)[6], atlas.textColors("xp").bottom, "Experience is violet");
        eq(tints(second)[6], atlas.textColors("rested xp").bottom, "Rested experience has its own color");
        eq(first.alpha, 1.0, "The first gain shows at once");
        eq(second.alpha, 0.0, "The next gain in the same place waits for its turn");
        eq(apart.alpha, 1.0, "Gains in other places do not wait");
        var reason = floating("StatusEffectDisplay", "reasonTxt", "Immune");
        SkinDisplay.reason(reason, config, 400);
        eq(tints(reason)[6], atlas.textColors("immune").bottom, "Immune gets the skin");

        var timer = floating("NotifyDisplay", "notifyTxt", "+5 seconds");
        set(config, Messages, "X", 70);
        set(config, Messages, "Opacity", 40);
        set(config, Messages, "Seconds", 2);
        SkinDisplay.timer(timer, config, 400);
        near(timer.x, 70, "The place can be moved to the side");
        near(timer.alpha, 0.4, "The opacity is used");
        var frame = G.updates.length - 1;
        G.updates[frame](1.0);
        near(timer.alpha, 0.4, "Texts can stay longer");
        eq(timer.lifetime, 0.0, "The game does not remove them early");
        G.updates[frame](1.1);
        eq(timer.alpha, 0.0, "Texts end when their time is over");
        eq(timer.lifetime, 1.0, "Then the game removes them");

        var foreign = floating("NotifyDisplay", "notifyTxt", "+5秒");
        SkinDisplay.timer(foreign, config, 400);
        eq(foreign.notifyTxt.visible, true, "Other alphabets keep the game's font");
        set(config, Experience, "On", false);
        eq(gain(false, "c").text.visible, true, "Experience can keep the native look");
        config.zenMode = config.zenExperience = true;
        set(config, Experience, "On", true);
        eq(gain(false, "d").text.visible, true, "Zen mode needs no skin for what it hides");
    }

    /** What the game does: create a line, list it, and then call the hook. */
    static function feedLine(feed:Dynamic, text:String):Dynamic {
        var line:Dynamic = {alpha: 0.0, visible: true, children: ([{text: text, visible: true}] : Array<Dynamic>)};
        var lines:Array<Dynamic> = feed.activeLines;
        lines.push({elapsed: 0.0, elt: line});
        return line;
    }

    static function feedOf():Dynamic return {activeLines: ([{elapsed: 0.1, elt: {}}] : Array<Dynamic>)};

    static function write(feed:Dynamic, config:SkinConfig, text:FeedText, written:String, now:Float):Dynamic {
        var line = feedLine(feed, written);
        FeedDisplay.begin(text);
        FeedDisplay.line(feed, line, written, config, now);
        FeedDisplay.end();
        return line;
    }

    static function drawn(line:Dynamic):Array<Dynamic> return line.children[1].drawn;

    static function testFeed():Void {
        G.reset();
        var config = SkinSettings.defaults(), feed = feedOf();
        var first = write(feed, config, {kind: Taken}, "-85", 500), second = write(feed, config, {kind: Taken}, "-90", 500);
        var heal = write(feed, config, {kind: Received}, "+340", 500);
        eq(first.children[0].visible, false, "The native text is hidden");
        eq(drawn(first).length, 9, "Damage taken is drawn with its minus");
        eq(drawn(heal).length, 4, "Healing is drawn with its plus");
        eq(first.children[1].layout.isAbsolute, true, "The line does not move the sprites");
        eq(feed.activeLines.length, 1, "The game no longer animates these lines, only its own");
        eq(first.alpha, 1.0, "The first line shows at once");
        eq(second.alpha, 0.0, "The next line waits");
        eq(heal.alpha, 1.0, "Healing does not wait for damage");
        var y:Float = first.children[1].y;
        G.updates[0](0.5);
        G.updates[1](0.5);
        var later:Float = first.children[1].y, above:Float = second.children[1].y;
        ok(later < y, "Lines rise");
        near(later - above, PopMotion.lineHeight(1, false), "Lines stack");
        eq(first.gone, null, "Nothing is removed early");
        G.updates[0](0.5);
        eq(first.gone, true, "The skin removes its own lines");
        G.updates[0](0.5);
        eq(second.gone, null, "Other lines stay");

        var started = write(feed, config, {kind: Messages, color: "started"}, "Combat started", 700);
        eq(drawn(started)[13].tint, atlas.textColors("started").bottom, "Messages have their own color");
        FeedDisplay.beginWord("BlockWellTimed");
        var block = feedLine(feed, "Perfect Block!");
        FeedDisplay.line(feed, block, "Perfect Block!", config, 710);
        eq(drawn(block)[13].tint, atlas.textColors("block").bottom, "Blocks have their own color");
        FeedDisplay.beginWord("SomethingNew");
        var novel = feedLine(feed, "New");
        FeedDisplay.line(feed, novel, "New", config, 720);
        eq(novel.children[0].visible, false, "Words added by a game update get the skin too");

        eq(feed.activeLines.length, 1, "Every line with the skin left the game's list");
        var unknown = feedLine(feed, "Hello");
        FeedDisplay.line(feed, unknown, "Hello", config, 730);
        eq(unknown.children.length, 1, "Lines of an unknown kind stay native");
        eq(write(feed, config, {kind: Messages, color: "ended"}, "戦闘終了", 740).children[0].visible, true, "Other alphabets keep the game's font");
        set(config, Taken, "On", false);
        eq(write(feed, config, {kind: Taken}, "-85", 750).children[0].visible, true, "Each kind can keep the native look");
        set(config, Taken, "On", true);
        config.fareverDefault = true;
        eq(write(feed, config, {kind: Taken}, "-85", 760).children[0].visible, true, "The Farever look goes for the feed too");
        config.fareverDefault = false;
        config.zenMode = true;
        eq(write(feed, config, {kind: Taken}, "-85", 770).children.length, 1, "Zen mode needs no skin for what it hides");
        eq(feed.activeLines.length, 6, "The game keeps control of native lines");
        FeedDisplay.line(feed, null, "x", config, 780);
    }

    static function testFeedPlaces():Void {
        G.reset();
        var config = SkinSettings.defaults(), feed = feedOf(), now = 10000.0;
        var place = (kind:TextKind) -> {
            var line = write(feed, config, {kind: kind, color: "ended"}, kind == Taken ? "-111" : "+111", now += 10);
            return {x: (line.children[1].x : Float), y: (line.children[1].y : Float)};
        };
        ok(place(Taken).x < -100, "Damage is on the left");
        ok(place(Received).x > 60, "Healing is on the right");
        ok(place(Messages).y < place(OwnWords).y, "Messages are above your own words");
        for (kind in [TextKind.Taken, TextKind.Received, TextKind.OwnWords, TextKind.Messages]) {
            var usual = place(kind);
            set(config, kind, "X", 100);
            set(config, kind, "Y", 50);
            var moved = place(kind);
            near(moved.x - usual.x, 100, 'X moves $kind to the right');
            near(usual.y - moved.y, 50, 'Y moves $kind up');
        }
        set(config, Messages, "Stack", false);
        var first = write(feed, config, {kind: Messages, color: "ended"}, "A", now), second = write(feed, config, {kind: Messages, color: "ended"}, "A", now);
        eq(second.alpha, 1.0, "Without stacking nothing waits");
        near(second.children[1].y, first.children[1].y, "Without stacking every line starts in the same place");
    }

    static function testFeedColors():Void {
        G.reset();
        G.skills = ["Book" => {steps: [{visuals: {affinity: "Fire"}}]}];
        G.affinities = ["Magic" => {id: "Magic", parent: null}];
        var config = SkinSettings.defaults(), feed = feedOf(), now = 800.0;
        var show = (hit:Dynamic) -> drawn(write(feed, config, {kind: Taken, hit: hit}, "-85", now += 10));
        var magic = {affinity: "Magic", skill: "Book", critical: false}, red = atlas.textColors("taken").bottom;
        eq(show(magic)[1].tint, red, "Damage taken is red");
        eq(show({affinity: "Magic", skill: "Book", critical: true}).length, 10, "Critical hits on you have the burst");
        config.takenColors = SkinSettings.VIOLET;
        eq(show(magic)[1].tint, atlas.textColors("taken violet").bottom, "Damage taken can be violet");
        config.takenColors = SkinSettings.BY_TYPE;
        eq(show(magic)[1].tint, atlas.colors("Magic").bottom, "Damage taken can show its type");
        config.takenColors = SkinSettings.BY_ELEMENT;
        eq(show(magic)[1].tint, atlas.colors("Fire").bottom, "Damage taken can show its element");
        eq(show({affinity: null, skill: null, critical: false})[1].tint, red, "Damage without a type is red");
        eq(show(null)[1].tint, red, "An unknown hit is red");
        config.takenColors = SkinSettings.BY_TYPE;
        G.failOn = "get_affinity";
        eq(show(magic)[1].tint, red, "A hit that cannot be read is red");
    }

    static function testFeedFailures():Void {
        var config = SkinSettings.defaults();
        var broken = (failure:String) -> {
            G.reset();
            G.failOn = failure;
            var feed = feedOf(), threw = false, line = feedLine(feed, "-85");
            FeedDisplay.begin({kind: Taken});
            try FeedDisplay.line(feed, line, "-85", config, 1000) catch (_:Dynamic) threw = true;
            ok(threw, 'A failure in $failure reaches the caller for logging');
            return {feed: feed, line: line};
        };
        for (failure in ["addTransform", "getProperties", "set_isAbsolute"]) {
            var left = broken(failure);
            eq(left.line.children[0].visible, true, "The native text stays");
            eq(left.feed.activeLines.length, 2, "The game still animates it");
            if (left.line.children.length > 1) eq(left.line.children[1].gone, true, "Half a skin is taken away again");
        }
        eq(broken("bindUpdate").line.gone, true, "A line that nothing animates does not stay on the screen");
        G.reset();
        var line = write(feedOf(), config, {kind: Taken}, "-85", 1010);
        G.failOn = "setPosition";
        G.updates[0](0.1);
        eq(line.gone, true, "A line that can no longer move is removed");
        G.reset();
    }

    static function testExamples():Void {
        var examples = new Examples(3), shown = [];
        for (_ in 0...40) {
            var index = examples.tick(0.1);
            if (index != null) shown.push(index);
        }
        eq(shown.join(""), "0120120", "Examples take turns and start again");
        eq(examples.isOver(), false, "Examples go on for a while");
        for (_ in 0...600) examples.tick(0.1);
        eq(examples.isOver(), true, "Examples end on their own");
        eq(examples.tick(0.1), null, "Nothing is shown after that");
    }
}
