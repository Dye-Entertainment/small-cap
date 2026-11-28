package game;

import game.Request.RequestType;
import game.objects.Block;
import game.objects.Door;
import render.DrawOptions;
import render.Gfx;

enum abstract PState(Int) {
	var Normal;
	var Swing;
	var Spin;
	var Roll;
	var Hurt;
	var Hold;
	var Dead;
	var Shrink;
	var Grow;
}

/** Eight sword directions, clockwise from right (angle = index * 45 degrees) **/
enum abstract Ori(Int) to Int {
	var R = 0;
	var DR = 1;
	var D = 2;
	var DL = 3;
	var L = 4;
	var UL = 5;
	var U = 6;
	var UR = 7;
}

private class SwordPose {
	public var ori:Ori;
	public var ox:Float;
	public var oy:Float;

	public function new(ori:Ori, ox:Float, oy:Float) {
		this.ori = ori;
		this.ox = ox;
		this.oy = oy;
	}
}

/** Pip: moving, the sword, rolling, getting hurt, and how all of that looks **/
class Player {
	static inline var HALF_WIDTH = 5.0;
	static inline var HEIGHT = 8.0;
	static inline var SWING_TIME = 0.22;
	static inline var SPIN_TIME = 0.45;
	static inline var CHARGE_TIME = 0.7;
	static inline var ROLL_TIME = 0.3;

	// Hilt positions relative to the feet for the three swing phases, per direction
	static final SWING:Array<Array<SwordPose>> = [
		/* down  */ [new SwordPose(R, 5, -9), new SwordPose(DR, 4, -7), new SwordPose(D, 1, -6)],
		/* up    */ [new SwordPose(L, -5, -12), new SwordPose(UL, -4, -14), new SwordPose(U, -1, -15)],
		/* left  */ [new SwordPose(U, -3, -15), new SwordPose(UL, -4, -13), new SwordPose(L, -5, -8)],
		/* right */ [new SwordPose(U, 3, -15), new SwordPose(UR, 4, -13), new SwordPose(R, 5, -8)],
	];
	static final SPIN_START:Array<Ori> = [D, U, L, R];
	static final TURN_ORDER:Array<Dir> = [Down, Left, Up, Right];

	public var x = 0.0;
	public var y = 0.0;
	public var dir:Dir = Down;
	public var state:PState = Normal;
	public var t = 0.0;
	public var anim = 0.0;
	public var moving = false;
	public var iframes = 0.0;
	public var knockX = 0.0;
	public var knockY = 0.0;
	public var hp = 6;
	public var maxHp = 6;
	public var charging = false;
	public var charge = 0.0;
	public var pushT = 0.0;
	public var rollCooldown = 0.0;
	public var rollX = 0.0;
	public var rollY = 0.0;
	public var scale = 1.0;
	public var swingStamp = 0;
	public var holdItem = "";

	public function new() {}

	public inline function box():Box {
		return new Box(x - HALF_WIDTH, y - HEIGHT, x + HALF_WIDTH, y);
	}

	/** Stands up fresh at a spawn point **/
	public function enterArea():Void {
		state = Normal;
		t = 0.0;
		charging = false;
		scale = 1.0;
		knockX = 0.0;
		knockY = 0.0;
	}

	function blocked(world:World, px:Float, py:Float):Bool {
		return world.boxBlocked(px - HALF_WIDTH, py - HEIGHT, px + HALF_WIDTH, py, null, true);
	}

	/** Moves along one axis pixel by pixel, sliding around corners; false when it hit something **/
	function moveAxis(world:World, dx:Float, dy:Float):Bool {
		var steps = Math.ceil(Math.max(Math.abs(dx), Math.abs(dy)));
		if (steps <= 0) {
			return true;
		}
		var sx = dx / steps;
		var sy = dy / steps;
		for (i in 0...steps) {
			if (!blocked(world, x + sx, y + sy)) {
				x += sx;
				y += sy;
				continue;
			}
			// If a small sideways shift frees the way, nudge toward it
			for (off in 1...7) {
				for (sign in [-1, 1]) {
					var ox:Float = sx == 0.0 ? off * sign : 0.0;
					var oy:Float = sy == 0.0 ? off * sign : 0.0;
					if (!blocked(world, x + ox, y + oy) && !blocked(world, x + ox + sx, y + oy + sy)) {
						var nx = sx == 0.0 ? sign * 0.75 : 0.0;
						var ny = sy == 0.0 ? sign * 0.75 : 0.0;
						if (!blocked(world, x + nx, y + ny)) {
							x += nx;
							y += ny;
						}
						return false;
					}
				}
			}
			return false;
		}
		return true;
	}

