package game.systems;

import components.Effect;
import components.Player;
import components.Seed;
import native.NativeCamera;

/**
	The camera and dungeon rooms. Outside dungeons the camera follows the player; in them it shows
	the player's room, and scrolls to the next one when the player walks out. While it scrolls
	(World.scrolling) the player walks a little way in and nothing else moves; then the systems that
	are RoomListeners reset the room.
**/
class RoomSystem extends GameSystem {
	static inline var SCROLL_TIME = 0.55;

	override function added():Void {
		if (fresh) {
			world.enterRoomAtPlayer();
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			updateScroll(dt);
			return;
		}
		startScrollIfNeeded();
		world.updateCamera();
	}

	function updateScroll(dt:Float):Void {
		var p:Body = world.player;
		p.moveTo(p.x + world.scrollPlayerX, p.y + world.scrollPlayerY);
		var player = Player.on(world.player);
		player.moving = true;
		player.anim += dt;
		if (NativeCamera.isScrolling()) {
			return;
		}
		world.room = world.scrollRoom;
		world.syncPlayer();
		var entered = world.playerRoom();
		for (system in scene.systems) {
			if (Std.isOfType(system, RoomListener)) {
				(cast system : RoomListener).roomEntered(entered);
			}
		}
		world.setFlag(world.mapName + ":room" + entered);
	}

	function startScrollIfNeeded():Void {
		if (!world.rooms) {
			return;
		}
		var next = world.playerRoom();
		if (next == world.room) {
			return;
		}
		var from = world.roomBounds(world.room);
		var to = world.roomBounds(next);
		world.scrollRoom = next;
		NativeCamera.scrollTo(to.x0, to.y0, SCROLL_TIME);
		// The player walks 28 pixels into the new room during the scroll
		var frames = SCROLL_TIME / World.TICK;
		world.scrollPlayerX = (to.x0 - from.x0) / World.SCREEN_W * 28.0 / frames;
		world.scrollPlayerY = (to.y0 - from.y0) / World.SCREEN_H * 28.0 / frames;
		var player = Player.on(world.player);
		player.state = PState.Normal;
		player.charging = false;
		// Effects and projectiles left in the old room vanish
		for (seed in Seed.all()) {
			world.kill(seed);
		}
		for (effect in Effect.all()) {
			world.kill(effect);
		}
	}
}
