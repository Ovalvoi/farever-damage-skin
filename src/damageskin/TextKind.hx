package damageskin;

/** The texts with a look and place of their own. Each value starts the names of that kind's settings. */
enum abstract TextKind(String) to String {
    var Dealt = "dealt";
    /** Healing you give to others. */
    var Healed = "healed";
    var Taken = "taken";
    /** Healing you receive. */
    var Received = "received";
    /** MISS, GUARD, RESIST and why an effect did not work. */
    var TargetWords = "targetWords";
    /** Your own dodges and blocks. */
    var OwnWords = "ownWords";
    var Experience = "xp";
    /** Combat started and ended, and bonus seconds. */
    var Messages = "messages";

    public static final ALL:Array<TextKind> = [Dealt, Healed, Taken, Received, TargetWords, OwnWords, Experience, Messages];
}

/** The settings of one kind, ready for drawing. */
typedef TextStyle = {
    /** False shows the game's own text. */
    var on:Bool;
    /** 1 is the normal size. */
    var size:Float;
    /** Distance on screen from the kind's usual place, to the right and up. */
    var x:Float;
    var y:Float;
    /** From 0 to 1. */
    var opacity:Float;
    var seconds:Float;
    var stack:Bool;
}
