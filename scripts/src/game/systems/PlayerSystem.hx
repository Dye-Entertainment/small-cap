package game.systems;

import components.Actor;
import components.Block;
import components.Door;
import components.Hittable;
import components.Interactable;
import components.Interacted;
import components.Player;
import components.Pushed;
import components.Spawn;
import components.SwordHit;
import evogine.Physics2D;
import evogine.ecs.Entity;
import game.Nodes;
import game.Request.RequestType;
import native.NativeCamera;
import render.DrawOptions;
import render.Gfx;

/** Eight sword directions, clockwise from right (angle = index * 45 degrees) **/
enum abstract Ori(Int) from Int to Int {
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

/**
	Pip: moving, the sword, rolling, getting hurt, and how all of that looks. The player is an
	entity this system makes at the scene's Spawn named World.spawnName, with a Player component.

	What the player does to others are events on them, for their systems to take this tick:
	SwordHit (once per swing, see Hittable.stamp), Interacted (the action button on an
	Interactable) and Pushed (walking into a door, or into a block for a moment).
**/
class PlayerSystem extends GameSystem implements Drawer {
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

	override function added():Void {
		if (!fresh) {
			var players = Player.all();
			if (players.length > 0) {
				var p = players[0];
				world.player = p.entity;
				world.feet = p.feet;
				world.body = p.body;
			}
			return;
		}
		var e = world.create(0.0, 0.0);
		var p = Player.add(e);
		world.player = e;
		var body:Body = e;
		var found = false;
		for (spawn in Spawn.all()) {
			if (spawn.name == world.spawnName) {
				var at:Body = spawn.entity;
				body.moveTo(at.x, at.y);
				p.dir = Dir.fromName(spawn.dir);
				found = true;
				break;
			}
		}
		if (!found) {
			evogine.Log.warning('Spawn ${world.spawnName} not found in ${world.mapName}');
			body.moveTo(world.pixelWidth * 0.5, world.pixelHeight * 0.5);
		}
		var x = body.x;
		var y = body.y;
		world.feet = Physics2D.addBox(x - World.PLAYER_HALF_WIDTH, y - World.PLAYER_FEET_HEIGHT, x + World.PLAYER_HALF_WIDTH, y, Collision.PLAYER, e);
		world.body = Physics2D.addBox(x - World.PLAYER_HALF_WIDTH, y - World.PLAYER_BODY_HEIGHT, x + World.PLAYER_HALF_WIDTH, y, Collision.PLAYER_HURT, e);
		p.feet = world.feet;
		p.body = world.body;
	}

	// What others do to the player

	public static function hurt(world:World, damage:Int, fromX:Float, fromY:Float):Void {
		var p = Player.on(world.player);
		var state:PState = p.state;
		if (p.iframes > 0.0 || state == PState.Dead || state == Hold || state == Shrink || state == Grow || NativeCamera.isScrolling()) {
			return;
		}
		world.hp -= damage;
		p.iframes = 1.1;
		p.charging = false;
		var body:Body = world.player;
		var dx = body.x - fromX;
		var dy = body.y - fromY;
		var len = Math.sqrt(dx * dx + dy * dy);
		if (len < 0.01) {
			var dir:Dir = p.dir;
			dx = -dir.dx();
			dy = -dir.dy();
		} else {
			dx /= len;
			dy /= len;
		}
		p.knockX = dx;
		p.knockY = dy;
		p.t = 0.0;
		if (world.hp <= 0) {
			world.hp = 0;
			p.state = PState.Dead;
			Sfx.play("die");
			Sfx.music("none");
			return;
		}
		p.state = PState.Hurt;
		Sfx.play("hurt");
	}

	/** The sword bounced off something hard: pushed back a little **/
	public static function recoil(world:World, fromX:Float):Void {
		var p = Player.on(world.player);
		var body:Body = world.player;
		p.knockX = body.x < fromX ? -1.0 : 1.0;
		p.knockY = 0.0;
	}

