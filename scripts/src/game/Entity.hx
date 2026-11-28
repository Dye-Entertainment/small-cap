package game;

import native.NativeMap.MapObjectData;

/**
	Anything in an area besides the player. The scene's object components (Chest, Npc, Enemy, ...)
	each have a script class extending this one; Spawner picks it when the area loads.
**/
class Entity {
	public var kind:Kind;
	public var alive = true;
	/** Waiting for its "showIf" condition (e.g. a chest that appears when a switch is pressed) **/
	public var hidden = false;
	/** Pivot: bottom-centre for actors and objects **/
	public var x = 0.0;
	public var y = 0.0;
	public var vx = 0.0;
	public var vy = 0.0;
	public var z = 0.0;
	public var vz = 0.0;
	/** The collision box is [x - hw, x + hw] x [y - hh * 2, y] **/
	public var hw = 8.0;
	public var hh = 8.0;
	public var hp = 1;
	public var dir:Dir = Down;
	public var state = 0;
	public var timer = 0.0;
	public var anim = 0.0;
	public var hurt = 0.0;
	public var knockX = 0.0;
	public var knockY = 0.0;
	public var knockT = 0.0;
	public var homeX = 0.0;
	public var homeY = 0.0;
	public var life = -1.0;
	public var value = 0;
	public var room = -1;
	public var hitStamp = -1;
	/** Persistent id ("map:objectid") for opened chests, killed dungeon enemies, ... **/
	public var flag = "";
	/** Kind-specific variant: npc name, blob colour, door kind, item id, effect sprite **/
	public var variant = "";
	public var props:haxe.DynamicAccess<String>;
	/** Spawn order in the area; the user data of its collider **/
	public var serial = 0;
	/** Its collider in the physics2d world (World.add creates it) **/
	public var collider = 0;

	public function new(kind:Kind) {
		this.kind = kind;
		props = {};
	}

	public function prop(key:String):String {
		var value = props.get(key);
		return value == null ? "" : value;
	}

	/** Where it stands: [x - hw, x + hw] x [y - hh * 2, y] **/
	public inline function box():Box {
		return new Box(x - hw, y - hh * 2.0, x + hw, y);
	}

	/** Called once while the area loads; false leaves the object out (already collected, ...) **/
	public function setup(world:World, object:MapObjectData):Bool {
		return true;
	}

	public function update(world:World):Void {}

	public function draw(world:World):Void {}

	/** Stops the player and the enemies **/
	public function blocksMovement():Bool {
		return false;
	}

	public function isEnemy():Bool {
		return false;
	}

	/** Drawn flat on the floor below everything else **/
	public function isFlat():Bool {
		return false;
	}

	/** Drawn over everything else **/
	public function isOverlay():Bool {
		return false;
	}

	/** Prompt shown when the player can use it ("Talk", "Open", ...), null when not **/
	public function interactPrompt(world:World, probe:Box):Null<String> {
		return null;
	}

	public function interact(world:World):Void {}

	/** The sword hit it; `stamp` is the swing, so one swing hits once **/
	public function onSwordHit(world:World, damage:Int, stamp:Int):Void {}

	/** The player scrolled into `room` (dungeons) **/
	public function onRoomEntered(world:World, room:Int):Void {}

	/** Drawn on the floor before anything stands on it, even while hidden **/
	public function drawUnder(world:World):Void {}

	/** Options for most sprites: white flashes while hurt **/
	public function drawOptions(world:World):render.DrawOptions {
		var o = new render.DrawOptions();
		o.flash = hurt > 0.0 && Std.int(world.tickCount / 2) % 2 == 0 ? 0.85 : 0.0;
		return o;
	}

	/** The middle of the player is inside this entity's collider (stumps, portals) **/
	public function playerInside(world:World):Bool {
		var p = world.player;
		return evogine.Physics2D.contains(collider, p.x, p.y - 4.0);
	}

	/** Ticks since the start, as animation time from the middle of the tick **/
	public static inline function tickTime(tick:Int):Float {
		return (tick + 0.5) * World.TICK;
	}
}
