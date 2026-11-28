package game;

/** A rectangle in game pixels (y down): x0, y0 is the top-left corner. Overlaps are physics queries (World). **/
class Box {
	public var x0:Float;
	public var y0:Float;
	public var x1:Float;
	public var y1:Float;

	public inline function new(x0:Float, y0:Float, x1:Float, y1:Float) {
		this.x0 = x0;
		this.y0 = y0;
		this.x1 = x1;
		this.y1 = y1;
	}

	public static inline function fromArray(values:Array<Float>):Box {
		return new Box(values[0], values[1], values[2], values[3]);
	}
}
