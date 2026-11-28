package native;

/** The view onto the area (src/game/camera.h): its top-left corner in pixels. **/
@:native("smallcap.camera")
extern class NativeCamera {
	/** Moves the view there, ending any scroll **/
	static function set(x:Float, y:Float):Void;
	/** Centres the view on the point, kept inside the map **/
	static function follow(x:Float, y:Float):Void;
	/** Slides to (x, y) over `duration` seconds, easing in and out **/
	static function scrollTo(x:Float, y:Float, duration:Float):Void;
	/** Advances the scroll and the shake **/
	static function update(deltaTime:Float):Void;
	static function isScrolling():Bool;
	/** Shakes for `seconds` **/
	static function shake(seconds:Float):Void;
	static function x():Float;
	static function y():Float;
	/** How far right the view can go inside the map **/
	static function maxX():Float;
	/** Points the renderer at the view, with the shake for this tick **/
	static function apply(tick:Int):Void;
}
