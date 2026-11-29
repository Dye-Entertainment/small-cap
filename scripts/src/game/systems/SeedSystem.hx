package game.systems;

import game.Nodes;
import components.Player;
import components.SwordHit;
import render.DrawOptions;
import render.Gfx;

/** Pods' seeds fly straight until they hit a wall or the player; the sword pops them **/
class SeedSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		var playerDead = (Player.on(world.player).state : PState) == PState.Dead;
		for (node in SeedNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			if (e.has(SwordHit.ID)) {
				e.remove(SwordHit.ID);
				world.kill(e);
				world.spawnEffect("hit", body.x, body.y - 3.0, 0.12);
				Sfx.play("bounce", 0.7);
				continue;
			}
			// Like enemies, only in the player's room and while the player stands
			if ((world.rooms && node.room.room != playerRoom) || playerDead) {
				continue;
			}
			var motion = node.motion;
			var vx = motion.vx;
			var vy = motion.vy;
			var x = body.x + vx;
			var y = body.y + vy;
			body.moveTo(x, y);
			var lifetime = node.lifetime;
			lifetime.life -= dt;
			if (lifetime.life <= 0.0 || world.overlaps(new Box(x - 2.0, y - 4.0, x + 2.0, y), Collision.TILES)) {
				world.kill(e);
				world.spawnEffect("dust", x, y - 2.0, 0.2);
				continue;
			}
			if (world.hitsPlayer(new Box(x - 2.0, y - 3.0, x + 2.0, y + 3.0))) {
				world.kill(e);
				PlayerSystem.hurt(world, 1, x - vx * 4.0, y - vy * 4.0);
				continue;
			}
			world.sync(e);
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in SeedNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			Gfx.sortKey(body.y);
			Gfx.draw("shadow", body.x, body.y + 2.0, DrawOptions.shadow());
			Gfx.draw("seed", body.x, body.y - 4.0, world.drawOptions(e));
		}
	}
}
