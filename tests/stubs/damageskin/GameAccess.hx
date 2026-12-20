package damageskin;

/** Records what the mod asks the game to do, using anonymous objects as game objects. */
class GameAccess {
    public static var updates:Array<Float->Void> = [];
    public static var failOn:String = "";
    public static var texturesLoaded = 0;
    /** Units in the game world by network id. */
    public static var units:Map<String, Dynamic> = [];

    /** The game's skill data by id. */
    public static var skills:Map<String, Dynamic> = [];

    /** The game's damage types by id. */
    public static var affinities:Map<String, Dynamic> = [];

    public static function reset():Void { updates = []; failOn = ""; units = []; skills = []; affinities = []; }

    public static function field(object:Dynamic, name:String):Dynamic
        return object == null ? null : Reflect.field(object, name);

    public static function set(object:Dynamic, name:String, value:Dynamic):Void Reflect.setField(object, name, value);

    public static function text(value:Dynamic):String return value == null ? "" : Std.string(value);

    public static function isA(object:Dynamic, type:String):Bool return field(object, "type") == type;

    public static function entity(id:Dynamic):Dynamic {
        if (failOn == "entity") throw "Simulated failure in entity";
        return id == null ? null : units[text(id)];
    }

    public static function record(sheet:String, id:String):Dynamic {
        if (failOn == sheet) throw "Simulated failure in " + sheet;
        return sheet == "affinity" ? affinities[id] : skills[id];
    }

    public static function items(list:Dynamic):Array<Dynamic> return list == null ? [] : list;

    public static function create(type:String, args:Array<Dynamic>):Dynamic return switch (type) {
        case "h2d.TileGroup": {type: type, tile: args[0], drawn: [], color: 0xFFFFFF};
        case "haxe.io.Bytes": {type: type, length: args[1]};
        default: throw "Unexpected type " + type;
    }

    public static function staticCall(type:String, name:String, args:Array<Dynamic>):Dynamic return switch (type + "." + name) {
        case "hxd.res.Any.fromBytes": {type: "resource", bytes: args[1]};
        case "h2d.Tile.fromTexture": {type: "tile", texture: args[0]};
        default: throw "Unexpected static call " + type + "." + name;
    }

    public static function call(type:String, name:String, object:Dynamic, ?args:Array<Dynamic>):Dynamic {
        if (name == failOn) throw "Simulated failure in " + name;
        switch (type + "." + name) {
            case "hxd.res.Any.toTexture": texturesLoaded++; return {type: "texture", disposed: false};
            case "h3d.mat.Texture.isDisposed": return object.disposed;
            case "h3d.mat.Texture.preventAutoDispose":
            case "h2d.Tile.sub": return {type: "tile", x: args[0], y: args[1], width: args[2], height: args[3]};
            case "h2d.TileGroup.addTransform": object.drawn.push({x: args[0], y: args[1], scale: args[2], tile: args[5], tint: object.color});
            case "h2d.TileGroup.setDefaultColor": object.color = args[0];
            case "h2d.Object.addChild": object.children.push(args[0]);
            case "h2d.Object.remove": object.gone = true;
            case "h2d.Flow.getProperties": return args[0].layout = {isAbsolute: false};
            case "h2d.FlowProperties.set_isAbsolute": object.isAbsolute = args[0];
            case "hl.types.ArrayObj.remove": (object : Array<Dynamic>).remove(args[0]);
            case "st.skill.DamageInfo.get_affinity": return object.affinity;
            case "h2d.Object.set_visible": object.visible = args[0];
            case "h2d.Object.setPosition": object.x = args[0]; object.y = args[1];
            case "h2d.Object.setScale": object.scaleX = object.scaleY = args[0];
            case "ui.UIElement.bindUpdate": updates.push(args[0]); args[0](0.0);
            default: throw "Unexpected call " + type + "." + name;
        }
        return null;
    }
}
