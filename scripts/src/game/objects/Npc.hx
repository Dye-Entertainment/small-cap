package game.objects;

import game.Request.RequestType;
import native.NativeMap.MapObjectData;
import render.DrawOptions;
import render.Gfx;

/**
	Villagers. Talking shows "text" (or "after" once "afterIf" holds), may hand over "give" and set
	"setFlag". "moveIf" puts them at tile (moveX, moveY); "wander" lets them stroll around home.
**/
class Npc extends Entity {
	public function new() {
		super(Npc);
	}

	override function setup(world:World, object:MapObjectData):Bool {
		variant = prop("npc");
		hw = 6.0;
		hh = 5.0;
		var moveIf = prop("moveIf");
		if (moveIf != "" && world.checkCondition(moveIf)) {
			x = Std.parseFloat(prop("moveX")) * World.TILE + 8.0;
			y = Std.parseFloat(prop("moveY")) * World.TILE + 16.0;
		}
		return true;
	}

	override function blocksMovement():Bool {
		return true;
	}

	override function interactPrompt(world:World, probe:Box):Null<String> {
		// Villagers can be talked to from a little further below
		return world.touches(new Box(probe.x0, probe.y0, probe.x1, probe.y1 + 6.0), this) ? "Talk" : null;
	}

	override function interact(world:World):Void {
		var p = world.player;
		dir = Dir.toward(p.x - x, p.y - y);
		var r = world.request;
		r.type = RequestType.Dialog;
		var afterIf = prop("afterIf");
		if (afterIf != "" && world.checkCondition(afterIf)) {
			r.pages = Text.splitPages(prop("after"));
		} else {
			r.pages = Text.splitPages(prop("text"));
			var give = prop("give");
			if (give != "" && !world.hasFlag("got_" + give)) {
				r.afterItem = give;
			}
		}
		if (prop("setFlag") != "") {
			world.setFlag(prop("setFlag"));
		}
	}

	override function update(world:World):Void {
		if (prop("wander") != "true") {
			return;
		}
		timer -= World.TICK;
		if (timer <= 0.0) {
			timer = world.rng.nextRange(0.8, 2.0);
			var choice = world.rng.nextInt(0, 5);
			state = choice < 4 ? 1 : 0;
			dir = choice % 4;
			if (Math.abs(x - homeX) > 36.0)
				dir = x > homeX ? Left : Right;
			else if (Math.abs(y - homeY) > 28.0)
				dir = y > homeY ? Up : Down;
		}
		if (state == 1) {
			var nx = x + dir.dx() * 0.6;
			var ny = y + dir.dy() * 0.6;
			var dest = new Box(nx - hw, ny - hh * 2.0, nx + hw, ny);
			if (!world.overlaps(dest, Collision.TILES) && !world.touchesPlayer(dest)) {
				x = nx;
				y = ny;
			} else {
				state = 0;
			}
		}
	}

	override function draw(world:World):Void {
		var o = drawOptions(world);
		// Only some villagers have sprites for every direction
		var d:Dir = variant == "tobi" || variant == "guard" ? dir : Down;
		o.flipX = d == Left;
		Gfx.draw("shadow", x, y, DrawOptions.shadow());
		// Walking, or standing and blinking now and then
		Gfx.drawAnimation(variant + (state == 1 ? "_walk_" : "_idle_") + d.spriteName(), anim, x, y, o);
	}
}
