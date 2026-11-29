package game.systems;

import components.Actor;
import components.Block;
import game.Nodes;
import render.Gfx;

/** Switches are pressed by a block resting on them (or the player, unless "heavy"); they set the "target" flag **/
class SwitchSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in SwitchNode.all()) {
			var e = node.entity;
			var sw = node.sw;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var x = body.x;
			var y = body.y;
			var pressed = false;
			// Blocks resting on it, within 3 pixels
			for (b in world.query(new Box(x - 3.0, y - 3.0, x + 3.0, y + 3.0), Collision.SOLID)) {
				var block:Body = b;
				if (b.has(Block.ID) && Actor.on(b).state == 0 && Math.abs(block.x - x) < 3.0 && Math.abs(block.y - y) < 3.0) {
					pressed = true;
				}
			}
			var player:Body = world.player;
			if (!sw.heavy && Math.abs(player.x - x) < 7.0 && Math.abs(player.y - 4.0 - (y - 8.0)) < 7.0) {
				pressed = true;
			}
			var actor = node.actor;
			if (pressed && actor.state == 0) {
				Sfx.play("switch");
			}
			actor.state = pressed ? 1 : 0;
			var target = sw.target;
			if (pressed && target != "" && !world.hasFlag(target)) {
				world.setFlag(target);
			}
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Flat) {
			return;
		}
		for (node in SwitchNode.all()) {
			var e = node.entity;
			if (world.live(e)) {
				var body:Body = e;
				var down = node.actor.state == 1 || world.checkCondition(node.sw.target);
				Gfx.draw(down ? "switch_down" : "switch_up", body.x, body.y);
			}
		}
	}
}
