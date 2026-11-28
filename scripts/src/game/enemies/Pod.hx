package game.enemies;

import render.Gfx;

/** A plant that turns toward the player and spits seeds along its row or column **/
class Pod extends Enemy {
	public function new() {
		super(Pod);
	}

	override function maxHp():Int {
		return 2;
	}

	override function act(world:World):Void {
		var dist = distanceToPlayer(world);
		timer -= World.TICK;
		if (state == 0) {
			if (dist < 130.0) {
				dir = Dir.toward(toPlayerX, toPlayerY);
			}
			var aligned = Math.abs(toPlayerX) < 14.0 || Math.abs(toPlayerY) < 14.0;
			if (timer <= 0.0 && dist < 120.0 && aligned) {
				state = 1;
				timer = 0.35;
			}
		} else if (timer <= 0.0) {
			var seed = new Seed(x + dir.dx() * 8.0, y - 4.0 + dir.dy() * 8.0, dir.dx() * 1.9, dir.dy() * 1.9);
			seed.room = room;
			world.spawned.push(seed);
			Sfx.play("shoot", 0.7);
			state = 0;
			timer = world.rng.nextRange(1.4, 2.4);
		}
		touchDamage(world, 1);
	}

	override function draw(world:World):Void {
		var o = drawOptions(world);
		o.flipX = dir == Left;
		Gfx.draw("pod_" + dir.spriteName() + "_" + (state == 1 ? 1 : 0), x, y, o);
	}
}