	// The tick

	override function update(dt:Float):Void {
		if (world.scrolling || !world.player.valid) {
			return;
		}
		tick(Player.on(world.player), world.controls);
		world.syncPlayer();
	}

	/**
		Moves along one axis pixel by pixel, sliding around corners up to 6 pixels away; false when
		it hit something
	**/
	function moveAxis(dx:Float, dy:Float):Bool {
		var body:Body = world.player;
		var x = body.x;
		var y = body.y;
		var result = Physics2D.move(x - World.PLAYER_HALF_WIDTH, y - World.PLAYER_FEET_HEIGHT, x + World.PLAYER_HALF_WIDTH, y, dx, dy,
			Collision.PLAYER_BLOCKERS, world.feet, 1.0, 6, 0.75);
		body.moveTo(x + result.x, y + result.y);
		return !result.blocked;
	}

	/** Walking into a block pushes it (after a moment), walking into a door tries to open it **/
	function push(p:Player, dx:Float, dy:Float):Void {
		var cardinal = (dx == 0.0) != (dy == 0.0);
		if (!cardinal) {
			p.pushT = 0.0;
			return;
		}
		var px = dx > 0 ? 1.0 : (dx < 0 ? -1.0 : 0.0);
		var py = dy > 0 ? 1.0 : (dy < 0 ? -1.0 : 0.0);
		var body:Body = world.player;
		var x = body.x;
		var y = body.y;
		var probe = new Box(x - World.PLAYER_HALF_WIDTH + px * 2.0, y - World.PLAYER_FEET_HEIGHT + py * 2.0, x + World.PLAYER_HALF_WIDTH + px * 2.0,
			y + py * 2.0);
		var e = world.query(probe, Collision.SOLID | Collision.SOLID_NPC)[0];
		if (e == null) {
			p.pushT = 0.0;
			return;
		}
		if (e.has(Door.ID)) {
			pushed(e, px, py);
			return;
		}
		if (!e.has(Block.ID) || Actor.on(e).state != 0) {
			p.pushT = 0.0;
			return;
		}
		p.pushT += World.TICK;
		if (p.pushT < 0.35) {
			return;
		}
		p.pushT = 0.0;
		pushed(e, px, py);
	}

	static function pushed(e:Entity, px:Float, py:Float):Void {
		var event = Pushed.add(e);
		event.x = px;
		event.y = py;
	}

	/** The first Interactable the player could use now, and its prompt **/
	function findInteractable(p:Player):Null<Interactable> {
		// The first one in reach, in entity order
		var dir:Dir = p.dir;
		var body:Body = world.player;
		var cx = body.x + dir.dx() * 10.0;
		var cy = body.y - 4.0 + dir.dy() * 10.0;
		for (node in InteractableNode.all()) {
			var e = node.entity;
			var interactable = node.interactable;
			if (!world.live(e) || interactable.prompt == "") {
				continue;
			}
			if (interactable.requires != "" && !world.checkCondition(interactable.requires)) {
				continue;
			}
			if (interactable.facing != "" && interactable.facing != dir.name()) {
				continue;
			}
			var near = interactable.inside ? world.playerInside(e) : world.touches(new Box(cx - 5.0, cy - 5.0, cx + 5.0, cy + 5.0 + interactable.reach), e);
			if (near) {
				return interactable;
			}
		}
		return null;
	}

	/** Sword boxes hit everything in reach once per swing **/
	function swordHits(area:Box, damage:Int, stamp:Int):Void {
		for (e in world.query(area, Collision.ANY_ENTITY)) {
			var hittable = Hittable.of(e);
			if (hittable != null && hittable.stamp != stamp) {
				hittable.stamp = stamp;
				SwordHit.add(e).damage = damage;
			}
		}
	}

