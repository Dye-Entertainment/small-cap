package game.objects;

import game.Request.RequestType;
import render.Gfx;

/** The magic stump: once Pip has the sword, it shrinks them and sends them to "map"/"spawn" **/
class Stump extends Entity {
	public function new() {
		super(Stump);
	}

	override function interactPrompt(world:World, probe:Box):Null<String> {
		return playerInside(world) && world.hasSword ? "Shrink" : null;
	}

	override function interact(world:World):Void {
		var r = world.request;
		r.type = RequestType.Shrink;
		r.map = prop("map");
		r.spawn = prop("spawn");
		if (!world.hasFlag("stump_talk")) {
			world.setFlag("stump_talk");
			r.pages = Text.splitPages(prop("text"));
		}
	}

	override function drawUnder(world:World):Void {
		// Shimmers once the player can use it
		if (world.hasSword && Std.int(world.tickCount / 8) % 3 != 0) {
			var a = world.time * 2.0;
			// Sparkles at 5 ticks per frame instead of 4
			Gfx.drawAnimation("sparkle", Entity.tickTime(world.tickCount) * 0.8, x + Math.cos(a) * 9.0, y - hh + Math.sin(a) * 5.0);
		}
	}
}
