package native;

/** Sound effects and music by name (src/audio/sound.h lists them). **/
@:native("smallcap.audio")
extern class NativeAudio {
	static function playSfx(name:String, volume:Float, pitch:Float):Void;
	/** "none" stops the music **/
	static function playMusic(name:String):Void;
}
