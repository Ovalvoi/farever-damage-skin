package damageskin;

import damageskin.GameAccess as G;
import damageskin.NumberLayout.Placement;
import damageskin.SkinSettings.SkinConfig;
import damageskin.TextKind.TextStyle;

/** What the game is about to write in its feed. The line itself only holds a text. */
typedef FeedText = {
    var kind:TextKind;
    /** Words only: their color, see TEXT_COLORS in art/build.py. */
    var ?color:String;
    /** Numbers only: the hit or heal behind them, when known. */
    var ?hit:Dynamic;
}

/** Replaces the lines of the feed next to your own character: damage and healing you receive, dodges, and combat messages. */
class FeedDisplay {
    /** Where each kind starts, from the middle of the feed. That is just above the middle of the screen. */
    static final HOMES:Map<String, {x:Float, y:Float}> = [
        "taken" => {x: -130.0, y: 40.0}, "received" => {x: 130.0, y: 40.0}, "ownWords" => {x: 0.0, y: -50.0}, "messages" => {x: 0.0, y: -120.0}
    ];
    static final WORD_COLORS = ["DamageDodge" => "dodge", "BlockWellTimed" => "block", "AttackBlock" => "block", "InvulnerableHit" => "immune"];

    static var next:Null<FeedText> = null;
    static var stack = new HitStack();

    /** Call before the game writes a line, and `end` afterwards. Lines of an unknown kind stay native. */
    public static function begin(text:FeedText):Void next = text;

    public static function end():Void next = null;

    public static function beginWord(beat:String):Void
        begin({kind: OwnWords, color: WORD_COLORS.exists(beat) ? WORD_COLORS[beat] : "message"});

    /** Call right after the game added this line to its feed. */
    public static function line(feed:Dynamic, line:Dynamic, written:String, config:SkinConfig, now:Float):Void {
        var text = next;
        next = null;
        if (text == null || line == null || ZenMode.hidesFeed(config)) return;
        var style = SkinSettings.style(config, text.kind);
        if (!style.on) return;
        var critical = G.field(text.hit, "critical") == true, scale = style.size * (critical ? NumberLayout.CRITICAL_SCALE : 1);
        var isNumber = text.kind == Taken || text.kind == Received;
        var sprites = isNumber ? number(text, written, scale, critical, config)
            : TextLayout.line(SkinTexture.metrics(), written, SkinTexture.metrics().textColors(text.color), style.size);
        if (sprites == null) return;

        var group = attach(line, sprites);
        try {
            detach(feed, line);
            animate(line, group, style, position(text.kind, style, sprites, isNumber ? PopMotion.lineHeight(scale, false) : TextLayout.lineHeight(scale), now));
        } catch (error:Dynamic) {
            // The game no longer knows this line, so it would stay on the screen forever.
            G.call("h2d.Object", "remove", line);
            throw error;
        }
    }

    static function number(text:FeedText, written:String, scale:Float, critical:Bool, config:SkinConfig):Null<Array<Placement>> {
        // The game writes a plus or minus first.
        var sign = written.charAt(0), digits = written.substr(1), atlas = SkinTexture.metrics(), isDamage = text.kind == Taken;
        if (config.thousandsSeparators) digits = NumberLayout.group(digits);
        return NumberLayout.number(atlas, sign + digits, {
            set: "heal",
            scale: scale,
            burst: critical && isDamage,
            label: false,
            colors: isDamage ? DamageColors.taken(atlas, DamageKinds.ofHit(text.hit), config.takenColors) : null
        });
    }

    /** Adds the sprites and hides the game's text. When this fails, the line is still the game's own. */
    static function attach(line:Dynamic, sprites:Array<Placement>):Dynamic {
        var labels = G.items(G.field(line, "children")), group = SkinSprites.create(sprites);
        G.call("h2d.Object", "addChild", line, [group]);
        try {
            // Otherwise the line would put the sprites in a place of its own.
            var layout = G.call("h2d.Flow", "getProperties", line, [group]);
            G.call("h2d.FlowProperties", "set_isAbsolute", layout, [true]);
        } catch (error:Dynamic) {
            G.call("h2d.Object", "remove", group);
            throw error;
        }
        for (label in labels) G.call("h2d.Object", "set_visible", label, [false]);
        return group;
    }

    /** Takes the newest line out of the game's list, so the game stops moving, fading and removing it. */
    static function detach(feed:Dynamic, line:Dynamic):Void {
        var lines = G.field(feed, "activeLines");
        for (entry in G.items(lines)) if (G.field(entry, "elt") == line) G.call("hl.types.ArrayObj", "remove", lines, [entry]);
    }

    static function position(kind:TextKind, style:TextStyle, sprites:Array<Placement>, height:Float, now:Float):{x:Float, y:Float, wait:Float, age:Float} {
        var home = HOMES[kind], x = home.x + style.x - NumberLayout.width(sprites) / 2, y = home.y - style.y;
        if (!style.stack) return {x: x, y: y, wait: 0.0, age: 0.0};
        var line = stack.take(kind, now, height, style.seconds);
        var isNumber = kind == Taken || kind == Received;
        return {x: x + (isNumber ? PopMotion.sway(line.row, style.size) : 0), y: y - line.lift, wait: line.wait, age: line.drift};
    }

    static function animate(line:Dynamic, group:Dynamic, style:TextStyle, start:{x:Float, y:Float, wait:Float, age:Float}):Void {
        var time = -start.wait, done = false;
        G.call("ui.UIElement", "bindUpdate", line, [(dt:Float) -> {
            if (done) return;
            time += dt;
            done = time >= style.seconds;
            try {
                G.set(line, "alpha", PopMotion.alpha(time, style.seconds) * style.opacity);
                G.call("h2d.Object", "setPosition", group, [start.x, start.y + PopMotion.rise(start.age + Math.max(0, time), style.size)]);
            } catch (error:Dynamic) {
                done = true;
                SkinDisplay.report(error);
            }
            if (done) G.call("h2d.Object", "remove", line);
        }]);
    }
}
