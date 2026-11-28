package game.objects;

import render.Gfx;

/** Slides one tile when pushed; unsolved puzzles ("lock" not yet true) reset when the room is entered **/
class Block extends Entity {
	public function new() {
		super(Block);
	}

	override function blocksMovement():Bool {
		return true;
	}

	public function tryPush(world:World, px:Float, py:Float):Void {
		var tx = x + px * World.TILE;
		var ty = y + py * World.TILE;
		var dest = new Box(tx - 7.5, ty - 15.5, tx + 7.5, ty - 0.5);
		if (world.boxHitsTiles(dest.x0, dest.y0, dest.x1, dest.y1)) {
			return;
		}
		for (other in world.entities) {
			if (other != this && world.blocks(other) && dest.overlaps(other.box())) {
				return;
			}
		}
		if (world.rooms && world.roomIndexAt(tx, ty - 8.0) != room) {
			return;
		}
		state = 1;
		timer = 0.0;
		vx = px * World.TILE / 16.0;
		vy = py * World.TILE / 16.0;
		Sfx.play("push");
	}

	override function update(world:World):Void {
		if (state != 1) {
			return;
		}
		x += vx;
		y += vy;
		timer += World.TICK;
		if (timer >= 16.0 * World.TICK - 0.0001) {
			x = Math.round(x);
			y = Math.round(y);
			state = 0;
		}
	}

	override function onRoomEntered(world:World, entered:Int):Void {
		if (room == entered && !world.checkCondition(prop("lock"))) {
			x = homeX;
			y = homeY;
			state = 0;
		}
	}

	override function draw(world:World):Void {
		Gfx.draw("block", x, y, drawOptions(world));
	}
}
