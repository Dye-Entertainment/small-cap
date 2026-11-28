package game.objects;

import render.Gfx;

/** Short-lived visuals: leaves, shards, dust, poofs, hit sparks, sparkles **/
class Effect extends Entity {
	public function new(sprite:String, x:Float, y:Float, duration:Float) {
		super(Effect);
		variant = sprite;
		this.x = x;
		this.y = y;
		life = duration;
		timer = duration;
		value = sprite == "poof" ? 4 : (sprite == "sparkle" ? 3 : (sprite == "shard" ? 1 : 2));
	}

	override function isFlat():Bool {
		return variant == "dust";
	}

	override function isOverlay():Bool {
		return variant != "dust";
	}

	override function update(world:World):Void {
		x += vx;
		y += vy;
		vx *= 0.92;
		vy *= 0.92;
		life -= World.TICK;
		if (life <= 0.0) {
			alive = false;
		}
	}

	/** 0 when it starts, 1 when it ends **/
	function progress():Float {
		return World.clamp(1.0 - Math.max(0.0, life) / Math.max(0.001, timer), 0.0, 0.999);
	}

	override function draw(world:World):Void {
		if (variant == "dust") {
			Gfx.drawAnimation("effect_dust", progress() * Gfx.animationDuration("effect_dust"), x, y);
			return;
		}
		var o = drawOptions(world);
		if (variant == "leaf") {
			Gfx.drawAnimation("leaf", Entity.tickTime(world.tickCount), x, y, o);
		} else if (variant == "shard") {
			Gfx.draw("shard", x, y, o);
		} else {
			// One-shot animations play once over the effect's lifetime
			var animation = "effect_" + variant;
			Gfx.drawAnimation(animation, progress() * Gfx.animationDuration(animation), x, y, o);
		}
	}
}
