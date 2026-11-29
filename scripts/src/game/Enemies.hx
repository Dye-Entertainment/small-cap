package game;

import components.Bat;
import components.Enemy;
import components.Health;
import components.Hittable;
import components.Persistent;
import components.Player;
import components.Room;
import evogine.ecs.Entity;
import game.systems.PlayerSystem;

/** What the enemy systems share: getting hit, dying, touching the player, finding the player **/
class Enemies {
	/** The player's position relative to the last enemy's middle (distanceToPlayer) **/
	public static var toPlayerX = 0.0;
	public static var toPlayerY = 0.0;

	/**
		The enemy behaves this tick: it is in play, in the player's room (in dungeons), not being
		knocked back, and the player still stands
	**/
	public static function acts(world:World, e:Entity, playerRoom:Int):Bool {
		if (!world.live(e) || Hittable.on(e).knocked) {
			return false;
		}
		if (world.rooms && Room.on(e).room != playerRoom) {
			return false;
		}
		return (Player.on(world.player).state : PState) != PState.Dead;
	}

	/** Hurts it and knocks it back from (fromX, fromY); false while it still flashes from the last hit **/
	public static function takeDamage(world:World, e:Entity, damage:Int, fromX:Float, fromY:Float):Bool {
		var hittable = Hittable.on(e);
		if (hittable.hurt > 0.0 || !world.live(e)) {
			return false;
		}
		Health.on(e).hp -= damage;
		hittable.hurt = 0.35;
		var body:Body = e;
		var x = body.x;
		var y = body.y;
		var hh = body.hh;
		var dx = x - fromX;
		var dy = (y - hh) - (fromY - 4.0);
		var len = Math.max(0.01, Math.sqrt(dx * dx + dy * dy));
		var knock = Enemy.on(e).knockback;
		hittable.knockX = dx / len * knock;
		hittable.knockY = dy / len * knock;
		hittable.knockTime = 0.18;
		world.spawnEffect("hit", x, y - hh - body.z, 0.12);
		return true;
	}

	/** A hit sound; at 0 hp a poof and maybe a drop, and dungeon enemies stay dead **/
	public static function damaged(world:World, e:Entity):Void {
		Sfx.play("hit", 0.9, world.rng.nextRange(0.95, 1.1));
		if (Health.on(e).hp > 0) {
			return;
		}
		var body:Body = e;
		var x = body.x;
		var y = body.y;
		world.kill(e);
		world.spawnEffect("poof", x, y - body.hh - body.z, 0.32);
		Sfx.play("enemy_die", 0.8);
		var persistent = Persistent.of(e);
		if (world.rooms && persistent != null && persistent.flag != "") {
			world.setFlag(persistent.flag);
		}
		world.spawnDrop(x, y);
	}

	/** Distance from the enemy's middle to the player's; also sets toPlayerX/Y **/
	public static function distanceToPlayer(world:World, e:Entity):Float {
		var body:Body = e;
		var player:Body = world.player;
		toPlayerX = player.x - body.x;
		toPlayerY = (player.y - 4.0) - (body.y - body.hh);
		return Math.sqrt(toPlayerX * toPlayerX + toPlayerY * toPlayerY);
	}

	/** Hurts the player when they touch: a pixel inside its box, where it is in the air **/
	public static function touchDamage(world:World, e:Entity):Void {
		var body:Body = e;
		var x = body.x;
		var y = body.y;
		var hw = body.hw;
		var hh = body.hh;
		var z = body.z;
		if (world.hitsPlayer(new Box(x - hw + 1.0, y - hh * 2.0 - z + 1.0, x + hw - 1.0, y - z)) && (e.has(Bat.ID) || z < 6.0)) {
			PlayerSystem.hurt(world, Enemy.on(e).damage, x, y - hh);
		}
	}
}
