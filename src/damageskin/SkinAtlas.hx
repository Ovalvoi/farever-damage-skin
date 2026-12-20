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

/** Colors of a number, from the top of its digits to the bottom. */
typedef TypeColors = {var top:Int; var bottom:Int;}

/** Sprite metrics and damage type colors written by art/build.py. */
class SkinAtlas {
    public final body:Float;
    /** Height of a capital among the letters. */
    public final textBody:Float;
    final glyphs:Map<String, Glyph> = [];
    final types:Map<String, TypeColors> = [];
    final texts:Map<String, TypeColors> = [];

    public function new(json:String) {
        var data:Dynamic = haxe.Json.parse(json);
        body = data.body;
        textBody = data.textBody;
        for (name in Reflect.fields(data.glyphs)) glyphs[name] = Reflect.field(data.glyphs, name);
        for (name in Reflect.fields(data.types)) types[name] = Reflect.field(data.types, name);
        for (name in Reflect.fields(data.texts)) texts[name] = Reflect.field(data.texts, name);
    }

    public inline function get(name:String):Null<Glyph> return glyphs[name];

    /** Null for a damage type without colors of its own. */
    public inline function colors(type:String):Null<TypeColors> return types[type];

    /** Colors that art/build.py gives to a message, such as "started". */
    public inline function textColors(name:String):Null<TypeColors> return texts[name];

    public function names():Array<String> return [for (name in glyphs.keys()) name];
}
