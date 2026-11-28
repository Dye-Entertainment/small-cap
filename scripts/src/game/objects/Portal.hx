package game.objects;

import game.Request.RequestType;
import render.Gfx;

/** Grows tiny Pip back to full size at "map"/"spawn" **/
class Portal extends Entity {
	public function new() {
		super(Portal);
	}

	override function isFlat():Bool {
		return true;
	}

	override function interactPrompt(world:World, probe:Box):Null<String> {
		return playerInside(world) ? "Grow" : null;
	}

	override function interact(world:World):Void {
		var r = world.request;
		r.type = RequestType.Grow;
		r.map = prop("map");
		r.spawn = prop("spawn");
	}

	override function draw(world:World):Void {
		Gfx.drawAnimation("portal", Entity.tickTime(world.tickCount), x, y - hh);
	}
}
