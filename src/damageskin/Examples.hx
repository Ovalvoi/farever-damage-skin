package damageskin;

/** Decides when to show which example, so the effect of the settings can be seen without a fight. */
class Examples {
    /** Seconds between two examples. Each round shows all of them. */
    public static inline var PAUSE = 0.6;
    /** Forgotten examples must not run forever. */
    public static inline var SECONDS = 60.0;

    final count:Int;
    var time = 0.0;
    var shown = 0;

    public function new(count:Int) this.count = count;

    public function isOver():Bool return time >= SECONDS;

    /** The example to show now, or null. Call every frame. */
    public function tick(dt:Float):Null<Int> {
        time += dt;
        if (isOver() || time < shown * PAUSE) return null;
        return shown++ % count;
    }
}
