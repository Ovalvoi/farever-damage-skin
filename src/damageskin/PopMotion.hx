package damageskin;

/** Appear at full size, rise at a constant speed, stay solid for the first half and fade during the second. */
class PopMotion {
    /** Distances are relative to the digit height, also for words. */
    static inline var RISE = 1.33;
    static inline var START = 0.4;
    /** The rims reach further than this, so each line covers the top of the one below. */
    static inline var PITCH = 1.0;
    static inline var LABEL_PITCH = 0.65;
    /** The lines of a cluster are never perfectly aligned. */
    static final SWAY = [0.0, 0.25, -0.2, 0.1, -0.1];

    /** Negative times are before the line appears. */
    public static function alpha(time:Float, seconds:Float):Float {
        if (time < 0 || time >= seconds) return 0;
        var solid = seconds / 2;
        return time <= solid ? 1 : (seconds - time) / (seconds - solid);
    }

    /** Vertical position after a whole cluster has been rising for `time`. */
    public static function rise(time:Float, scale:Float):Float
        return -(START + RISE * time) * NumberLayout.DIGIT_HEIGHT * scale;

    public static function lineHeight(scale:Float, labelled:Bool):Float
        return (PITCH + (labelled ? LABEL_PITCH : 0)) * NumberLayout.DIGIT_HEIGHT * scale;

    public static function sway(row:Int, scale:Float):Float
        return SWAY[row % SWAY.length] * NumberLayout.DIGIT_HEIGHT * scale;
}
