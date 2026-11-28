package game;

import game.Request.RequestType;
import game.objects.Effect;
import game.objects.Pickup;
import native.NativeMap;
import render.Gfx;

class RoomScroll {
	public var active = false;
	public var t = 0.0;
	public var fromX = 0.0;
	public var fromY = 0.0;
	public var toX = 0.0;
	public var toY = 0.0;
	public var playerVX = 0.0;
	public var playerVY = 0.0;

	public function new() {}
}

/** One area being played: its map, the things in it, the player and the story flags. **/
class World {
	public static inline var TICK = 1.0 / 60.0;
	public static inline var TILE = 16;
	public static inline var SCREEN_W = 240.0;
	public static inline var SCREEN_H = 160.0;
	static inline var ROOM_W = SCREEN_W;
	static inline var ROOM_H = SCREEN_H;

	public var map:MapData = null;
	public var entities:Array<Entity> = [];
	/** Spawned during a tick; added after the update so the update loop sees a fixed list **/
	public var spawned:Array<Entity> = [];
	public var player = new Player();
	public var flags = new Map<String, Bool>();
	public var gems = 0;
	public var keys = 0;
	public var bigKey = false;
	public var hasSword = false;
	public var time = 0.0;
	public var cameraX = 0.0;
	public var cameraY = 0.0;
	public var roomX = 0;
	public var roomY = 0;
	public var scroll = new RoomScroll();
	public var shake = 0.0;
	public var request = new Request();
	public var prompt = "";
	public var spawnMap = "";
	public var spawnName = "";
	public var rng = new Rng(0xC0FFEE);
	public var bossDeathTimer = -1.0;
	public var tickCount = 0;
	/** Test hook: no regular enemies (SMALLCAP_PEACE) **/
	public var peaceful = false;

	public function new() {}

	public var mapName(get, never):String;

	inline function get_mapName():String {
		return map == null ? "" : map.name;
	}

	public var rooms(get, never):Bool;

	inline function get_rooms():Bool {
		return map != null && map.rooms;
	}

	public var pixelWidth(get, never):Float;

	inline function get_pixelWidth():Float {
		return map == null ? 0.0 : map.width * TILE;
	}

	public var pixelHeight(get, never):Float;

	inline function get_pixelHeight():Float {
		return map == null ? 0.0 : map.height * TILE;
	}

	// Flags and conditions

	public inline function hasFlag(flag:String):Bool {
		return flags.exists(flag);
	}

	public inline function setFlag(flag:String):Void {
		flags.set(flag, true);
	}

	/** "a&!b": flag a set and flag b not set; empty is always true **/
	public function checkCondition(condition:String):Bool {
		if (condition == null || condition == "") {
			return true;
		}
		for (part in condition.split("&")) {
			if (part == "") {
				continue;
			}
			if (part.charAt(0) == "!") {
				if (hasFlag(part.substr(1))) {
					return false;
				}
			} else if (!hasFlag(part)) {
				return false;
			}
		}
		return true;
	}

	// Map and collision

	public function isSolidTile(tx:Int, ty:Int):Bool {
		if (tx < 0 || ty < 0 || tx >= map.width || ty >= map.height) {
			return true;
		}
		return map.solid[ty * map.width + tx] != 0;
	}

	/**
		True if the box overlaps a solid tile or leaves the map. The box is rounded to single
		precision first: walking adds up tiny rounding errors, and a box that should end exactly on a
		tile edge would otherwise poke into the wall and stop the player half a step short.
	**/
	public function boxHitsTiles(x0:Float, y0:Float, x1:Float, y1:Float):Bool {
		x0 = fround(x0);
		y0 = fround(y0);
		x1 = fround(x1);
		y1 = fround(y1);
		var tx0 = Math.floor(x0 / TILE);
		var ty0 = Math.floor(y0 / TILE);
		var tx1 = Math.floor((x1 - 0.001) / TILE);
		var ty1 = Math.floor((y1 - 0.001) / TILE);
		for (ty in ty0...ty1 + 1) {
			for (tx in tx0...tx1 + 1) {
				if (isSolidTile(tx, ty)) {
					return true;
				}
			}
		}
		return false;
	}

