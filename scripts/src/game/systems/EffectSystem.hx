package game.systems;

import game.Nodes;
import render.Gfx;

/** Short-lived visuals (World.spawnEffect): they drift, slow down and play once over their lifetime **/
class EffectSystem extends GameSystem implements Drawer {
	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in EffectNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var motion = node.motion;
			var vx = motion.vx;
			var vy = motion.vy;
			if (vx != 0.0 || vy != 0.0) {
				var body:Body = e;
				body.moveTo(body.x + vx, body.y + vy);
				motion.vx = vx * 0.92;
				motion.vy = vy * 0.92;
			}
			var lifetime = node.lifetime;
			lifetime.life -= dt;
			if (lifetime.life <= 0.0) {
				world.kill(e);
			}
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Flat && layer != Layer.Overlay) {
			return;
		}
		for (node in EffectNode.all()) {
			var e = node.entity;
			var sprite = node.effect.sprite;
			// Dust lies on the floor, the rest is drawn over everything
			if (!world.live(e) || (sprite == "dust") != (layer == Layer.Flat)) {
				continue;
			}
			var body:Body = e;
			var x = body.x;
			var y = body.y;
			var lifetime = node.lifetime;
			// 0 when it starts, 1 when it ends
			var progress = Math.min(1.0 - Math.max(0.0, lifetime.life) / Math.max(0.001, lifetime.duration), 0.999);
			if (sprite == "dust") {
				Gfx.drawAnimation("effect_dust", progress * Gfx.animationDuration("effect_dust"), x, y);
			} else if (sprite == "leaf") {
				Gfx.drawAnimation("leaf", World.tickTime(world.tickCount), x, y, world.drawOptions(e));
			} else if (sprite == "shard") {
				Gfx.draw("shard", x, y, world.drawOptions(e));
			} else {
				// One-shot animations play once over the effect's lifetime
				var animation = "effect_" + sprite;
				Gfx.drawAnimation(animation, progress * Gfx.animationDuration(animation), x, y, world.drawOptions(e));
			}
		}
	}
}
