package game.objects;

import game.Request.RequestType;
import native.NativeMap.MapObjectData;

/** Shows "text" once when walked into while "requires" holds **/
class Trigger extends Entity {
	public function new() {
		super(Trigger);
	}

	override function setup(world:World, object:MapObjectData):Bool {
		return !world.hasFlag(flag);
	}

	override function update(world:World):Void {
		if (world.request.type == RequestType.None && world.player.box().overlaps(box()) && world.checkCondition(prop("requires"))) {
			alive = false;
			world.setFlag(flag);
			world.request.type = RequestType.Dialog;
			world.request.pages = Text.splitPages(prop("text"));
		}
	}
}
