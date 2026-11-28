package game.enemies;

import render.DrawOptions;
import render.Gfx;

/** Hangs still until the player comes near, then flutters after them for a while **/
class Bat extends Enemy {
	public function new() {
		super(Bat);
	}

	override function act(world:World):Void {
		var dist = distanceToPlayer(world);
		timer -= World.TICK;
		if (state == 0) {
			z = 4.0;
			if (dist < 72.0 && timer <= 0.0) {
				state = 1;
				timer = world.rng.nextRange(1.8, 2.8);
				Sfx.play("bounce", 0.3, 1.6);
			}
		} else {
			z = 8.0 + Math.sin(anim * 9.0) * 3.0;
			var len = Math.max(1.0, dist);
			var wobble = Math.sin(anim * 5.0) * 0.8;
			world.moveActor(this, toPlayerX / len * 0.9 - toPlayerY / len * wobble, toPlayerY / len * 0.9 + toPlayerX / len * wobble);
			if (timer <= 0.0) {
				state = 0;
				timer = world.rng.nextRange(0.8, 1.4);
			}
		}
		touchDamage(world, 1);
	}

	override function draw(world:World):Void {
		Gfx.draw("shadow", x, y, DrawOptions.shadow());
		Gfx.drawId(state == 0 ? Gfx.find("bat_1") : Gfx.animationFrame("bat", anim), x, y - z, drawOptions(world));
	}
}
