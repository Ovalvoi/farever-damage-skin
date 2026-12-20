package damageskin;

import damageskin.NumberLayout.Placement;
import damageskin.SkinAtlas.TypeColors;

/** Writes the game's own words, in the player's language, with the letters of the atlas. */
class TextLayout {
    /** Height of a capital in UI units at 100% scale. */
    public static inline var HEIGHT = 24.0;
    // Relative to that height.
    static inline var LETTER_GAP = 0.08;
    static inline var WORD_GAP = 0.4;
    /** Every second letter hangs a little lower. */
    static inline var BOB = 0.045;
    static inline var LINE = 1.3;
    static inline var UNTINTED = 0xFFFFFF;

    /** Null when a letter is missing, so languages such as Japanese keep the game's font. */
    public static function line(atlas:SkinAtlas, text:String, colors:TypeColors, size:Float):Null<Array<Placement>> {
        var letters = plain(text), scale = size * HEIGHT / atlas.textBody;
        if (letters == "" || colors == null) return null;
        var rims:Array<Placement> = [], fills:Array<Placement> = [], fades:Array<Placement> = [];
        var x = 0.0, top = 0.0;
        for (i in 0...letters.length) {
            var char = letters.charAt(i);
            if (char == " ") {
                x += HEIGHT * size * WORD_GAP;
                continue;
            }
            var y = i % 2 == 1 ? HEIGHT * size * BOB : 0.0;
            var place = (layer:String, tint:Int) -> {
                var name = 'text/$layer/$char', glyph = atlas.get(name);
                return glyph == null ? null : {name: name, glyph: glyph, x: x - glyph.ox * scale, y: y - glyph.oy * scale, scale: scale, tint: tint};
            };
            var rim = place("rim", UNTINTED);
            if (rim == null) return null;
            rims.push(rim);
            fills.push(place("fill", colors.bottom));
            fades.push(place("fade", colors.top));
            top = Math.min(top, rim.y);
            x += rim.glyph.advance * scale + HEIGHT * size * LETTER_GAP;
        }
        if (rims.length == 0) return null;
        // All rims first, so that none covers the letter next to it.
        return NumberLayout.shift(rims.concat(fills).concat(fades), -rims[0].x, -top);
    }

    /** Room for one line, including its rims. */
    public static function lineHeight(size:Float):Float return HEIGHT * LINE * size;

    /** "+1200XP" is easier to read as "+1200 XP". */
    public static function experience(text:String, separators:Bool):String {
        var end = text.indexOf("+") + 1, start = end;
        while (end < text.length && NumberLayout.isDigit(text.charAt(end))) end++;
        if (end == start) return text;
        var digits = text.substring(start, end), name = StringTools.trim(text.substr(end));
        return text.substr(0, start) + (separators ? NumberLayout.group(digits) : digits) + " " + name;
    }

    /** Capitals without the game's markup, and with ordinary spaces and quotes. */
    static function plain(text:String):String {
        var out = new StringBuf(), isTag = false;
        for (i in 0...(text == null ? 0 : text.length)) {
            var char = text.charAt(i);
            if (char == "<") isTag = true;
            if (!isTag) out.add(switch (char.charCodeAt(0)) {
                // The kinds of space that French puts before an exclamation mark.
                case 0xA0 | 0x202F | 0x2009: " ";
                case 0x2019: "'";
                case 0xDF: "SS";
                default: char.toUpperCase();
            });
            if (char == ">") isTag = false;
        }
        return StringTools.trim(out.toString());
    }
}
