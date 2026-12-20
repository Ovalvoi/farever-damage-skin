package damageskin;

import damageskin.GameAccess as G;

/** Makes the game show each of its texts around your own character. They are only drawn, nothing happens in the game. */
class ExampleTexts {
    static final ALL:Array<(feed:Dynamic, hero:Dynamic)->Void> = [
        (_, hero) -> for (amount in [1250, 1310, 1280]) hit(hero, amount, false),
        (feed, _) -> for (amount in [85, 90]) G.call("ui.hud.EffectsFeed", "displayDamage", feed, [amount * 1.0]),
        (_, hero) -> hit(hero, 4200, true),
        (feed, _) -> {
            // The game's own function needs a real heal.
            FeedDisplay.begin({kind: Received});
            G.call("ui.hud.EffectsFeed", "addLine", feed, ["+340"]);
        },
        (_, hero) -> G.staticCall("ui.comp.GameBeatDisplay", "displayById", ["Missed", G.field(hero, "position")]),
        (feed, _) -> G.call("ui.hud.EffectsFeed", "displayGameBeat", feed, ["DamageDodge"]),
        (feed, _) -> G.call("ui.hud.EffectsFeed", "enterCombat", feed),
        (_, hero) -> G.staticCall("ui.comp.HealDisplay", "display", [amountOf(560, false), G.field(hero, "position")]),
        (feed, _) -> G.call("ui.hud.EffectsFeed", "displayGameBeat", feed, ["BlockWellTimed"]),
        (_, hero) -> G.staticCall("ui.comp.ExpDisplay", "display", [120.0, G.field(hero, "position"), false]),
        (feed, _) -> G.call("ui.hud.EffectsFeed", "leaveCombat", feed)
    ];

    public static function count():Int return ALL.length;

    public static function show(index:Int, feed:Dynamic, hero:Dynamic):Void ALL[index](feed, hero);

    static function hit(hero:Dynamic, amount:Int, critical:Bool):Void
        G.staticCall("ui.comp.DamageDisplay", "display", [amountOf(amount, critical), G.field(hero, "position")]);

    static function amountOf(amount:Int, critical:Bool):Dynamic {
        var info = G.create("st.skill.DamageInfo", []);
        G.set(info, "amount", amount * 1.0);
        G.set(info, "critical", critical);
        return info;
    }
}
