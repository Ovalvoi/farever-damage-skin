package damageskin;

import damageskin.GameAccess as G;
import damageskin.SkinSettings.SkinConfig;
import hlx.runtime.Bus;
import hlx.runtime.HlxPrefixResult;
import hlx.runtime.ModConfig;

@:build(hlx.runtime.Mod.build())
class DamageSkinMod {
    @:hlx.config
    static var config:SkinConfig = SkinSettings.defaults();

    static function main():Void {
        // Loading drops settings it does not know, so read the old ones from the file itself.
        var saved:Dynamic = ModConfig.load(HlxRuntime.moduleName(), (null:Dynamic));
        config = SkinSettings.migrate(SkinSettings.normalize(config), saved);
        config.showExamples = false;
        config.save();
        Bus.subscribe("better-mod-settings/config-changed/" + HlxRuntime.moduleName(), (_:Dynamic) -> {
            config = SkinSettings.normalize(ModConfig.load(HlxRuntime.moduleName(), config));
        });
    }

    /** Runs a part of the skin. When it fails, the game's own text stays. */
    static function safely(draw:Void->Void):Void try draw() catch (error:Dynamic) SkinDisplay.report(error);

    static inline function now():Float return haxe.Timer.stamp();

    // ---- Numbers and words on targets

    /** The unit the game is creating texts for right now. Words do not know their target themselves. */
    static var target:Dynamic = null;
    /** The hit the game is showing right now. The feed is only told its amount. */
    static var hit:Dynamic = null;

    @:hlx.prefix(ent.Unit.rpcDisplayDamage__impl)
    static function beforeHit(instance:Dynamic, info:Dynamic):HlxPrefixResult<Void> {
        target = instance;
        hit = info;
        return Continue;
    }

    @:hlx.postfix(ent.Unit.rpcDisplayDamage__impl)
    static function afterHit(instance:Dynamic, info:Dynamic, result:Void):Void target = hit = null;

    @:hlx.prefix(ent.Unit.playGameBeatFeedback)
    static function beforeBeat(instance:Dynamic, beat:Dynamic):HlxPrefixResult<Void> {
        target = instance;
        return Continue;
    }

    @:hlx.postfix(ent.Unit.playGameBeatFeedback)
    static function afterBeat(instance:Dynamic, beat:Dynamic, result:Void):Void target = null;

    /** Every floating text in the world runs this first. */
    @:hlx.postfix(ui.comp.UnitEffectDisplay.init)
    static function afterFloatingInit(instance:Dynamic, result:Void):Void
        safely(() -> ZenMode.floating(instance, config));

    @:hlx.postfix(ui.comp.DamageDisplay.init)
    static function afterDamageInit(instance:Dynamic, result:Void):Void {
        // HealDisplay runs this initializer first and then finishes its own.
        if (!G.isA(instance, "ui.comp.HealDisplay")) safely(() -> SkinDisplay.number(instance, config, false, now(), target));
    }

    @:hlx.postfix(ui.comp.HealDisplay.init)
    static function afterHealInit(instance:Dynamic, result:Void):Void
        safely(() -> SkinDisplay.number(instance, config, true, now(), target));

    @:hlx.postfix(ui.comp.GameBeatDisplay.init)
    static function afterWordInit(instance:Dynamic, result:Void):Void
        safely(() -> SkinDisplay.word(instance, config, target, now()));

    @:hlx.postfix(ui.comp.StatusEffectDisplay.init)
    static function afterReasonInit(instance:Dynamic, result:Void):Void
        safely(() -> SkinDisplay.reason(instance, config, now()));

    @:hlx.postfix(ui.comp.NotifyDisplay.init)
    static function afterTimerInit(instance:Dynamic, result:Void):Void
        safely(() -> SkinDisplay.timer(instance, config, now()));

    /** Where the next experience appears. Several gains in one place stack. */
    static var experiencePlace = "";

