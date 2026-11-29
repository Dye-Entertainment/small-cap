package game.systems;

import components.Lifetime;
import components.Motion;
import components.Persistent;
import components.Pickup;
import components.Player;
import game.Nodes;
import game.Request.RequestType;
import render.DrawOptions;
import render.Gfx;

/**
	Pickups: gems and hearts are collected on touch; anything else is an item to hold up. Placed
	ones stay collected (their persistent flag); dropped ones bounce out and blink away (Lifetime).
**/
class PickupSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (pickup in Pickup.all()) {
			var e = pickup.entity;
			var persistent = Persistent.of(e);
			if (persistent != null && world.hasFlag(persistent.flag)) {
				e.destroy();
				continue;
			}
			Motion.add(e);
			Lifetime.add(e);
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in PickupNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var motion = node.motion;
			var z = motion.z + motion.vz;
			var vz = motion.vz - 0.18;
			if (z <= 0.0) {
				z = 0.0;
				vz = Math.abs(vz) > 0.8 ? -vz * 0.45 : 0.0;
			}
			motion.z = z;
			motion.vz = vz;
			var lifetime = node.lifetime;
			if (lifetime.life > 0.0) {
				lifetime.life -= dt;
				if (lifetime.life <= 0.0) {
					world.kill(e);
					continue;
				}
			}
			world.sync(e);
			var dead = (Player.on(world.player).state : PState) == PState.Dead;
			if (z < 6.0 && world.touchesPlayer((e : Body).box()) && !dead && world.request.type == RequestType.None) {
				collect(node);
			}
		}
	}

	function collect(node:PickupNode):Void {
		var e = node.entity;
		var pickup = node.pickup;
		var item = pickup.item;
		world.kill(e);
		if (StringTools.startsWith(item, "gem")) {
			world.gems = Std.int(Math.min(999, world.gems + pickup.value));
			Sfx.play("gem", 0.8);
		} else if (item == "heart") {
			world.hp = Std.int(Math.min(world.maxHp, world.hp + 2));
			Sfx.play("heart");
		} else {
			var persistent = node.persistent;
			if (persistent != null && persistent.flag != "") {
				world.setFlag(persistent.flag);
			}
			world.request.type = RequestType.Item;
			world.request.item = item;
		}
	}

	static function sprite(item:String, tick:Int):Int {
		if (StringTools.startsWith(item, "gem_") || item == "sunstone") {
			return Gfx.animationFrame(item, World.tickTime(tick));
		}
		if (item == "heartc") {
			return Gfx.find("heart_container");
		}
		if (item == "key" || item == "bigkey" || item == "heart") {
			return Gfx.find(item);
		}
		return Gfx.find("gem_g_0");
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		var tick = world.tickCount;
		for (node in PickupNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			// Blinks before it vanishes
			var life = node.lifetime.life;
			if (life > 0.0 && life < 2.5 && Std.int(tick / 3) % 2 == 0) {
				continue;
			}
			var item = node.pickup.item;
			var motion = node.motion;
			var body:Body = e;
			var x = body.x;
			var y = body.y;
			var floating = item == "sunstone" || item == "heartc";
			var bob = floating && motion.vz == 0.0 ? Math.sin(world.time * 3.0) * 2.0 + 3.0 : 0.0;
			Gfx.sortKey(y);
			Gfx.draw("shadow", x, y, DrawOptions.shadow());
			Gfx.drawId(sprite(item, tick), x, y - motion.z - bob, world.drawOptions(e));
			if (item == "sunstone" && tick % 20 < 10) {
				Gfx.drawAnimation("sparkle", World.tickTime(tick), x + 8.0, y - 22.0 - bob);
			}
		}
	}
}
