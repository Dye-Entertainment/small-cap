package game;

import evogine.Physics2D;
import evogine.Physics2D.MoveResult;
import evogine.Random;
import game.objects.Effect;
import game.objects.Pickup;
import native.NativeCamera;
import native.NativeFlags;
import native.NativeMap;
import render.Gfx;

/**
	One area being played: the things in it, the player and the story. Collisions, rooms, the
	camera, the story flags and the random numbers are the engine's and the game's C++ (see
	src/script/game_bindings.h); this decides what happens.
**/
class World {
	public static inline var TICK = 1.0 / 60.0;
	public static inline var TILE = 16;
	public static inline var SCREEN_W = 240.0;
	public static inline var SCREEN_H = 160.0;
	static inline var ROOM_SCROLL_TIME = 0.55;

	public var map:MapData = null;
	public var entities:Array<Entity> = [];
	/** Spawned during a tick; added after the update so the update loop sees a fixed list **/
	public var spawned:Array<Entity> = [];
	public var player = new Player();
	public var gems = 0;
	public var keys = 0;
	public var bigKey = false;
	public var hasSword = false;
	public var time = 0.0;
	/** The dungeon room the camera shows **/
	public var room = -1;
	var scrollRoom = -1;
	var scrollPlayerX = 0.0;
	var scrollPlayerY = 0.0;
	public var request = new Request();
	public var prompt = "";
	public var spawnMap = "";
	public var spawnName = "";
	public var rng = new Random(0xC0FFEE);
	public var bossDeathTimer = -1.0;
	public var tickCount = 0;
	/** Test hook: no regular enemies (SMALLCAP_PEACE) **/
	public var peaceful = false;