	static inline function fround(value:Float):Float {
		return js.Syntax.code("Math.fround({0})", value);
	}

	public inline function blocks(e:Entity):Bool {
		return e.alive && !e.hidden && e.blocksMovement();
	}

	public function blockingEntity(box:Box, forPlayer:Bool):Null<Entity> {
		for (e in entities) {
			if (!blocks(e) || (!forPlayer && e.kind == Npc)) {
				continue;
			}
			if (box.overlaps(e.box())) {
				return e;
			}
		}
		return null;
	}

	public function boxBlocked(x0:Float, y0:Float, x1:Float, y1:Float, ignore:Null<Entity>, forPlayer:Bool):Bool {
		if (boxHitsTiles(x0, y0, x1, y1)) {
			return true;
		}
		var box = new Box(x0, y0, x1, y1);
		for (e in entities) {
			if (e == ignore || !blocks(e) || (!forPlayer && e.kind == Npc)) {
				continue;
			}
			if (box.overlaps(e.box())) {
				return true;
			}
		}
		return false;
	}

	public function roomIndexAt(x:Float, y:Float):Int {
		var cols = Std.int(Math.max(1, Std.int(map.width / 15)));
		var rx = Math.floor(x / ROOM_W);
		var ry = Math.floor(y / ROOM_H);
		return ry * cols + rx;
	}

	public function roomHasEnemies(room:Int):Bool {
		for (e in entities) {
			if (e.alive && !e.hidden && e.isEnemy() && e.room == room) {
				return true;
			}
		}
		return false;
	}

	/** Left, top, right, bottom of a room in pixels **/
	public function roomBounds(room:Int):Box {
		var cols = Std.int(Math.max(1, Std.int(map.width / 15)));
		var rx = (room % cols) * ROOM_W;
		var ry = Std.int(room / cols) * ROOM_H;
		return new Box(rx, ry, rx + ROOM_W, ry + ROOM_H);
	}

	/** Moves an actor one axis at a time; false if either axis was blocked **/
	public function moveActor(e:Entity, dx:Float, dy:Float):Bool {
		var ok = true;
		if (dx != 0.0 && !tryMove(e, dx, 0.0)) {
			ok = false;
		}
		if (dy != 0.0 && !tryMove(e, 0.0, dy)) {
			ok = false;
		}
		return ok;
	}

	function tryMove(e:Entity, mx:Float, my:Float):Bool {
		var nx = e.x + mx;
		var ny = e.y + my;
		var x0 = nx - e.hw;
		var y0 = ny - e.hh * 2.0;
		var x1 = nx + e.hw;
		var y1 = ny;
		if (rooms && e.room >= 0) {
			// Enemies stay inside their room, off its walls
			var bounds = roomBounds(e.room);
			if (x0 < bounds.x0 + TILE || x1 > bounds.x1 - TILE || y0 < bounds.y0 + TILE || y1 > bounds.y1 - TILE) {
				return false;
			}
		}
		if (e.kind == Bat) {
			if (x0 < 0 || y0 < 0 || x1 > pixelWidth || y1 > pixelHeight) {
				return false;
			}
		} else if (boxBlocked(x0, y0, x1, y1, e, false)) {
			return false;
		}
		e.x = nx;
		e.y = ny;
		return true;
	}

	// Spawning

	public function spawnEffect(sprite:String, x:Float, y:Float, duration:Float):Effect {
		var e = new Effect(sprite, x, y, duration);
		spawned.push(e);
		return e;
	}

	/** Sometimes a gem or a heart where a bush was cut or an enemy fell **/
	public function spawnDrop(x:Float, y:Float):Void {
		var r = rng.nextUnit();
		var variant = "";
		var value = 1;
		if (r < 0.28) {
			variant = "gem_g";
		} else if (r < 0.36) {
			variant = "gem_b";
			value = 5;
		} else if (r < 0.52 && player.hp < player.maxHp) {
			variant = "heart";
		}
		if (variant == "") {
			return;
		}
		var drop = Pickup.drop(variant, x, y, 2.2, 9.0);
		drop.value = value;
		spawned.push(drop);
	}

