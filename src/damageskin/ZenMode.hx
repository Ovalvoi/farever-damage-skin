package damageskin;

import damageskin.GameAccess as G;
import damageskin.SkinSettings.SkinConfig;

/** Hides every floating text. The game still creates and removes them, so its own bookkeeping stays intact. */
class ZenMode {
    /** Call after the init that all floating texts share. Later animations are skipped by `SkinDisplay`. */
    public static function floating(display:Dynamic, config:SkinConfig):Void {
        if (!config.zenMode) return;
        G.call("ui.UIElement", "bindUpdate", display, [(_:Float) -> {
            G.set(display, "alpha", 0.0);
            // The game removes the widget at its next update.
            G.set(display, "lifetime", G.field(display, "maxLifetime"));
        }]);
    }

    /** A line of the feed next to your own character. The feed animates its opacity, so use visibility. */
    public static function feed(line:Dynamic, config:SkinConfig):Void {
        if (config.zenMode && line != null) G.call("h2d.Object", "set_visible", line, [false]);
    }
}
