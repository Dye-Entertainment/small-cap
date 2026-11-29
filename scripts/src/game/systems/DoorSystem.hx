package game.systems;

import components.Actor;
import components.Door;
import components.Persistent;
import components.Pushed;
import components.Solid;
import game.Nodes;
import game.Request.RequestType;
import render.Gfx;

/**
	Doors are solid while closed (Actor.state 0). "locked" doors take a small key and "boss" doors
	the Big Key when pushed; "shutter" doors close while the player's room has enemies, or follow
	"openIf" when it is set. Opened locked doors stay open (their persistent flag).
**/
class DoorSystem extends GameSystem implements Drawer implements RoomListener {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (door in Door.all()) {
			var e = door.entity;
			if (world.hasFlag(Persistent.on(e).flag)) {
				e.destroy();
				continue;
			}
			Actor.on(e).state = 0;
			Solid.add(e);
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in DoorNode.all()) {
			var e = node.entity;
			if (!world.live(e)) {
				continue;
			}
			if (e.has(Pushed.ID)) {
				e.remove(Pushed.ID);
				tryUnlock(node);
				if (!world.live(e)) {
					continue;
				}
			}
			if (node.door.kind == "shutter") {
				updateShutter(node, dt);
			}
		}
	}

	function tryUnlock(node:DoorNode):Void {
		var kind = node.door.kind;
		if (kind == "locked" && world.keys > 0) {
			world.keys--;
		} else if (kind == "boss" && world.bigKey) {
			// opens
		} else {
			if (world.tickCount % 90 == 0 && kind != "shutter") {
				var r = world.request;
				r.type = RequestType.Dialog;
				r.pages = [
					kind == "boss" ? "A huge door with a big keyhole. You'll need the Big Key." : (kind == "locked" ? "It's locked. A small key would open it." : "")
				];
			}
			return;
		}
		var e = node.entity;
		var body:Body = e;
		world.kill(e);
		world.setFlag(node.persistent.flag);
		Sfx.play("unlock");
		world.spawnEffect("poof", body.x, body.y - body.hh, 0.32);
	}

	function updateShutter(node:DoorNode, dt:Float):Void {
		var e = node.entity;
		var actor = node.actor;
		var closed:Bool;
		var conditions = node.conditions;
		if (conditions != null && conditions.openIf != "") {
			closed = !world.checkCondition(conditions.openIf);
		} else {
			var playerRoom = world.playerRoom();
			var touches = playerRoom >= 0 && world.touches(world.roomBounds(playerRoom), e);
			// Never shuts on the player
			closed = touches && world.roomHasEnemies(playerRoom) && !world.touchesPlayer((e : Body).box());
		}
		var state = closed ? 0 : 1;
		if (state != actor.state && actor.timer > 0.0) {
			Sfx.play(closed ? "shutter" : "door");
		}
		if (state != actor.state) {
			actor.state = state;
			if (closed) {
				Solid.add(e);
			} else {
				e.remove(Solid.ID);
			}
			world.sync(e);
		}
		actor.timer += dt;
	}

	public function roomEntered(room:Int):Void {
		for (node in DoorNode.all()) {
			// Lets the shutter sound play when it slams behind the player
			if (node.door.kind == "shutter" && world.live(node.entity)) {
				node.actor.timer = 0.01;
			}
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in DoorNode.all()) {
			var e = node.entity;
			if (!world.live(e) || node.actor.state != 0) {
				continue;
			}
			var body:Body = e;
			var x = body.x;
			var y = body.y;
			var hw = body.hw;
			var hh = body.hh;
			var o = world.drawOptions(e);
			var name = "door_" + node.door.kind + (hh > hw ? "_h" : "_v");
			Gfx.sortKey(y);
			var ty = y - hh * 2.0;
			while (ty < y - 1.0) {
				var tx = x - hw;
				while (tx < x + hw - 1.0) {
					Gfx.draw(name, tx + 8.0, ty + 16.0, o);
					tx += World.TILE;
				}
				ty += World.TILE;
			}
		}
	}
}
