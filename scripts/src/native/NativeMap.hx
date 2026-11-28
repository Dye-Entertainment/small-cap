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
	/** One entry per tile, 1 where it blocks movement **/
	var solid:Array<Int>;
	var objects:Array<MapObjectData>;
}

/** Loads an area: its editor scene (game://scenes/<name>.scene.json) and Tiled map. **/
@:native("smallcap.map")
extern class NativeMap {
	/** Null when the scene or map is missing. The loaded map becomes the one the renderer draws. **/
	static function load(name:String):Null<MapData>;
}