	function swingBox(dir:Dir):Box {
		var body:Body = world.player;
		var x = body.x;
		var y = body.y;
		return switch (dir) {
			case Down: new Box(x - 13.0, y - 6.0, x + 13.0, y + 14.0);
			case Up: new Box(x - 13.0, y - 28.0, x + 13.0, y - 8.0);
			case Left: new Box(x - 21.0, y - 22.0, x - 2.0, y + 2.0);
			default: new Box(x + 2.0, y - 22.0, x + 21.0, y + 2.0);
		}
	}

	function tick(p:Player, c:Controls):Void {
		var dt = World.TICK;
		p.t += dt;
		p.iframes = Math.max(0.0, p.iframes - dt);
		p.rollCooldown = Math.max(0.0, p.rollCooldown - dt);
		p.moving = false;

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

		var state:PState = p.state;
		switch (state) {
			case Normal:
				var charging = p.charging;
				var target = findInteractable(p);
				if (!charging) {
					world.prompt = target == null ? "" : target.prompt;
				}
				if (c.action.pressed && target != null && !charging) {
					Interacted.add(target.entity);
					return;
				}
				if (c.sword.pressed && world.hasSword && !charging) {
					p.state = PState.Swing;
					p.t = 0.0;
					p.swingStamp++;
					Sfx.play("sword", 0.8, world.rng.nextRange(0.95, 1.05));
					return;
				}
				if (c.roll.pressed && p.rollCooldown <= 0.0 && !charging) {
					p.state = PState.Roll;
					p.t = 0.0;
					if (ix != 0.0 || iy != 0.0) {
						var len = Math.sqrt(ix * ix + iy * iy);
						p.rollX = ix / len;
						p.rollY = iy / len;
						if (Math.abs(ix) > 0.0 && iy == 0.0)
							p.dir = ix < 0 ? Dir.Left : Dir.Right;
						if (Math.abs(iy) > 0.0 && ix == 0.0)
							p.dir = iy < 0 ? Dir.Up : Dir.Down;
					} else {
						var dir:Dir = p.dir;
						p.rollX = dir.dx();
						p.rollY = dir.dy();
					}
					Sfx.play("roll", 0.7);
					return;
				}
				if (charging) {
					var before = p.charge;
					p.charge = before + dt;
					if (before < CHARGE_TIME && p.charge >= CHARGE_TIME) {
						Sfx.play("charge", 0.8);
					}
					if (!c.sword.down) {
						p.charging = charging = false;
						if (p.charge >= CHARGE_TIME) {
							p.state = PState.Spin;
							p.t = 0.0;
							p.swingStamp++;
							Sfx.play("spin");
							return;
						}
					}
				}
				if (ix != 0.0 || iy != 0.0) {
					if (!charging) {
						var dir:Dir = p.dir;
						if (ix != 0.0 && iy == 0.0) {
							p.dir = ix < 0 ? Dir.Left : Dir.Right;
						} else if (iy != 0.0 && ix == 0.0) {
							p.dir = iy < 0 ? Dir.Up : Dir.Down;
						} else {
							var keep = (dir == Left && ix < 0) || (dir == Right && ix > 0) || (dir == Up && iy < 0) || (dir == Down && iy > 0);
							if (!keep)
								p.dir = ix < 0 ? Dir.Left : Dir.Right;
						}
					}
					var speed = charging ? 0.7 : 1.25;
					if (ix != 0.0 && iy != 0.0) {
						speed *= 0.7071;
					}
					var movedX = moveAxis(ix * speed, 0.0);
					var movedY = moveAxis(0.0, iy * speed);
					p.moving = true;
					p.anim += dt;
					if (!movedX || !movedY) {
						push(p, movedX ? 0.0 : ix, movedY ? 0.0 : iy);
					} else {
						p.pushT = 0.0;
					}
				} else {
					p.anim = 0.0;
					p.pushT = 0.0;
				}
			case Swing:
				swordHits(swingBox(p.dir), 1, p.swingStamp);
				if (p.knockX != 0.0) {
					moveAxis(p.knockX * 1.5, 0.0);
				}
				if (p.t >= SWING_TIME) {
					p.knockX = 0.0;
					p.state = PState.Normal;
					p.t = 0.0;
					if (c.sword.down) {
						p.charging = true;
						p.charge = 0.0;
					}
				}
			case Spin:
				var body:Body = world.player;
				var x = body.x;
				var y = body.y;
				swordHits(new Box(x - 24.0, y - 30.0, x + 24.0, y + 16.0), 2, p.swingStamp);
				if (p.t >= SPIN_TIME) {
					p.state = PState.Normal;
					p.t = 0.0;
					p.knockX = 0.0;
				}
			case Roll:
				var speed = 2.3;
				var rollX = p.rollX;
				var rollY = p.rollY;
				var okX = moveAxis(rollX * speed, 0.0);
				var okY = moveAxis(0.0, rollY * speed);
				p.anim += dt;
				var bonk = (!okX && rollX != 0.0 && rollY == 0.0) || (!okY && rollY != 0.0 && rollX == 0.0);
				if (bonk) {
					Sfx.play("thud", 0.7);
					world.shake(0.15);
					p.state = PState.Hurt;
					p.t = 0.1;
					p.knockX = -rollX * 0.6;
					p.knockY = -rollY * 0.6;
					p.rollCooldown = 0.3;
				} else if (p.t >= ROLL_TIME) {
					p.state = PState.Normal;
					p.t = 0.0;
					p.rollCooldown = 0.15;
				}
			case Hurt:
				moveAxis(p.knockX * 2.4, 0.0);
				moveAxis(0.0, p.knockY * 2.4);
				if (p.t >= 0.22) {
					p.state = PState.Normal;
					p.t = 0.0;
					p.knockX = 0.0;
					p.knockY = 0.0;
				}
			case PState.Dead:
				if (p.t >= 2.2 && world.request.type == RequestType.None) {
					world.request.type = RequestType.GameOver;
					p.t = -100.0;
				}
			default:
		}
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

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted || !world.player.valid) {
			return;
		}
		var p = Player.on(world.player);
		var body:Body = world.player;
		var x = body.x;
		var y = body.y;
		var state:PState = p.state;
		var dir:Dir = p.dir;
		var t = p.t;
		var scale = p.scale;
		var charging = p.charging;
		var tick = world.tickCount;
		Gfx.sortKey(y);

