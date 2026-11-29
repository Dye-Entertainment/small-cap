package game.systems;

import game.Nodes;
import render.DrawOptions;
import render.Gfx;

/** Blobs hop at the player when close, randomly otherwise; red ones are faster and tougher **/
class BlobSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		for (node in BlobNode.all()) {
			var e = node.entity;
			if (!Enemies.acts(world, e, playerRoom)) {
				continue;
			}
			var actor = node.actor;
			var motion = node.motion;
			// state 0: rest, 1: hop
			actor.timer -= dt;
			if (actor.state == 0) {
				if (actor.timer <= 0.0) {
					var dist = Enemies.distanceToPlayer(world, e);
					var angle = dist < 96.0 ? Math.atan2(Enemies.toPlayerY, Enemies.toPlayerX) + world.rng.nextRange(-0.4, 0.4) : world.rng.nextRange(0.0, 6.283);
					var speed = node.enemy.color == "r" ? 1.25 : 1.0;
					motion.vx = Math.cos(angle) * speed;
					motion.vy = Math.sin(angle) * speed;
					motion.vz = 2.0;
					actor.state = 1;
				}
			} else {
				world.moveActor(e, motion.vx, motion.vy);
				var z = motion.z + motion.vz;
				motion.vz -= 0.2;
				// The hop comes down to exactly 0 on its 21st tick; allow for rounding
				if (z <= 1e-4) {
					z = 0.0;
					actor.state = 0;
					actor.timer = world.rng.nextRange(0.35, 0.9);
					actor.anim = 0.0;
				}
				motion.z = z;
			}
			Enemies.touchDamage(world, e);
			world.sync(e);
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in BlobNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var actor = node.actor;
			var anim = actor.anim;
			// Squashed while hopping and just after landing, otherwise wobbling
			var name = "blob_" + node.enemy.color;
			var sprite = actor.state == 1 ? Gfx.find(name + "_2") : (anim < 0.12 ? Gfx.find(name + "_1") : Gfx.animationFrame(name, anim));
			Gfx.sortKey(body.y);
			Gfx.draw("shadow", body.x, body.y, DrawOptions.shadow());
			Gfx.drawId(sprite, body.x, body.y - node.motion.z, world.drawOptions(e));
		}
	}
}
