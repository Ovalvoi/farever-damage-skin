package damageskin;

import damageskin.DamageColors.DamageKind;
import damageskin.GameAccess as G;

/** Reads the kind of damage from the game. */
class DamageKinds {
    static var elements:Map<String, String> = [];

    public static function of(display:Dynamic):DamageKind
        return kind(G.field(display, "affinity"), G.field(display, "dmg"));

    /** The kind of a hit that has no floating number. A hit that cannot be read has no known kind. */
    public static function ofHit(hit:Dynamic):DamageKind {
        if (hit == null) return kind(null, null);
        var affinity:Dynamic = null;
        try {
            var id = G.text(G.call("st.skill.DamageInfo", "get_affinity", hit));
            if (id != "") affinity = G.record("affinity", id);
        } catch (error:Dynamic) SkinDisplay.report(error);
        return kind(affinity, hit);
    }

    static function kind(affinity:Dynamic, hit:Dynamic):DamageKind {
        return {
            id: G.text(G.field(affinity, "id")),
            parent: G.text(G.field(affinity, "parent")),
            element: element(G.text(G.field(hit, "skill")))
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
