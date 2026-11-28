package game.enemies;

import render.DrawOptions;
import render.Gfx;

/** Hops at the player when close, randomly otherwise; red ones are faster and tougher **/
class Blob extends Enemy {
	public function new() {
		super(Blob);
	}

	override function maxHp():Int {
		return variant == "r" ? 3 : 2;
	}

	override function act(world:World):Void {
		// state 0: rest, 1: hop
		timer -= World.TICK;
		if (state == 0) {
			if (timer <= 0.0) {
				var dist = distanceToPlayer(world);
				var angle = dist < 96.0 ? Math.atan2(toPlayerY, toPlayerX) + world.rng.nextRange(-0.4, 0.4) : world.rng.nextRange(0.0, 6.283);
				var speed = variant == "r" ? 1.25 : 1.0;
				vx = Math.cos(angle) * speed;
				vy = Math.sin(angle) * speed;
				vz = 2.0;
				state = 1;
			}
		} else {
			world.moveActor(this, vx, vy);
			z += vz;
			vz -= 0.2;
			// The hop comes down to exactly 0 on its 21st tick; allow for rounding
			if (z <= 1e-4) {
				z = 0.0;
				state = 0;
				timer = world.rng.nextRange(0.35, 0.9);
				anim = 0.0;
			}
		}
		touchDamage(world, 1);
	}

	override function draw(world:World):Void {
		// Squashed while hopping and just after landing, otherwise wobbling
		var blob = "blob_" + variant;
		var sprite = state == 1 ? Gfx.find(blob + "_2") : (anim < 0.12 ? Gfx.find(blob + "_1") : Gfx.animationFrame(blob, anim));
		Gfx.draw("shadow", x, y, DrawOptions.shadow());
		Gfx.drawId(sprite, x, y - z, drawOptions(world));
	}
}
