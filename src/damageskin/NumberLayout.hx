package damageskin;

import damageskin.SkinAtlas.Glyph;
import damageskin.SkinAtlas.TypeColors;

typedef Placement = {name:String, glyph:Glyph, x:Float, y:Float, scale:Float, tint:Int};
/** With `colors`, the digits are drawn in those instead of with the sprites of `set`. */
typedef NumberOptions = {set:String, scale:Float, burst:Bool, label:Bool, ?colors:TypeColors};
private typedef Layer = {set:String, tint:Int};

/** Turns a number into overlapping sprites: big first digit, then every second digit hanging a little lower. A plus or minus may come first. */
class NumberLayout {
    /** Height of an ordinary digit in UI units at 100% scale. */
    public static inline var DIGIT_HEIGHT = 30.0;
    public static inline var CRITICAL_SCALE = 1.25;
    // All relative to the digit height.
    /** Negative: each digit and its rims cover the edge of the digit before it. */
    static inline var SPACING = -0.1;
    /** Separators are too small to be covered and stay readable with a gap. */
    static inline var SEPARATOR_SPACING = 0.1;
    static inline var DROP = 0.1;
    /** Words are a little taller than digits. */
    public static inline var WORD_SCALE = 1.3;
    static inline var LABEL_SCALE = 0.62;
    static inline var BURST = "burst";
    static inline var BURST_X = -0.12;
    static inline var BURST_Y = 0.68;
    /** Leaves a sprite as it was drawn. */
    static inline var UNTINTED = 0xFFFFFF;

    /** Digits in drawing order, or null when the text has something the atlas cannot draw. */
    public static function number(atlas:SkinAtlas, text:String, options:NumberOptions):Null<Array<Placement>> {
        if (text == null || text == "") return null;
        var scale = options.scale * DIGIT_HEIGHT / atlas.body;
        var drop = atlas.body * DROP * scale;
        var layers = layersOf(options), digits:Array<Placement> = [], x = 0.0, right = 0.0;
        var start = text.charAt(0) == "-" || text.charAt(0) == "+" ? 1 : 0;
        for (i in 0...text.length) {
            var char = text.charAt(i);
            var lower = i > start && (i - start) % 2 == 1 ? drop : 0.0;
            for (layer in layers) {
                var name = layer.set + (i == start ? "/big/" : "/") + char;
                var glyph = atlas.get(name);
                if (glyph == null) return null;
                digits.push({name: name, glyph: glyph, x: x - glyph.ox * scale, y: lower - glyph.oy * scale, scale: scale, tint: layer.tint});
                right = x + glyph.advance * scale;
            }
            var tight = isDigit(char) && (i + 1 == text.length || isDigit(text.charAt(i + 1)));
            x = right + atlas.body * scale * (tight ? SPACING : SEPARATOR_SPACING);
        }
        var first = digits[0];
        var behind = options.burst ? single(atlas, BURST, scale,
            x -> first.x + first.glyph.ox * scale + atlas.body * BURST_X * scale, -atlas.body * BURST_Y * scale) : [];
        var label = options.label ? single(atlas, "word/critical", scale * LABEL_SCALE,
            width -> (right - width) / 2, top(digits)) : [];
        // Flow containers measure from their origin, so the digits start there.
        // The burst may hang out to the left without pushing the number aside.
        return shift(behind.concat(digits).concat(label), -first.x, -Math.min(top(digits), label.length == 0 ? 0 : label[0].y));
    }

    /** A colored digit is its rims, the fill in the bottom color, and the top color fading out over that. */
    static function layersOf(options:NumberOptions):Array<Layer> {
        var colors = options.colors;
        if (colors == null) return [{set: options.set, tint: UNTINTED}];
        return [{set: "rim", tint: UNTINTED}, {set: "fill", tint: colors.bottom}, {set: "fade", tint: colors.top}];
    }

    public static function word(atlas:SkinAtlas, name:String, scale:Float):Null<Array<Placement>> {
        var placed = single(atlas, "word/" + name, scale * WORD_SCALE * DIGIT_HEIGHT / atlas.body, _ -> 0.0, 0);
        return placed.length == 0 ? null : shift(placed, -placed[0].x, -placed[0].y);
    }

    /** Insert separators into the whole part only; decimals stay as the game wrote them. */
    public static function group(text:String):String {
        var dot = text.indexOf("."), whole = dot < 0 ? text : text.substr(0, dot);
        var out = "";
        for (i in 0...whole.length) {
            if (i > 0 && (whole.length - i) % 3 == 0) out += ",";
            out += whole.charAt(i);
        }
        return dot < 0 ? out : out + text.substr(dot);
    }

    public static inline function isDigit(char:String):Bool return char >= "0" && char <= "9";

    static function single(atlas:SkinAtlas, name:String, scale:Float, left:Float->Float, baseline:Float):Array<Placement> {
        var glyph = atlas.get(name);
        if (glyph == null) return [];
        return [{name: name, glyph: glyph, x: left(glyph.w * scale) - glyph.ox * scale, y: baseline - glyph.oy * scale, scale: scale, tint: UNTINTED}];
    }

    static function top(placements:Array<Placement>):Float {
        var y = Math.POSITIVE_INFINITY;
        for (p in placements) y = Math.min(y, p.y);
        return y;
    }

    /** Width of the number or word itself. The burst hangs out of it. */
    public static function width(placements:Array<Placement>):Float {
        var right = 0.0;
        for (p in placements) if (p.name != BURST) right = Math.max(right, p.x + p.glyph.w * p.scale);
        return right;
    }

    public static function shift(placements:Array<Placement>, dx:Float, dy:Float):Array<Placement>
        return [for (p in placements) {name: p.name, glyph: p.glyph, x: p.x + dx, y: p.y + dy, scale: p.scale, tint: p.tint}];
}
