package game;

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

	public inline function overlaps(other:Box):Bool {
		return x0 < other.x1 && x1 > other.x0 && y0 < other.y1 && y1 > other.y0;
	}
}
