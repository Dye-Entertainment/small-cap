package game.systems;

import components.Bush;
import components.Hittable;
import components.Motion;
import components.Pot;
import components.Solid;
import components.SwordHit;
import evogine.ecs.Entity;
import game.Nodes;
import render.Gfx;

/** Bushes and pots: solid until the sword breaks them; pots drop their "drop" item, either maybe a gem or heart **/
class BreakableSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (bush in Bush.all()) {
			Solid.add(bush.entity);
			Hittable.add(bush.entity);
		}
		for (pot in Pot.all()) {
			Solid.add(pot.entity);
			Hittable.add(pot.entity);
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in BushNode.all()) {
			var e = node.entity;
			if (world.live(e) && e.has(SwordHit.ID)) {
				cut(e);
			}
		}
		for (node in PotNode.all()) {
			var e = node.entity;
			if (world.live(e) && e.has(SwordHit.ID)) {
				smash(node.pot);
			}
		}
	}

	function cut(e:Entity):Void {
		var body:Body = e;
		var x = body.x;
		var y = body.y;
		world.kill(e);
		Sfx.play("cut", 0.8, world.rng.nextRange(0.9, 1.1));
		for (i in 0...6) {
			var leaf = Motion.on(world.spawnEffect("leaf", x, y - 8.0, 0.5));
			var a = i * 1.047 + world.rng.nextRange(-0.3, 0.3);
			leaf.vx = Math.cos(a) * 1.1;
			leaf.vy = Math.sin(a) * 0.8 - 0.4;
		}
		world.spawnDrop(x, y - 2.0);
	}

	function smash(pot:Pot):Void {
		var e = pot.entity;
		var body:Body = e;
		var x = body.x;
		var y = body.y;
		world.kill(e);
		Sfx.play("pot", 0.9, world.rng.nextRange(0.9, 1.1));
		for (i in 0...5) {
			var shard = Motion.on(world.spawnEffect("shard", x, y - 6.0, 0.45));
			var a = i * 1.256;
			shard.vx = Math.cos(a) * 1.2;
			shard.vy = Math.sin(a) * 0.9 - 0.3;
		}
		var item = pot.drop;
		if (item != "") {
			world.spawnPickup(item, x, y - 2.0, 2.0, 10.0, item == "gem_b" ? 5 : (item == "gem_r" ? 20 : 1), 4.0);
		} else {
			world.spawnDrop(x, y - 2.0);
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in BushNode.all()) {
			drawOne(node.entity, "bush");
		}
		for (node in PotNode.all()) {
			drawOne(node.entity, "pot");
		}
	}

	inline function drawOne(e:Entity, sprite:String):Void {
		if (world.live(e)) {
			var body:Body = e;
			Gfx.sortKey(body.y);
			Gfx.draw(sprite, body.x, body.y, world.drawOptions(e));
		}
	}
}
