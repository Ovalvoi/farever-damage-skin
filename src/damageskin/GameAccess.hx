package damageskin;

import hlx.runtime.ResolvedMember;

/** Reflection into the game's own HashLink module. Game objects never become typed values here. */
class GameAccess {
    static var members:Map<String, ResolvedMember> = [];
    static var types:Map<String, Bool> = [];

    public static function field(object:Dynamic, name:String):Dynamic {
        if (object == null) return null;
        try return HlxRuntime.resolveField(object, name) catch (_:Dynamic) return null;
    }

    public static function set(object:Dynamic, name:String, value:Dynamic):Void {
        if (object != null) HlxRuntime.setField(object, name, value);
    }

    public static function text(value:Dynamic):String
        return value == null ? "" : Std.string(value);

    public static function isA(object:Dynamic, base:String):Bool {
        if (object == null) return false;
        var type = hl.Type.getDynamic(object);
        var key = type.getTypeName() + ":" + base;
        if (types.exists(key)) return types[key];
        var found = false;
        while (type != null && type.kind == HObj) {
            if (type.getTypeName() == base) { found = true; break; }
            type = type.getSuper();
        }
        types[key] = found;
        return found;
    }

    public static function call(type:String, name:String, object:Dynamic, ?args:Array<Dynamic>):Dynamic
        return HlxRuntime.callResolved(member(type, name, false), args == null ? [object] : [object].concat(args));

    public static function staticCall(type:String, name:String, args:Array<Dynamic>):Dynamic
        return HlxRuntime.callResolved(member(type, name, true), args);

    public static function create(type:String, args:Array<Dynamic>):Dynamic
        return HlxRuntime.constructInstanceByName(resolve(type), args.length, args);

    /** The game object behind a network id, or null when it is gone. */
    public static function entity(id:Dynamic):Dynamic {
        if (id == null) return null;
        var found:Dynamic = staticCall("hxbit._Weak.Weak_Impl_", "resolve", [id]);
        // The game returns an interface view, which hides the fields of the real object.
        return found != null && hl.Type.getDynamic(found).kind == HVirtual ? hl.Api.getVirtualValue(found) : found;
    }

    /** A record of the game's data, or null when there is none with this id. */
    public static function record(sheet:String, id:String):Dynamic {
        var index = field(HlxRuntime.resolveStaticField(resolve("Data"), sheet), "byId");
        return index == null ? null : call("haxe.ds.StringMap", "get", index, [id]);
    }

    /** The elements of a game array. */
    public static function items(list:Dynamic):Array<Dynamic> {
        if (list == null) return [];
        var length:Int = field(list, "length"), type = hl.Type.getDynamic(list).getTypeName();
        return [for (i in 0...length) call(type, "getDyn", list, [i])];
    }

    static function member(type:String, name:String, isStatic:Bool):ResolvedMember {
        var key = type + (isStatic ? "::" : ".") + name;
        if (members.exists(key)) return members[key];
        var found = isStatic ? HlxRuntime.resolveStaticMember(resolve(type), name) : HlxRuntime.resolveMember(resolve(type), name);
        if (found == null) throw "Game member unavailable: " + key;
        members[key] = found;
        return found;
    }

    static function resolve(type:String):hl.Bytes {
        var found = HlxRuntime.resolveType(type);
        if (found == null) throw "Game type unavailable: " + type;
        return found;
    }
}
