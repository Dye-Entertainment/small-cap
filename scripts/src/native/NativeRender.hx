package native;

/** Small Cap's 2D renderer (src/render/renderer2d.h). Use render.Gfx instead. **/
@:native("smallcap.render")
extern class NativeRender {
	static function beginFrame(brightness:Float):Void;
	static function setCamera(x:Float, y:Float):Void;
	static function drawTileLayer(frame:Int):Void;
	/** `sprite` is a sprite name or id; flags: 1 flipX, 2 flipY, 4 screen space **/
	static function draw(sprite:Dynamic, x:Float, y:Float, flags:Int, scale:Float, flash:Float, r:Float, g:Float, b:Float, a:Float):Void;
	static function drawAnimation(animation:String, time:Float, x:Float, y:Float, flags:Int, scale:Float, flash:Float, r:Float, g:Float, b:Float,
		a:Float):Void;
	/** Sprite id shown `time` seconds into an animation, -1 when unknown **/
	static function animationFrame(animation:String, time:Float):Int;
	static function animationDuration(animation:String):Float;
	static function findSprite(name:String):Int;
	/**
		Sprites drawn between beginSorted and endSorted are drawn by their sort key, smallest
		first; equal keys keep their order. sortKey sets the key of the sprites after it.
	**/
	static function beginSorted():Void;
	static function sortKey(key:Float):Void;
	static function endSorted():Void;
	static function fillRect(x:Float, y:Float, w:Float, h:Float, r:Float, g:Float, b:Float, a:Float, screen:Bool):Void;
}
