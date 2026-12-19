package damageskin;

import damageskin.GameAccess as G;

/** The embedded atlas as one game texture, with a cached tile per sprite. */
class SkinTexture {
    static var atlas:SkinAtlas;
    static var texture:Dynamic;
    static var sheet:Dynamic;
    static var failed = false;
    static var tiles:Map<String, Dynamic> = [];

    public static function metrics():SkinAtlas {
        if (atlas == null) {
            var json = haxe.Resource.getString("damage-skin/atlas.json");
            if (json == null) throw "Embedded damage skin metrics are missing";
            atlas = new SkinAtlas(json);
        }
        return atlas;
    }

    /** Tile covering the whole atlas; every digit of a number is drawn from it in one batch. */
    public static function whole():Dynamic {
        // Decoding again on every hit would stall the game without ever succeeding.
        if (failed) throw "Damage skin atlas is unavailable";
        if (texture == null || G.call("h3d.mat.Texture", "isDisposed", texture) == true) {
            failed = true;
            load();
            failed = false;
        }
        return sheet;
    }

    /** `parent` is the current whole() tile, so a number checks the texture only once. */
    public static function tile(parent:Dynamic, name:String):Dynamic {
        if (tiles.exists(name)) return tiles[name];
        var glyph = metrics().get(name);
        var made = G.call("h2d.Tile", "sub", parent,
            [glyph.x * 1.0, glyph.y * 1.0, glyph.w * 1.0, glyph.h * 1.0, null, null]);
        tiles[name] = made;
        return made;
    }

    static function load():Void {
        var bytes = haxe.Resource.getBytes("damage-skin/atlas.png");
        if (bytes == null) throw "Embedded damage skin atlas is missing";
        #if hl
        var raw:hl.Bytes = @:privateAccess bytes.b;
        #else
        var raw = bytes.getData();
        #end
        // The game has its own haxe.io.Bytes type; wrap the same memory in it.
        var native = G.create("haxe.io.Bytes", [raw, bytes.length]);
        var resource = G.staticCall("hxd.res.Any", "fromBytes", ["damage-skin.png", native]);
        var loaded = G.call("hxd.res.Any", "toTexture", resource);
        G.call("h3d.mat.Texture", "preventAutoDispose", loaded);
        sheet = G.staticCall("h2d.Tile", "fromTexture", [loaded]);
        tiles = [];
        texture = loaded;
    }
}
