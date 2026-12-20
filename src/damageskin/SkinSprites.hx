package damageskin;

import damageskin.GameAccess as G;
import damageskin.NumberLayout.Placement;

/** Turns placed sprites into one game object that draws them in a single batch. */
class SkinSprites {
    /** The color a new group starts with. */
    static inline var WHITE = 0xFFFFFF;

    public static function create(sprites:Array<Placement>):Dynamic {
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
        return group;
    }

    /** Draw the sprites where the text was. The text is only hidden once its replacement is complete. */
    public static function replace(label:Dynamic, sprites:Array<Placement>):Bool {
        var parent = G.field(label, "parent");
        if (parent == null) return false;
        G.call("h2d.Object", "addChild", parent, [create(sprites)]);
        G.call("h2d.Object", "set_visible", label, [false]);
        return true;
    }
}
