package game.objects;

import game.Request.RequestType;
import native.NativeMap.MapObjectData;
import render.DrawOptions;
import render.Gfx;

/** Gems and hearts are collected on touch; anything else is an item to hold up **/
class Pickup extends Entity {
	public function new() {
		super(Pickup);
	}

	/** A pickup that pops out of something and blinks away after `life` seconds (-1: stays) **/
	public static function drop(item:String, x:Float, y:Float, vz:Float, life:Float):Pickup {
		var e = new Pickup();
		e.variant = item;
		e.x = x;
		e.y = y;
		e.hw = 4.0;
		e.hh = 4.0;
		e.vz = vz;
		e.life = life;
		return e;
	}

	override function setup(world:World, object:MapObjectData):Bool {
		if (world.hasFlag(flag)) {
			return false;
		}
		variant = prop("item");
		hw = 7.0;
		hh = 7.0;
		return true;
	}

	override function update(world:World):Void {
		z += vz;
		vz -= 0.18;
		if (z <= 0.0) {
			z = 0.0;
			vz = Math.abs(vz) > 0.8 ? -vz * 0.45 : 0.0;
		}
		if (life > 0.0) {
			life -= World.TICK;
			if (life <= 0.0) {
				alive = false;
				return;
			}
		}
		var p = world.player;
		if (z < 6.0 && world.touchesPlayer(box()) && p.state != Dead && world.request.type == RequestType.None) {
			if (StringTools.startsWith(variant, "gem")) {
				world.gems = Std.int(Math.min(999, world.gems + value));
				Sfx.play("gem", 0.8);
				alive = false;
			} else if (variant == "heart") {
				p.hp = Std.int(Math.min(p.maxHp, p.hp + 2));
				Sfx.play("heart");
				alive = false;
			} else {
				alive = false;
				if (flag != "") {
					world.setFlag(flag);
				}
				world.request.type = RequestType.Item;
				world.request.item = variant;
			}
		}
	}

	function sprite(tick:Int):Int {
		if (StringTools.startsWith(variant, "gem_") || variant == "sunstone") {
			return Gfx.animationFrame(variant, Entity.tickTime(tick));
		}
		if (variant == "heartc") {
			return Gfx.find("heart_container");
		}
		if (variant == "key" || variant == "bigkey" || variant == "heart") {
			return Gfx.find(variant);
		}
		return Gfx.find("gem_g_0");
	}

	override function draw(world:World):Void {
		var tick = world.tickCount;
		// Blinks before it vanishes
		if (life > 0.0 && life < 2.5 && Std.int(tick / 3) % 2 == 0) {
			return;
		}
		var floating = variant == "sunstone" || variant == "heartc";
		var bob = floating && vz == 0.0 ? Math.sin(world.time * 3.0) * 2.0 + 3.0 : 0.0;
		Gfx.draw("shadow", x, y, DrawOptions.shadow());
		Gfx.drawId(sprite(tick), x, y - z - bob, drawOptions(world));
		if (variant == "sunstone" && tick % 20 < 10) {
			Gfx.drawAnimation("sparkle", Entity.tickTime(tick), x + 8.0, y - 22.0 - bob);
		}
	}
}
