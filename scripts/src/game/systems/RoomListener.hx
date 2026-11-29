package game.systems;

/** A system that resets things when the player scrolls into a dungeon room (RoomSystem) **/
interface RoomListener {
	function roomEntered(room:Int):Void;
}
