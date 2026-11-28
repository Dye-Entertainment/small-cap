package game.objects;

import render.Gfx;

/** Breaks with the sword; drops its "drop" item, or maybe a gem or heart **/
class Pot extends Entity {
	public function new() {
		super(Pot);
	}

	override function blocksMovement():Bool {
		return true;
	}

	override function onSwordHit(world:World, damage:Int, stamp:Int):Void {
		hitStamp = stamp;
		alive = false;
		Sfx.play("pot", 0.9, world.rng.nextRange(0.9, 1.1));
		for (i in 0...5) {
			var shard = world.spawnEffect("shard", x, y - 6.0, 0.45);
			var a = i * 1.256;
			shard.vx = Math.cos(a) * 1.2;
			shard.vy = Math.sin(a) * 0.9 - 0.3;
		}
		var item = prop("drop");
		if (item != "") {
			var drop = Pickup.drop(item, x, y - 2.0, 2.0, 10.0);
			drop.value = item == "gem_b" ? 5 : (item == "gem_r" ? 20 : 1);
			world.spawned.push(drop);
		} else {
			world.spawnDrop(x, y - 2.0);
		}
	}

	override function draw(world:World):Void {
		Gfx.draw("pot", x, y, drawOptions(world));
	}
}
