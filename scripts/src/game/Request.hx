package game;

enum abstract RequestType(Int) {
	var None;
	var Dialog;
	var Item;
	var Warp;
	var Shrink;
	var Grow;
	var GameOver;
}

/** Something the world asks the game to do once the tick is over (show text, change map, ...) **/
class Request {
	public var type:RequestType = None;
	public var pages:Array<String> = [];
	public var item = "";
	public var map = "";
	public var spawn = "";
	/** Item handed over after the dialog closes (an NPC giving something) **/
	public var afterItem = "";

	public function new() {}
}
