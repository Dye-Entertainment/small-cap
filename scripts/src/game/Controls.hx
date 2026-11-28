package game;

class Button {
	public var down = false;
	public var pressed = false;

	public function new() {}
}

/** The buttons for one tick; the game reads them as bit masks (see Main.tick) **/
class Controls {
	public static inline var LEFT = 1;
	public static inline var RIGHT = 2;
	public static inline var UP = 4;
	public static inline var DOWN = 8;
	public static inline var SWORD = 16;
	public static inline var ACTION = 32;
	public static inline var ROLL = 64;
	public static inline var START = 128;

	public var left = new Button();
	public var right = new Button();
	public var up = new Button();
	public var down = new Button();
	public var sword = new Button();
	public var action = new Button();
	public var roll = new Button();
	public var start = new Button();

	public function new() {}

	public function set(downMask:Int, pressedMask:Int):Void {
		setButton(left, LEFT, downMask, pressedMask);
		setButton(right, RIGHT, downMask, pressedMask);
		setButton(up, UP, downMask, pressedMask);
		setButton(down, DOWN, downMask, pressedMask);
		setButton(sword, SWORD, downMask, pressedMask);
		setButton(action, ACTION, downMask, pressedMask);
		setButton(roll, ROLL, downMask, pressedMask);
		setButton(start, START, downMask, pressedMask);
	}

	static inline function setButton(button:Button, bit:Int, downMask:Int, pressedMask:Int):Void {
		button.down = downMask & bit != 0;
		button.pressed = pressedMask & bit != 0;
	}
}
