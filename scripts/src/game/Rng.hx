package game;

/** The engine's xorshift32 (math::Random), so the game rolls the same numbers as before. **/
class Rng {
	var state:Int;

	public function new(seed:Int) {
		state = seed != 0 ? seed : 0x12345678;
	}

	public function next():Int {
		var s = state;
		s ^= s << 13;
		s ^= s >>> 17;
		s ^= s << 5;
		state = s;
		return s;
	}

	public function nextUnit():Float {
		return (next() & 0xFFFFFF) / 16777216.0;
	}

	public function nextRange(low:Float, high:Float):Float {
		return low + (high - low) * nextUnit();
	}

	public function nextInt(low:Int, highInclusive:Int):Int {
		var value:Float = js.Syntax.code("({0} >>> 0) % {1}", next(), highInclusive - low + 1);
		return low + Std.int(value);
	}
}
