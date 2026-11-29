package game.systems;

import game.Nodes;
import components.Interactable;
import components.Interacted;
import components.Npc;
import components.Solid;
import game.Request.RequestType;
import render.DrawOptions;
import render.Gfx;

/**
	Villagers. Talking shows "text" (or "after" once "afterIf" holds), may hand over "give" and set
	"setFlag". "moveIf" puts them at tile (moveX, moveY); "wander" lets them stroll around home.
**/
class NpcSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (npc in Npc.all()) {
			var e = npc.entity;
			Solid.add(e).npc = true;
			var interactable = Interactable.add(e);
			interactable.prompt = "Talk";
			// Villagers can be talked to from a little further below
			interactable.reach = 6.0;
			if (npc.moveIf != "" && world.checkCondition(npc.moveIf)) {
				(e : Body).moveTo(npc.moveX * World.TILE + 8.0, npc.moveY * World.TILE + 16.0);
			}
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in NpcNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			if (e.has(Interacted.ID)) {
				e.remove(Interacted.ID);
				talk(node);
			}
			if (node.npc.wander) {
				wander(node, dt);
			}
		}
	}

	function talk(node:NpcNode):Void {
		var npc = node.npc;
		var body:Body = node.entity;
		var player:Body = world.player;
		node.actor.dir = Dir.toward(player.x - body.x, player.y - body.y);
		var r = world.request;
		r.type = RequestType.Dialog;
		if (npc.afterIf != "" && world.checkCondition(npc.afterIf)) {
			r.pages = Text.splitPages(npc.after);
		} else {
			r.pages = Text.splitPages(npc.text);
			if (npc.give != "" && !world.hasFlag("got_" + npc.give)) {
				r.afterItem = npc.give;
			}
		}
		if (npc.setFlag != "") {
			world.setFlag(npc.setFlag);
		}
	}

	function wander(node:NpcNode, dt:Float):Void {
		var e = node.entity;
		var actor = node.actor;
		var body:Body = e;
		var x = body.x;
		var y = body.y;
		actor.timer -= dt;
		if (actor.timer <= 0.0) {
			actor.timer = world.rng.nextRange(0.8, 2.0);
			var choice = world.rng.nextInt(0, 5);
			actor.state = choice < 4 ? 1 : 0;
			actor.dir = choice % 4;
			var home = node.home;
			if (Math.abs(x - home.x) > 36.0)
				actor.dir = x > home.x ? Dir.Left : Dir.Right;
			else if (Math.abs(y - home.y) > 28.0)
				actor.dir = y > home.y ? Dir.Up : Dir.Down;
		}
		if (actor.state == 1) {
			var dir:Dir = actor.dir;
			var nx = x + dir.dx() * 0.6;
			var ny = y + dir.dy() * 0.6;
			var hw = body.hw;
			var hh = body.hh;
			var dest = new Box(nx - hw, ny - hh * 2.0, nx + hw, ny);
			if (!world.overlaps(dest, Collision.TILES) && !world.touchesPlayer(dest)) {
				body.moveTo(nx, ny);
				world.sync(e);
			} else {
				actor.state = 0;
			}
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in NpcNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			var body:Body = e;
			var actor = node.actor;
			var o = world.drawOptions(e);
			var name = node.npc.npc;
			// Only some villagers have sprites for every direction
			var d:Dir = name == "tobi" || name == "guard" ? actor.dir : Down;
			o.flipX = d == Left;
			Gfx.sortKey(body.y);
			Gfx.draw("shadow", body.x, body.y, DrawOptions.shadow());
			// Walking, or standing and blinking now and then
			Gfx.drawAnimation(name + (actor.state == 1 ? "_walk_" : "_idle_") + d.spriteName(), actor.anim, body.x, body.y, o);
		}
	}
}