	// Items

	public function applyItem(item:String):Void {
		setFlag("got_" + item);
		switch (item) {
			case "sword":
				hasSword = true;
			case "key":
				keys++;
			case "bigkey":
				bigKey = true;
			case "heartc":
				player.maxHp += 2;
				player.hp = player.maxHp;
			case "gems20":
				gems = Std.int(Math.min(999, gems + 20));
			case "gems50":
				gems = Std.int(Math.min(999, gems + 50));
			case "heart":
				player.hp = player.maxHp;
			default:
		}
	}

	public function placePlayerAtSpawn(spawn:String):Void {
		for (o in map.objects) {
			if (o.type == "spawn" && o.name == spawn) {
				player.x = o.x + o.w * 0.5;
				player.y = o.y + o.h;
				player.dir = Dir.fromName(o.props.get("dir"));
				return;
			}
		}
		evogine.Log.warning('Spawn $spawn not found in ${map.name}');
		player.x = pixelWidth * 0.5;
		player.y = pixelHeight * 0.5;
	}

	/** Forces the next enterMap to reload the area (and so respawn everything in it) **/
	public function forgetMap():Void {
		map = null;
	}

	public function enterMap(name:String, spawn:String):Void {
		if (mapName != name) {
			var loaded = NativeMap.load(name);
			if (loaded == null) {
				return;
			}
			map = loaded;
		}
		entities = [];
		spawned = [];
		scroll.active = false;
		bossDeathTimer = -1.0;
		spawnMap = name;
		spawnName = spawn;
		for (o in map.objects) {
			var e = Spawner.spawn(this, o);
			if (e != null) {
				entities.push(e);
			}
		}
		placePlayerAtSpawn(spawn);
		player.enterArea();
		if (rooms) {
			roomX = Math.floor(player.x / ROOM_W);
			roomY = Math.floor((player.y - 4.0) / ROOM_H);
		}
		updateCamera();
	}

	public function updateCamera():Void {
		if (rooms) {
			if (!scroll.active) {
				cameraX = roomX * ROOM_W;
				cameraY = roomY * ROOM_H;
			}
			return;
		}
		var maxX = Math.max(0.0, pixelWidth - SCREEN_W);
		var maxY = Math.max(0.0, pixelHeight - SCREEN_H);
		cameraX = clamp(player.x - SCREEN_W * 0.5, 0.0, maxX);
		cameraY = clamp(player.y - 10.0 - SCREEN_H * 0.5, 0.0, maxY);
	}

	public static inline function clamp(value:Float, low:Float, high:Float):Float {
		return value < low ? low : (value > high ? high : value);
	}

	// The tick

	public function update(controls:Controls):Void {
		tickCount++;
		time += TICK;
		shake = Math.max(0.0, shake - TICK);
		prompt = "";
		if (scroll.active) {
			updateRoomScroll();
			return;
		}
		player.update(this, controls);
		updateObjects();
		updateBossDeath();
		for (e in spawned) {
			entities.push(e);
		}
		spawned = [];
		entities = entities.filter(e -> e.alive);
		startRoomScrollIfNeeded();
		updateCamera();
	}

	function updateObjects():Void {
		var playerRoom = rooms ? roomIndexAt(player.x, player.y - 4.0) : -1;
		var count = entities.length;
		for (i in 0...count) {
			var e = entities[i];
			if (!e.alive) {
				continue;
			}
			if (e.hidden) {
				if (checkCondition(e.prop("showIf"))) {
					e.hidden = false;
					spawnEffect("poof", e.x, e.y - 8.0, 0.32);
					Sfx.play("secret");
				}
				continue;
			}
			e.anim += TICK;
			if (e.isEnemy() || e.kind == Seed) {
				// Enemies only move in the room the player is in, and freeze once the player fell
				if (rooms && e.room != playerRoom) {
					continue;
				}
				if (player.state != Dead) {
					e.update(this);
				}
				continue;
			}
			e.update(this);
		}
	}