	/** Walking into a block pushes it, walking into a locked door tries to unlock it **/
	function push(world:World, dx:Float, dy:Float):Void {
		var cardinal = (dx == 0.0) != (dy == 0.0);
		if (!cardinal) {
			pushT = 0.0;
			return;
		}
		var px = dx > 0 ? 1.0 : (dx < 0 ? -1.0 : 0.0);
		var py = dy > 0 ? 1.0 : (dy < 0 ? -1.0 : 0.0);
		var probe = new Box(x - HALF_WIDTH + px * 2.0, y - HEIGHT + py * 2.0, x + HALF_WIDTH + px * 2.0, y + py * 2.0);
		var e = world.blockingEntity(probe, true);
		if (e == null) {
			pushT = 0.0;
			return;
		}
		if (e.kind == Door) {
			(cast e : Door).tryUnlock(world);
			return;
		}
		if (e.kind != Block || e.state != 0) {
			pushT = 0.0;
			return;
		}
		pushT += World.TICK;
		if (pushT < 0.35) {
			return;
		}
		pushT = 0.0;
		(cast e : Block).tryPush(world, px, py);
	}

	function findInteractable(world:World):Null<Entity> {
		var cx = x + dir.dx() * 10.0;
		var cy = y - 4.0 + dir.dy() * 10.0;
		var probe = new Box(cx - 5.0, cy - 5.0, cx + 5.0, cy + 5.0);
		for (e in world.entities) {
			if (!e.alive || e.hidden) {
				continue;
			}
			var prompt = e.interactPrompt(world, probe);
			if (prompt != null) {
				foundPrompt = prompt;
				return e;
			}
		}
		return null;
	}

	var foundPrompt = "";

	/** Sword boxes hit everything in reach once per swing **/
	function swordHits(world:World, area:Box, damage:Int, stamp:Int):Void {
		var count = world.entities.length;
		for (i in 0...count) {
			var e = world.entities[i];
			if (!e.alive || e.hidden || e.hitStamp == stamp) {
				continue;
			}
			var target = e.box();
			target.y0 -= e.z;
			target.y1 -= e.z;
			if (area.overlaps(target)) {
				e.onSwordHit(world, damage, stamp);
			}
		}
	}

	function swingBox():Box {
		return switch (dir) {
			case Down: new Box(x - 13.0, y - 6.0, x + 13.0, y + 14.0);
			case Up: new Box(x - 13.0, y - 28.0, x + 13.0, y - 8.0);
			case Left: new Box(x - 21.0, y - 22.0, x - 2.0, y + 2.0);
			default: new Box(x + 2.0, y - 22.0, x + 21.0, y + 2.0);
		}
	}

