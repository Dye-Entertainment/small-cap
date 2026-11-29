package game;

import components.Actor;
import components.Area;
import components.Bat;
import components.Collider;
import components.Dead;
import components.Effect;
import components.Hidden;
import components.Hittable;
import components.Lifetime;
import components.Motion;
import components.Pickup;
import components.Room;
import components.Transform;
import evogine.Physics2D;
import evogine.Physics2D.MoveResult;
import evogine.Random;
import evogine.ecs.Ecs;
import evogine.ecs.Entity;
import evogine.ecs.Scene;
import native.NativeCamera;
import native.NativeFlags;
import native.NativeMap;
import render.DrawOptions;

/**
	The area being played and the story around it: what the systems share. The entities are the
	area's scene (evogine.ecs, in C++) and what they do is its systems (game.systems); collisions,
	rooms, the camera, the story flags and the random numbers are C++ too (src/script/game_bindings.h).
**/
class World {
	public static inline var TICK = 1.0 / 60.0;
	public static inline var TILE = 16;
	public static inline var SCREEN_W = 240.0;
	public static inline var SCREEN_H = 160.0;

	/** The player's colliders: the feet walk into things, the body gets hurt **/
	public static inline var PLAYER_HALF_WIDTH = 5.0;
	public static inline var PLAYER_FEET_HEIGHT = 8.0;
	public static inline var PLAYER_BODY_HEIGHT = 13.0;

	/** The world the systems work on **/
	public static var current(default, null):World;

	public var map:MapData = null;
	/** The area's scene and its systems **/
	public var scene:Scene = null;

	/** The player's entity and its colliders: the feet (Collision.PLAYER) and body (PLAYER_HURT) **/
	public var player:Entity = Entity.NONE;
	public var feet = 0;
	public var body = 0;

	// What the player has, across areas
	public var hp = 6;
	public var maxHp = 6;
	public var gems = 0;
	public var keys = 0;
	public var bigKey = false;
	public var hasSword = false;

	/** This tick's buttons **/
	public var controls = new Controls();
	public var time = 0.0;
	public var tickCount = 0;
	/** The camera scrolls between dungeon rooms this tick: everything but the player stands still **/
	public var scrolling = false;
	/** The dungeon room the camera shows **/
	public var room = -1;
	public var scrollRoom = -1;
	public var scrollPlayerX = 0.0;
	public var scrollPlayerY = 0.0;

	/** What the game should do once the tick is over **/
	public var request = new Request();
	/** The action the player could take ("Talk", "Open", ...) **/
	public var prompt = "";
	public var spawnMap = "";
	public var spawnName = "";
	public var rng = new Random(0xC0FFEE);
	/** Test hook: no regular enemies (SMALLCAP_PEACE) **/
	public var peaceful = false;

	public function new() {
		current = this;
	}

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

	// Areas

	/** Loads an area's scene afresh (everything in it respawns); its systems put the player at `spawn` **/
	public function enterMap(name:String, spawn:String):Bool {
		var path = 'game://scenes/$name.scene.json';
		if (scene != null) {
			scene.dispose();
			scene = null;
		}
		player = Entity.NONE;
		spawnMap = name;
		spawnName = spawn;
		room = -1;
		scrolling = false;
		var data = Ecs.load(path);
		// The map reads the scene's MapInfo and starts a new collision world with its tiles
		var loaded = data == null ? null : NativeMap.load(name);
		if (loaded == null) {
			evogine.Log.error('Cannot load area $name');
			return false;
		}
		map = loaded;
		scene = Scene.start(path, data.systems, data.ids);
		return true;
	}

	/**
		Starts new systems on the area that is still loaded: after a hot reload, the entities and
		their colliders stayed in C++
	**/
	public function resume(path:String, systems:Array<String>):Bool {
		var loaded = NativeMap.current();
		if (loaded == null) {
			return false;
		}
		map = loaded;
		scene = Scene.start(path, systems);
		return true;
	}

	/** One fixed tick of the area **/
	public function tick(controls:Controls):Void {
		this.controls = controls;
		tickCount++;
		time += TICK;
		scrolling = NativeCamera.isScrolling();
		NativeCamera.update(TICK);
		prompt = "";
		if (scene != null) {
			scene.update(TICK);
		}
	}

