package native;

/** The story flags, kept in C++ (src/game/story_flags.h): they survive a hot reload. **/
@:native("smallcap.flags")
extern class NativeFlags {
	static function set(flag:String):Void;
	static function has(flag:String):Bool;
	static function clear():Void;
	/** "a&!b": flag a set and flag b not set; empty conditions hold **/
	static function check(condition:String):Bool;
}