	public function update(world:World, c:Controls):Void {
		t += World.TICK;
		iframes = Math.max(0.0, iframes - World.TICK);
		rollCooldown = Math.max(0.0, rollCooldown - World.TICK);
		moving = false;

		var ix = 0.0;
		var iy = 0.0;
		if (c.left.down)
			ix -= 1.0;
		if (c.right.down)
			ix += 1.0;
		if (c.up.down)
			iy -= 1.0;
		if (c.down.down)
			iy += 1.0;

		switch (state) {
			case Normal:
				foundPrompt = "";
				var target = findInteractable(world);
				if (!charging) {
					world.prompt = foundPrompt;
				}
				if (c.action.pressed && target != null && !charging) {
					target.interact(world);
					return;
				}
				if (c.sword.pressed && world.hasSword && !charging) {
					state = Swing;
					t = 0.0;
					swingStamp++;
					Sfx.play("sword", 0.8, world.rng.nextRange(0.95, 1.05));
					return;
				}
				if (c.roll.pressed && rollCooldown <= 0.0 && !charging) {
					state = Roll;
					t = 0.0;
					if (ix != 0.0 || iy != 0.0) {
						var len = Math.sqrt(ix * ix + iy * iy);
						rollX = ix / len;
						rollY = iy / len;
						if (Math.abs(ix) > 0.0 && iy == 0.0)
							dir = ix < 0 ? Left : Right;
						if (Math.abs(iy) > 0.0 && ix == 0.0)
							dir = iy < 0 ? Up : Down;
					} else {
						rollX = dir.dx();
						rollY = dir.dy();
					}
					Sfx.play("roll", 0.7);
					return;
				}
				if (charging) {
					var before = charge;
					charge += World.TICK;
					if (before < CHARGE_TIME && charge >= CHARGE_TIME) {
						Sfx.play("charge", 0.8);
					}
					if (!c.sword.down) {
						charging = false;
						if (charge >= CHARGE_TIME) {
							state = Spin;
							t = 0.0;
							swingStamp++;
							Sfx.play("spin");
							return;
						}
					}
				}
				if (ix != 0.0 || iy != 0.0) {
					if (!charging) {
						if (ix != 0.0 && iy == 0.0) {
							dir = ix < 0 ? Left : Right;
						} else if (iy != 0.0 && ix == 0.0) {
							dir = iy < 0 ? Up : Down;
						} else {
							var keep = (dir == Left && ix < 0) || (dir == Right && ix > 0) || (dir == Up && iy < 0) || (dir == Down && iy > 0);
							if (!keep)
								dir = ix < 0 ? Left : Right;
						}
					}
					var speed = charging ? 0.7 : 1.25;
					if (ix != 0.0 && iy != 0.0) {
						speed *= 0.7071;
					}
					var movedX = moveAxis(world, ix * speed, 0.0);
					var movedY = moveAxis(world, 0.0, iy * speed);
					moving = true;
					anim += World.TICK;
					if (!movedX || !movedY) {
						push(world, movedX ? 0.0 : ix, movedY ? 0.0 : iy);
					} else {
						pushT = 0.0;
					}
				} else {
					anim = 0.0;
					pushT = 0.0;
				}
			case Swing:
				swordHits(world, swingBox(), 1, swingStamp);
				if (knockX != 0.0) {
					moveAxis(world, knockX * 1.5, 0.0);
				}
				if (t >= SWING_TIME) {
					knockX = 0.0;
					state = Normal;
					t = 0.0;
					if (c.sword.down) {
						charging = true;
						charge = 0.0;
					}
				}
			case Spin:
				swordHits(world, new Box(x - 24.0, y - 30.0, x + 24.0, y + 16.0), 2, swingStamp);
				if (t >= SPIN_TIME) {
					state = Normal;
					t = 0.0;
					knockX = 0.0;
				}
			case Roll:
				var speed = 2.3;
				var okX = moveAxis(world, rollX * speed, 0.0);
				var okY = moveAxis(world, 0.0, rollY * speed);
				anim += World.TICK;
				var bonk = (!okX && rollX != 0.0 && rollY == 0.0) || (!okY && rollY != 0.0 && rollX == 0.0);
				if (bonk) {
					Sfx.play("thud", 0.7);
					world.shake = 0.15;
					state = Hurt;
					t = 0.1;
					knockX = -rollX * 0.6;
					knockY = -rollY * 0.6;
					rollCooldown = 0.3;
				} else if (t >= ROLL_TIME) {
					state = Normal;
					t = 0.0;
					rollCooldown = 0.15;
				}
			case Hurt:
				moveAxis(world, knockX * 2.4, 0.0);
				moveAxis(world, 0.0, knockY * 2.4);
				if (t >= 0.22) {
					state = Normal;
					t = 0.0;
					knockX = 0.0;
					knockY = 0.0;
				}
			case Dead:
				if (t >= 2.2 && world.request.type == RequestType.None) {
					world.request.type = RequestType.GameOver;
					t = -100.0;
				}
			default:
		}
	}

	/** The sword bounced off something hard: pushed back a little **/
	public function recoil(fromX:Float):Void {
		knockX = x < fromX ? -1.0 : 1.0;
		knockY = 0.0;
	}

	public function hurt(world:World, damage:Int, fromX:Float, fromY:Float):Void {
		if (iframes > 0.0 || state == Dead || state == Hold || state == Shrink || state == Grow || world.scroll.active) {
			return;
		}
		hp -= damage;
		iframes = 1.1;
		charging = false;
		var dx = x - fromX;
		var dy = y - fromY;
		var len = Math.sqrt(dx * dx + dy * dy);
		if (len < 0.01) {
			dx = -dir.dx();
			dy = -dir.dy();
		} else {
			dx /= len;
			dy /= len;
		}
		knockX = dx;
		knockY = dy;
		if (hp <= 0) {
			hp = 0;
			state = Dead;
			t = 0.0;
			Sfx.play("die");
			Sfx.music("none");
			return;
		}
		state = Hurt;
		t = 0.0;
		Sfx.play("hurt");
	}

	// Drawing

