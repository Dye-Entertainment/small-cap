package game.systems;

import game.Nodes;
import render.DrawOptions;
import render.Gfx;

/** Bats hang still until the player comes near, then flutter after them for a while **/
class BatSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		for (node in BatNode.all()) {
			var e = node.entity;
			if (!Enemies.acts(world, e, playerRoom)) {
				continue;
			}
			var actor = node.actor;
			var motion = node.motion;
			var dist = Enemies.distanceToPlayer(world, e);
			actor.timer -= dt;
			if (actor.state == 0) {
				motion.z = 4.0;
				if (dist < 72.0 && actor.timer <= 0.0) {
					actor.state = 1;
					actor.timer = world.rng.nextRange(1.8, 2.8);
					Sfx.play("bounce", 0.3, 1.6);
				}
			} else {
				var anim = actor.anim;
				motion.z = 8.0 + Math.sin(anim * 9.0) * 3.0;
				var len = Math.max(1.0, dist);
				var wobble = Math.sin(anim * 5.0) * 0.8;
				var dx = Enemies.toPlayerX;
				var dy = Enemies.toPlayerY;
				world.moveActor(e, dx / len * 0.9 - dy / len * wobble, dy / len * 0.9 + dx / len * wobble);
				if (actor.timer <= 0.0) {
					actor.state = 0;
					actor.timer = world.rng.nextRange(0.8, 1.4);
				}
			}
			Enemies.touchDamage(world, e);
			world.sync(e);
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in BatNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var actor = node.actor;
			Gfx.sortKey(body.y);
			Gfx.draw("shadow", body.x, body.y, DrawOptions.shadow());
			Gfx.drawId(actor.state == 0 ? Gfx.find("bat_1") : Gfx.animationFrame("bat", actor.anim), body.x, body.y - node.motion.z, world.drawOptions(e));
		}
	}
}