	public function render():Void {
		if (scene != null) {
			scene.render();
		}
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

	// Rooms and the camera

	public inline function roomAt(x:Float, y:Float):Int {
		return NativeMap.roomAt(x, y);
	}

	public inline function roomBounds(room:Int):Box {
		return Box.fromArray(NativeMap.roomBounds(room));
	}

	/** The room the player stands in, -1 outside dungeons **/
	public function playerRoom():Int {
		var p:Body = player;
		return rooms ? roomAt(p.x, p.y - 4.0) : -1;
	}

	public function roomHasEnemies(room:Int):Bool {
		return query(roomBounds(room), Collision.ENEMY).length > 0;
	}

	/** Shows the room the player stands in (or follows them outside dungeons), without scrolling **/
	public function enterRoomAtPlayer():Void {
		room = playerRoom();
		NativeCamera.set(0.0, 0.0);
		syncPlayer();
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
		var p:Body = player;
		NativeCamera.follow(p.x, p.y - 10.0);
	}

	// Entities

	/** Still in play: not dead (removed at the end of the tick) and not hidden **/
	public inline function live(e:Entity):Bool {
		return e.valid && !e.has(Dead.ID) && !e.has(Hidden.ID);
	}

	/** Gone at the end of the tick; out of every collision query right away **/
	public function kill(e:Entity):Void {
		if (!e.valid || e.has(Dead.ID)) {
			return;
		}
		Dead.add(e);
		sync(e);
	}

	/** A new entity at a pivot, with a Transform (and nothing else) **/
	public function create(x:Float, y:Float):Entity {
		var e = Entity.create();
		Transform.add(e);
		(e : Body).moveTo(x, y);
		return e;
	}

	// Collisions: every entity with an Area has a collider in the physics2d world

	/** Gives the entity its collider **/
	public function addCollider(e:Entity):Void {
		var b = (e : Body).raisedBox();
		var category = Collision.categoryOf(e);
		var collider = Collider.add(e);
		collider.id = Physics2D.addBox(b.x0, b.y0, b.x1, b.y1, category, e);
		collider.category = category;
	}

	public function removeCollider(e:Entity):Void {
		var collider = Collider.of(e);
		if (collider != null) {
			Physics2D.remove(collider.id);
			e.remove(Collider.ID);
		}
	}

	/** Moves the entity's collider to where the entity is and what it is now **/
	public function sync(e:Entity):Void {
		var collider = Collider.of(e);
		if (collider == null) {
			return;
		}
		var b = (e : Body).raisedBox();
		var category = Collision.categoryOf(e);
		Physics2D.sync(collider.id, b.x0, b.y0, b.x1, b.y1, category);
		collider.category = category;
	}

	public function syncPlayer():Void {
		var p:Body = player;
		var x = p.x;
		var y = p.y;
		Physics2D.setBox(feet, x - PLAYER_HALF_WIDTH, y - PLAYER_FEET_HEIGHT, x + PLAYER_HALF_WIDTH, y);
		Physics2D.setBox(body, x - PLAYER_HALF_WIDTH, y - PLAYER_BODY_HEIGHT, x + PLAYER_HALF_WIDTH, y);
	}

	inline function colliderOf(e:Entity):Int {
		var collider = Collider.of(e);
		return collider == null ? 0 : collider.id;
	}

	/** Something in the mask's categories overlaps the box **/
	public inline function overlaps(b:Box, mask:Int, ?ignore:Entity):Bool {
		return Physics2D.overlaps(b.x0, b.y0, b.x1, b.y1, mask, ignore == null ? 0 : colliderOf(ignore));
	}

	/** The live entities in the mask's categories overlapping the box, in entity order **/
	public function query(b:Box, mask:Int):Array<Entity> {
		var found:Array<Entity> = [];
		for (e in Physics2D.query(b.x0, b.y0, b.x1, b.y1, mask, 0)) {
			if (live(e)) {
				found.push(e);
			}
		}
		return found;
	}

	/** The box overlaps this entity's collider **/
	public inline function touches(b:Box, e:Entity):Bool {
		return Physics2D.overlapsCollider(b.x0, b.y0, b.x1, b.y1, colliderOf(e));
	}

	/** The middle of the player is inside this entity's collider (stumps, portals) **/
	public function playerInside(e:Entity):Bool {
		var p:Body = player;
		return Physics2D.contains(colliderOf(e), p.x, p.y - 4.0);
	}

	/** The box overlaps the player's feet (warps, pickups, ...) **/
	public inline function touchesPlayer(b:Box):Bool {
		return Physics2D.overlapsCollider(b.x0, b.y0, b.x1, b.y1, feet);
	}

	/** The box overlaps the player's body, where things hurt **/
	public inline function hitsPlayer(b:Box):Bool {
		return Physics2D.overlapsCollider(b.x0, b.y0, b.x1, b.y1, body);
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
		var body:Body = e;
		var b = body.box();
		// Bats fly over everything but stay in the map
		var bat = e.has(Bat.ID);
		var mask = bat ? 0 : Collision.ACTOR_BLOCKERS;
		var collider = colliderOf(e);
		var room = Room.of(e);
		var result:MoveResult;
		if (rooms && room != null && room.room >= 0) {
			// Enemies stay inside their room, off its walls
			var bounds = roomBounds(room.room);
			result = Physics2D.move(b.x0, b.y0, b.x1, b.y1, dx, dy, mask, collider, 0.0, 0, 0.0, bounds.x0 + TILE, bounds.y0 + TILE, bounds.x1 - TILE,
				bounds.y1 - TILE);
		} else if (bat) {
			result = Physics2D.move(b.x0, b.y0, b.x1, b.y1, dx, dy, mask, collider, 0.0, 0, 0.0, 0.0, 0.0, pixelWidth, pixelHeight);
		} else {
			result = Physics2D.move(b.x0, b.y0, b.x1, b.y1, dx, dy, mask, collider, 0.0, 0, 0.0);
		}
		if (result.blocked) {
			return false;
		}
		body.moveTo(body.x + dx, body.y + dy);
		return true;
	}

	// Spawning: new entities join the node lists of the systems that run after this one

	/** Short-lived visuals: leaves, shards, dust, poofs, hit sparks, sparkles **/
	public function spawnEffect(sprite:String, x:Float, y:Float, duration:Float):Entity {
		var e = create(x, y);
		Effect.add(e).sprite = sprite;
		Motion.add(e);
		var lifetime = Lifetime.add(e);
		lifetime.life = duration;
		lifetime.duration = duration;
		return e;
	}

	/** Something to pick up popping out of something; it blinks away after `life` seconds (-1: stays) **/
	public function spawnPickup(item:String, x:Float, y:Float, vz:Float, life:Float, value:Int, halfSize:Float):Entity {
		var e = create(x, y);
		Area.add(e);
		(e : Body).resize(halfSize, halfSize);
		var pickup = Pickup.add(e);
		pickup.item = item;
		pickup.value = value;
		Motion.add(e).vz = vz;
		Lifetime.add(e).life = life;
		Actor.add(e);
		addCollider(e);
		return e;
	}

	/** Sometimes a gem or a heart where a bush was cut or an enemy fell **/
	public function spawnDrop(x:Float, y:Float):Void {
		var r = rng.nextUnit();
		var item = "";
		var value = 1;
		if (r < 0.28) {
			item = "gem_g";
		} else if (r < 0.36) {
			item = "gem_b";
			value = 5;
		} else if (r < 0.52 && hp < maxHp) {
			item = "heart";
		}
		if (item != "") {
			spawnPickup(item, x, y, 2.2, 9.0, value, 4.0);
		}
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
				maxHp += 2;
				hp = maxHp;
			case "gems20":
				gems = Std.int(Math.min(999, gems + 20));
			case "gems50":
				gems = Std.int(Math.min(999, gems + 50));
			case "heart":
				hp = maxHp;
			default:
		}
	}

	// Drawing

	/** Options for most sprites: white flashes while hurt **/
	public function drawOptions(e:Entity):DrawOptions {
		var o = new DrawOptions();
		var hittable = Hittable.of(e);
		o.flash = hittable != null && hittable.hurt > 0.0 && Std.int(tickCount / 2) % 2 == 0 ? 0.85 : 0.0;
		return o;
	}

	/** Ticks since the start, as animation time from the middle of the tick **/
	public static inline function tickTime(tick:Int):Float {
		return (tick + 0.5) * TICK;
	}
}
