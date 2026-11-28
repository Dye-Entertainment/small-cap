package game;

import native.NativeAudio;

/** Sound effects and music; names match src/audio/sound.cpp **/
class Sfx {
	public static inline function play(name:String, volume = 1.0, pitch = 1.0):Void {
		NativeAudio.playSfx(name, volume, pitch);
	}

	public static inline function music(name:String):Void {
		NativeAudio.playMusic(name);
	}
}
