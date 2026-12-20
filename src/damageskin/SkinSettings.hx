package damageskin;

import damageskin.TextKind.TextStyle;

/** Each `TextKind` adds seven more fields, see `SkinSettings.KIND_DEFAULTS`. Read those with `SkinSettings.style`. */
typedef SkinConfig = {
    /** Hides the floating numbers and words chosen below, whichever style is selected. */
    var zenMode:Bool;
    var zenDamage:Bool;
    var zenHealing:Bool;
    var zenWords:Bool;
    /** The lines next to your own character. */
    var zenFeed:Bool;
    var zenExperience:Bool;
    /** Seconds gained in timed events. */
    var zenTimers:Bool;
    /** Shows the game's own numbers and words instead. */
    var fareverDefault:Bool;
    /** Size of everything, in percent. Each kind has its own size on top of this. */
    var scale:Float;
    /** Classic, or colors by the kind of damage. */
    var numberColors:String;
    /** Whether `numberColors` goes for critical hits too, instead of their own style. */
    var colorCriticals:Bool;
    var criticalStyle:String;
    var criticalLabel:Bool;
    /** Colors of the damage you take. */
    var takenColors:String;
    var thousandsSeparators:Bool;
    /** Repeats one of each text for a while, to see the effect of the settings. */
    var showExamples:Bool;
}

class SkinSettings {
    public static inline var CLASSIC = "Classic";
    public static inline var VIOLET_FLAME = "Violet flame";
    public static inline var BY_TYPE = "Damage type";
    public static inline var BY_ELEMENT = "Element";
    public static inline var RED = "Red";
    public static inline var VIOLET = "Violet";

    /** The first choice is the fallback for anything else. */
    public static final CHOICES = [
        "numberColors" => [CLASSIC, BY_TYPE, BY_ELEMENT],
        "criticalStyle" => [CLASSIC, VIOLET_FLAME],
        "takenColors" => [RED, VIOLET, BY_TYPE, BY_ELEMENT]
    ];

    static final SIZE_RANGE = {min: 50.0, max: 200.0};
    /** Allowed values by setting, or by the part of the name that all kinds share. */
    static final RANGES = [
        "scale" => SIZE_RANGE,
        "Size" => SIZE_RANGE,
        "X" => {min: -600.0, max: 600.0},
        "Y" => {min: -400.0, max: 400.0},
        "Opacity" => {min: 10.0, max: 100.0},
        "Seconds" => {min: 0.5, max: 3.0}
    ];

    /** What the settings of a kind are called after its name, such as `dealtSize`. */
    static final KIND_DEFAULTS:Array<{name:String, value:Dynamic}> = [
        {name: "On", value: true}, {name: "Size", value: 100}, {name: "X", value: 0}, {name: "Y", value: 0},
        {name: "Opacity", value: 100}, {name: "Seconds", value: 1}, {name: "Stack", value: true}
    ];
    /** Texts that take longer to read. */
    static final LONGER:Map<String, Float> = ["ownWords" => 1.2, "xp" => 1.5, "messages" => 1.5];

    /** One step of the height setting in versions before 2.0, and its default. */
    static inline var OLD_STEP = 15.0;
    static inline var OLD_HEIGHT = 3.0;

    public static function defaults():SkinConfig {
        var general = {
            zenMode: false,
            zenDamage: true,
            zenHealing: true,
            zenWords: true,
            zenFeed: true,
            zenExperience: false,
            zenTimers: true,
            fareverDefault: false,
            scale: 100,
            numberColors: CLASSIC,
            colorCriticals: true,
            criticalStyle: CLASSIC,
            criticalLabel: false,
            takenColors: RED,
            thousandsSeparators: false,
            showExamples: false
        };
        var all:Dynamic = {};
        for (field in Reflect.fields(general)) Reflect.setField(all, field, Reflect.field(general, field));
        for (kind in TextKind.ALL) for (setting in KIND_DEFAULTS) {
            var longer = setting.name == "Seconds" ? LONGER[kind] : null;
            Reflect.setField(all, kind + setting.name, longer == null ? setting.value : longer);
        }
        return all;
    }

    /** Hand-edited files can hold anything, so return a copy with only supported values. */
    public static function normalize(config:SkinConfig):SkinConfig {
        var base = defaults(), valid:Dynamic = {};
        for (field in Reflect.fields(base))
            Reflect.setField(valid, field, supported(field, Reflect.field(config, field), Reflect.field(base, field)));
        return valid;
    }

    static function supported(field:String, value:Dynamic, fallback:Dynamic):Dynamic {
        if (Std.isOfType(fallback, Bool)) return Std.isOfType(value, Bool) ? value : fallback;
        var choices = CHOICES[field];
        if (choices != null) return choices.contains(text(value)) ? value : choices[0];
        var range = rangeOf(field);
        return Math.max(range.min, Math.min(range.max, number(value, number(fallback, 0))));
    }

    static function rangeOf(field:String):{min:Float, max:Float} {
        for (name => range in RANGES) if (StringTools.endsWith(field, name)) return range;
        throw "Setting without a range: " + field;
    }

    /** Keeps the choices made in versions before 2.0, which had fewer settings. `saved` is the file as it was. */
    public static function migrate(config:SkinConfig, saved:Dynamic):SkinConfig {
        if (saved == null || Reflect.hasField(saved, "dealtOn")) return config;
        var kept:Dynamic = normalize(config);
        var lift = (number(Reflect.field(saved, "height"), OLD_HEIGHT) - OLD_HEIGHT) * OLD_STEP;
        for (kind in [TextKind.Dealt, TextKind.Healed, TextKind.TargetWords]) Reflect.setField(kept, kind + "Y", lift);
        for (kind in [TextKind.Dealt, TextKind.Healed]) keep(kept, kind + "Stack", Reflect.field(saved, "stackHits"));
        keep(kept, TextKind.Healed + "On", Reflect.field(saved, "healing"));
        keep(kept, TextKind.TargetWords + "On", Reflect.field(saved, "statusWords"));
        return normalize(kept);
    }

    static function keep(config:Dynamic, field:String, old:Dynamic):Void
        if (Std.isOfType(old, Bool)) Reflect.setField(config, field, old);

    /** Call with a normalized config. */
    public static function style(config:SkinConfig, kind:TextKind):TextStyle {
        var read = (name:String) -> number(Reflect.field(config, kind + name), 0);
        return {
            on: !config.fareverDefault && Reflect.field(config, kind + "On") == true,
            size: config.scale / 100 * read("Size") / 100,
            x: read("X"),
            y: read("Y"),
            opacity: read("Opacity") / 100,
            seconds: read("Seconds"),
            stack: Reflect.field(config, kind + "Stack") == true
        };
    }

    // These take parameters, because HashLink converts a local variable before its type can be checked.

    static function number(value:Dynamic, fallback:Float):Float return Std.isOfType(value, Float) ? value : fallback;

    static function text(value:Dynamic):String return Std.isOfType(value, String) ? value : "";
}
