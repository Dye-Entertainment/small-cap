package game.enemies;

import native.NativeMap.MapObjectData;
import render.DrawOptions;
import render.Gfx;

/**
	Root Hollow's beetle king. Walks toward the player, aims, charges; slamming into a wall flips it
	onto its back, the only time the sword hurts it. Below half health it is faster and shakes loose
	red blobs.
**/
class Boss extends Enemy {
	static inline var WALK = 0;
	static inline var AIM = 1;
	static inline var CHARGE = 2;
	static inline var STUNNED = 4;
	static inline var RECOVER = 5;
	public static inline var DYING = 9;

	public function new() {
		super(Boss);
	}

	override function maxHp():Int {
		return 10;
	}

	override function setup(world:World, object:MapObjectData):Bool {
		if (!super.setup(world, object)) {
			return false;
		}
		hw = 12.0;
		hh = 9.0;
		dir = Down;
		timer = 1.5;
		return true;
	}

	override function knockback():Float {
		return 0.0;
	}

	override function onSwordHit(world:World, damage:Int, stamp:Int):Void {
		hitStamp = stamp;
		var p = world.player;
		if (state == STUNNED) {
			takeDamage(world, damage, p.x, p.y);
		} else if (hurt <= 0.0) {
			// The shell is too hard: the sword bounces off
			Sfx.play("thud", 0.9, 1.3);
			world.spawnEffect("hit", (p.x + x) * 0.5, (p.y + y) * 0.5 - 10.0, 0.12);
			p.recoil(x);
		}
	}

	override function onDamaged(world:World):Void {
		Sfx.play("boss_hit");
		world.shake = 0.15;
		// Hits while stunned, three flip it back over
		value++;
		if (hp <= 0) {
			hp = 0;
			state = DYING;
			world.bossDeathTimer = 0.0;
			Sfx.play("boss_roar");
		}
	}

	override function act(world:World):Void {
		distanceToPlayer(world);
		var dx = toPlayerX;
		var dy = toPlayerY;
		var enraged = hp <= 5;
		timer -= World.TICK;
		switch (state) {
			case WALK:
				dir = Dir.toward(dx, dy);
				var len = Math.max(1.0, Math.sqrt(dx * dx + dy * dy));
				world.moveActor(this, dx / len * 0.45, dy / len * 0.45);
				if (timer <= 0.0) {
					state = AIM;
					timer = enraged ? 0.45 : 0.7;
					dir = Dir.toward(dx, dy);
					Sfx.play("boss_roar", 0.6, 1.2);
				}
				touchDamage(world, 2);
			case AIM:
				if (timer <= 0.0) {
					state = CHARGE;
					timer = 3.0;
				}
				touchDamage(world, 2);
			case CHARGE:
				var speed = enraged ? 3.4 : 2.7;
				if (world.tickCount % 6 == 0) {
					world.spawnEffect("dust", x - dir.dx() * 10.0, y - 2.0, 0.25);
				}
				if (!world.moveActor(this, dir.dx() * speed, dir.dy() * speed) || timer <= 0.0) {
					// Slammed into the wall: flips onto its back and is vulnerable
					state = STUNNED;
					timer = enraged ? 2.2 : 2.8;
					value = 0;
					world.shake = 0.35;
					Sfx.play("thud");
					for (i in 0...4) {
						var dust = world.spawnEffect("dust", x + world.rng.nextRange(-12.0, 12.0), y - world.rng.nextRange(0.0, 10.0), 0.3);
						dust.vx = world.rng.nextRange(-0.8, 0.8);
					}
				}
				touchDamage(world, 2);
			case STUNNED:
				if (timer <= 0.0 || value >= 3) {
					state = RECOVER;
					timer = 0.6;
					Sfx.play("boss_roar", 0.7);
					if (enraged) {
						for (i in 0...2) {
							var blob = new Blob();
							blob.variant = "r";
							blob.hp = 1;
							blob.x = x + (i == 0 ? -20.0 : 20.0);
							blob.y = y;
							blob.hw = 6.0;
							blob.hh = 5.0;
							blob.vz = 2.5;
							blob.z = 1.0;
							blob.state = 1;
							blob.room = room;
							world.spawned.push(blob);
						}
					}
				}
			case RECOVER:
				if (timer <= 0.0) {
					state = WALK;
					timer = world.rng.nextRange(1.2, 2.0) * (enraged ? 0.7 : 1.0);
				}
			default:
		}
	}

	override function draw(world:World):Void {
		var tick = world.tickCount;
		var o = drawOptions(world);
		Gfx.draw("shadow_big", x, y - 1.0, DrawOptions.shadow());
		var sx = x;
		if (state == AIM) {
			sx += Std.int(tick / 2) % 2 == 0 ? -1.0 : 1.0;
		}
		var sprite:Int;
		if (state == STUNNED || state == RECOVER) {
			sprite = Gfx.animationFrame("boss_flip", Entity.tickTime(tick));
			if (state == STUNNED && timer < 0.8) {
				sx += Std.int(tick / 2) % 2 == 0 ? -1.0 : 1.0;
			}
		} else {
			o.flipX = dir == Left;
			// Charging scuttles at 16/6 speed
			var speed = state == CHARGE ? 16.0 / 6.0 : 1.0;
			sprite = Gfx.animationFrame("boss_" + dir.spriteName(), anim * speed);
		}
		if (state == DYING) {
			o.flash = Std.int(tick / 3) % 2 == 0 ? 0.9 : 0.0;
		}
		Gfx.drawId(sprite, sx, y, o);
	}
}
