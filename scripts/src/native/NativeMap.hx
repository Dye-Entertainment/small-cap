package native;

typedef MapData = {
	var name:String;
	var title:String;
	var music:String;
	var rooms:Bool;
	/** In tiles **/
	var width:Int;
	var height:Int;
}

/**
	Areas' tiles: the Tiled map named by the MapInfo of the scene loaded into evogine.ecs
	(src/game/map.h). World.enterMap loads the scene, then the map.
**/
@:native("smallcap.map")
extern class NativeMap {
	/**
		Null when the scene has no MapInfo or the map is missing. The loaded map becomes the one
		the renderer draws, and the collision world starts over with its solid tiles
		(Collision.TILES).
	**/
	static function load(name:String):Null<MapData>;

	/** The map loaded last, without loading it again (a hot reload) **/
	static function current():Null<MapData>;

	/** The dungeon room at a point, rooms numbered row by row **/
	static function roomAt(x:Float, y:Float):Int;

	/** [x0, y0, x1, y1] of a room in pixels **/
	static function roomBounds(room:Int):Array<Float>;
}