	function updateRoomScroll():Void {
		var s = scroll;
		var duration = 0.55;
		s.t += TICK;
		var k = Math.min(1.0, s.t / duration);
		var eased = k * k * (3.0 - 2.0 * k);
		cameraX = s.fromX + (s.toX - s.fromX) * eased;
		cameraY = s.fromY + (s.toY - s.fromY) * eased;
		player.x += s.playerVX;
		player.y += s.playerVY;
		player.moving = true;
		player.anim += TICK;
		if (k >= 1.0) {
			s.active = false;
			roomX = Math.floor(s.toX / ROOM_W + 0.5);
			roomY = Math.floor(s.toY / ROOM_H + 0.5);
			var room = roomIndexAt(player.x, player.y - 4.0);
			for (e in entities) {
				e.onRoomEntered(this, room);
			}
			setFlag(map.name + ":room" + room);
		}
	}

	function startRoomScrollIfNeeded():Void {
		if (!rooms) {
			return;
		}
		var rx = Math.floor(player.x / ROOM_W);
		var ry = Math.floor((player.y - 4.0) / ROOM_H);
		if (rx == roomX && ry == roomY) {
			return;
		}
		var s = scroll;
		s.active = true;
		s.t = 0.0;
		s.fromX = roomX * ROOM_W;
		s.fromY = roomY * ROOM_H;
		s.toX = rx * ROOM_W;
		s.toY = ry * ROOM_H;
		var frames = 0.55 / TICK;
		s.playerVX = (rx - roomX) * 28.0 / frames;
		s.playerVY = (ry - roomY) * 28.0 / frames;
		player.state = Normal;
		player.charging = false;
		// Effects and projectiles left in the old room vanish
		for (e in entities) {
			if (e.kind == Seed || e.kind == Effect) {
				e.alive = false;
			}
		}
	}

	function updateBossDeath():Void {
		if (bossDeathTimer < 0.0) {
			return;
		}
		bossDeathTimer += TICK;
		var boss:Entity = null;
		for (e in entities) {
			if (e.kind == Boss && e.alive) {
				boss = e;
			}
		}
		if (boss == null) {
			return;
		}
		boss.hurt = 0.2;
		if (tickCount % 8 == 0) {
			spawnEffect("poof", boss.x + rng.nextRange(-14.0, 14.0), boss.y - 12.0 + rng.nextRange(-12.0, 10.0), 0.32);
			Sfx.play("enemy_die", 0.6, rng.nextRange(0.8, 1.2));
		}
		if (bossDeathTimer > 2.0) {
			boss.alive = false;
			setFlag(boss.flag);
			setFlag("boss_dead");
			Sfx.play("boss_die");
			shake = 0.5;
			var heart = Pickup.drop("heartc", boss.x, boss.y, 3.0, -1.0);
			heart.flag = "roothollow:heartc";
			heart.hw = 7.0;
			heart.hh = 7.0;
			spawned.push(heart);
			bossDeathTimer = -1.0;
			Sfx.music("none");
		}
	}

	// Drawing

	public function render():Void {
		var sx = 0.0;
		var sy = 0.0;
		if (shake > 0.0) {
			sx = (tickCount * 7) % 5 - 2;
			sy = (tickCount * 3) % 3 - 1;
		}
		Gfx.setCamera(cameraX + sx, cameraY + sy);
		Gfx.drawTileLayer(Std.int(time * 2.0));

		// Flat things on the floor first
		for (e in entities) {
			if (e.alive && !e.hidden && e.isFlat()) {
				e.draw(this);
			}
		}
		for (e in entities) {
			e.drawUnder(this);
		}

		// Actors and objects sorted by their feet, the player among them
		var sorted = [for (e in entities) if (e.alive && !e.hidden && !e.isFlat() && !e.isOverlay()) e];
		haxe.ds.ArraySort.sort(sorted, (a, b) -> a.y < b.y ? -1 : (a.y > b.y ? 1 : 0));
		var playerDrawn = false;
		for (e in sorted) {
			if (!playerDrawn && e.y > player.y) {
				player.draw(this);
				playerDrawn = true;
			}
			e.draw(this);
		}
		if (!playerDrawn) {
			player.draw(this);
		}
		for (e in entities) {
			if (e.alive && e.isOverlay()) {
				e.draw(this);
			}
		}
	}
}
