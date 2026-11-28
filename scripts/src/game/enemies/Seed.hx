package game.enemies;

import render.DrawOptions;
import render.Gfx;

/** A pod's shot: flies straight until it hits a wall or the player; the sword pops it **/
class Seed extends Entity {
	public function new(x:Float, y:Float, vx:Float, vy:Float) {
		super(Seed);
		this.x = x;
		this.y = y;
		this.vx = vx;
		this.vy = vy;
		hw = 3.0;
		hh = 3.0;
		life = 2.5;
	}

	override function update(world:World):Void {
		x += vx;
		y += vy;
		life -= World.TICK;
		if (life <= 0.0 || world.overlaps(new Box(x - 2.0, y - 4.0, x + 2.0, y), Collision.TILES)) {
			alive = false;
			world.spawnEffect("dust", x, y - 2.0, 0.2);
			return;
		}
		if (world.hitsPlayer(new Box(x - 2.0, y - 3.0, x + 2.0, y + 3.0))) {
			alive = false;
			world.player.hurt(world, 1, x - vx * 4.0, y - vy * 4.0);
		}
	}

	override function onSwordHit(world:World, damage:Int, stamp:Int):Void {
		hitStamp = stamp;
		alive = false;
		world.spawnEffect("hit", x, y - 3.0, 0.12);
		Sfx.play("bounce", 0.7);
	}

	override function draw(world:World):Void {
		Gfx.draw("shadow", x, y + 2.0, DrawOptions.shadow());
		Gfx.draw("seed", x, y - 4.0, drawOptions(world));
	}
}
