package game.systems;

import components.Actor;
import components.Boss;
import components.Enemy;
import components.Health;
import components.Hittable;
import components.Motion;
import components.Persistent;
import components.SwordHit;
import game.Nodes;

/**
	Every Enemy: setting up (none in peaceful test runs, dungeon enemies stay dead), taking sword
	hits, the hurt flash and the knockback. Runs before the systems of the enemy kinds (Blob, Walker,
	Bat, Pod, Boss), which act when Enemies.acts.
**/
class EnemySystem extends GameSystem {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (enemy in Enemy.all()) {
			var e = enemy.entity;
			var boss = e.has(Boss.ID);
			var persistent = Persistent.of(e);
			if ((world.peaceful && !boss) || (world.rooms && persistent != null && world.hasFlag(persistent.flag))) {
				e.destroy();
				continue;
			}
			if (enemy.color == "") {
				enemy.color = "g";
			}
			if (!e.has(Health.ID)) {
				Health.add(e);
			}
			Motion.add(e);
			Hittable.add(e);
			var actor = Actor.on(e);
			actor.timer = world.rng.nextRange(0.2, 1.2);
			actor.dir = world.rng.nextInt(0, 3);
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		var playerDead = (components.Player.on(world.player).state : PState) == PState.Dead;
		for (node in EnemyNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var hittable = node.hittable;
			hittable.knocked = false;
			// The boss takes its own hits
			var hit = SwordHit.of(e);
			if (hit != null && node.boss == null) {
				var player:Body = world.player;
				if (Enemies.takeDamage(world, e, hit.damage, player.x, player.y)) {
					Enemies.damaged(world, e);
				}
				e.remove(SwordHit.ID);
				if (!world.live(e)) {
					continue;
				}
			}
			// Enemies only move in the room the player is in, and freeze once the player fell
			if ((world.rooms && node.room.room != playerRoom) || playerDead) {
				hittable.knocked = true;
				continue;
			}
			if (hittable.hurt > 0.0) {
				hittable.hurt -= dt;
			}
			if (hittable.knockTime > 0.0) {
				hittable.knockTime -= dt;
				world.moveActor(e, hittable.knockX, hittable.knockY);
				hittable.knocked = node.boss == null;
			}
		}
	}
}
