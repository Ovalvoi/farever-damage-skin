package damageskin;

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
    var scale:Int;
    /** Steps above the target, see `TargetHeight.STEP`. */
    var height:Int;
    /** Classic, or colors by the kind of damage. */
    var numberColors:String;
    /** Whether `numberColors` goes for critical hits too, instead of their own style. */
    var colorCriticals:Bool;
    var criticalStyle:String;
    var criticalLabel:Bool;
    var stackHits:Bool;
    var healing:Bool;
    var statusWords:Bool;
    var thousandsSeparators:Bool;
}

class SkinSettings {
    public static inline var CLASSIC = "Classic";
    public static inline var VIOLET = "Violet flame";
    public static inline var BY_TYPE = "Damage type";
    public static inline var BY_ELEMENT = "Element";
    public static inline var MAX_HEIGHT = 20;
    static inline var MIN_SCALE = 50;
    static inline var MAX_SCALE = 200;

    public static function defaults():SkinConfig return {
        zenMode: false,
        zenDamage: true,
        zenHealing: true,
        zenWords: true,
        zenFeed: true,
        zenExperience: false,
        zenTimers: true,
        fareverDefault: false,
        scale: 100,
        height: 3,
        numberColors: CLASSIC,
        colorCriticals: true,
        criticalStyle: CLASSIC,
        criticalLabel: false,
        stackHits: true,
        healing: true,
        statusWords: true,
        thousandsSeparators: false
    };

    /** Hand-edited files can hold anything, so return a copy within the supported range. */
    public static function normalize(config:SkinConfig):SkinConfig return {
        zenMode: config.zenMode,
        zenDamage: config.zenDamage,
        zenHealing: config.zenHealing,
        zenWords: config.zenWords,
        zenFeed: config.zenFeed,
        zenExperience: config.zenExperience,
        zenTimers: config.zenTimers,
        fareverDefault: config.fareverDefault,
        scale: limit(config.scale, MIN_SCALE, MAX_SCALE),
        height: limit(config.height, 0, MAX_HEIGHT),
        numberColors: [BY_TYPE, BY_ELEMENT].contains(config.numberColors) ? config.numberColors : CLASSIC,
        colorCriticals: config.colorCriticals,
        criticalStyle: config.criticalStyle == VIOLET ? VIOLET : CLASSIC,
        criticalLabel: config.criticalLabel,
        stackHits: config.stackHits,
        healing: config.healing,
        statusWords: config.statusWords,
        thousandsSeparators: config.thousandsSeparators
    };

    static function limit(value:Int, min:Int, max:Int):Int
        return value < min ? min : value > max ? max : value;
}