	static function drawSword(ori:Ori, px:Float, py:Float, flash:Float):Void {
		var o = new DrawOptions();
		o.flash = flash;
		var name = "sword_h";
		switch (ori) {
			case R:
			case L:
				o.flipX = true;
			case D:
				name = "sword_v";
			case U:
				name = "sword_v";
				o.flipY = true;
			case DR:
				name = "sword_d";
			case DL:
				name = "sword_d";
				o.flipX = true;
			case UR:
				name = "sword_d";
				o.flipY = true;
			case UL:
				name = "sword_d";
				o.flipX = true;
				o.flipY = true;
		}
		Gfx.draw(name, px, py, o);
	}

	static inline function swordBehind(ori:Ori):Bool {
		return ori == U || ori == UL || ori == UR;
	}

	public function draw(world:World):Void {
		var tick = world.tickCount;
		var blink = iframes > 0.0 && state != Hurt && Std.int(tick / 3) % 2 == 0;
		var o = new DrawOptions();
		o.flipX = dir == Left;
		o.scale = scale;
		o.flash = state == Hurt ? 0.8 : 0.0;
		var charged = charging && charge >= CHARGE_TIME;
		if (charged && Std.int(tick / 4) % 2 == 0) {
			o.flash = 0.35;
		}

		if (state != Dead || t < 1.2) {
			var shadow = DrawOptions.shadow();
			shadow.scale = scale;
			Gfx.draw("shadow", x, y, shadow);
		}

		// Sword pose for this frame, if any
		var pose:SwordPose = null;
		if (state == Swing) {
			var phase = Std.int(Math.min(2, Std.int(t / (SWING_TIME / 3.0))));
			pose = SWING[dir][phase];
		} else if (state == Spin) {
			var step = Std.int(t / SPIN_TIME * 9.0);
			var index = ((SPIN_START[dir] : Int) + step) % 8;
			var angle = index * 0.7854;
			pose = new SwordPose(cast index, Math.cos(angle) * 5.0, -8.0 + Math.sin(angle) * 4.0);
		} else if (charging && state == Normal) {
			pose = SWING[dir][2];
		}

		var swordFlash = charged ? 0.6 : 0.0;
		if (pose != null && swordBehind(pose.ori) && !blink) {
			drawSword(pose.ori, x + pose.ox, y + pose.oy, swordFlash);
		}

		if (!blink) {
			var name = "";
			var sprite = Gfx.NO_SPRITE;
			switch (state) {
				case Swing:
					name = "hero_atk_" + dir.spriteName();
				case Spin:
					var d = TURN_ORDER[Std.int(t / SPIN_TIME * 4.0) % 4];
					name = "hero_atk_" + d.spriteName();
					o.flipX = d == Left;
				case Roll:
					sprite = Gfx.animationFrame("hero_roll", t);
					o.flipX = rollX < 0.0;
				case Hold:
					name = "hero_hold";
					o.flipX = false;
				case Dead:
					if (t < 1.2) {
						var d = TURN_ORDER[Std.int(t * 10.0) % 4];
						name = "hero_" + d.spriteName() + "_0";
						o.flipX = d == Left;
					} else {
						name = "hero_lie";
						o.flipX = false;
					}
				default:
					name = "hero_" + dir.spriteName() + "_0";
					if (moving) {
						// Walking while charging the spin attack plays at 5/8 speed
						sprite = Gfx.animationFrame("hero_walk_" + dir.spriteName(), anim * (charging ? 5.0 / 8.0 : 1.0));
					}
			}
			if (state == Shrink || state == Grow) {
				name = "hero_down_0";
				sprite = Gfx.NO_SPRITE;
				o.flipX = false;
				o.flash = Std.int(tick / 3) % 2 == 0 ? 0.6 : 0.0;
			}
			if (sprite != Gfx.NO_SPRITE) {
				Gfx.drawId(sprite, x, y, o);
			} else {
				Gfx.draw(name, x, y, o);
			}
		}

		if (pose != null && !swordBehind(pose.ori) && !blink) {
			drawSword(pose.ori, x + pose.ox, y + pose.oy, swordFlash);
		}
		if (pose != null && charged) {
			var angle = (pose.ori : Int) * 0.7854;
			Gfx.drawAnimation("sparkle", Entity.tickTime(tick), x + pose.ox + Math.cos(angle) * 13.0, y + pose.oy + Math.sin(angle) * 13.0);
		}
		if (state == Hold && holdItem != "") {
			Gfx.draw(holdItem, x, y - 22.0);
		}
	}
}
