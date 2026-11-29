package game.systems;

import components.Block;
import components.Motion;
import components.Pushed;
import components.Solid;
import game.Nodes;
import render.Gfx;

/**
	Blocks slide one tile when pushed (Actor.state 1 while sliding); unsolved puzzles ("lock" not
	yet true) reset when the player enters the room.
**/
class BlockSystem extends GameSystem implements Drawer implements RoomListener {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (block in Block.all()) {
			Solid.add(block.entity);
			Motion.add(block.entity);
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in BlockNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var pushed = Pushed.of(e);
			if (pushed != null) {
				tryPush(node, pushed.x, pushed.y);
				e.remove(Pushed.ID);
			}
			slide(node, dt);
		}
	}

	function tryPush(node:BlockNode, px:Float, py:Float):Void {
		var e = node.entity;
		var actor = node.actor;
		if (actor.state != 0) {
			return;
		}
		var body:Body = e;
		var tx = body.x + px * World.TILE;
		var ty = body.y + py * World.TILE;
		var dest = new Box(tx - 7.5, ty - 15.5, tx + 7.5, ty - 0.5);
		if (world.overlaps(dest, Collision.PLAYER_BLOCKERS, e)) {
			return;
		}
		if (world.rooms && world.roomAt(tx, ty - 8.0) != node.room.room) {
			return;
		}
		actor.state = 1;
		actor.timer = 0.0;
		var motion = node.motion;
		motion.vx = px * World.TILE / 16.0;
		motion.vy = py * World.TILE / 16.0;
		Sfx.play("push");
	}

	function slide(node:BlockNode, dt:Float):Void {
		var e = node.entity;
		var actor = node.actor;
		if (actor.state != 1) {
			return;
		}
		var body:Body = e;
		var motion = node.motion;
		body.moveTo(body.x + motion.vx, body.y + motion.vy);
		actor.timer += dt;
		if (actor.timer >= 16.0 * World.TICK - 0.0001) {
			body.moveTo(Math.round(body.x), Math.round(body.y));
			actor.state = 0;
		}
		world.sync(e);
	}

	public function roomEntered(room:Int):Void {
		for (node in BlockNode.all()) {
			var e = node.entity;
			if (world.live(e) && node.room.room == room && !world.checkCondition(node.block.lock)) {
				var home = node.home;
				(e : Body).moveTo(home.x, home.y);
				node.actor.state = 0;
				world.sync(e);
			}
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in BlockNode.all()) {
			var e = node.entity;
			if (world.live(e)) {
				var body:Body = e;
				Gfx.sortKey(body.y);
				Gfx.draw("block", body.x, body.y, world.drawOptions(e));
			}
		}
	}
}
