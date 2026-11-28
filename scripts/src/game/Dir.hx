package game;

enum abstract Dir(Int) from Int to Int {
	var Down = 0;
	var Up = 1;
	var Left = 2;
	var Right = 3;

	public inline function dx():Float {
		return this == 2 ? -1.0 : (this == 3 ? 1.0 : 0.0);
	}

	public inline function dy():Float {
		return this == 1 ? -1.0 : (this == 0 ? 1.0 : 0.0);
	}

	/** Part of sprite and animation names: "down", "up", or "right" (left is right mirrored) **/
	public inline function spriteName():String {
		return this == 1 ? "up" : (this == 0 ? "down" : "right");
	}

	public static function toward(dx:Float, dy:Float):Dir {
		if (Math.abs(dx) > Math.abs(dy)) {
			return dx < 0 ? Left : Right;
		}
		return dy < 0 ? Up : Down;
	}

	public static function fromName(name:String):Dir {
		return switch (name) {
			case "up": Up;
			case "left": Left;
			case "right": Right;
			default: Down;
		}
	}

	public inline function name():String {
		return this == 1 ? "up" : (this == 2 ? "left" : (this == 3 ? "right" : "down"));
	}
}
