package game.objects;

import render.Gfx;

/** Pressed by a block (or the player unless "heavy"); sets the "target" flag **/
class Switch extends Entity {
	public function new() {
		super(Switch);
	}

	override function isFlat():Bool {
		return true;
	}

	override function update(world:World):Void {
		var pressed = false;
		// Blocks resting on it, within 3 pixels
		for (b in world.query(new Box(x - 3.0, y - 3.0, x + 3.0, y + 3.0), Collision.SOLID)) {
			if (b.kind == Block && b.state == 0 && Math.abs(b.x - x) < 3.0 && Math.abs(b.y - y) < 3.0) {
				pressed = true;
			}
		}
		var p = world.player;
		if (prop("heavy") != "true" && Math.abs(p.x - x) < 7.0 && Math.abs(p.y - 4.0 - (y - 8.0)) < 7.0) {
			pressed = true;
		}
		var target = prop("target");
		if (pressed && state == 0) {
			Sfx.play("switch");
		}
		state = pressed ? 1 : 0;
		if (pressed && target != "" && !world.hasFlag(target)) {
			world.setFlag(target);
		}
	}

	override function draw(world:World):Void {
		var down = state == 1 || world.checkCondition(prop("target"));
		Gfx.draw(down ? "switch_down" : "switch_up", x, y);
	}
}
