package game;

import components.Dead;
import components.Enemy;
import components.Hidden;
import components.Solid;
import evogine.ecs.Entity;

/**
	Collision categories in the physics2d world (evogine.Physics2D). Entities with an Area have a
	collider (their Collider component) whose category follows what they are right now; queries
	pick categories with a mask. A collider's user data is its entity.
**/
class Collision {
	/** Solid tiles and the map's edges (TILE_CATEGORY in src/script/game_bindings.h) **/
	public static inline var TILES = 1;
	/** Blocks the player and enemies (bushes, pots, chests, closed doors, ...: Solid) **/
	public static inline var SOLID = 2;
	/** Blocks the player only (villagers: Solid with npc) **/
	public static inline var SOLID_NPC = 4;
	public static inline var ENEMY = 8;
	/** Everything else in the area (pickups, warps, switches, seeds, ...) **/
	public static inline var OTHER = 16;
	/** The player's feet, which walk into things **/
	public static inline var PLAYER = 32;
	/** The player's body, which gets hurt **/
	public static inline var PLAYER_HURT = 64;

	public static inline var PLAYER_BLOCKERS = TILES | SOLID | SOLID_NPC;
	public static inline var ACTOR_BLOCKERS = TILES | SOLID;
	public static inline var ANY_ENTITY = SOLID | SOLID_NPC | ENEMY | OTHER;

	/** The category an entity's collider should have now; 0 takes it out of every query **/
	public static function categoryOf(e:Entity):Int {
		if (!e.valid || e.has(Dead.ID) || e.has(Hidden.ID)) {
			return 0;
		}
		var solid = Solid.of(e);
		if (solid != null) {
			return solid.npc ? SOLID_NPC : SOLID;
		}
		return e.has(Enemy.ID) ? ENEMY : OTHER;
	}
}
