package damageskin;

import damageskin.GameAccess as G;
import damageskin.NumberLayout.Placement;
import damageskin.SkinAtlas.TypeColors;
import damageskin.SkinSettings.SkinConfig;
import damageskin.TextKind.TextStyle;

/** What to draw instead of a label, and where. */
private typedef Popup = {
    var sprites:Array<Placement>;
    /** Texts with the same key stack. */
    var key:String;
    /** Room this line needs when another one stacks on it. */
    var height:Float;
    /** Distance on screen above the point in the world. */
    var home:Float;
    /** Lines are not perfectly aligned, and keep the game's random scatter when they do not stack. */
    var loose:Bool;
}

/** `x` is null to keep the native random scatter. `age` is how long the cluster had been rising when this line appears. */
private typedef Path = {x:Null<Float>, y:Float, wait:Float, age:Float}

/** Replaces the text inside native floating widgets. Spawning and anchoring stay native. */
class SkinDisplay {
    /** Native combat words with matching art. Everything else keeps its translated text. */
    static final WORDS = [
        "Missed" => "miss",
        "DamageDodge" => "miss",
        "AttackBlock" => "guard",
        "BlockWellTimed" => "guard",
        "InvulnerableHit" => "resist"
    ];
    /** Experience appears with the last hit on a target, so it starts below the numbers and rises after them. */
    static inline var EXPERIENCE_HOME = TargetHeight.HOME - 40;
    static var stack = new HitStack();

    static function isOff(display:Dynamic, style:TextStyle, config:SkinConfig):Bool return !style.on || ZenMode.hides(display, config);

    /** Call right after the widget's init: the game rejects new updates once it has ticked. `unit` is the target when known. */
    public static function number(display:Dynamic, config:SkinConfig, healing:Bool, now:Float, ?unit:Dynamic):Void {
        var kind = healing ? TextKind.Healed : TextKind.Dealt, style = SkinSettings.style(config, kind);
        if (isOff(display, style, config)) return;
        var counter = G.field(display, "counter");
        var critical = G.field(display, "isCrit") == true;
        var scale = style.size * (critical ? NumberLayout.CRITICAL_SCALE : 1);
        var labelled = critical && !healing && config.criticalLabel;
        var value = G.text(G.field(counter, "text"));
        var sprites = NumberLayout.number(SkinTexture.metrics(), config.thousandsSeparators ? NumberLayout.group(value) : value, {
            set: healing ? "heal" : !critical ? "normal" : config.criticalStyle == SkinSettings.VIOLET_FLAME ? "violet" : "critical",
            scale: scale,
            burst: critical && !healing,
            label: labelled,
            colors: healing || (critical && !config.colorCriticals) ? null : colors(display, config)
        });
        var target = G.field(G.field(display, "dmg"), "target");
        show(display, counter, style, now, () -> unit == null ? G.entity(target) : unit, {
            sprites: sprites, key: kind + ":" + G.text(target), height: PopMotion.lineHeight(scale, labelled), home: TargetHeight.HOME, loose: true
        });
    }

    static function colors(display:Dynamic, config:SkinConfig):Null<TypeColors> {
        if (config.numberColors == SkinSettings.CLASSIC) return null;
        return DamageColors.pick(SkinTexture.metrics(), DamageKinds.of(display), config.numberColors);
    }

    public static function word(display:Dynamic, config:SkinConfig, unit:Dynamic, now:Float):Void {
        var style = SkinSettings.style(config, TargetWords);
        if (isOff(display, style, config)) return;
        var name = WORDS[G.text(G.field(G.field(display, "beat"), "id"))];
        if (name == null) return;
        show(display, G.field(display, "beatText"), style, now, () -> unit, {
            sprites: NumberLayout.word(SkinTexture.metrics(), name, style.size), key: TextKind.TargetWords + ":" + G.text(G.field(unit, "__uid")),
            height: PopMotion.lineHeight(style.size * NumberLayout.WORD_SCALE, false), home: TargetHeight.HOME, loose: false
        });
    }