		var blink = p.iframes > 0.0 && state != Hurt && Std.int(tick / 3) % 2 == 0;
		var o = new DrawOptions();
		o.flipX = dir == Left;
		o.scale = scale;
		o.flash = state == Hurt ? 0.8 : 0.0;
		var charged = charging && p.charge >= CHARGE_TIME;
		if (charged && Std.int(tick / 4) % 2 == 0) {
			o.flash = 0.35;
		}

		if (state != PState.Dead || t < 1.2) {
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
			pose = new SwordPose(index, Math.cos(angle) * 5.0, -8.0 + Math.sin(angle) * 4.0);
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
					o.flipX = p.rollX < 0.0;
				case Hold:
					name = "hero_hold";
					o.flipX = false;
				case PState.Dead:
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
					if (p.moving) {
						// Walking while charging the spin attack plays at 5/8 speed
						sprite = Gfx.animationFrame("hero_walk_" + dir.spriteName(), p.anim * (charging ? 5.0 / 8.0 : 1.0));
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
			Gfx.drawAnimation("sparkle", World.tickTime(tick), x + pose.ox + Math.cos(angle) * 13.0, y + pose.oy + Math.sin(angle) * 13.0);
		}
		var holdItem = p.holdItem;
		if (state == Hold && holdItem != "") {
			Gfx.draw(holdItem, x, y - 22.0);
		}
	}
}
