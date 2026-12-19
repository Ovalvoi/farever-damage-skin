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
        config = SkinSettings.normalize(config);
        config.save();
        Bus.subscribe("better-mod-settings/config-changed/" + HlxRuntime.moduleName(), (_:Dynamic) -> {
            config = SkinSettings.normalize(ModConfig.load(HlxRuntime.moduleName(), config));
        });
    }

    /** The unit whose words the game is creating right now. A word itself does not know its target. */
    static var wordTarget:Dynamic = null;

    @:hlx.prefix(ent.Unit.rpcDisplayDamage__impl)
    static function beforeHit(instance:Dynamic, info:Dynamic):HlxPrefixResult<Void> {
        wordTarget = instance;
        return Continue;
    }

    @:hlx.postfix(ent.Unit.rpcDisplayDamage__impl)
    static function afterHit(instance:Dynamic, info:Dynamic, result:Void):Void wordTarget = null;

    @:hlx.prefix(ent.Unit.playGameBeatFeedback)
    static function beforeBeat(instance:Dynamic, beat:Dynamic):HlxPrefixResult<Void> {
        wordTarget = instance;
        return Continue;
    }

    @:hlx.postfix(ent.Unit.playGameBeatFeedback)
    static function afterBeat(instance:Dynamic, beat:Dynamic, result:Void):Void wordTarget = null;

    /** Every floating text in the world runs this first. */
    @:hlx.postfix(ui.comp.UnitEffectDisplay.init)
    static function afterFloatingInit(instance:Dynamic, result:Void):Void {
        try ZenMode.floating(instance, config) catch (error:Dynamic) SkinDisplay.report(error);
    }

    @:hlx.postfix(ui.hud.EffectsFeed.addLine)
    static function afterFeedLine(instance:Dynamic, text:String, result:Dynamic):Dynamic {
        try ZenMode.feed(result, config) catch (error:Dynamic) SkinDisplay.report(error);
        return result;
    }

    @:hlx.postfix(ui.comp.DamageDisplay.init)
    static function afterDamageInit(instance:Dynamic, result:Void):Void {
        // HealDisplay runs this initializer first and then finishes its own.
        if (!G.isA(instance, "ui.comp.HealDisplay")) number(instance, false);
    }

    @:hlx.postfix(ui.comp.HealDisplay.init)
    static function afterHealInit(instance:Dynamic, result:Void):Void number(instance, true);

    @:hlx.postfix(ui.comp.GameBeatDisplay.init)
    static function afterWordInit(instance:Dynamic, result:Void):Void {
        try SkinDisplay.word(instance, config, wordTarget) catch (error:Dynamic) SkinDisplay.report(error);
    }

    static function number(display:Dynamic, healing:Bool):Void {
        try SkinDisplay.number(display, config, healing, haxe.Timer.stamp()) catch (error:Dynamic) SkinDisplay.report(error);
    }
}
