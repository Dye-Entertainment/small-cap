package game.objects;

import game.Request.RequestType;
import native.NativeMap.MapObjectData;
import render.Gfx;

class Sign extends Entity {
	public function new() {
		super(Sign);
	}

	override function setup(world:World, object:MapObjectData):Bool {
		hh = 5.0;
		hw = 6.0;
		return true;
	}

	override function blocksMovement():Bool {
		return true;
	}

	override function interactPrompt(world:World, probe:Box):Null<String> {
		return world.touches(probe, this) ? "Read" : null;
	}

	override function interact(world:World):Void {
		world.request.type = RequestType.Dialog;
		world.request.pages = Text.splitPages(prop("text"));
	}

	override function draw(world:World):Void {
		Gfx.draw("sign", x, y, drawOptions(world));
	}
}
