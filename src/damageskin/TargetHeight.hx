package damageskin;

import damageskin.GameAccess as G;

/** Puts floating texts above the target's head. The game uses one fixed height, which is on the body of most monsters. */
class TargetHeight {
    /** World units above the head, the same place as the game's own health bars. */
    public static inline var CLEARANCE = 1.0;
    /** The game fades texts near the edge of the screen, so the heads of giants are too high. */
    public static inline var MAX_WORLD = 5.0;
    /** Distance on screen for each step of the setting: half a digit. */
    public static inline var STEP = 15.0;
    /** Space to keep free below the top of the screen for a cluster to rise. */
    public static inline var ROOM = 120.0;
    static inline var MAX_PARENTS = 4;

    /** The invisible widget that follows a point in the world and holds the text. */
    public static function anchor(display:Dynamic):Dynamic {
        var parent = G.field(display, "parent");
        for (_ in 0...MAX_PARENTS) {
            if (parent == null || G.isA(parent, "ui.Widget")) return parent;
            parent = G.field(parent, "parent");
        }
        return null;
    }

    /** Only ever moves the anchor up. */
    public static function raise(anchor:Dynamic, unit:Dynamic):Void {
        var height:Null<Float> = G.field(unit, "height"), current:Null<Float> = G.field(anchor, "offsetZ");
        if (height == null || current == null) return;
        var above = Math.min(height + CLEARANCE, MAX_WORLD);
        if (above > current) G.set(anchor, "offsetZ", above);
    }

    /** Extra distance on screen, limited so that texts do not leave it at the top. */
    public static function lift(anchor:Dynamic, setting:Int):Float {
        var wanted = setting * STEP;
        var top:Null<Float> = G.field(anchor, "y");
        // A new anchor has no position until its first update.
        if (top == null || top <= 0) return wanted;
        return Math.min(wanted, Math.max(0, top - ROOM));
    }
}
