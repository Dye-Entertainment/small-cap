package game.systems;

import components.Interactable;
import components.Interacted;
import components.Stump;
import game.Nodes;
import game.Request.RequestType;
import render.Gfx;

/** The magic stump: once Pip has the sword, standing on it shrinks them and sends them to "map"/"spawn" **/
class StumpSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (stump in Stump.all()) {
			var interactable = Interactable.add(stump.entity);
			interactable.prompt = "Shrink";
			interactable.inside = true;
			interactable.requires = "got_sword";
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in StumpNode.all()) {
			var e = node.entity;
			var stump = node.stump;
			if (!world.live(e) || !e.has(Interacted.ID)) {
				continue;
			}
			e.remove(Interacted.ID);
			var r = world.request;
			r.type = RequestType.Shrink;
			r.map = stump.map;
			r.spawn = stump.spawn;
			if (!world.hasFlag("stump_talk")) {
				world.setFlag("stump_talk");
				r.pages = Text.splitPages(stump.text);
			}
		}
	}

	public function draw(layer:Layer):Void {
		// Shimmers once the player can use it
		if (layer != Layer.Under || !world.hasSword || Std.int(world.tickCount / 8) % 3 == 0) {
			return;
		}
		for (node in StumpNode.all()) {
			var body:Body = node.entity;
			var a = world.time * 2.0;
			// Sparkles at 5 ticks per frame instead of 4
			Gfx.drawAnimation("sparkle", World.tickTime(world.tickCount) * 0.8, body.x + Math.cos(a) * 9.0, body.y - body.hh + Math.sin(a) * 5.0);
		}
	}
}
