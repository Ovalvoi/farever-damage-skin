package damageskin;

import damageskin.SkinAtlas.TypeColors;

/** What the game says about the kind of damage of a hit. Empty texts mean unknown. */
typedef DamageKind = {
    /** The hit's own entry in the game's list of types, such as Physical or Ice. */
    var id:String;
    /** The type that entry belongs to, such as Magic for Ice. Empty for the types themselves. */
    var parent:String;
    /** The element the skill is made of. The damage of a fire skill is usually plain Magic. */
    var element:String;
}

/** Picks the colors of a number. The colors themselves are in art/build.py. */
class DamageColors {
    /** The damage you take. Red when the kind of damage has no colors. */
    public static function taken(atlas:SkinAtlas, kind:DamageKind, mode:String):TypeColors {
        if (mode == SkinSettings.VIOLET) return atlas.textColors("taken violet");
        var colors = pick(atlas, kind, mode);
        return colors == null ? atlas.textColors("taken") : colors;
    }

    /** Null means the classic colors. */
    public static function pick(atlas:SkinAtlas, kind:DamageKind, mode:String):Null<TypeColors> {
        var choices = switch (mode) {
            case SkinSettings.BY_TYPE: [kind.parent, kind.id];
            case SkinSettings.BY_ELEMENT: [kind.element, kind.id, kind.parent];
            default: [];
        }
        for (name in choices) {
            var colors = atlas.colors(name);
            if (colors != null) return colors;
        }
        return null;
    }
}
