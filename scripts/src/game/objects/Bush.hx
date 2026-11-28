package game.objects;

import render.Gfx;

class Bush extends Entity {
	public function new() {
		super(Bush);
	}

	override function blocksMovement():Bool {
		return true;
	}

	override function onSwordHit(world:World, damage:Int, stamp:Int):Void {
		hitStamp = stamp;
		alive = false;
		Sfx.play("cut", 0.8, world.rng.nextRange(0.9, 1.1));
		for (i in 0...6) {
			var leaf = world.spawnEffect("leaf", x, y - 8.0, 0.5);
			var a = i * 1.047 + world.rng.nextRange(-0.3, 0.3);
			leaf.vx = Math.cos(a) * 1.1;
			leaf.vy = Math.sin(a) * 0.8 - 0.4;
		}
		world.spawnDrop(x, y - 2.0);
	}

	override function draw(world:World):Void {
		Gfx.draw("bush", x, y, drawOptions(world));
	}
}
