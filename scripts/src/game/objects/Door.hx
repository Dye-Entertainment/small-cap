package game.objects;

import game.Request.RequestType;
import native.NativeMap.MapObjectData;
import render.Gfx;

/**
	"locked" doors take a small key, "boss" doors the Big Key. "shutter" doors close while the
	player's room has enemies, or follow "openIf" when set.
**/
class Door extends Entity {
	public function new() {
		super(Door);
	}

	override function setup(world:World, object:MapObjectData):Bool {
		if (world.hasFlag(flag)) {
			return false;
		}
		variant = prop("kind");
		state = 0;
		return true;
	}

	override function blocksMovement():Bool {
		return state == 0;
	}

	public function tryUnlock(world:World):Void {
		if (variant == "locked" && world.keys > 0) {
			world.keys--;
		} else if (variant == "boss" && world.bigKey) {
			// opens
		} else {
			if (world.tickCount % 90 == 0) {
				var r = world.request;
				r.type = RequestType.Dialog;
				r.pages = [
					variant == "boss" ? "A huge door with a big keyhole. You'll need the Big Key." : (variant == "locked" ? "It's locked. A small key would open it." : "")
				];
				if (variant == "shutter") {
					r.type = RequestType.None;
				}
			}
			return;
		}
		alive = false;
		world.setFlag(flag);
		Sfx.play("unlock");
		world.spawnEffect("poof", x, y - hh, 0.32);
	}

	override function update(world:World):Void {
		if (variant != "shutter") {
			return;
		}
		var closed:Bool;
		var openIf = prop("openIf");
		if (openIf != "") {
			closed = !world.checkCondition(openIf);
		} else {
			var p = world.player;
			var playerRoom = world.rooms ? world.roomIndexAt(p.x, p.y - 4.0) : -1;
			var door = box();
			var touches = false;
			if (playerRoom >= 0) {
				var room = world.roomBounds(playerRoom);
				touches = door.overlaps(room);
			}
			closed = touches && world.roomHasEnemies(playerRoom) && !p.box().overlaps(door);
		}
		var newState = closed ? 0 : 1;
		if (newState != state && timer > 0.0) {
			Sfx.play(closed ? "shutter" : "door");
		}
		state = newState;
		timer += World.TICK;
	}

	override function onRoomEntered(world:World, room:Int):Void {
		if (variant == "shutter") {
			// Lets the shutter sound play when it slams behind the player
			timer = 0.01;
		}
	}

	override function draw(world:World):Void {
		if (state != 0) {
			return;
		}
		var o = drawOptions(world);
		var name = "door_" + variant + (hh > hw ? "_h" : "_v");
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
