package damageskin;

typedef Glyph = {
    var x:Int;
    var y:Int;
    var w:Int;
    var h:Int;
    /** Fill's left edge and baseline, measured from the sprite's top left corner. */
    var ox:Int;
    var oy:Int;
    var advance:Float;
}

/** Sprite metrics written by art/build.py. */
class SkinAtlas {
    public final body:Float;
    final glyphs:Map<String, Glyph> = [];

    public function new(json:String) {
        var data:Dynamic = haxe.Json.parse(json);
        body = data.body;
        for (name in Reflect.fields(data.glyphs)) glyphs[name] = Reflect.field(data.glyphs, name);
    }

    public inline function get(name:String):Null<Glyph> return glyphs[name];

    public function names():Array<String> return [for (name in glyphs.keys()) name];
}