    @:hlx.prefix(ui.comp.ExpDisplay.display)
    static function beforeExperience(amount:Float, position:Dynamic, rested:Bool):HlxPrefixResult<Dynamic> {
        safely(() -> experiencePlace = G.text(G.field(position, "x")) + "," + G.text(G.field(position, "y")));
        return Continue;
    }

    @:hlx.postfix(ui.comp.ExpDisplay.init)
    static function afterExperienceInit(instance:Dynamic, result:Void):Void
        safely(() -> SkinDisplay.experience(instance, config, experiencePlace, now()));

    // ---- The feed next to your own character

    @:hlx.prefix(ui.hud.EffectsFeed.displayDamage)
    static function beforeDamageTaken(instance:Dynamic, amount:Float):HlxPrefixResult<Void> {
        FeedDisplay.begin({kind: Taken, hit: hit});
        return Continue;
    }

    @:hlx.postfix(ui.hud.EffectsFeed.displayDamage)
    static function afterDamageTaken(instance:Dynamic, amount:Float, result:Void):Void FeedDisplay.end();

    @:hlx.prefix(ui.hud.EffectsFeed.displayHeal)
    static function beforeHealingReceived(instance:Dynamic, heal:Dynamic):HlxPrefixResult<Void> {
        FeedDisplay.begin({kind: Received, hit: heal});
        return Continue;
    }

    @:hlx.postfix(ui.hud.EffectsFeed.displayHeal)
    static function afterHealingReceived(instance:Dynamic, heal:Dynamic, result:Void):Void FeedDisplay.end();

    @:hlx.prefix(ui.hud.EffectsFeed.displayGameBeat)
    static function beforeOwnWord(instance:Dynamic, beat:String):HlxPrefixResult<Void> {
        FeedDisplay.beginWord(beat);
        return Continue;
    }

    @:hlx.postfix(ui.hud.EffectsFeed.displayGameBeat)
    static function afterOwnWord(instance:Dynamic, beat:String, result:Void):Void FeedDisplay.end();

    @:hlx.prefix(ui.hud.EffectsFeed.enterCombat)
    static function beforeCombat(instance:Dynamic):HlxPrefixResult<Void> {
        FeedDisplay.begin({kind: Messages, color: "started"});
        return Continue;
    }

    @:hlx.postfix(ui.hud.EffectsFeed.enterCombat)
    static function afterCombat(instance:Dynamic, result:Void):Void FeedDisplay.end();

    @:hlx.prefix(ui.hud.EffectsFeed.leaveCombat)
    static function beforePeace(instance:Dynamic):HlxPrefixResult<Void> {
        FeedDisplay.begin({kind: Messages, color: "ended"});
        return Continue;
    }

    @:hlx.postfix(ui.hud.EffectsFeed.leaveCombat)
    static function afterPeace(instance:Dynamic, result:Void):Void FeedDisplay.end();

    @:hlx.postfix(ui.hud.EffectsFeed.addLine)
    static function afterFeedLine(instance:Dynamic, text:String, result:Dynamic):Dynamic {
        safely(() -> ZenMode.feed(result, config));
        safely(() -> FeedDisplay.line(instance, result, text, config, now()));
        return result;
    }

    // ---- Examples

    static var examples:Examples = null;

    /** Runs every frame while you are in the world. */
    @:hlx.postfix(ui.hud.EffectsFeed.updateLines)
    static function afterFeedUpdate(instance:Dynamic, dt:Float, result:Void):Void {
        if (!config.showExamples) {
            examples = null;
            return;
        }
        if (examples == null) examples = new Examples(ExampleTexts.count());
        var index = examples.tick(dt);
        if (index != null) safely(() -> showExample(index, instance));
        if (!examples.isOver()) return;
        config.showExamples = false;
        config.save();
    }

    static function showExample(index:Int, feed:Dynamic):Void {
        target = G.call("ui.BaseElement", "get_myHero", feed);
        try if (target != null) ExampleTexts.show(index, feed, target) catch (error:Dynamic) SkinDisplay.report(error);
        target = null;
        FeedDisplay.end();
    }
}
