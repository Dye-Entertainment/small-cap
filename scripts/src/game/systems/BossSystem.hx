package game.systems;

import components.Actor;
import components.Area;
import components.Blob;
import components.Boss;
import components.Enemy;
import components.Health;
import components.Hittable;
import components.Motion;
import components.Persistent;
import components.Room;
import components.SwordHit;
import game.Nodes;
import render.DrawOptions;
import render.Gfx;

/**
	Root Hollow's beetle king. Walks toward the player, aims, charges; slamming into a wall flips it
	onto its back, the only time the sword hurts it. Below half health it is faster and shakes loose
	red blobs. Its death takes a couple of seconds (Boss.deathTimer) and leaves a heart container.
**/
class BossSystem extends GameSystem implements Drawer {
	static inline var WALK = 0;
	static inline var AIM = 1;
	static inline var CHARGE = 2;
	static inline var STUNNED = 4;
	static inline var RECOVER = 5;
	public static inline var DYING = 9;

	override function added():Void {
		if (!fresh) {
			return;
		}
		for (boss in Boss.all()) {
			var actor = Actor.on(boss.entity);
			actor.dir = Dir.Down;
			actor.timer = 1.5;
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		for (node in BossNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var hit = SwordHit.of(e);
			if (hit != null) {
				e.remove(SwordHit.ID);
				swordHit(node, hit.damage);
			}
			if (Enemies.acts(world, e, playerRoom)) {
				act(node, dt);
				world.sync(e);
			}
			if (node.boss.deathTimer >= 0.0) {
				dying(node, dt);
			}
		}
	}

	function swordHit(node:BossNode, damage:Int):Void {
		var e = node.entity;
		var player:Body = world.player;
		var body:Body = e;
		if (node.actor.state == STUNNED) {
			if (Enemies.takeDamage(world, e, damage, player.x, player.y)) {
				damaged(node);
			}
		} else if (node.hittable.hurt <= 0.0) {
			// The shell is too hard: the sword bounces off
			Sfx.play("thud", 0.9, 1.3);
			world.spawnEffect("hit", (player.x + body.x) * 0.5, (player.y + body.y) * 0.5 - 10.0, 0.12);
			PlayerSystem.recoil(world, body.x);
		}
	}

	function damaged(node:BossNode):Void {
		Sfx.play("boss_hit");
		world.shake(0.15);
		var actor = node.actor;
		// Hits while stunned, three flip it back over
		actor.value++;
		var health = node.health;
		if (health.hp <= 0) {
			health.hp = 0;
			actor.state = DYING;
			node.boss.deathTimer = 0.0;
			Sfx.play("boss_roar");
		}
	}

	function act(node:BossNode, dt:Float):Void {
		var e = node.entity;
		var actor = node.actor;
		var body:Body = e;
		Enemies.distanceToPlayer(world, e);
		var dx = Enemies.toPlayerX;
		var dy = Enemies.toPlayerY;
		var enraged = node.health.hp <= 5;
		actor.timer -= dt;
		switch (actor.state) {
			case WALK:
				actor.dir = Dir.toward(dx, dy);
				var len = Math.max(1.0, Math.sqrt(dx * dx + dy * dy));
				world.moveActor(e, dx / len * 0.45, dy / len * 0.45);
				if (actor.timer <= 0.0) {
					actor.state = AIM;
					actor.timer = enraged ? 0.45 : 0.7;
					actor.dir = Dir.toward(dx, dy);
					Sfx.play("boss_roar", 0.6, 1.2);
				}
				Enemies.touchDamage(world, e);
			case AIM:
				if (actor.timer <= 0.0) {
					actor.state = CHARGE;
					actor.timer = 3.0;
				}
				Enemies.touchDamage(world, e);
			case CHARGE:
				var speed = enraged ? 3.4 : 2.7;
				var dir:Dir = actor.dir;
				if (world.tickCount % 6 == 0) {
					world.spawnEffect("dust", body.x - dir.dx() * 10.0, body.y - 2.0, 0.25);
				}
				if (!world.moveActor(e, dir.dx() * speed, dir.dy() * speed) || actor.timer <= 0.0) {
					// Slammed into the wall: flips onto its back and is vulnerable
					actor.state = STUNNED;
					actor.timer = enraged ? 2.2 : 2.8;
					actor.value = 0;
					world.shake(0.35);
					Sfx.play("thud");
					for (i in 0...4) {
						var dust = world.spawnEffect("dust", body.x + world.rng.nextRange(-12.0, 12.0), body.y - world.rng.nextRange(0.0, 10.0), 0.3);
						Motion.on(dust).vx = world.rng.nextRange(-0.8, 0.8);
					}
				}
				Enemies.touchDamage(world, e);
			case STUNNED:
				if (actor.timer <= 0.0 || actor.value >= 3) {
					actor.state = RECOVER;
					actor.timer = 0.6;
					Sfx.play("boss_roar", 0.7);
					if (enraged) {
						for (i in 0...2) {
							spawnBlob(body.x + (i == 0 ? -20.0 : 20.0), body.y, node.room.room);
						}
					}
				}
			case RECOVER:
				if (actor.timer <= 0.0) {
					actor.state = WALK;
					actor.timer = world.rng.nextRange(1.2, 2.0) * (enraged ? 0.7 : 1.0);
				}
			default:
		}
	}

	/** A red blob shaken loose, mid-hop **/
	function spawnBlob(x:Float, y:Float, room:Int):Void {
		var e = world.create(x, y);
		Area.add(e);
		(e : Body).resize(6.0, 5.0);
		Enemy.add(e).color = "r";
		Blob.add(e);
		var health = Health.add(e);
		health.hp = 1;
		health.maxHp = 1;
		var motion = Motion.add(e);
		motion.vz = 2.5;
		motion.z = 1.0;
		Actor.add(e).state = 1;
		Hittable.add(e);
		Room.add(e).room = room;
		world.addCollider(e);
	}

	/** Poofs all over, then gone, leaving a heart container **/
	function dying(node:BossNode, dt:Float):Void {
		var e = node.entity;
		var boss = node.boss;
		var body:Body = e;
		boss.deathTimer += dt;
		node.hittable.hurt = 0.2;
		if (world.tickCount % 8 == 0) {
			world.spawnEffect("poof", body.x + world.rng.nextRange(-14.0, 14.0), body.y - 12.0 + world.rng.nextRange(-12.0, 10.0), 0.32);
			Sfx.play("enemy_die", 0.6, world.rng.nextRange(0.8, 1.2));
		}
		if (boss.deathTimer > 2.0) {
			world.kill(e);
			var persistent = Persistent.of(e);
			if (persistent != null) {
				world.setFlag(persistent.flag);
			}
			world.setFlag("boss_dead");
			Sfx.play("boss_die");
			world.shake(0.5);
			var heart = world.spawnPickup("heartc", body.x, body.y, 3.0, -1.0, 1, 7.0);
			Persistent.add(heart).flag = "roothollow:heartc";
			boss.deathTimer = -1.0;
			Sfx.music("none");
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in BossNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var actor = node.actor;
			var state = actor.state;
			var dir:Dir = actor.dir;
			var tick = world.tickCount;
			var o = world.drawOptions(e);
			var x = body.x;
			var y = body.y;
			Gfx.sortKey(y);
			Gfx.draw("shadow_big", x, y - 1.0, DrawOptions.shadow());
			var sx = x;
			if (state == AIM) {
				sx += Std.int(tick / 2) % 2 == 0 ? -1.0 : 1.0;
			}
			var sprite:Int;
			if (state == STUNNED || state == RECOVER) {
				sprite = Gfx.animationFrame("boss_flip", World.tickTime(tick));
				if (state == STUNNED && actor.timer < 0.8) {
					sx += Std.int(tick / 2) % 2 == 0 ? -1.0 : 1.0;
				}
			} else {
				o.flipX = dir == Left;
				// Charging scuttles at 16/6 speed
				var speed = state == CHARGE ? 16.0 / 6.0 : 1.0;
				sprite = Gfx.animationFrame("boss_" + dir.spriteName(), actor.anim * speed);
			}
			if (state == DYING) {
				o.flash = Std.int(tick / 3) % 2 == 0 ? 0.9 : 0.0;
			}
			Gfx.drawId(sprite, sx, y, o);
		}
	}
}
