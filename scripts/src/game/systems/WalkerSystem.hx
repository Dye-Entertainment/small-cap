package game.systems;

import game.Nodes;
import render.Gfx;

/** Beetles and ants (Walker): wander, and charge when the player lines up with them **/
class WalkerSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		for (node in WalkerNode.all()) {
			var e = node.entity;
			if (!Enemies.acts(world, e, playerRoom)) {
				continue;
			}
			var walker = node.walker;
			var actor = node.actor;
			var dist = Enemies.distanceToPlayer(world, e);
			actor.timer -= dt;
			var speed = walker.speed;
			var dx = Enemies.toPlayerX;
			var dy = Enemies.toPlayerY;
			if (dist < 64.0 && (Math.abs(dx) < 10.0 || Math.abs(dy) < 10.0)) {
				actor.dir = Dir.toward(dx, dy);
				speed = walker.chaseSpeed;
			} else if (actor.timer <= 0.0) {
				actor.timer = world.rng.nextRange(0.8, 2.0);
				actor.dir = world.rng.nextInt(0, 3);
			}
			var dir:Dir = actor.dir;
			if (!world.moveActor(e, dir.dx() * speed, dir.dy() * speed)) {
				actor.dir = world.rng.nextInt(0, 3);
				actor.timer = world.rng.nextRange(0.4, 1.2);
			}
			Enemies.touchDamage(world, e);
			world.sync(e);
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in WalkerNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var actor = node.actor;
			var dir:Dir = actor.dir;
			var o = world.drawOptions(e);
			o.flipX = dir == Left;
			Gfx.sortKey(body.y);
			Gfx.drawAnimation(node.walker.animation + dir.spriteName(), actor.anim, body.x, body.y, o);
		}
	}
}
