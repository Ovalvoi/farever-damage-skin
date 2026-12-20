package damageskin;

import damageskin.GameAccess as G;
import damageskin.SkinSettings.SkinConfig;

/** Hides the floating texts the player chose. The game still creates and removes them, so its own bookkeeping stays intact. */
class ZenMode {
    /** Whether Zen mode hides this kind of floating text. Kinds added by a game update count as words. */
    public static function hides(display:Dynamic, config:SkinConfig):Bool {
        if (!config.zenMode) return false;
        // Healing numbers are damage numbers as well, so they come first.
        if (G.isA(display, "ui.comp.HealDisplay")) return config.zenHealing;
        if (G.isA(display, "ui.comp.DamageDisplay")) return config.zenDamage;
        if (G.isA(display, "ui.comp.ExpDisplay")) return config.zenExperience;
        if (G.isA(display, "ui.comp.NotifyDisplay")) return config.zenTimers;
        return config.zenWords;
    }

    /** Call after the init that all floating texts share. Later animations are skipped by `SkinDisplay`. */
    public static function floating(display:Dynamic, config:SkinConfig):Void {
        if (!hides(display, config)) return;
        G.call("ui.UIElement", "bindUpdate", display, [(_:Float) -> {
            G.set(display, "alpha", 0.0);
            // The game removes the widget at its next update.
            G.set(display, "lifetime", G.field(display, "maxLifetime"));
        }]);
    }

    /** A line of the feed next to your own character. The feed animates its opacity, so use visibility. */
    public static function feed(line:Dynamic, config:SkinConfig):Void {
        if (hidesFeed(config) && line != null) G.call("h2d.Object", "set_visible", line, [false]);
    }

    public static function hidesFeed(config:SkinConfig):Bool return config.zenMode && config.zenFeed;
}
