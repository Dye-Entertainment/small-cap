package game;

import game.enemies.*;
import game.objects.*;
import native.NativeMap.MapObjectData;

/**
	Turns the objects of an editor scene into script entities. Each object type is a component in
	the scene (resources/scenes/templates); this table names the script class that brings it to
	life, like a Unity prefab's MonoBehaviour.
**/
class Spawner {
	static final TYPES:Map<String, (object:MapObjectData) -> Entity> = [
		"bush" => _ -> new Bush(),
		"pot" => _ -> new Pot(),
		"chest" => _ -> new Chest(),
		"sign" => _ -> new Sign(),
		"block" => _ -> new Block(),
		"switch" => _ -> new Switch(),
		"torch" => _ -> new Torch(),
		"npc" => _ -> new Npc(),
		"enemy" => enemy,
		"door" => _ -> new Door(),
		"warp" => _ -> new Warp(),
		"trigger" => _ -> new Trigger(),
		"stump" => _ -> new Stump(),
		"portal" => _ -> new Portal(),
		"pickup" => _ -> new Pickup(),
	];

	static function enemy(object:MapObjectData):Entity {
		return switch (object.props.get("kind")) {
			case "pod": new Pod();
			case "beetle": Walker.beetle();
			case "bat": new Bat();
			case "ant": Walker.ant();
			case "boss": new Boss();
			default: new Blob();
		}
	}

	/** The entity for a map object, or null when it isn't (or no longer is) in the area **/
	public static function spawn(world:World, object:MapObjectData):Null<Entity> {
		var create = TYPES.get(object.type);
		if (create == null) {
			return null;
		}
		var hideIf = object.props.get("hideIf");
		if (hideIf != null && hideIf != "" && world.checkCondition(hideIf)) {
			return null;
		}
		var e = create(object);
		e.props = object.props;
		e.flag = world.mapName + ":" + object.id;
		e.x = object.x + object.w * 0.5;
		e.y = object.y + object.h;
		e.hw = Math.max(1.0, object.w * 0.5);
		e.hh = Math.max(1.0, object.h * 0.5);
		e.homeX = e.x;
		e.homeY = e.y;
		if (!e.setup(world, object)) {
			return null;
		}
		var showIf = e.prop("showIf");
		if (showIf != "" && !world.checkCondition(showIf)) {
			e.hidden = true;
		}
		e.room = world.rooms ? world.roomIndexAt(e.x, e.y - 4.0) : -1;
		return e;
	}
}
