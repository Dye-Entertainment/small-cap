package game.systems;

import game.Nodes;
import components.Area;
import components.Hittable;
import components.Lifetime;
import components.Motion;
import components.Room;
import components.Seed;
import render.Gfx;

/** Pods turn toward the player and spit seeds (SeedSystem) along their row or column **/
class PodSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		var playerRoom = world.playerRoom();
		for (node in PodNode.all()) {
			var e = node.entity;
			if (!Enemies.acts(world, e, playerRoom)) {
				continue;
			}
			var actor = node.actor;
			var dist = Enemies.distanceToPlayer(world, e);
			var dx = Enemies.toPlayerX;
			var dy = Enemies.toPlayerY;
			actor.timer -= dt;
			if (actor.state == 0) {
				if (dist < 130.0) {
					actor.dir = Dir.toward(dx, dy);
				}
				var aligned = Math.abs(dx) < 14.0 || Math.abs(dy) < 14.0;
				if (actor.timer <= 0.0 && dist < 120.0 && aligned) {
					actor.state = 1;
					actor.timer = 0.35;
				}
			} else if (actor.timer <= 0.0) {
				var body:Body = e;
				var dir:Dir = actor.dir;
				spawnSeed(body.x + dir.dx() * 8.0, body.y - 4.0 + dir.dy() * 8.0, dir.dx() * 1.9, dir.dy() * 1.9, node.room.room);
				Sfx.play("shoot", 0.7);
				actor.state = 0;
				actor.timer = world.rng.nextRange(1.4, 2.4);
			}
			Enemies.touchDamage(world, e);
			world.sync(e);
		}
	}

	function spawnSeed(x:Float, y:Float, vx:Float, vy:Float, room:Int):Void {
		var e = world.create(x, y);
		Seed.add(e);
		Area.add(e);
		(e : Body).resize(3.0, 3.0);
		var motion = Motion.add(e);
		motion.vx = vx;
		motion.vy = vy;
		Lifetime.add(e).life = 2.5;
		Room.add(e).room = room;
		Hittable.add(e);
		world.addCollider(e);
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in PodNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var actor = node.actor;
			var dir:Dir = actor.dir;
			var o = world.drawOptions(e);
			o.flipX = dir == Left;
			Gfx.sortKey(body.y);
			Gfx.draw("pod_" + dir.spriteName() + "_" + (actor.state == 1 ? 1 : 0), body.x, body.y, o);
		}
	}
}
