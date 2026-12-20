package damageskin;

import damageskin.GameAccess as G;
import damageskin.NumberLayout.Placement;
import damageskin.SkinAtlas.TypeColors;
import damageskin.SkinSettings.SkinConfig;

/** `x` is null to keep the native random scatter. `age` is how long the cluster had been rising when this line appears. */
typedef Path = {x:Null<Float>, y:Float, wait:Float, age:Float, scale:Float};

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
    static var stack = new HitStack();
    /** The color a new group starts with. */
    static inline var WHITE = 0xFFFFFF;

    static function isOff(display:Dynamic, config:SkinConfig):Bool return config.fareverDefault || ZenMode.hides(display, config);

    /** Call right after the widget's init: the game rejects new updates once it has ticked. */
    public static function number(display:Dynamic, config:SkinConfig, healing:Bool, now:Float):Void {
        if (isOff(display, config) || (healing && !config.healing)) return;
        var counter = G.field(display, "counter");
        var critical = G.field(display, "isCrit") == true;
        var size = config.scale / 100;
        var scale = size * (critical ? NumberLayout.CRITICAL_SCALE : 1);
        var labelled = critical && !healing && config.criticalLabel;
        var value = G.text(G.field(counter, "text"));
        var sprites = NumberLayout.number(SkinTexture.metrics(), config.thousandsSeparators ? NumberLayout.group(value) : value, {
            set: healing ? "heal" : !critical ? "normal" : config.criticalStyle == SkinSettings.VIOLET ? "violet" : "critical",
            scale: scale,
            burst: critical && !healing,
            label: labelled,
            colors: healing || (critical && !config.colorCriticals) ? null : colors(display, config)
        });
        if (sprites == null || !replace(counter, sprites)) return;
        var target = G.field(G.field(display, "dmg"), "target");
        var anchor = raise(display, () -> G.entity(target));
        if (!config.stackHits) {
            animate(display, {x: null, y: 0, wait: 0, age: 0, scale: size}, anchor, config.height);
            return;
        }
        var line = stack.take(G.text(target), now, PopMotion.lineHeight(scale, labelled));
        animate(display, {x: PopMotion.sway(line.row, size), y: -line.lift, wait: line.wait, age: line.drift, scale: size}, anchor, config.height);
    }

    static function colors(display:Dynamic, config:SkinConfig):Null<TypeColors> {
        if (config.numberColors == SkinSettings.CLASSIC) return null;
        return DamageColors.pick(SkinTexture.metrics(), DamageKinds.of(display), config.numberColors);
    }

    public static function word(display:Dynamic, config:SkinConfig, unit:Dynamic):Void {
        if (isOff(display, config) || !config.statusWords) return;
        var name = WORDS[G.text(G.field(G.field(display, "beat"), "id"))];
        if (name == null) return;
        var size = config.scale / 100;
        var sprites = NumberLayout.word(SkinTexture.metrics(), name, size);
        if (sprites != null && replace(G.field(display, "beatText"), sprites))
            animate(display, {x: 0, y: 0, wait: 0, age: 0, scale: size}, raise(display, () -> unit), config.height);
    }

    /** Returns the anchor. An unknown target only costs the better height, never the number. */
    static function raise(display:Dynamic, unit:Void->Dynamic):Dynamic {
        var anchor = TargetHeight.anchor(display);
        try TargetHeight.raise(anchor, unit()) catch (error:Dynamic) report(error);
        return anchor;
    }

    /** Draw the sprites where the text was. The text is only hidden once its replacement is complete. */
    static function replace(label:Dynamic, sprites:Array<Placement>):Bool {
        var parent = G.field(label, "parent");
        if (parent == null) return false;
        var sheet = SkinTexture.whole();
        var group = G.create("h2d.TileGroup", [sheet, null]);
        G.set(group, "smooth", true);
        var tint = WHITE;
        for (s in sprites) {
            if (s.tint != tint) {
                tint = s.tint;
                G.call("h2d.TileGroup", "setDefaultColor", group, [tint, null]);
            }
            G.call("h2d.TileGroup", "addTransform", group, [s.x, s.y, s.scale, s.scale, 0.0, SkinTexture.tile(sheet, s.name)]);
        }
        G.call("h2d.Object", "addChild", parent, [group]);
        G.call("h2d.Object", "set_visible", label, [false]);
        return true;
    }

    /** Runs after the native animation each frame. */
    static function animate(display:Dynamic, path:Path, anchor:Dynamic, height:Int):Void {
        var time = -path.wait, failed = false, x = path.x;
        G.call("ui.UIElement", "bindUpdate", display, [(dt:Float) -> {
            if (failed) return;
            time += dt;
            try {
                // The native position shakes on critical hits, so read it only once.
                if (x == null) x = G.field(display, "x");
                var y = path.y - TargetHeight.lift(anchor, height) + PopMotion.rise(path.age + Math.max(0, time), path.scale);
                G.call("h2d.Object", "setPosition", display, [x, y]);
                G.call("h2d.Object", "setScale", display, [1.0]);
                G.set(display, "alpha", PopMotion.alpha(time));
                // The game removes the widget when its own lifetime ends, which is too early for a line that had to wait.
                G.set(display, "lifetime", time < PopMotion.DURATION ? 0.0 : G.field(display, "maxLifetime"));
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
