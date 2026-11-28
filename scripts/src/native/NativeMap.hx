package native;

typedef MapObjectData = {
	var id:Int;
	var type:String;
	var name:String;
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	var props:haxe.DynamicAccess<String>;
}

typedef MapData = {
	var name:String;
	var title:String;
	var music:String;
	var rooms:Bool;
	/** In tiles **/
	var width:Int;
	var height:Int;
	var objects:Array<MapObjectData>;
}

/** Areas: their editor scene (game://scenes/<name>.scene.json) and Tiled map (src/game/map.h). **/
@:native("smallcap.map")
extern class NativeMap {
	/**
		Null when the scene or map is missing. The loaded map becomes the one the renderer draws,
		and the collision world starts over with its solid tiles (Collision.TILES).
	**/
	static function load(name:String):Null<MapData>;

	/** The dungeon room at a point, rooms numbered row by row **/
	static function roomAt(x:Float, y:Float):Int;

	/** [x0, y0, x1, y1] of a room in pixels **/
	static function roomBounds(room:Int):Array<Float>;
}
