package game.objects;

import game.Request.RequestType;
import native.NativeMap.MapObjectData;
import render.Gfx;

/** Opened from below; gives its "item" and stays open **/
class Chest extends Entity {
	public function new() {
		super(Chest);
	}

	override function setup(world:World, object:MapObjectData):Bool {
		state = world.hasFlag(flag) ? 1 : 0;
		hh = 6.0;
		return true;
	}

	override function blocksMovement():Bool {
		return true;
	}

	override function interactPrompt(world:World, probe:Box):Null<String> {
		return state == 0 && world.touches(probe, this) && world.player.dir == Up ? "Open" : null;
	}

	override function interact(world:World):Void {
		state = 1;
		world.setFlag(flag);
		Sfx.play("chest");
		world.request.type = RequestType.Item;
		world.request.item = prop("item");
	}

	override function draw(world:World):Void {
		Gfx.draw(state == 0 ? "chest_closed" : "chest_open", x, y, drawOptions(world));
	}
}