	final bySerial = new Map<Int, Entity>();
	var nextSerial = 1;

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
		return NativeFlags.has(flag);
	}

	public inline function setFlag(flag:String):Void {
		NativeFlags.set(flag);
	}

	/** "a&!b": flag a set and flag b not set; empty is always true **/
	public inline function checkCondition(condition:String):Bool {
		return NativeFlags.check(condition == null ? "" : condition);
	}

	public inline function shake(seconds:Float):Void {
		NativeCamera.shake(seconds);
	}

	// Rooms

	public inline function roomAt(x:Float, y:Float):Int {
		return NativeMap.roomAt(x, y);
	}

	public inline function roomBounds(room:Int):Box {
		return Box.fromArray(NativeMap.roomBounds(room));
	}

	public function roomHasEnemies(room:Int):Bool {
		return query(roomBounds(room), Collision.ENEMY).length > 0;
	}

	// Collisions: every entity has a collider in the physics2d world

	/** Puts an entity into the area **/
	function add(e:Entity):Void {
		e.serial = nextSerial++;
		bySerial.set(e.serial, e);
		var b = colliderBox(e);
		e.collider = Physics2D.addBox(b.x0, b.y0, b.x1, b.y1, Collision.categoryOf(e), e.serial);
		entities.push(e);
	}

	function remove(e:Entity):Void {
		Physics2D.remove(e.collider);
		bySerial.remove(e.serial);
	}

	/** Its box, raised by how high it is off the ground (what the sword hits) **/
	static inline function colliderBox(e:Entity):Box {
		return new Box(e.x - e.hw, e.y - e.hh * 2.0 - e.z, e.x + e.hw, e.y - e.z);
	}

	/** Moves the entity's collider to where the entity is and what it is now **/
	public function sync(e:Entity):Void {
		var b = colliderBox(e);
		Physics2D.sync(e.collider, b.x0, b.y0, b.x1, b.y1, Collision.categoryOf(e));
	}

	function syncAll():Void {
		for (e in entities) {
			sync(e);
		}
	}

	/** Something in the mask's categories overlaps the box **/
	public inline function overlaps(b:Box, mask:Int, ?ignore:Entity):Bool {
		return Physics2D.overlaps(b.x0, b.y0, b.x1, b.y1, mask, ignore == null ? 0 : ignore.collider);
	}

	/** The entities in the mask's categories overlapping the box, in spawn order **/
	public function query(b:Box, mask:Int):Array<Entity> {
		var found = [];
		for (serial in Physics2D.query(b.x0, b.y0, b.x1, b.y1, mask, 0)) {
			var e = bySerial.get(serial);
			if (e != null && e.alive && !e.hidden) {
				found.push(e);
			}
		}
		return found;
	}

	/** The box overlaps this entity's collider **/
	public inline function touches(b:Box, e:Entity):Bool {
		return Physics2D.overlapsCollider(b.x0, b.y0, b.x1, b.y1, e.collider);
	}

	/** The box overlaps the player's feet (warps, pickups, ...) **/
	public inline function touchesPlayer(b:Box):Bool {
		return Physics2D.overlapsCollider(b.x0, b.y0, b.x1, b.y1, player.feet);
	}

	/** The box overlaps the player's body, where things hurt **/
	public inline function hitsPlayer(b:Box):Bool {
		return Physics2D.overlapsCollider(b.x0, b.y0, b.x1, b.y1, player.body);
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
		sync(e);
		return ok;
	}

	function tryMove(e:Entity, dx:Float, dy:Float):Bool {
		var b = e.box();
		// Bats fly over everything but stay in the map
		var mask = e.kind == Bat ? 0 : Collision.ACTOR_BLOCKERS;
		var result:MoveResult;
		if (rooms && e.room >= 0) {
			// Enemies stay inside their room, off its walls
			var bounds = roomBounds(e.room);
			result = Physics2D.move(b.x0, b.y0, b.x1, b.y1, dx, dy, mask, e.collider, 0.0, 0, 0.0, bounds.x0 + TILE, bounds.y0 + TILE, bounds.x1 - TILE,
				bounds.y1 - TILE);
		} else if (e.kind == Bat) {
			result = Physics2D.move(b.x0, b.y0, b.x1, b.y1, dx, dy, mask, e.collider, 0.0, 0, 0.0, 0.0, 0.0, pixelWidth, pixelHeight);
		} else {
			result = Physics2D.move(b.x0, b.y0, b.x1, b.y1, dx, dy, mask, e.collider, 0.0, 0, 0.0);
		}
		if (result.blocked) {
			return false;
		}
		e.x += dx;
		e.y += dy;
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

	/** Loads the area afresh (everything in it respawns) and puts the player at `spawn` **/
	public function enterMap(name:String, spawn:String):Void {
		// The load starts a new collision world with the area's tiles
		var loaded = NativeMap.load(name);
		if (loaded == null) {
			return;
		}
		map = loaded;
		entities = [];
		spawned = [];
		bySerial.clear();
		bossDeathTimer = -1.0;
		spawnMap = name;
		spawnName = spawn;
		for (o in map.objects) {
			var e = Spawner.spawn(this, o);
			if (e != null) {
				add(e);
			}
		}
		placePlayerAtSpawn(spawn);
		player.enterArea();
		player.addColliders();
		enterRoomAtPlayer();
	}

	/** Shows the room the player stands in (or follows them outside dungeons), without scrolling **/
	public function enterRoomAtPlayer():Void {
		room = rooms ? roomAt(player.x, player.y - 4.0) : -1;
		NativeCamera.set(0.0, 0.0);
		player.syncColliders();
		updateCamera();
	}

	public function updateCamera():Void {
		if (rooms) {
			if (!NativeCamera.isScrolling()) {
				var bounds = roomBounds(room);
				NativeCamera.set(bounds.x0, bounds.y0);
			}
			return;
		}
		NativeCamera.follow(player.x, player.y - 10.0);
	}

	// The tick

	public function update(controls:Controls):Void {
		tickCount++;
		time += TICK;
		var scrolling = NativeCamera.isScrolling();
		NativeCamera.update(TICK);
		prompt = "";
		if (scrolling) {
			updateRoomScroll();
			return;
		}
		syncAll();
		player.update(this, controls);
		player.syncColliders();
		syncAll();
		updateObjects();
		updateBossDeath();
		for (e in spawned) {
			add(e);
		}
		spawned = [];
		var kept = [];
		for (e in entities) {
			if (e.alive) {
				kept.push(e);
			} else {
				remove(e);
			}
		}
		entities = kept;
		startRoomScrollIfNeeded();
		updateCamera();
	}

	function updateObjects():Void {
		var playerRoom = rooms ? roomAt(player.x, player.y - 4.0) : -1;
		var count = entities.length;
		for (i in 0...count) {
			var e = entities[i];
			if (!e.alive) {
				continue;
			}
			if (e.hidden) {
				if (checkCondition(e.prop("showIf"))) {
					e.hidden = false;
					sync(e);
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
					sync(e);
				}
				continue;
			}
			e.update(this);
			sync(e);
		}
	}

	function updateRoomScroll():Void {
		player.x += scrollPlayerX;
		player.y += scrollPlayerY;
		player.moving = true;
		player.anim += TICK;
		if (!NativeCamera.isScrolling()) {
			room = scrollRoom;
			player.syncColliders();
			var entered = roomAt(player.x, player.y - 4.0);
			for (e in entities) {
				e.onRoomEntered(this, entered);
				sync(e);
			}
			setFlag(map.name + ":room" + entered);
		}
	}

	function startRoomScrollIfNeeded():Void {
		if (!rooms) {
			return;
		}
		var next = roomAt(player.x, player.y - 4.0);
		if (next == room) {
			return;
		}
		var from = roomBounds(room);
		var to = roomBounds(next);
		scrollRoom = next;
		NativeCamera.scrollTo(to.x0, to.y0, ROOM_SCROLL_TIME);
		// The player walks 28 pixels into the new room during the scroll
		var frames = ROOM_SCROLL_TIME / TICK;
		scrollPlayerX = (to.x0 - from.x0) / SCREEN_W * 28.0 / frames;
		scrollPlayerY = (to.y0 - from.y0) / SCREEN_H * 28.0 / frames;
		player.state = Normal;
		player.charging = false;
		// Effects and projectiles left in the old room vanish
		for (e in entities) {
			if (e.kind == Seed || e.kind == Effect) {
				e.alive = false;
				sync(e);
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
			sync(boss);
			setFlag(boss.flag);
			setFlag("boss_dead");
			Sfx.play("boss_die");
			shake(0.5);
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
		NativeCamera.apply(tickCount);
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

		// Actors and objects by their feet, further down in front; the player in front of
		// anything level with it
		Gfx.beginSorted();
		for (e in entities) {
			if (e.alive && !e.hidden && !e.isFlat() && !e.isOverlay()) {
				Gfx.sortKey(e.y);
				e.draw(this);
			}
		}
		Gfx.sortKey(player.y);
		player.draw(this);
		Gfx.endSorted();

		for (e in entities) {
			if (e.alive && e.isOverlay()) {
				e.draw(this);
			}
		}
	}
}
