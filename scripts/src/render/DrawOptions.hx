package render;

class DrawOptions {
	public var flipX = false;
	public var flipY = false;
	public var scale = 1.0;
	public var r = 1.0;
	public var g = 1.0;
	public var b = 1.0;
	public var a = 1.0;
	public var flash = 0.0;
	/** Screen-space draws ignore the camera **/
	public var screen = false;

	public function new() {}

	public static function shadow():DrawOptions {
		var o = new DrawOptions();
		o.r = 0.0;
		o.g = 0.0;
		o.b = 0.0;
		o.a = 0.45;
		return o;
	}

	public inline function flags():Int {
		return (flipX ? 1 : 0) | (flipY ? 2 : 0) | (screen ? 4 : 0);
	}
}
