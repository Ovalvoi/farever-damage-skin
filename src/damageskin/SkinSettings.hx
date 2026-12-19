package damageskin;

typedef SkinConfig = {
    /** Hides all floating numbers and words, whichever style is selected. */
    var zenMode:Bool;
    /** Shows the game's own numbers and words instead. */
    var fareverDefault:Bool;
    var scale:Int;
    /** Steps above the target, see `TargetHeight.STEP`. */
    var height:Int;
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
    public static inline var MAX_HEIGHT = 20;
    static inline var MIN_SCALE = 50;
    static inline var MAX_SCALE = 200;

    public static function defaults():SkinConfig return {
        zenMode: false,
        fareverDefault: false,
        scale: 100,
        height: 3,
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
        fareverDefault: config.fareverDefault,
        scale: limit(config.scale, MIN_SCALE, MAX_SCALE),
        height: limit(config.height, 0, MAX_HEIGHT),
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
