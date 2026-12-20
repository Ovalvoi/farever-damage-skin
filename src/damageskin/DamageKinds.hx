package damageskin;

import damageskin.DamageColors.DamageKind;
import damageskin.GameAccess as G;

/** Reads the kind of damage from a native damage number. */
class DamageKinds {
    static var elements:Map<String, String> = [];

    public static function of(display:Dynamic):DamageKind {
        var affinity = G.field(display, "affinity");
        return {
            id: G.text(G.field(affinity, "id")),
            parent: G.text(G.field(affinity, "parent")),
            element: element(G.text(G.field(G.field(display, "dmg"), "skill")))
        };
    }

    /** The first element among the steps of a skill, which is how the game picks one as well. */
    static function element(skill:String):String {
        if (skill == "") return "";
        if (elements.exists(skill)) return elements[skill];
        var found = "";
        // Without its element a number still shows its type.
        try found = read(skill) catch (error:Dynamic) SkinDisplay.report(error);
        elements[skill] = found;
        return found;
    }

    static function read(skill:String):String {
        for (step in G.items(G.field(G.record("skill", skill), "steps"))) {
            var element = G.text(G.field(G.field(step, "visuals"), "affinity"));
            if (element != "") return element;
        }
        return "";
    }
}
