package damageskin;

/** `wait` is the time until the line appears, `lift` the height of the lines below it, and `drift` how long the cluster has been rising by then. */
typedef StackLine = {row:Int, wait:Float, lift:Float, drift:Float};
/** `hit` is when the newest hit landed, `last` when its line appears. */
typedef Cluster = {start:Float, hit:Float, last:Float, rows:Int, lift:Float};

/**
 * Hits that land together form a cluster: its lines appear one after another from the bottom up.
 * The next attack starts at the bottom again, in front of the old lines.
 */
class HitStack {
    /** Time between two lines of a cluster. */
    public static inline var DELAY = 0.12;
    /** A longer pause between hits starts a new cluster. */
    public static inline var GAP = 0.3;
    /** Hits that come faster than `DELAY` for a long time must not lag behind the fight. */
    public static inline var MAX_WAIT = 1.0;
    public static inline var ROWS = 10;
    static inline var MAX_TARGETS = 64;

    final clusters:Map<String, Cluster> = [];
    var count = 0;

    public function new() {}

    /** `height` is the room this line needs before the next one, `seconds` how long a line stays. */
    public function take(target:String, now:Float, height:Float, seconds:Float):StackLine {
        var old = clusters[target];
        if (old == null) {
            if (count >= MAX_TARGETS) prune(now);
            count++;
        }
        var recent = old != null && isRecent(old, now);
        var show = recent ? Math.max(now, Math.min(old.last + DELAY, now + MAX_WAIT)) : now;
        // Once the first line is gone, the column has drifted too far from its target.
        var joins = recent && old.rows < ROWS && show - old.start < seconds;
        var start = joins ? old.start : show;
        var row = joins ? old.rows : 0, lift = joins ? old.lift : 0.0;
        clusters[target] = {start: start, hit: now, last: show, rows: row + 1, lift: lift + height};
        return {row: row, wait: show - now, lift: lift, drift: show - start};
    }

    public function size():Int return count;

    // A clock that jumped backwards must not hold back new lines.
    static inline function isRecent(cluster:Cluster, now:Float):Bool
        return now >= cluster.hit && now - cluster.hit <= GAP;

    function prune(now:Float):Void {
        for (key in [for (key in clusters.keys()) key])
            if (!isRecent(clusters[key], now)) {
                clusters.remove(key);
                count--;
            }
    }
}