    /** Why an effect did not work, such as "Immune". The icon next to it stays. */
    public static function reason(display:Dynamic, config:SkinConfig, now:Float):Void
        text(display, "reasonTxt", TargetWords, config, now, "immune", TargetHeight.HOME);

    /** Seconds gained in timed events. */
    public static function timer(display:Dynamic, config:SkinConfig, now:Float):Void
        text(display, "notifyTxt", Messages, config, now, "timer", TargetHeight.HOME);

    /** `place` is where in the world the experience appears. */
    public static function experience(display:Dynamic, config:SkinConfig, place:String, now:Float):Void
        text(display, "text", Experience, config, now, G.field(display, "useRest") == true ? "rested xp" : "xp", EXPERIENCE_HOME, place);

    static function text(display:Dynamic, field:String, kind:TextKind, config:SkinConfig, now:Float, color:String, home:Float, place = ""):Void {
        var style = SkinSettings.style(config, kind);
        if (isOff(display, style, config)) return;
        var label = G.field(display, field), written = G.text(G.field(label, "text")), atlas = SkinTexture.metrics();
        if (kind == Experience) written = TextLayout.experience(written, config.thousandsSeparators);
        show(display, label, style, now, () -> null, {
            sprites: TextLayout.line(atlas, written, atlas.textColors(color), style.size), key: kind + ":" + place,
            height: TextLayout.lineHeight(style.size), home: home, loose: kind == Experience
        });
    }

    /** Without sprites, the game's own text stays as it is. */
    static function show(display:Dynamic, label:Dynamic, style:TextStyle, now:Float, unit:Void->Dynamic, popup:Popup):Void {
        if (popup.sprites == null || !SkinSprites.replace(label, popup.sprites)) return;
        var anchor = raise(display, unit), sway = popup.loose ? style.size : 0.0;
        if (!style.stack) {
            animate(display, {x: popup.loose ? null : 0.0, y: 0, wait: 0, age: 0}, anchor, style, popup.home);
            return;
        }
        var line = stack.take(popup.key, now, popup.height, style.seconds);
        animate(display, {x: PopMotion.sway(line.row, sway), y: -line.lift, wait: line.wait, age: line.drift}, anchor, style, popup.home);
    }

    /** Returns the anchor. An unknown target only costs the better height, never the number. */
    static function raise(display:Dynamic, unit:Void->Dynamic):Dynamic {
        var anchor = TargetHeight.anchor(display);
        try TargetHeight.raise(anchor, unit()) catch (error:Dynamic) report(error);
        return anchor;
    }

    /** Runs after the native animation each frame. */
    static function animate(display:Dynamic, path:Path, anchor:Dynamic, style:TextStyle, home:Float):Void {
        var time = -path.wait, failed = false, x = path.x;
        G.call("ui.UIElement", "bindUpdate", display, [(dt:Float) -> {
            if (failed) return;
            time += dt;
            try {
                // The native position shakes on critical hits, so read it only once.
                if (x == null) x = G.field(display, "x");
                var y = path.y - TargetHeight.lift(anchor, home + style.y) + PopMotion.rise(path.age + Math.max(0, time), style.size);
                G.call("h2d.Object", "setPosition", display, [x + style.x, y]);
                G.call("h2d.Object", "setScale", display, [1.0]);
                G.set(display, "alpha", PopMotion.alpha(time, style.seconds) * style.opacity);
                // The game removes the widget when its own lifetime ends, which is too early for a line that had to wait.
                G.set(display, "lifetime", time < style.seconds ? 0.0 : G.field(display, "maxLifetime"));
            } catch (error:Dynamic) {
                failed = true;
                report(error);
            }
        }]);
    }

    static var reported = false;

    /** A game update could break every hit; one log line is enough to notice. */
    public static function report(error:Dynamic):Void {
        if (reported) return;
        reported = true;
        trace("[Damage Skin] " + Std.string(error));
    }
}
