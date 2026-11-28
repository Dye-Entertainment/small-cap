package render;

import native.NativeRender;

/** Drawing in game pixels (240x160 screen, y down), sprites and animations by atlas name. **/
class Gfx {
	public static inline var NO_SPRITE = -1;
	static final DEFAULT = new DrawOptions();

	public static function beginFrame(brightness:Float):Void {
		NativeRender.beginFrame(brightness);
	}

	public static function drawTileLayer(frame:Int):Void {
		NativeRender.drawTileLayer(frame);
	}

	public static function draw(sprite:String, x:Float, y:Float, ?o:DrawOptions):Void {
		if (o == null)
			o = DEFAULT;
		NativeRender.draw(sprite, x, y, o.flags(), o.scale, o.flash, o.r, o.g, o.b, o.a);
	}

	public static function drawId(sprite:Int, x:Float, y:Float, ?o:DrawOptions):Void {
		if (o == null)
			o = DEFAULT;
		NativeRender.draw(sprite, x, y, o.flags(), o.scale, o.flash, o.r, o.g, o.b, o.a);
	}

	public static function drawAnimation(animation:String, time:Float, x:Float, y:Float, ?o:DrawOptions):Void {
		if (o == null)
			o = DEFAULT;
		NativeRender.drawAnimation(animation, time, x, y, o.flags(), o.scale, o.flash, o.r, o.g, o.b, o.a);
	}

	public static inline function find(name:String):Int {
		return NativeRender.findSprite(name);
	}

	public static inline function animationFrame(animation:String, time:Float):Int {
		return NativeRender.animationFrame(animation, time);
	}

	public static inline function animationDuration(animation:String):Float {
		return NativeRender.animationDuration(animation);
	}

	/** Sprites drawn until endSorted are drawn by their sort key (y of the feet), smallest first **/
	public static inline function beginSorted():Void {
		NativeRender.beginSorted();
	}

	public static inline function sortKey(key:Float):Void {
		NativeRender.sortKey(key);
	}

	public static inline function endSorted():Void {
		NativeRender.endSorted();
	}

	public static function fillRect(x:Float, y:Float, w:Float, h:Float, r:Float, g:Float, b:Float, a:Float, screen = true):Void {
		NativeRender.fillRect(x, y, w, h, r, g, b, a, screen);
	}
}
